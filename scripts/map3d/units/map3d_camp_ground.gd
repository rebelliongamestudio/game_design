class_name Map3DCampGround
extends RefCounted
## What a camp's facilities (Map3DUnitCamps) and a town's fires (Map3DLayerFires) keep off: the houses, the roads, trails and streets, the
## rivers and the sea of a built world. Worked out once, in the background, and kept for the next view of the same world (Map3DAssetCache; `of` reads
## only what never changes in a session), and kept in a grid, so a facility is compared with what
## stands near it. View-only.

## Finds the ground of a context's world in the background (FrameJob), once for everyone who asks
## (Map3DContext.clear_ground).
class Seeker:
	var __ground: Map3DCampGround
	var __job: FrameJob
	var __of: WeakRef  ## the context asked for: it keeps this, so this must not keep it
	var __step := 0.0  ## ... and the step


	## The ground, null until it is found; asked for the first time, a thread sets out, unless a view before
	## has worked out this very ground (Map3DAssetCache).
	func find(ctx: Map3DContext, road_step: float) -> Map3DCampGround:
		if __ground == null and (__job == null or not __job.pending):
			__ground = Map3DAssetCache.clear_ground(ctx, road_step)
			if __ground != null:
				return __ground
			__of = weakref(ctx)
			__step = road_step
			__job = FrameJob.new(FrameWork.For.NOW, __Survey.new(ctx, road_step), __take, "map3d camp ground")
			FrameShare.soon(ctx.share, __job)
		return __ground


	## Has it now, if it was asked for.
	func finish() -> void:
		if __job != null:
			__job.finish()


	func __take(ground: Map3DCampGround) -> void:
		__ground = ground
		if __of.get_ref() != null:
			Map3DAssetCache.keep_clear_ground(__of.get_ref(), __step, ground)


class __Survey extends FrameLabour:
	var __repo: DataRepository
	var __meta: Dictionary
	var __houses: Dictionary
	var __streets: Dictionary[String, Array]
	var __sea: Map3DLayerRoads.Sea
	var __road_step: float

	func _init(ctx: Map3DContext, road_step: float) -> void:
		__repo = ctx.repo
		__meta = ctx.meta
		__houses = ctx.houses().merged(ctx.farms())  # parsed here: the context keeps them
		__streets = ctx.streets()
		__sea = Map3DLayerRoads.sea_of(ctx)
		__road_step = road_step
		Map3DTables.all()   # read here: `work` asks for them on the thread, and the first to ask writes them

	func work() -> Map3DCampGround:
		return Map3DCampGround.of(__repo, __meta, __houses, __sea, __road_step, __streets)


const CELL_M := 64.0  ## the grid's cell, world metres

var sea := Map3DLayerRoads.Sea.new()
var _boxes: Array[Rect2] = []
var _polygons: Array[PackedVector2Array] = []
var __middles := PackedVector2Array()  ## a point inside each obstacle, INF for one whose box's middle is not
var _cells: Dictionary = {}  ## Vector2i -> Array of the obstacles that reach into it, by index


## The ground of `repo`'s built world (`meta`), its `houses` (Map3DContext.houses and farms) and its routes
## sampled every `road_step` metres, and its settlements' `streets` (Map3DContext.streets).
static func of(repo: DataRepository, meta: Dictionary, houses: Dictionary, sea: Map3DLayerRoads.Sea, road_step: float,
		streets: Dictionary[String, Array] = {}) -> Map3DCampGround:
	var out := Map3DCampGround.new()
	out.sea = sea
	for list: Array in houses.values():
		for h: Map3DHouse in list:
			var kind := Map3DTables.all().house_kind(h.type)
			var w := kind.width_m
			var d := kind.depth_m
			out.keep_off(Map3DHouseApron.corners(h, AABB(Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w, 1, d)), 0.0))
	for list: Array in streets.values():
		for street: Map3DStreets.Street in list:
			if street.rank == Map3DStreets.Rank.MARKET:
				out.keep_off(Map3DStreets.ring(street))
				continue
			for i in range(1, street.points.size()):
				out._keep_off_stretch(street.points[i - 1], street.points[i], street.half)
	for group: String in ["roads", "trails"]:
		var half := LookTables.number("map3d_road_width_m" if group == "roads" else "map3d_trail_width_m") * 0.5
		for line: PackedVector2Array in Map3DBorders.route_lines(repo, meta, group, road_step):
			for i: int in range(1, line.size()):
				out._keep_off_stretch(line[i - 1], line[i], half)
	var path := repo.map3d_dir().path_join("rivers.json")
	if FileAccess.file_exists(path):
		for river in Map3DRivers.parse(FileAccess.get_file_as_string(path), LookTables.number("map3d_river_split_rise_m")):
			var points := river.pos
			var widths := river.width
			for i: int in range(1, points.size()):
				out._keep_off_stretch(Vector2(points[i - 1].x, points[i - 1].z), Vector2(points[i].x, points[i].z),
					maxf(widths[i - 1], widths[i]) * 0.5)
	return out


## Nothing may be pitched over `polygon` (world XZ).
func keep_off(polygon: PackedVector2Array) -> void:
	var box := MapGeometry.bounds(polygon)
	for cell: Vector2i in _cells_of(box):
		if not _cells.has(cell):
			_cells[cell] = []
		(_cells[cell] as Array).append(_boxes.size())
	_boxes.append(box)
	_polygons.append(polygon)
	var middle := box.get_center()
	__middles.append(middle if Geometry2D.is_point_in_polygon(middle, polygon) else Vector2.INF)


func _keep_off_stretch(a: Vector2, b: Vector2, half: float) -> void:
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x) * half
	keep_off(PackedVector2Array([a - n - d * half, b - n + d * half, b + n + d * half, a + n - d * half]))


## Whether `polygon` lies over no obstacle.
func clear(polygon: PackedVector2Array) -> bool:
	var box := MapGeometry.bounds(polygon)
	for cell: Vector2i in _cells_of(box):
		for i: int in _cells.get(cell, []):
			if box.intersects(_boxes[i]) and not Geometry2D.intersect_polygons(polygon, _polygons[i]).is_empty():
				return false
	return true


## `clear` of the square `room` metres round `at`. Among houses most are not, and an obstacle whose middle lies in
## the square says so before any shape is cut with another.
func clear_square(at: Vector2, room: float) -> bool:
	var box := Rect2(at - Vector2(room, room), Vector2(room, room) * 2.0)
	var near := PackedInt32Array()
	for cell: Vector2i in _cells_of(box):
		for i: int in _cells.get(cell, []):
			if box.intersects(_boxes[i]):
				if box.has_point(__middles[i]):
					return false
				near.append(i)
	if near.is_empty():
		return true
	var corners := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
	for i in near:
		if not Geometry2D.intersect_polygons(corners, _polygons[i]).is_empty():
			return false
	return true


static func _cells_of(box: Rect2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var lo := Vector2i((box.position / CELL_M).floor())
	var hi := Vector2i((box.end / CELL_M).floor())
	for z in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			out.append(Vector2i(x, z))
	return out
