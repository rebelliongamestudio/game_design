class_name MapEconomy
extends RefCounted
## What each province makes.
##
## The pack records production per BURG (economy/production.csv, keyed
## burg:good); a province's output is the sum over the burgs inside it. Pure
## functions over the repository, kept on it: the pack's burgs never move
## between provinces. What a manor makes in a month of the reign is ManorEconomy's.

## --- Manors ----------------------------------
## The ECONOMY view draws the land as its MANORS: the pack's Voronoi cells,
## each one an estate. A manor with a settlement in it is a working manor —
## it carries that settlement's production. The pack records production per
## burg and gives no burg a cell, so the cell is found here: the land cell
## whose polygon holds the burg's point.

## {burg_code: cell_id} for every burg that stands inside a land cell.
static func burg_cells(repo: DataRepository) -> Dictionary:
	var kept := repo.derived_cache.bucket(&"map_economy")
	if kept.has("burg_cells"):
		return kept["burg_cells"]
	var out: Dictionary = {}
	for code: String in repo.burgs:
		var id := cell_at(repo, repo.burgs[code].at)
		# A burg on the shoreline can sit a hair outside every land polygon;
		# it belongs to the nearest land cell around it.
		if id >= 0:
			out[code] = id
	kept["burg_cells"] = out
	return out

## The land cells by square of the map.
class LandGrid:
	extends RefCounted
	var bucket := 1.0                                   ## the square, pack px
	var grid: Dictionary[Vector2i, Array] = {}          ## square -> the cells whose centre is in it
	var polys: Dictionary[int, PackedVector2Array] = {}
	var boxes: Dictionary[int, Rect2] = {}              ## round each polygon, a hair wider
	var centres: Dictionary[int, Vector2] = {}


## The land cells bucketed by centre, so a point only tests a handful of
## polygons, not all of them. Cached: the pack's land cells never move.
static func land_grid(repo: DataRepository) -> LandGrid:
	var kept := repo.derived_cache.bucket(&"map_economy")
	if kept.has("land_grid"):
		return kept["land_grid"]
	var reach := 0.0
	var land: Array = []
	for id: int in repo.cells:
		var cell: Dictionary = repo.cells[id]
		if MapTerrain.is_water(cell) or (cell["vertex_ids"] as PackedInt32Array).size() < 3:
			continue
		land.append(id)
		reach = maxf(reach, MapTerrain.cell_radius(repo, cell))
	var bucket := maxf(reach * 2.0, 1.0)
	var grid: Dictionary[Vector2i, Array] = {}
	# Each land cell's polygon, its bounding box (grown a hair, so a point it
	# leaves out is surely outside the polygon) and its centre, built ONCE:
	# cell_at is asked every frame by the map's counters (ArmySystem.bars_of →
	# supply_use), and building them per ask cost ~0.15 ms a regiment (perf).
	# Same polygons, same centres, so the same answers.
	var polys: Dictionary[int, PackedVector2Array] = {}
	var boxes: Dictionary[int, Rect2] = {}
	var centres: Dictionary[int, Vector2] = {}
	for id: int in land:
		var poly := cell_polygon(repo, repo.cells[id])
		var box := Rect2(poly[0], Vector2.ZERO)
		for q: Vector2 in poly:
			box = box.expand(q)
		polys[id] = poly
		boxes[id] = box.grow(0.001)
		centres[id] = MapCoords.cell_center(repo, repo.cells[id])
		var g := Vector2i((centres[id] / bucket).floor())
		if not grid.has(g):
			grid[g] = []
		(grid[g] as Array).append(id)
	var out := LandGrid.new()
	out.bucket = bucket
	out.grid = grid
	out.polys = polys
	out.boxes = boxes
	out.centres = centres
	kept["land_grid"] = out
	return out

## The land cell holding a map point: the cell whose polygon contains it, else
## the land cell with the nearest centre in the neighbouring buckets (a point
## on the shoreline can sit a hair outside every land polygon). -1 when no
## land cell is near.
static func cell_at(repo: DataRepository, p: Vector2) -> int:
	var lg := land_grid(repo)
	var bucket := lg.bucket
	var grid := lg.grid
	var polys := lg.polys
	var boxes := lg.boxes
	var centres := lg.centres
	var home := Vector2i((p / bucket).floor())
	var nearest := -1
	var nearest_d := INF
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			for id: int in grid.get(home + Vector2i(dx, dy), []):
				if boxes[id].has_point(p) and Geometry2D.is_point_in_polygon(p, polys[id]):
					return id
				var d := p.distance_squared_to(centres[id])
				if d < nearest_d:
					nearest_d = d
					nearest = id
	return nearest

## Navigation needs exact coastline containment; the economy's nearest-land
## fallback is deliberately unsuitable for a fleet in its coastal berth.
static func contains_land(repo: DataRepository, p: Vector2) -> bool:
	var lg := land_grid(repo)
	var home := Vector2i((p / lg.bucket).floor())
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			for id: int in lg.grid.get(home + Vector2i(dx, dy), []):
				if lg.boxes[id].has_point(p) and Geometry2D.is_point_in_polygon(p, lg.polys[id]):
					return true
	return false

## Whether a pack point is DRY by the shore the 3D map draws: the pack's
## coast loops (geography/coasts.csv, the loops tools/map3d/bake_world.py
## lays the shoreline on), inside an odd number of land and lake loops — an
## island in a lake counts as land. Finer than cell_at, whose nearest-land
## fallback answers for a point out at sea. A pack with no coasts answers by
## cell_at.
static func is_dry(repo: DataRepository, p: Vector2) -> bool:
	if repo.coasts.is_empty():
		return cell_at(repo, p) >= 0
	return is_dry_in(repo.coasts, p)


## is_dry by the loops alone (`coasts`: DataRepository.coasts, not empty).
static func is_dry_in(coasts: Array[Dictionary], p: Vector2) -> bool:
	var inside := false
	for row: Dictionary in coasts:
		if (row["bbox"] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, row["polyline"]):
			inside = not inside
	return inside


## `p` itself on dry ground; at sea near the land (cell_at still finds a cell) the nearest shore,
## up to `inset_px` in from the line. Out at sea, where no land is near, `p` as it is.
static func ashore(repo: DataRepository, p: Vector2, inset_px: float) -> Vector2:
	if repo.coasts.is_empty() or is_dry(repo, p) or cell_at(repo, p) < 0:
		return p
	var line := p
	var best := INF
	for row: Dictionary in repo.coasts:
		var loop: PackedVector2Array = row["polyline"]
		for i in loop.size():
			var q := Geometry2D.get_closest_point_to_segment(p, loop[i], loop[(i + 1) % loop.size()])
			if p.distance_squared_to(q) < best:
				best = p.distance_squared_to(q)
				line = q
	# straight on over the line; less far where the land is narrow
	var inward := p.direction_to(line)
	var inset := inset_px
	for n in 8:
		if is_dry(repo, line + inward * inset):
			return line + inward * inset
		inset *= 0.5
	return line


static func cell_polygon(repo: DataRepository, cell: Dictionary) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for v in (cell["vertex_ids"] as PackedInt32Array):
		pts.append(repo.vertices[v] as Vector2)
	return pts

## What the settlements of a manor make in a month.
class Works:
	extends RefCounted
	var burgs: Array[String] = []
	var goods: Dictionary[String, float] = {}   ## good -> units
	var good := ""                              ## the one it makes most of (ties break on the code), and its units
	var units := 0.0
	var total := 0.0


## The goods the settlements of manor `cell` make, {} for none: good -> units.
static func made_at(repo: DataRepository, cell: int) -> Dictionary[String, float]:
	var here: Works = manors(repo).get(cell)
	return here.goods if here != null else {} as Dictionary[String, float]


## Every working manor by its cell.
static func manors(repo: DataRepository) -> Dictionary[int, Works]:
	var kept := repo.derived_cache.bucket(&"map_economy")
	if kept.has("manors"):
		return kept["manors"]
	var cells := burg_cells(repo)
	var out: Dictionary[int, Works] = {}
	for row: TownOutput in repo.production.values():
		var burg := row.burg_code
		if not cells.has(burg):
			continue
		var id: int = cells[burg]
		if not out.has(id):
			out[id] = Works.new()
		var m := out[id]
		if not burg in m.burgs:
			m.burgs.append(burg)
		m.goods[row.good_code] = m.goods.get(row.good_code, 0.0) + row.units
	for m: Works in out.values():
		m.burgs.sort()
		m.units = -1.0
		for good in m.goods:
			var units := m.goods[good]
			m.total += units
			if units > m.units or (units == m.units and good < m.good):
				m.units = units
				m.good = good
	kept["manors"] = out
	return out

## How good a manor's land is, 0..1: its biome's habitability from the pack
## (geography/biomes.csv, 0-100). A manor's yield, weight and price read it
## (MapManors.land_value_of).
static func land_value(repo: DataRepository, cell: Dictionary) -> float:
	var ground: Biome = repo.biomes.get(int(cell.get("biome_id", -1)))
	return clampf(float(ground.habitability) / 100.0, 0.0, 1.0) if ground != null else 0.0

static func province_output(repo: DataRepository) -> Dictionary:
	var kept := repo.derived_cache.bucket(&"map_economy")
	if kept.has("province_output"):
		return kept["province_output"]
	var out: Dictionary = {}
	for row: TownOutput in repo.production.values():
		var province := repo.province_of_burg(row.burg_code)
		if province == "":
			continue
		if not out.has(province):
			out[province] = {}
		var good := row.good_code
		var by: Dictionary = out[province]
		by[good] = float(by.get(good, 0.0)) + row.units
	kept["province_output"] = out
	return out
