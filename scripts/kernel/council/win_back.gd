class_name WinBack
extends RefCounted
## How the crown could win back a town that a foreign host has taken from it, as the Marshal reckons it: the order he
## proposes (SuggestionGenerator) and what he says of the town (ConcernScanner; COUNCIL_SYSTEM.md, "What the council
## raises"). He counts men, the king's as they stand and the enemy's as they were last seen, and asks for
## win_back_men_permille of them. A town that nobody has seen lately, or that the crown has not the men for, he does
## not name. The rebels' towns are the revolt's (RevoltReport). Read only; no random number.

const SEAT := "marshal"

## The two orders: the king's men besiege the town, or a house is called to arms, whose men are wanted for it.
const _BESIEGE := "besiege"
const _CALL := "call"


class Plan:
	extends RefCounted
	var step := ""                 ## _BESIEGE or _CALL
	var town := ""
	var units: Array[String] = []  ## who goes, in code order
	var men := 0                   ## the men fit to fight among them
	var foes := 0                  ## the enemy's men last seen about the town
	var wanted := 0                ## the men the Marshal wants against them
	var house := ""                ## whom to call; "" for _BESIEGE


	## What the Marshal's lines may name.
	func words() -> Dictionary:
		return {"town": town, "men": Msg.grouped(men), "foes": Msg.grouped(foes), "wanted": Msg.grouped(wanted), "house": house}


	## The order that takes the next step.
	func request(repo: DataRepository, state: GameState) -> ActionRequest:
		if step == _CALL:
			return ActionRequest.make(CourierOrder.Summons.ACTION, {"house": house})
		return ArmySieges.order_for(repo, state, units, town)


## What to do next for the town that the fewest hold, null for nothing: none is lost, it is under way, or it cannot
## be done.
static func of(repo: DataRepository, state: GameState) -> Plan:
	var plan := __weakest(repo, state)
	if plan == null:
		return null
	plan.units = __ready(repo, state)
	plan.men = __men(repo, state, plan.units)
	plan.wanted = ceili(plan.foes * repo.bal("win_back_men_permille") / 1000.0)
	if plan.men >= plan.wanted:
		plan.step = _BESIEGE
		return plan
	var most := 0
	var could_come := 0
	var may_come := HouseContract.houses(repo, state).filter(func(family: String) -> bool:
		return Msg.is_ok(HouseSummons.refusal(repo, state, family)))
	var replies := HouseSummons.answers(repo, state, may_come)
	for family: String in replies:
		var men := __men(repo, state, replies[family].sent)
		could_come += men
		if men > most:
			most = men
			plan.house = family
	plan.step = _CALL
	return plan if most > 0 and plan.men + could_come >= plan.wanted else null


## The town of the crown's in a foreign host's hands that the fewest men were last seen about, the first in code order
## of several; null for none, or while the king's men besiege one or are on their way to.
static func __weakest(repo: DataRepository, state: GameState) -> Plan:
	if _is_under_way(state):
		return null
	var realm := repo.resolve_realm("player_realm")
	var towns := state.land.occupied_towns()
	towns.sort()
	var best: Plan = null
	for town: String in towns:
		if state.land.occupation_of(town).from != realm or state.land.occupation_of(town).host == "" \
				or EnemyHost.is_rebels(state, state.land.occupation_of(town).host) or not ArmySieges.can_besiege(repo, state, realm, town):
			continue
		var foes := __seen_about(repo, state, town)
		if foes > 0 and (best == null or foes < best.foes):
			best = Plan.new()
			best.town = town
			best.foes = foes
	return best


## Whether a regiment besieges a town, is on its way to, or has the order to riding after it.
static func _is_under_way(state: GameState) -> bool:
	return not ArmyTasks.besiegers(state).is_empty() or CourierSystem.riders(state).any(func(rider: Courier) -> bool:
		return rider.orders.any(func(order: CourierOrder) -> bool: return __is_to_besiege(state, order as CourierOrder.AreaWarrant)))


static func __is_to_besiege(state: GameState, warrant: CourierOrder.AreaWarrant) -> bool:
	var task := ArmyTask.find(state, warrant.army_task_id) if warrant != null else null
	var given := task.numbered(warrant.task_revision) if task != null else null
	return given != null and given.kind == "siege" and not given.cancel


## The enemy's men last seen within win_back_reach_km of `town`: those who hold it and those who could come to its help.
static func __seen_about(repo: DataRepository, state: GameState, town: String) -> int:
	var at := MapManors.town_point_m(repo, town)
	var reach := int(repo.bal("win_back_reach_km")) * 1000
	var men := 0
	for ghost: Sighting in Sight.sightings(state).values():
		if ghost.kind == Sighting.KIND_UNIT and MapCoords.within_m(Vector2i(ghost.x_m, ghost.y_m), at, reach):
			men += ghost.men
	return men


## The regiments the king could send today: his to command on land, with heart left to fight, in no battle and no
## besieged town. Who holds a town's seat stays there, and so does a militia.
static func __ready(repo: DataRepository, state: GameState) -> Array[String]:
	var out: Array[String] = []
	for code: String in state.force.regiments:
		if Units.can_fight(repo, state, code) and HouseMen.is_kings(repo, state, code) \
				and Units.row(repo, code, state).kingdom_code == repo.resolve_realm("player_realm") \
				and not ServiceTerms.of(repo, state, code).stays_in_its_town() and not state.force.regiments[code].tie.captured \
				and ArmySeats.seated_in(repo, state, code) == "" and not HouseLevies.engaged(repo, state, code) \
				and state.force.regiments[code].morale > MilitaryQuality.break_morale(repo, state, code):
			out.append(code)
	out.sort()
	return out


static func __men(repo: DataRepository, state: GameState, codes: Array[String]) -> int:
	var men := 0
	for code in codes:
		men += ArmySystem.fit_count(repo, state, code)
	return men
