class_name RevoltHostage
extends RefCounted
## The rebels' own whom the king holds (COUNCIL_SYSTEM.md, "Open revolt"): somebody who would go with
## one of them (data/council/revolt_kin.csv). While he is held their host stays in its camp for
## `revolt_hostage_days` from the rising (data/council/balance.csv) instead of its muster_days, once.


## On the day they rise: the host waits, if the king holds one of theirs.
static func _hold_back(repo: DataRepository, state: GameState) -> void:
	if __holds_one(repo, state):
		EnemyHost.gather_until(repo, state, state.realm.revolt.host, __last_day(repo, state))


## The day of an open revolt: a host that waits for somebody the king no longer holds waits no longer.
static func _step_day(repo: DataRepository, state: GameState) -> void:
	if __waits(repo, state) and not __holds_one(repo, state):
		_let_loose(repo, state)


## The rebels' host has gathered long enough and sets out today, if it is still at its first muster. True
## when it was waiting.
static func _let_loose(repo: DataRepository, state: GameState) -> bool:
	if not __waits(repo, state):
		return false
	EnemyHost.gather_until(repo, state, state.realm.revolt.host, state.absolute_day())
	return true


## The kin of a faction that is over without a war, whom the king still holds: he lets them go.
static func _release(repo: DataRepository, state: GameState, faction: String) -> void:
	if state.realm.revolt != null and state.realm.revolt.faction == faction:
		return
	for kin in repo.revolt_kin:
		if kin.faction_id == faction and state.people.characters.has(kin.person) and (state.people.characters[kin.person] as Character).is_held():
			Character.edit_of(state, kin.person).hold(false)
			MissiveLog.add(repo, state, RealmLetters._kin_let_go(repo, state, faction, kin.person))


static func __waits(repo: DataRepository, state: GameState) -> bool:
	if state.realm.revolt == null or not state.realm.revolt.is_open() or not state.force.hosts.has(state.realm.revolt.host):
		return false
	return state.force.hosts[state.realm.revolt.host].mode == EnemyHost.MODE_ASSEMBLE \
		and EnemyHost.gathers_until(repo, state, state.realm.revolt.host) == __last_day(repo, state) \
		and state.absolute_day() < __last_day(repo, state)


static func __holds_one(repo: DataRepository, state: GameState) -> bool:
	return repo.revolt_kin.any(func(kin: RevoltKin) -> bool:
		return kin.faction_id == state.realm.revolt.faction and state.people.characters.has(kin.person) \
			and (state.people.characters[kin.person] as Character).is_held())


## The day until which the host waits for somebody the king holds.
static func __last_day(repo: DataRepository, state: GameState) -> int:
	return state.realm.revolt.day + int(repo.bal("revolt_hostage_days"))
