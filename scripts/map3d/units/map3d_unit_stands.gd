class_name Map3DUnitStands
extends RefCounted
## Where a unit that marches nowhere is drawn: on the open ground nearest its place, clear of
## houses, walls, roads, rivers, the sea and the other units' stands (Map3DContext.clear_ground),
## so a piece quartered in a town stands before its walls and not among its roofs. Asked once for
## each place a unit takes. View-only.

const AROUND := 16  ## ways out a search tries on each ring

var __ground: Map3DCampGround
var __stands: Dictionary[String, Stand] = {}


class Stand:
	var place := Vector2.ZERO  ## the unit's own, world XZ
	var spots := PackedVector2Array()  ## where the piece stands, then its commander
	var rooms := PackedFloat64Array()  ## round each spot


## Asks for the world's open ground (a context without a built pack has none); true on the call
## that first has it.
func seek(ctx: Map3DContext, road_step: float) -> bool:
	if __ground != null or not ctx.meta.has("pack_px"):
		return false
	__ground = ctx.clear_ground.find(ctx, road_step)
	return __ground != null


## Whether the open ground is known.
func known() -> bool: return __ground != null


func forget(code: String) -> void: __stands.erase(code)


## Where `code`, whose place is `place`, is drawn with `room` metres round its middle: its place
## itself while the ground is not known, or with none open within map3d_unit_stand_m. With a
## commander `lead` metres before it (0: none), the ground under him is open too, `lead_room` metres
## round him: `ahead` gives the way the piece faces on a spot (world XZ -> unit vector).
func of(ctx: Map3DContext, code: String, place: Vector2, room: float, lead := 0.0, lead_room := 0.0, ahead := Callable()) -> Vector2:
	if __ground == null:
		return place
	var stand: Stand = __stands.get(code)
	var rooms := PackedFloat64Array([room, lead_room]) if lead > 0.0 else PackedFloat64Array([room])
	if stand == null or stand.place != place or stand.rooms != rooms:
		__stands.erase(code)
		stand = Stand.new()
		stand.place = place
		stand.rooms = rooms
		stand.spots = __nearest(ctx, place, rooms, lead, ahead)
		__stands[code] = stand
	return stand.spots[0]


## Takes `place` itself for `key`, with `room` metres round it, where the ground is open; false where it is not.
func claim(ctx: Map3DContext, key: String, place: Vector2, room: float) -> bool:
	return claim_all(ctx, key, PackedVector2Array([place]), PackedFloat64Array([room]))


## The same for several `spots`, the first of them the middle, with as many `rooms`.
func claim_all(ctx: Map3DContext, key: String, spots: PackedVector2Array, rooms: PackedFloat64Array) -> bool:
	var stand := Stand.new()
	stand.place = spots[0]
	stand.spots = spots
	stand.rooms = rooms
	if __ground == null:
		return false
	for i in spots.size():
		if not __open(ctx, spots[i], rooms[i]):
			return false
	__stands[key] = stand
	return true


## Whether no house, road or river lies between `a` and `b` (world XZ).
func open_way(a: Vector2, b: Vector2) -> bool:
	var side := (b - a).orthogonal().normalized()
	return __ground != null and __ground.clear(PackedVector2Array([a - side, b - side, b + side, a + side]))


func __nearest(ctx: Map3DContext, place: Vector2, rooms: PackedFloat64Array, lead: float, ahead: Callable) -> PackedVector2Array:
	var most := LookTables.number("map3d_unit_stand_m")
	var out := 0.0
	while out <= most:
		for i in AROUND if out > 0.0 else 1:
			var at := place + Vector2.from_angle(TAU * i / AROUND) * out
			if not __open(ctx, at, rooms[0]):
				continue
			var spots := __spots(at, lead, ahead)
			if spots.size() == 1 or __open(ctx, spots[1], rooms[1]):
				return spots
		out += rooms[0] * 0.5
	return __spots(place, lead, ahead)


static func __spots(at: Vector2, lead: float, ahead: Callable) -> PackedVector2Array:
	return PackedVector2Array([at, at + (ahead.call(at) as Vector2) * lead]) if lead > 0.0 else PackedVector2Array([at])


## Whether nothing lies within `room` metres of `at`, nor another unit's stand or commander.
func __open(ctx: Map3DContext, at: Vector2, room: float) -> bool:
	for code in __stands:
		var other := __stands[code]
		for i in other.spots.size():
			if other.spots[i].distance_to(at) < other.rooms[i] + room:
				return false
	if __ground.sea.has(at) or not __ground.clear_square(at, room):
		return false
	if not ctx.has_heights():
		return true
	var sea := float(ctx.meta.get("sea_y", 0.0))
	for corner: Vector2 in [at + Vector2(-room, -room), at + Vector2(room, -room), at + Vector2(room, room), at + Vector2(-room, room)]:
		if ctx.height_at(corner) <= sea:  # a shore's shallows
			return false
	return true
