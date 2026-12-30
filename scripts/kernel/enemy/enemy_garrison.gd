class_name EnemyGarrison
extends RefCounted
## A host that goes on from the town it took. Once it has held the town for its
## doctrine's `hold_days` (data/battle/ai_doctrines.csv, 0: it holds for good) and
## something within reach is worth taking, it leaves a garrison there and sets out
## with the rest; until then it holds on and looks again every ai_think_days. It
## sets out with what it carries: its road and the town have filled that meanwhile,
## or not (HostRoad). On half rations it goes nowhere (HostHunger).
##
## The garrison is a host of its own (EnemyHost), its `parent` the host
## that left it, whose row and doctrine it has (EnemyHost.row_of): it HOLDs the town,
## the occupation is its own, and it ends as any holding host's does (SiegeSystem).
## It never sets out itself. Read from the state alone, no random number.
##
## A host that sets out from a camp with a depot leaves a guard there in the same way (`_leave_guard`): the least of its
## columns, a host of its own that stays in ASSEMBLE (EnemyHost.guards_camp), stands within `camp_burn_reach_m` of the
## depot (EnemyAi._march_host) and is fed by its realm. It is the
## host's own column again once that is home and gathers.

## What stands for the town in the key of a camp's guard.
const _CAMP := "camp"


## An entry without `parent` is a host of the pack's raid_hosts.csv, or the rebels'.
static func is_garrison(state: GameState, host: String) -> bool:
	var record := EnemyHost.of(state, host)
	return record != null and record.parent != ""


## The code of the garrison `host` leaves in `town`: a name, which nothing reads apart.
static func _key_of(host: String, town: String) -> String:
	return "%s@%s" % [host, town]


## `host` sets out: its column with the fewest fit men, a tie to the earlier code, stays to guard the depot. None for a
## host of one column, nor for one without a depot.
static func _leave_guard(repo: DataRepository, state: GameState, host: String) -> void:
	var live := ArmySystem.live_regiments(repo, state, host)
	if live.size() < 2 or not HostDepots.has_one(repo, state, host):
		return
	var men := {}
	for code: String in live:
		men[code] = MilitaryRoster.fit(state, code)
	live.sort_custom(func(a: String, b: String) -> bool: return a < b if men[a] == men[b] else men[a] < men[b])
	var guard := _key_of(host, _CAMP)
	EnemyAi.raise(state, guard, EnemyHost.make(EnemyHost.MODE_ASSEMBLE, "", "", state.absolute_day(), host))
	Regiment.edit_of(state, live[0]).host = guard


## `host` is home and gathers: the guard it left at the camp, or what is left of it, is its own again.
static func _call_in_guard(state: GameState, host: String) -> void:
	if state.force.hosts.has(_key_of(host, _CAMP)):
		_rejoin(state, _key_of(host, _CAMP))


## `host`, holding a town, sets out if it is time (above); that is told with
## the town it leaves (HostNews.Turn.left). The reserves that hold beside it
## go with it: they are set to ADVANCE too, and follow its target (EnemyAi._think).
static func _move_on(repo: DataRepository, state: GameState, host: String) -> void:
	var record := EnemyHost.of(state, host)
	var days := EnemyHost.doctrine_of(repo, state, host).hold_days
	var held := SiegeSystem.occupation_of_host(state, host)
	var town := held.town if held != null else __town_of_ours(repo, state, host)
	var today := state.absolute_day()
	if days <= 0 or town == "" or is_garrison(state, host) or record.is_weak() or (held != null and today - held.day < days) \
			or today - record.think_day < int(repo.bal("ai_think_days")):
		return
	record = state.force.host_to_write(host)
	record.think_on(today)
	var stay := __who_stays(repo, state, host, town)
	if stay.is_empty():
		return
	var pick := EnemyTargets._choose_target(repo, state, host)
	if pick.is_empty():
		return
	var garrison := _key_of(host, town)
	EnemyAi.raise(state, garrison, EnemyHost.make(EnemyHost.MODE_HOLD, EnemyHost.KIND_TOWN, town, today, host))
	for code: String in stay:
		Regiment.edit_of(state, code).host = garrison
	if held != null:
		state.land.occupation_to_write(town).hand_to(garrison)
	__set_out(repo, state, host, town)
	record.aim(String(pick["kind"]), String(pick["id"]))
	EnemyAi._march_host(repo, state, host)
	for h: String in EnemyHost.host_codes(state):
		var other := EnemyHost.of(state, h)
		if EnemyHost.role_of(repo, state, h) == RaidHost.ROLE_RESERVE and other.mode == EnemyHost.MODE_HOLD and other.target_id == town:
			__set_out(repo, state, h, town)


## The garrison `host` is home and no garrison any longer: its columns are its parent's.
static func _rejoin(state: GameState, host: String) -> void:
	var parent := EnemyHost.parent_of(state, host)
	for code: String in EnemyHost.regiments_of(state, host):
		Regiment.edit_of(state, code).host = parent
	EnemyAi.dismiss(state, host)


## The town `host` holds that is its realm's by now (TownPasses); "" for none.
static func __town_of_ours(repo: DataRepository, state: GameState, host: String) -> String:
	var record := EnemyHost.of(state, host)
	return record.target_id if record.target_kind == EnemyHost.KIND_TOWN \
		and state.land.realm_of_town(record.target_id) == SiegeSystem.kingdom_of(repo, state, host) else ""


static func __set_out(repo: DataRepository, state: GameState, host: String, town: String) -> void:
	HostIntent.turn(repo, state, host, EnemyHost.MODE_ADVANCE, "leaves a garrison and goes on", town)
	state.force.host_to_write(host).aim("", "")


## The columns that stay in `town` when the host goes on (`keepers`); [] when that is every
## column, or while one of the host's is in a battle.
static func __who_stays(repo: DataRepository, state: GameState, host: String, town: String) -> Array:
	var live := ArmySystem.live_regiments(repo, state, host)
	if live.any(func(c: String) -> bool: return Battle.of(state, c) != null):
		return []
	var out := EnemyAnswer.keepers(repo, state, host, town, live)
	return out if out.size() < live.size() else []
