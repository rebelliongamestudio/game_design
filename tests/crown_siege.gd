extends RefCounted
## The king's own siege for a test: a quiet land with no enemy in the field, two of his regiments near
## an enemy town that the crown has a report of. An order's courier arrives as it is given unless `rides`.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var repo: DataRepository
var state: GameState
var engine: TickEngine
var town := ""
var near := ""   ## 26 km from the town
var far := ""    ## 60 km from it
var rides := false   ## whether a courier takes his days on the road


## `works`: "town" (an open one), "walls" or "citadel". No regiment stands in it. `data`: a session's own,
## when its kernel is to hold the siege.
func _init(works := "town", data: DataRepository = null) -> void:
	repo = SuiteData.open_country(data if data != null else SuiteData.repo())
	state = SuiteData.campaign(repo, 7)
	SuiteData.clear_hosts(state)
	state.force.foes.clear()
	Battle.take_off(state, Battle.ids(state))
	engine = TickEngine.new(repo)
	var kings := Play.land_regiments(repo, 200).filter(func(c: String) -> bool: return HouseMen.is_kings(repo, state, c))
	near = kings[0]
	far = kings[1]
	__stand_before(__enemy_town(func(code: String) -> bool:
		return TownWalls.works_of(repo, state, code) == works and __garrison(code).is_empty() \
			and not SiegeSystem._taken_cells(repo, state, code).is_empty()))
	state.realm.treasury = 1000


## The same, but before `code`.
func before(code: String) -> void:
	__stand_before(code)


## The same, but before a town that a regiment of its realm stands by.
func at_a_garrisoned_town() -> void:
	__stand_before(__enemy_town(func(code: String) -> bool: return not __garrison(code).is_empty()))


func __garrison(code: String) -> Array:
	return TownMilitia._standing_at(repo, state, code, repo.resolve_realm("raider_realm"))


func __stand_before(code: String) -> void:
	town = code
	report(town)
	var at := Play.town_m(repo, town)
	Play.park_army(repo, state, at)
	Play.place(repo, state, near, at + Vector2i(26000, 0), ArmySystem.ORDER_GARRISON)
	Play.place(repo, state, far, at + Vector2i(60000, 0), ArmySystem.ORDER_GARRISON)


## The first town of the raiders, in code order, that is `wanted`.
func __enemy_town(wanted: Callable) -> String:
	var raider := repo.resolve_realm("raider_realm")
	var codes := repo.burgs.keys()
	codes.sort()
	for code: String in codes:
		if MapOwnership.town_holder(repo, state, code) == raider and wanted.call(code):
			return code
	return ""


## A spy's report of the people of `code`, on the manor it stands in, as SpySystem files it.
func report(code: String) -> void:
	var facts: Array[Missive.Fact] = [Missive.Span.new("town_people", Msg.make("letter.label.siege"), 5000, 9000)]
	MissiveLog.add(repo, state, Missive.new("spy", "credible", state.absolute_day(),
		MapTargets.on_map(repo, MapTarget.manor(int(MapEconomy.burg_cells(repo)[code]))), Msg.make("letter.title.king_report"), facts))


## The order that `codes` besiege `target`.
func order(target: String, codes: Array) -> ActionRequest:
	var at := Play.town_m(repo, target)
	return ActionRequest.make("ARMY_TASK", {"request_id": "r%d" % state.army.army_tasks.size(), "kind": "siege",
		"unit_codes": codes, "center_x_m": at.x, "center_y_m": at.y, "radius_m": 1000, "known_target_id": target,
		"encounter_policy": ""})


## `request` given, paid and, unless it `rides`, delivered; its refusal, Msg.ok() when there is none.
func give(request: ActionRequest) -> Dictionary:
	var actions := ActionSystem.new(repo)
	var why := actions.validate(request, state)
	if Msg.is_ok(why):
		var road := state.post.couriers.size()
		actions.execute(request, state)
		while not rides and state.post.couriers.size() > road:
			CourierArrivals._deliver(repo, state, state.post.couriers.pop_back())
	return why


## Everybody on the road, with an order or a letter, has come.
func brought() -> void:
	while not state.post.couriers.is_empty():
		CourierArrivals._deliver(repo, state, state.post.couriers.pop_front())


## The task by which `codes` besiege the town.
func besiege(codes: Array) -> ArmyTask:
	give(order(town, codes))
	return ArmyTask.find(state, state.army.army_tasks.back().id)


func day() -> void:
	Play.day(engine, state, true)


func record() -> Siege:
	return Siege.at_town(state, town)


## `count` regiments of the crown's that march, the two that stand before the town first, the others brought
## near it from the same side.
func host(count: int) -> Array[String]:
	var out: Array[String] = [near, far]
	for code: String in Play.land_regiments(repo, 200):
		if out.size() >= count:
			break
		if not out.has(code) and HouseMen.is_kings(repo, state, code):
			Play.place(repo, state, code, Play.town_m(repo, town) + Vector2i(26000, 3000 * out.size()), ArmySystem.ORDER_GARRISON)
			out.append(code)
	return out


## Days until the siege has opened, ten at most. A record taken before is not the state's own any more: take it
## from the state again.
func until_open() -> void:
	__until("open", func() -> bool: return record() != null, 10)


## Days until `men` of the task's regiments stand before the town, six at most.
func until_stationed(men: int) -> void:
	__until("stationed %d" % men, func() -> bool:
		return SiegeGround.stationed(repo, state, Siege.of_town(state, town)).size() == men, 6)


## So many marches to a siege are kept, the least recently used going first.
const KEPT := 12
static var __kept := {}   # what was waited for, the tables and the state it began on -> the state before the last day of it

## Days until `done`, `most` at most. The same tables and the same state play the same days (KERNEL_INTERNALS.md
## §8), and the march is most of what these tests take, so the state before its last day is kept for the next that
## begins alike. The last day is always played: the engine then holds what it tells of the day.
func __until(what: String, done: Callable, most: int) -> void:
	if done.call():
		return
	var key := [what, most, town, SuiteData.content_hash(repo), state.fingerprints().values()]
	var before: GameState = __kept.get(key)
	if before != null:
		__kept.erase(key)   # re-inserted below: most recently used last
		__become(before.copy())
		day()
	else:
		for _i: int in most:
			before = state.copy()
			day()
			if done.call():
				break
		SuiteData.own_records(state)   # its records are shared with what is kept, and a test writes them in place
		while __kept.size() >= KEPT:
			__kept.erase(__kept.keys()[0])
	__kept[key] = before


## For this fixture's own test.
static func forget() -> void:
	__kept.clear()


static func marches_kept() -> int:
	return __kept.size()


## Makes `state` what `other` is; whoever holds it holds the same state still.
func __become(other: GameState) -> void:
	SuiteData.own_records(other)
	for p: Dictionary in other.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			state.set(p["name"], other.get(p["name"]))
