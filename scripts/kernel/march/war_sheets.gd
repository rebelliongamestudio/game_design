class_name WarSheets
extends RefCounted
## The WAR ROOM's map series: the pack cut by its own graticule (MapCoords)
## into war_sheet_deg cells, a sheet for every cell with land, named "D4" —
## the column letter and row number from the north-west — and after the
## kingdom with the most land on it by the STARTING border. A sheet's `cell`
## is its neat line; its `rect`, what the table shows, is the cell grown by
## a war_sheet_collar_km collar of the neighbouring ground. A place is
## written "D4 · c7 · 24°N 51°E". Generated from the pack alone; no pack is
## named. Pure and cached per repository. Up to war_tray_max cells held by
## the war markers are laid as ONE sheet (`union`).


## A sheet of the series, or several cells of it laid as one (`union`).
class Sheet:
	var index := 0               ## in the series; of several, the first given
	var id := ""
	var kingdom := ""
	var name := ""
	var cell := Rect2()          ## its neat line, pack px
	var rect := Rect2()          ## what the table shows
	var col := 0
	var row := 0
	var cols := 1
	var rows := 1
	var indices: Array[int] = [] ## the sheets it was laid from, sorted
	var key := ""                ## what the ink caches are keyed on

	func copy() -> Sheet:
		var out := Sheet.new()
		for field: String in ["index", "id", "kingdom", "name", "cell", "rect", "col", "row", "cols", "rows", "indices", "key"]:
			out.set(field, get(field))
		return out

	## The same sheet, of which `p_rect` alone is shown.
	func framed(p_rect: Rect2) -> Sheet:
		var out := copy()
		out.rect = p_rect
		return out


static func _id_of(col: int, row: int) -> String:
	return "%s%d" % [MapCoords.column_letters(col), row + 1]


## Every sheet, north to south and west to east.
static func series(repo: DataRepository) -> Array[Sheet]:
	var kept := repo.derived_cache.bucket(&"war_sheets")
	if kept.has("series"):
		return kept["series"]
	var deg := repo.bal("war_sheet_deg")
	var collar := repo.bal("war_sheet_collar_km") * MapCoords.px_per_unit(repo)
	var tallies: Dictionary = {}   # Vector2i cell -> {kingdom: count}
	var ids: Array = repo.cells.keys()
	ids.sort()
	for id: int in ids:
		var land: Dictionary = repo.cells[id]
		if MapTerrain.is_water(land) or (land["vertex_ids"] as PackedInt32Array).size() < 3:
			continue
		# unclaimed land is land too (a sheet for every cell with land); it
		# names no kingdom, so it only counts toward having a sheet
		var t: Dictionary = tallies.get_or_add(MapCoords.cell_of(repo, MapCoords.cell_center(repo, land), deg), {})
		var kingdom := LandMap.of(repo).begins.realm_of(repo.manor(id).province_code)
		if kingdom != "":
			t[kingdom] = int(t.get(kingdom, 0)) + 1
	var keys: Array = tallies.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var out: Array[Sheet] = []
	for at: Vector2i in keys:
		var tally: Dictionary = tallies[at]
		var best := ""
		for kd: String in tally:
			if best == "" or int(tally[kd]) > int(tally[best]) or (int(tally[kd]) == int(tally[best]) and kd < best):
				best = kd
		var cell := MapCoords.cell_rect(repo, at, deg)
		var sheet := Sheet.new()
		sheet.index = out.size()
		sheet.id = _id_of(at.x, at.y)
		sheet.kingdom = best
		sheet.name = repo.realm_label(best)
		sheet.cell = cell
		sheet.rect = cell.grow(collar)
		sheet.col = at.x
		sheet.row = at.y
		sheet.indices = [sheet.index]
		sheet.key = str(sheet.index)
		out.append(sheet)
	kept["series"] = out
	var by_cell: Dictionary[Vector2i, int] = {}
	for s in out:
		by_cell[Vector2i(s.col, s.row)] = s.index
	kept["by_cell"] = by_cell
	return out


## One sheet laid over the cells of sheets `indices`: its `cell`
## the bounding box of their neat lines (cells between them with no land of
## their own included), its `rect` that grown by the war_sheet_collar_km
## collar, `col` / `row` its north-west cell, `cols` /
## `rows` its size in cells, `indices` the sheets it was laid from (sorted) and
## `key` their indices joined by "+" — what the ink caches are keyed on. Its
## `id` is the sheet's own for one cell, else "NW–SE"; its `name` and
## `kingdom` those of the first index given. A one-index union is that sheet.
## Null when no index is a sheet.
static func union(repo: DataRepository, indices: Array) -> Sheet:
	var all := series(repo)
	var given: Array[int] = []
	for i: Variant in indices:
		if int(i) >= 0 and int(i) < all.size() and not given.has(int(i)):
			given.append(int(i))
	if given.is_empty():
		return null
	if given.size() == 1:
		return all[given[0]]
	var sorted := given.duplicate()
	sorted.sort()
	var first := all[given[0]]
	var lo := Vector2i(first.col, first.row)
	var hi := lo
	for i: int in sorted:
		var at := Vector2i(all[i].col, all[i].row)
		lo = Vector2i(mini(lo.x, at.x), mini(lo.y, at.y))
		hi = Vector2i(maxi(hi.x, at.x), maxi(hi.y, at.y))
	var out := first.copy()
	var deg := repo.bal("war_sheet_deg")
	out.cell = MapCoords.cell_rect(repo, lo, deg).merge(MapCoords.cell_rect(repo, hi, deg))
	out.rect = out.cell.grow(repo.bal("war_sheet_collar_km") * MapCoords.px_per_unit(repo))
	out.col = lo.x
	out.row = lo.y
	out.id = "%s–%s" % [_id_of(lo.x, lo.y), _id_of(hi.x, hi.y)]
	out.cols = hi.x - lo.x + 1
	out.rows = hi.y - lo.y + 1
	out.indices = sorted
	out.key = "+".join(sorted.map(func(i: int) -> String: return str(i)))
	return out


## The sheet holding `px` whose centre is nearest (in a collar two sheets'
## rects hold it, and the cell it lies in is the nearer); a point on no sheet
## goes to the sheet whose rect is nearest.
static func sheet_of(repo: DataRepository, px: Vector2) -> int:
	var all := series(repo)
	var by_cell: Dictionary[Vector2i, int] = repo.derived_cache.bucket(&"war_sheets")["by_cell"]
	# only the cell it lies in and those whose collar reaches over it can hold it
	var deg := repo.bal("war_sheet_deg")
	var home := MapCoords.cell_of(repo, px, deg)
	var side := MapCoords.px_per_deg(repo) * deg
	var reach := ceili(repo.bal("war_sheet_collar_km") * MapCoords.px_per_unit(repo) / minf(side.x, side.y))
	var best := -1
	var best_d := INF
	for row in range(home.y - reach, home.y + reach + 1):
		for col in range(home.x - reach, home.x + reach + 1):
			var index: int = by_cell.get(Vector2i(col, row), -1)
			if index < 0 or not all[index].rect.has_point(px):
				continue
			var d := px.distance_squared_to(all[index].rect.get_center())
			if d < best_d:
				best = index
				best_d = d
	if best >= 0:
		return best
	for s in all:
		var gap := __rect_gap(s.rect, px)
		if gap < best_d:
			best = s.index
			best_d = gap
	return best


static func __rect_gap(r: Rect2, p: Vector2) -> float:
	var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	return p.distance_squared_to(q)


## "D4 · c7 · 24°N 51°E": the sheet's id, the war_grid_deg square inside its
## neat line (a lower-case column letter from the west, a row number from the
## north) and the place's own whole degrees.
static func grid_ref(repo: DataRepository, sheet: Sheet, px: Vector2) -> String:
	var c := sheet.cell
	var g := MapCoords.px_per_deg(repo) * repo.bal("war_grid_deg")
	var col := clampi(floori((px.x - c.position.x) / g.x), 0, 25)
	var row := maxi(floori((px.y - c.position.y) / g.y), 0) + 1
	return "%s · %s%d · %s" % [sheet.id, char(97 + col), row, MapCoords.format(MapCoords.lon_lat(repo, px))]


## The sheets beside `index` by GRID position only: the kept sheet at
## (col +- 1, row) or (col, row +- 1), nothing where the grid holds none (a
## skipped sea sheet, the map's edge). Never a diagonal.
static func neighbours(repo: DataRepository, index: int) -> Dictionary:
	var all := series(repo)
	if index < 0 or index >= all.size():
		return {}
	var cells: Dictionary = {}
	for s in all:
		cells[Vector2i(s.col, s.row)] = s.index
	var me := all[index]
	return _grid_neighbours(cells, Vector2i(me.col, me.row))


## Pure: `cells` maps Vector2i(col, row) to a sheet index; the four that stand
## beside `at`, as {"n"|"s"|"e"|"w": index}, only those that exist.
static func _grid_neighbours(cells: Dictionary, at: Vector2i) -> Dictionary:
	var out: Dictionary = {}
	for d: Array in [["n", Vector2i(0, -1)], ["s", Vector2i(0, 1)], ["e", Vector2i(1, 0)], ["w", Vector2i(-1, 0)]]:
		var key: Vector2i = at + (d[1] as Vector2i)
		if cells.has(key):
			out[d[0]] = int(cells[key])
	return out
