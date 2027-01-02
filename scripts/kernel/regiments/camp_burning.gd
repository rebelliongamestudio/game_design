class_name CampBurning
extends RefCounted
## Burning the depot at an enemy host's camp (HostDepots; GAME_RULES.md, "Burning the camp"): a march with an errand.
## The regiment's record names the host in `burn_camp` beside its destination. At the end of the first day on which it
## stands within `camp_burn_reach_m` of the camp, out of battle and with no enemy column that near, the depot burns to
## the last sack, and nothing is brought there for `host_depot_burnt_days`. While an enemy stands there it waits,
## and the battles' own rules decide.
##
## The errand outlasts a battle on the way, and a halt: the regiment is sent on. It ends when the camp is burned, by it
## or by another first, when the regiment falls back or has nobody left to fight, and with any other order that a
## march after a foe ends with (ArmyAttack).

## The ends of an errand (day_step), messages' keys: the depot burned, it was burned already, the regiment gave up.
const _BURNT := "news.army.camp_burnt"
const _EMPTY := "news.army.camp_empty"
const _BROKEN_OFF := "news.army.camp_broken_off"


## Why nobody can be sent to burn the camp of `host` now; Msg.ok() when somebody can. The crown must know of the camp.
static func unfit(repo: DataRepository, state: GameState, host: String) -> Dictionary:
	if not host in EnemyFood.known_camps(repo, state):
		return Msg.make("order.refused.camp_unknown")
	if HostDepots.is_burnt(repo, state, host):
		return Msg.make("order.refused.camp_burnt")
	return Msg.ok()


## Why the regiment `code` cannot be sent to burn the camp of `host`; Msg.ok() when it can. One that has the order, or to
## which it rides, needs no second.
static func refusal(repo: DataRepository, state: GameState, code: String, host: String) -> Dictionary:
	if Units.is_naval(repo, code, state):
		return Msg.make("order.refused.camp_by_fleet", {"regiment": code})
	var why := unfit(repo, state, host)
	if not Msg.is_ok(why):
		return why
	var rides := CourierSystem.riding_march(state, code)
	if state.force.regiments[code].burn_camp == host or (rides != null and rides.burn == host):
		return Msg.make("order.refused.camp_sent", {"regiment": code})
	return Msg.ok()


## The end of a day's fighting, before the hosts eat: every regiment on the errand burns the camp it stands at, waits or
## is sent on, in code order. Tells of each end (CampBurningOver), one a regiment.
static func day_step(repo: DataRepository, state: GameState) -> void:
	var codes: Array = state.force.regiments.keys()
	codes.sort()
	for code: String in codes:
		var host := state.force.regiments[code].burn_camp
		if host == "" or (Battle.of(state, code) != null and not state.force.regiments[code].tie.battle_retreat):
			continue
		var end := __end_of(repo, state, code, host)
		if not end.is_empty():
			__stop(repo, state, code)
			NewsBus.post(repo, state, CampBurningOver._of(end))


## `entry`, a regiment taken with Regiment.edit_of, is sent to burn the camp of `host`; "" for no such errand.
static func send(entry: Regiment, host: String) -> void:
	entry.burn_camp = host


# --- inside ----------------------------------------------------------------------

## The news that ends the errand of `code` today, {} while it goes on.
static func __end_of(repo: DataRepository, state: GameState, code: String, host: String) -> Dictionary:
	var entry := state.force.regiments[code]
	if not state.force.hosts.has(host) or entry.tie.battle_retreat or entry.tie.captured or not Units.can_fight(repo, state, code):
		return Msg.make(_BROKEN_OFF, {"regiment": code,
			"place": MapManors.place_label(repo, state, MapCoords.metres_to_pack(repo, entry.at()))})
	var camp := EnemyHost.home_m(repo, state, host)
	var reach := int(repo.bal("camp_burn_reach_m"))
	if not MapCoords.within_m(entry.at(), camp, reach):
		if entry.order != ArmySystem.ORDER_MARCH and entry.march.departure == null:   # something stopped it short
			ArmyRoute.set_march_m(repo, state, code, camp)
			send(Regiment.edit_of(state, code), host)
		return {}
	if HostDepots.is_burnt(repo, state, host):
		return Msg.make(_EMPTY, {"regiment": code})
	if entry.tie.disengaging != 0 or __is_kept(repo, state, camp, reach):
		return {}
	return Msg.make(_BURNT, {"regiment": code, "food": Msg.num(HostDepots.burn(state, host)),
		"idle_days": Msg.make("words.days", {"n": int(repo.bal("host_depot_burnt_days"))})})


## Whether an enemy column stands that near the camp, one that is not falling back from it.
static func __is_kept(repo: DataRepository, state: GameState, camp: Vector2i, reach: int) -> bool:
	return state.force.foes.keys().any(func(foe: String) -> bool:
		return state.force.foes[foe].tie.disengaging == 0 and MapCoords.within_m(state.force.foes[foe].at(), camp, reach) \
			and Units.can_fight(repo, state, foe))


## The regiment has no errand any more: it stands where it is, unless it falls back.
static func __stop(repo: DataRepository, state: GameState, code: String) -> void:
	Regiment.edit_of(state, code).unset("burn_camp")
	if not state.force.regiments[code].tie.battle_retreat and not state.force.regiments[code].tie.captured:
		ArmyRoute.set_garrison(repo, state, code)
