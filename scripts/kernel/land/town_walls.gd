class_name TownWalls
extends RefCounted
## What a town is defended by, and the walls the crown pays for (GAME_RULES.md, "Sieges and raids").
##
## works_of() is the one way to ask for a town's works: the pack says what each begins with
## (Burg.works, Burg.has_walls, which nothing else asks), Town.wall what the crown has
## added. A wall in building is no wall yet.
##
## Only an open town the player's realm holds can be walled (`TOWN_WALL`), one wall for good: it
## stays with the town, whoever takes it. A day under siege, or on which the realm does not hold the
## town, brings the work no further.


## The town's best works: "citadel", "walls", or "town" for neither. `state` null: as the pack begins.
static func works_of(repo: DataRepository, state: GameState, town: String) -> String:
	var burg: Burg = repo.burgs.get(town)
	if burg == null:
		return "town"
	var works := burg.works()
	return "walls" if works == "town" and __stands(state, town) else works


## The word for a town's works (works_of), a message.
static func word(works: String) -> Dictionary:
	return Msg.make("map.town_works." + ("open" if works == "town" else works))


## Whether walls or a citadel stand round it.
static func is_fortified(repo: DataRepository, state: GameState, town: String) -> bool:
	return works_of(repo, state, town) != "town"


## Whether it has a town wall, with or without a citadel (a citadel alone has none).
static func has_walls(repo: DataRepository, state: GameState, town: String) -> bool:
	return repo.burgs.has(town) and (repo.burgs[town].has_walls() or __stands(state, town))


## The wall the crown is building round it, null for none. Read only.
static func __in_building(state: GameState, town: String) -> TownWall:
	var here := state.land.town(town) if state != null else null
	var wall := here.wall if here != null else null
	return wall if wall != null and not wall.stands() else null


## The marks of its card (resource_icons.csv): the pack's, and the wall the crown has built.
static func features_of(repo: DataRepository, state: GameState, town: String) -> Array[String]:
	var out: Array[String] = repo.burgs[town].features.duplicate()
	if not "walls" in out and has_walls(repo, state, town):
		out.append("walls")
	return out


## The towns where a wall the crown paid for stands, in code order: what a drawing of the towns turns with.
static func standing(state: GameState) -> Array[String]:
	var out: Array[String] = []
	for wall in state.land.walls():
		if wall.stands():
			out.append(wall.town)
	out.sort()
	return out


## Why `town` cannot be walled today, or Msg.ok(); its price is the order's to ask. `besieged`: the towns under siege.
static func refusal(repo: DataRepository, state: GameState, town: String, besieged: Array[String]) -> Dictionary:
	if not __is_ours(repo, state, town):
		return Msg.make("order.refused.not_realm_town")
	if __in_building(state, town) != null:
		return Msg.make("order.refused.wall_in_building", {"town": town, "days": __in_building(state, town).days_left()})
	if is_fortified(repo, state, town):
		return Msg.make("order.refused.town_walled", {"town": town})
	if town in besieged:
		return Msg.make("order.refused.wall_besieged", {"town": town})
	return Msg.ok()


## The town that can be walled today and lies nearest to one of the raider realm's, "" for none.
static func most_exposed(repo: DataRepository, state: GameState, besieged: Array[String]) -> String:
	var raider := repo.resolve_realm("raider_realm")
	var theirs := repo.burgs.keys().filter(func(town: String) -> bool: return MapOwnership.town_holder(repo, state, town) == raider)
	var nearest := ""
	var least := INF
	var towns := repo.burgs.keys()
	towns.sort()
	for town: String in towns:
		if not Msg.is_ok(refusal(repo, state, town, besieged)):
			continue
		for other: String in theirs:
			var far := repo.burgs[town].at.distance_squared_to(repo.burgs[other].at)
			if far < least:
				least = far
				nearest = town
	return nearest


## The gold a wall costs today: town_wall_gold, and what the realm's development makes of it.
static func price(repo: DataRepository, state: GameState) -> int:
	return price_at(repo, __development(repo, state, "town_wall_gold_permille"))


## The same for a realm whose development moves it by so many permille.
static func price_at(repo: DataRepository, permille: int) -> int:
	@warning_ignore("integer_division")
	return int(repo.bal("town_wall_gold")) * maxi(1000 + permille, 0) / 1000


## The days of work a wall begun today takes: town_wall_days, and what the realm's development makes of them.
static func days_of_work(repo: DataRepository, state: GameState) -> int:
	return days_at(repo, __development(repo, state, "town_wall_days"))


## The same for a realm whose development moves them by so many days.
static func days_at(repo: DataRepository, more: int) -> int:
	return maxi(int(repo.bal("town_wall_days")) + more, 1)


static func __development(repo: DataRepository, state: GameState, channel: String) -> int:
	return DevelopmentSystem.total(repo, state, repo.resolve_realm("player_realm"), channel)


## Begins a wall round `town`, which refusal() lets be walled.
static func begin(repo: DataRepository, state: GameState, town: String) -> void:
	state.land.begin_wall(TownWall.new(town, state.absolute_day(), days_of_work(repo, state)))


## One day's work on every wall in building, in code order, but round a town that is `besieged`. Tells of each that
## stands with it (WallStands).
static func work_day(repo: DataRepository, state: GameState, besieged: Array[String]) -> void:
	var towns: Array[String] = []
	for wall in state.land.walls():
		if not wall.stands() and __is_ours(repo, state, wall.town) and not wall.town in besieged:
			towns.append(wall.town)
	towns.sort()
	for town in towns:
		if state.land.wall_to_write(town).work(state.absolute_day()):
			NewsBus.post(repo, state, WallStands._of(town))


static func __stands(state: GameState, town: String) -> bool:
	var here := state.land.town(town) if state != null else null
	var wall := here.wall if here != null else null
	return wall != null and wall.stands()


static func __is_ours(repo: DataRepository, state: GameState, town: String) -> bool:
	return repo.burgs.has(town) and MapOwnership.town_holder(repo, state, town) == repo.resolve_realm("player_realm")
