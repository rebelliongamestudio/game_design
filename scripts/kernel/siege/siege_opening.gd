class_name SiegeOpening
extends RefCounted
## How a town's record (Siege) comes to be: opened for the host or the units that sit down before it,
## with the militia and the garrison it wakes.

## The record of the town a host in DEPLOYING or SIEGE besieges, opened if the town has none,
## to be written; the host joins its `hosts`. Null for any other host.
## `levy` false opens it with no militia, for a siege that is already running (EnemyHostMarch._ensure_deployments).
static func ensure_for(repo: DataRepository, state: GameState, host: String, levy := true) -> Siege:
	var record := EnemyHost.of(state, host)
	if record == null or record.mode not in [EnemyHost.MODE_DEPLOYING, EnemyHost.MODE_SIEGE] \
			or record.target_kind != EnemyHost.KIND_TOWN:
		return null
	var target := record.target_id
	var old := Siege.of_host(state, host)
	if old != null and old.town != target:
		Siege.leave(state, host)
		Siege.drop(state, host)
	var id := Siege.of_town(state, target)
	if id == "":
		id = open(repo, state, target, SiegeSystem.kingdom_of(repo, state, host), levy)
	var rec := Siege.edit_of(state, id)
	rec.add_host(host)
	return rec


## A besieger with no host (the crown's): the record of `town_code` with `codes` (sorted)
## besieging for `side` and task `task`, opened if the town has none, joined (its units
## added) when its attacker is the same. Returns the id; "" when the town's record is another
## attacker's.
static func open_units(repo: DataRepository, state: GameState, town_code: String, side: String, codes: Array,
		task: String) -> String:
	var id := Siege.of_town(state, town_code)
	if id == "":
		id = open(repo, state, town_code, side)
		Siege.edit_of(state, id).set_task(task)
	if state.sieges[id].attacker != side:
		return ""
	Siege.edit_of(state, id).add_units(codes)
	return id


## Opens `town_code`'s record for `side`; with `levy`, a foreign town's standing garrison
## wakes (TownMilitia.wake, the record's `woken`), then a town with no defenders raises its
## militia (TownMilitia.raise, the record's `militia`). Returns its id.
static func open(repo: DataRepository, state: GameState, town_code: String, side: String, levy := true) -> String:
	state.siege_next_id += 1
	var id := "s%d" % state.siege_next_id
	state.sieges[id] = Siege.opened(town_code, side, MapOwnership.town_holder(repo, state, town_code), state.absolute_day(),
		TownWalls.is_fortified(repo, state, town_code))
	var damage := state.land.town(town_code).damage
	if damage != null:
		Siege.edit_of(state, id).meet(damage)
	if levy:
		TownMilitia.wake(repo, state, id)
		TownMilitia.raise(repo, state, id)
	# its entries and its food, once its defenders stand (SiegeBlockade)
	SiegeBlockade.ensure(repo, state, id)
	return id
