class_name SmallForceMarch
extends RefCounted
## The word of warning before a small force (SmallForce) marches near an enemy it could not retreat from: one
## of more than twice its number, as far as the crown knows. It goes by who is in sight now and by the last
## word of the others (Sight), never by where a hidden enemy stands. Pure.


## What to say before the units `codes` march together along `way` (whole metres, the start first), a message;
## Msg.ok() when they are no small force, or no enemy that strong is known within `battle_sight_km` of the way.
static func warning(repo: DataRepository, state: GameState, codes: Array, way: Array[Vector2i]) -> Dictionary:
	var ours: int = codes.reduce(func(sum: int, code: String) -> int: return sum + ArmySystem.fit_count(repo, state, code), 0)
	if ours <= 0 or not SmallForce._is_small(repo, ours):
		return Msg.ok()
	var known := __known(repo, state)
	var near := roundi(repo.bal("battle_sight_km") * 1000.0)
	var together := roundi(repo.bal("battle_contact_km") * 1000.0)
	var most := 0
	for code: String in known:
		if not __passes(way, __at(known[code]), near):
			continue
		var there := 0
		for other: String in known:   # those who would fight beside him
			if MapCoords.within_m(__at(known[code]), __at(known[other]), together):
				there += known[other].men
		most = maxi(most, there)
	if not SmallForce._outnumbered(repo, ours, most):
		return Msg.ok()
	return Msg.make("battle.small_force.march_warning", {"men": ours, "foes": Msg.grouped(most)})


## The enemy's units the crown knows of, by code: those it sees where they stand, the others by its last word of them.
static func __known(repo: DataRepository, state: GameState) -> Dictionary[String, Sighting]:
	var out: Dictionary[String, Sighting] = {}
	for ghost: Sighting in Sight.sightings(state).values():
		if ghost.kind == Sighting.KIND_UNIT and ghost.men > 0:
			out[ghost.code] = ghost
	for code: String in Sight.seen_foes(repo, state):
		out[code] = Sighting.unit_entry(state, code, Sighting.SEEN, SmallForce._about(repo, state, code))
	return out


static func __at(ghost: Sighting) -> Vector2i:
	return Vector2i(ghost.x_m, ghost.y_m)


static func __passes(way: Array[Vector2i], at: Vector2i, near: int) -> bool:
	if way.size() == 1:
		return MapCoords.within_m(way[0], at, near)
	for i: int in range(1, way.size()):
		if Geometry2D.get_closest_point_to_segment(at, way[i - 1], way[i]).distance_to(at) <= near:
			return true
	return false
