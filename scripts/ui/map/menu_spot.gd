class_name MenuSpot
## Where a menu opened by a click on the map stands. It takes every press inside it, so it must
## not lie over another unit's mark: the player's next click there is meant for that unit.

## Between the pointer and a menu laid beside it rather than cornered on it, design px.
const GAP := 4.0


## The top left corner of a menu of `size` for a click at `at`, inside `room`: right of and below
## the pointer where that covers none of `marks`, else the first side of the pointer that covers
## none, else the one that covers least. All in the same px.
static func beside(at: Vector2, size: Vector2, room: Rect2, marks: Array[Rect2]) -> Vector2:
	var left := at.x - size.x
	var up := at.y - size.y
	var spots: Array[Vector2] = [at, Vector2(left, at.y), Vector2(at.x, up), Vector2(left, up),
		Vector2(left - GAP, at.y - size.y * 0.5), Vector2(at.x + GAP, at.y - size.y * 0.5),
		Vector2(at.x - size.x * 0.5, up - GAP), Vector2(at.x - size.x * 0.5, at.y + GAP)]
	var best := at
	var best_cost := INF
	for spot in spots:
		var laid := Rect2(spot.clamp(room.position, (room.end - size).max(room.position)), size)
		var cost := 0.0
		for mark in marks:
			cost += laid.intersection(mark).get_area()
		if laid.grow(-GAP).has_point(at):
			cost += size.x * size.y * (marks.size() + 1)   # pushed back over the pointer: the last choice
		if cost < best_cost:
			best = laid.position
			best_cost = cost
	return best
