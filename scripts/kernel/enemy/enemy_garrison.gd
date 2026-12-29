class_name EnemyGarrison
extends RefCounted
## A host that goes on from the town it took. Once it has held the town for its
## doctrine's `hold_days` (data/battle/ai_doctrines.csv, 0: it holds for good) and
## something within reach is worth taking, it leaves a garrison there and sets out
## with the rest; until then it holds on and looks again every ai_think_days. It
## sets out with what it carries: its road and the town have filled that meanwhile,
## or not (HostRoad). On half rations it goes nowhere (HostHunger).
##
## The garrison is a host of its own in GameState.ai_hosts, its `parent` the host
## that left it, whose row and doctrine it has (HostMind.row_of): it HOLDs the town,
## the occupation is its own, and it ends as any holding host's does (SiegeSystem).
## It never sets out itself. Read from the state alone, no random number.
##
## A host that sets out from a camp with a depot leaves a guard there in the same way (`leave_guard`): the least of its
## columns, a host of its own that stays in ASSEMBLE (HostMind.guards_camp), stands within `camp_burn_reach_m` of the
## depot (EnemyAi.march_host) and is fed by its realm. It is the
## host's own column again once that is home and gathers.

## What stands for the town in the key of a camp's guard.
const CAMP := "camp"


## An entry without `parent` is a host of the pack's raid_hosts.csv, or the rebels'.
static func is_garrison(state: GameState, host: String) -> bool:
	var mind := HostMind.of(state, host)
	return mind != null and mind.parent != ""


## The key in ai_hosts of the garrison `host` leaves in `town`: a name, which nothing reads apart.
static func key_of(host: String, town: String) -> String:
	return "%s@%s" % [host, town]


## `host` sets out: its column with the fewest fit men, a tie to the earlier code, stays to guard the depot. None for a
## host of one column, nor for one without a depot.
static func leave_guard(repo: DataRepository, state: GameState, host: String) -> void:
	var live := ArmySystem.live_regiments(repo, state, host)
	if live.size() < 2 or not HostDepots.has_one(repo, state, host):
		return
	var men := {}
	for code: String in live:
		men[code] = MilitaryRoster.fit(state, code)
	live.sort_custom(func(a: String, b: String) -> bool: return a < b if men[a] == men[b] else men[a] < men[b])
	var guard := key_of(host, CAMP)
	state.ai_hosts[guard] = HostMind.make(HostMind.MODE_ASSEMBLE, "", "", state.absolute_day(), host)
	Regiment.edit_of(state, live[0]).host = guard


## `host` is home and gathers: the guard it left at the camp, or what is left of it, is its own again.
static func call_in_guard(state: GameState, host: String) -> void:
	if state.ai_hosts.has(key_of(host, CAMP)):
		rejoin(state, key_of(host, CAMP))


## `host`, holding a town, sets out if it is time (above); its host_mode event is
## in `events`, with `left`, the town it leaves. The reserves that hold beside it
## go with it: they are set to ADVANCE too, and follow its target (EnemyAi.think).
static func move_on(repo: DataRepository, state: GameState, host: String, events: Array) -> void:
	var mind := HostMind.of(state, host)
	var days := HostMind.doctrine_of(repo, state, host).hold_days
	var held := SiegeSystem.occupation_of_host(state, host)
	var town := held.town if held != null else __town_of_ours(repo, state, host)
	var today := state.absolute_day()
	if days <= 0 or town == "" or is_garrison(state, host) or mind.is_weak() or (held != null and today - held.day < days) \
			or today - mind.think_day < int(repo.bal("ai_think_days")):
		return
	mind = HostMind.edit_of(state, host)
	mind.think_on(today)
	var stay := __who_stays(repo, state, host, town)
	if stay.is_empty():
		return
	var pick := EnemyTargets.choose_target(repo, state, host)
	if pick.is_empty():
		return
	var garrison := key_of(host, town)
	state.ai_hosts[garrison] = HostMind.make(HostMind.MODE_HOLD, HostMind.KIND_TOWN, town, today, host)
	for code: String in stay:
		Regiment.edit_of(state, code).host = garrison
	if held != null:
		Occupation.edit_of(state, town).hand_to(garrison)
	__set_out(state, host, town, events)
	mind.aim(String(pick["kind"]), String(pick["id"]))
	EnemyAi.march_host(repo, state, host)
	for h: String in HostMind.host_codes(state):
		var other := HostMind.of(state, h)
		if HostMind.role_of(repo, state, h) == RaidHost.ROLE_RESERVE and other.mode == HostMind.MODE_HOLD and other.target_id == town:
			__set_out(state, h, town, events)


## The garrison `host` is home and no garrison any longer: its columns are its parent's.
static func rejoin(state: GameState, host: String) -> void:
	var parent := HostMind.parent_of(state, host)
	for code: String in HostMind.regiments_of(state, host):
		Regiment.edit_of(state, code).host = parent
	state.ai_hosts.erase(host)


## The town `host` holds that is its realm's by now (TownPasses); "" for none.
static func __town_of_ours(repo: DataRepository, state: GameState, host: String) -> String:
	var mind := HostMind.of(state, host)
	return mind.target_id if mind.target_kind == HostMind.KIND_TOWN \
		and TownLand.realm_of(repo, state, mind.target_id) == SiegeSystem.kingdom_of(repo, state, host) else ""


static func __set_out(state: GameState, host: String, town: String, events: Array) -> void:
	HostMind.set_mode(state, host, HostMind.MODE_ADVANCE, "leaves a garrison and goes on", events)
	(events.back() as Dictionary)["left"] = town
	HostMind.edit_of(state, host).aim("", "")


## The columns that stay in `town` when the host goes on (`keepers`); [] when that is every
## column, or while one of the host's is in a battle.
static func __who_stays(repo: DataRepository, state: GameState, host: String, town: String) -> Array:
	var live := ArmySystem.live_regiments(repo, state, host)
	if live.any(func(c: String) -> bool: return Battle.of(state, c) != null):
		return []
	var out := EnemyAnswer.keepers(repo, state, host, town, live)
	return out if out.size() < live.size() else []
