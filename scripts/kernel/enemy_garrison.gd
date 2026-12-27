class_name EnemyGarrison
extends RefCounted
## A host that goes on from the town it took. Once it has held the town for its
## doctrine's `hold_days` (data/battle/ai_doctrines.csv, 0: it holds for good) and
## something within reach is worth taking, it leaves a garrison there and sets out
## with the rest; until then it holds on and looks again every ai_think_days. It
## has lived off the town meanwhile, so it sets out with the food a host crosses
## the border with.
##
## The garrison is a host of its own in GameState.ai_hosts, its `parent` the host
## that left it, whose row and doctrine it has (HostMind.row_of): it HOLDs the town,
## the occupation is its own, and it ends as any holding host's does (SiegeSystem).
## It never sets out for another target. Once its host has been out of the field (home, on its
## way there, or without a column left) for the doctrine's `garrison_home_days` (0: it stays for
## good), it goes home too; one the crown besieges, or fights that day, waits until that is over.
## Until its host left the field its `think_day` is today's: the last day on which it was
## somebody's garrison. Read from the state alone, no random number.


## An entry without `parent` is a host of the pack's raid_hosts.csv, or the rebels'.
static func is_garrison(state: GameState, host: String) -> bool:
	var mind := HostMind.of(state, host)
	return mind != null and mind.parent != ""


## The key in ai_hosts of the garrison `host` leaves in `town`: a name, which nothing reads apart.
static func key_of(host: String, town: String) -> String:
	return "%s@%s" % [host, town]


## `host`, holding a town, sets out if it is time (above); its host_mode event is
## in `events`, with `left`, the town it leaves. The reserves that hold beside it
## go with it: they are set to ADVANCE too, and follow its target (EnemyAi.think). A garrison
## looks instead whether it is time to go home.
static func move_on(repo: DataRepository, state: GameState, host: String, events: Array) -> void:
	if is_garrison(state, host):
		__go_home(repo, state, host, events)
		return
	var mind := HostMind.of(state, host)
	var days := HostMind.doctrine_of(repo, state, host).hold_days
	var held := SiegeSystem.occupation_of_host(state, host)
	var today := state.absolute_day()
	if days <= 0 or held == null or today - held.day < days \
			or today - mind.think_day < int(repo.bal("ai_think_days")):
		return
	mind = HostMind.edit_of(state, host)
	mind.think_on(today)
	var stay := __who_stays(repo, state, host, held.town)
	if stay.is_empty():
		return
	EnemyHostMarch.fill_stores(repo, state, host)
	var pick := EnemyTargets.choose_target(repo, state, host)
	if pick.is_empty():
		return
	var town := held.town
	var garrison := key_of(host, town)
	state.ai_hosts[garrison] = HostMind.make(HostMind.MODE_HOLD, HostMind.KIND_TOWN, town, today, host)
	for code: String in stay:
		Regiment.edit_of(state, code).host = garrison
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


## The garrison `host` turns for home if it is time (above); the town is the crown's again as the
## sieges' next day settles (HostSieges.settle_day).
static func __go_home(repo: DataRepository, state: GameState, host: String, events: Array) -> void:
	var days := HostMind.doctrine_of(repo, state, host).garrison_home_days
	if days <= 0:
		return
	var today := state.absolute_day()
	if __in_the_field(repo, state, HostMind.parent_of(state, host)):
		HostMind.edit_of(state, host).think_on(today)
		return
	var mind := HostMind.of(state, host)
	if today - mind.think_day < days or mind.target_id in EnemyRelief.besieged(repo, state, host) \
			or ArmySystem.live_regiments(repo, state, host).any(func(c: String) -> bool: return Battle.of(state, c) != null):
		return
	BattleRetreat.send_host_home(repo, state, host, HostMind.MODE_WITHDRAW, "its host has gone home", events)


## Whether `host` makes war over the border: it has set out, has not turned back, and has a column left.
static func __in_the_field(repo: DataRepository, state: GameState, host: String) -> bool:
	var mind := HostMind.of(state, host)
	return mind != null and mind.mode != HostMind.MODE_ASSEMBLE and not mind.mode in HostMind.HOMEWARD \
		and not ArmySystem.live_regiments(repo, state, host).is_empty()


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
