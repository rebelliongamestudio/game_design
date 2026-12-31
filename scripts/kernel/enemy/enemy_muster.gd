class_name EnemyMuster
extends RefCounted
## A host that gathers at its camp and comes again after it went home: the rebels', and the invasion's main
## one. Its doctrine's `muster_days` (data/battle/ai_doctrines.csv) is how long it gathers there, the rebels
## from the day they rose, a host of the pack each time it has come home: the first time that one sets out by
## its row. With 0, a foray's, home is the end of it.
##
## How often it comes again is the doctrine's `comes_again`. The rebels do so always, whatever sent them
## home; the main host so many times (HostMind.returns), and only when it was beaten or ran short of food or
## heart (RETREAT): one that found nothing worth taking stays at home. Beaten in its camp, it gathers there
## anew. A reserve does not set out while its main host gathers.
##
## It sets out with full stores. A host with a depot at its camp takes them from there and does not set out while the
## depot holds too little (HostDepots); the rebels eat what the land gives wherever their own realm holds it.
## At the camp its columns regain heart, `muster_morale_day` a day, and it does not set out under its
## doctrine's `muster_morale`: so a beaten one stays longer, and then its defeat is behind it. A garrison that
## comes home is the host's own columns again. Read from the state alone, no random number.


static func _musters(repo: DataRepository, state: GameState, host: String) -> bool:
	return EnemyHost.doctrine_of(repo, state, host).muster_days > 0


## Whether `host`, at its camp, is still gathering there: men, heart, or food in its depot.
static func _gathers(repo: DataRepository, state: GameState, host: String) -> bool:
	if not _is_ready(repo, state, host):
		return true
	var doctrine := EnemyHost.doctrine_of(repo, state, host)
	var since := EnemyHost.of(state, host).think_day   # 0: it stands there as its row raised it, and has not been out
	return doctrine.muster_days > 0 and since > 0 and (state.absolute_day() < since + doctrine.muster_days \
		or ArmyStores.mean_morale(repo, state, host) < doctrine.muster_morale)


## Whether `host` is a reserve whose main host gathers at its camp, so that it stays at its own.
static func _waits_for_the_main(repo: DataRepository, state: GameState, host: String) -> bool:
	return EnemyHost.role_of(repo, state, host) == RaidHost.ROLE_RESERVE \
		and EnemyHost.hosts_in(repo, state, RaidHost.ROLE_MAIN).any(func(lead: String) -> bool:
			return state.force.hosts[lead].mode == EnemyHost.MODE_ASSEMBLE and _gathers(repo, state, lead))


## Whether `host` was beaten in its camp and begins its muster anew, which costs a host of the invasion the
## time and not the war. The rebels are at home there: they only need heart (_gathers).
static func _beaten_in_camp(repo: DataRepository, state: GameState, host: String) -> bool:
	if not _musters(repo, state, host) or EnemyHost.is_rebels(state, host) \
			or state.enemy.mind_of(host).field_lost_day <= EnemyHost.of(state, host).think_day:
		return false
	__muster_again(state, host, false)
	return true


## A day of `host` at its camp, home from the war or beaten there: those of its columns that are there take
## heart.
static func _rest_day(repo: DataRepository, state: GameState, host: String) -> void:
	if not _musters(repo, state, host) or EnemyHost.of(state, host).think_day == 0:
		return
	var fed := int(repo.bal("army_morale_fed"))
	for code: String in ArmySystem.live_regiments(repo, state, host):
		var column: Regiment = state.force.foes[code]
		if column.morale < fed and __is_home(repo, state, host, code):
			ArmyStores.set_morale(Regiment.edit_of(state, code), mini(fed, column.morale + int(repo.bal("muster_morale_day"))))


## `host` sets out from its camp, and leaves its guard there.
static func _set_out(repo: DataRepository, state: GameState, host: String) -> void:
	EnemyGarrison._leave_guard(repo, state, host)
	__fill_stores(repo, state, host)
	if _musters(repo, state, host):
		state.enemy.mind_to_write(host)._lost_field(-1)


## A homeward `host` whose columns have all come home gathers there again, or is part of its host again.
## False while it is still on its way, and for a host that does not come again.
static func _come_home(repo: DataRepository, state: GameState, host: String) -> bool:
	if not __may_come_again(repo, state, host) or not __all_home(repo, state, host):
		return false
	__fill_stores(repo, state, host)
	if EnemyGarrison.is_garrison(state, host):
		EnemyGarrison._rejoin(state, host)
		return true
	EnemyGarrison._call_in_guard(state, host)
	HostIntent.turn(repo, state, host, EnemyHost.MODE_ASSEMBLE, "home again")
	__muster_again(state, host, EnemyHost.doctrine_of(repo, state, host).comes_again > 0)
	return true


## `host` is home and gathers again from today; a `counted` time is one of those its doctrine allows.
static func __muster_again(state: GameState, host: String, counted: bool) -> void:
	state.force.host_to_write(host).gather_again(state.absolute_day())
	state.enemy.mind_to_write(host)._come_home(counted)


## Whether a homeward `host` is to set out again. A garrison of the invasion's goes back to its host only
## while that gathers at the camp: until then it stays at home.
static func __may_come_again(repo: DataRepository, state: GameState, host: String) -> bool:
	if not _musters(repo, state, host):
		return false
	var most := EnemyHost.doctrine_of(repo, state, host).comes_again
	if most < 0:
		return true
	if EnemyGarrison.is_garrison(state, host):
		var parent := EnemyHost.of(state, EnemyHost.parent_of(state, host))
		return parent != null and parent.mode == EnemyHost.MODE_ASSEMBLE
	return EnemyHost.of(state, host).mode == EnemyHost.MODE_RETREAT and state.enemy.mind_of(host).returns < most


## Whether the column `code` of `host` stands where its own people feed it: the rebels on their own land, and a host of
## the invasion at its camp or in a town that has become its realm's (TownPasses). Elsewhere that one eats what it carries
## and what its road brings (HostRoad).
static func _fed_by_the_land(repo: DataRepository, state: GameState, host: String, code: String) -> bool:
	if not EnemyHost.is_rebels(state, host):
		return HostRoad.has_one(repo, state, host) and (__is_home(repo, state, host, code) or __is_in_town_of_ours(repo, state, host, code))
	var column := Units.row(repo, code, state)
	return state.land.realm_of(ArmyTerrain.province_of(repo, state, column)) == column.kingdom_code


## Each of the host's columns at its camp has at least the supplies it would start a campaign with: as far as its
## depot goes, and where it musters with no depot, off the land.
static func __fill_stores(repo: DataRepository, state: GameState, host: String) -> void:
	if HostDepots.has_one(repo, state, host):
		_stock_up(repo, state, host)
	elif _musters(repo, state, host):
		EnemyHostMarch._fill_stores(repo, state, host)


static func __all_home(repo: DataRepository, state: GameState, host: String) -> bool:
	var live := ArmySystem.live_regiments(repo, state, host)
	return not live.is_empty() and live.all(func(code: String) -> bool: return __is_home(repo, state, host, code))


static func __is_in_town_of_ours(repo: DataRepository, state: GameState, host: String, code: String) -> bool:
	var record := EnemyHost.of(state, host)
	return record.mode == EnemyHost.MODE_HOLD and record.target_kind == EnemyHost.KIND_TOWN \
		and state.land.realm_of_town(record.target_id) == Units.row(repo, code, state).kingdom_code \
		and MapCoords.within_m(state.force.foes[code].at(), MapManors.target_point_m(repo, EnemyHost.KIND_TOWN, record.target_id), SiegeGround.reach_m(repo, record.target_id))


static func __is_home(repo: DataRepository, state: GameState, host: String, code: String) -> bool:
	var column: Regiment = state.force.foes[code]
	return column.order != ArmySystem.ORDER_MARCH and Battle.of(state, code) == null \
		and MapCoords.within_m(column.at(), EnemyHost.home_m(repo, state, host), int(repo.bal("army_spread_reach_m")))


# --- Its depot (HostDepots) -----------------------------------------------------

## A full depot for every host that should have one and has none on record: a host come to its camp.
static func _ensure_depots(repo: DataRepository, state: GameState) -> void:
	for host: String in EnemyHost.host_codes(state):
		if state.force.hosts[host].units < 0 and HostDepots.has_one(repo, state, host):
			state.force.host_to_write(host).put_depot(HostDepots.most(repo, state, host))


## The month's end: the realm brings its share. A depot that holds more than its host can fill any more, for the men
## it has lost, keeps it.
static func fill_depots(repo: DataRepository, state: GameState) -> void:
	var days := int(repo.bal("host_depot_refill_days"))
	for host: String in EnemyHost.host_codes(state):
		var held: int = state.force.hosts[host].units
		if held < 0 or not HostDepots.has_one(repo, state, host) or HostDepots.is_burnt(repo, state, host):
			continue
		var now := maxi(held, mini(held + HostDepots.need_of(repo, state, host, days), HostDepots.most(repo, state, host)))
		if now != held:
			state.force.host_to_write(host).put_depot(now)


## Whether the depot, for a host that has one, holds enough for it to set out.
static func _is_ready(repo: DataRepository, state: GameState, host: String) -> bool:
	return not HostDepots.has_one(repo, state, host) or HostDepots.days_left(repo, state, host) >= int(repo.bal("host_set_out_days"))


## Each of the host's columns is given what it lacks of the supplies it would start a campaign with, out of the
## depot; when that holds too little for all, each the same part of it.
static func _stock_up(repo: DataRepository, state: GameState, host: String) -> void:
	var live := ArmySystem.live_regiments(repo, state, host)
	var lacks: Array = live.map(func(code: String) -> int:
		var full := ArmySystem.starting_state(repo, Units.row(repo, code, state), state)
		return maxi(0, full.supplies - state.force.foes[code].supplies))
	var wanted: int = lacks.reduce(func(sum: int, units: int) -> int: return sum + units, 0)
	var shares := MilitaryRoster.apportion(lacks, state.force.host_to_write(host).take_from_depot(wanted))
	for i in live.size():
		if int(shares[i]) > 0:
			ArmyStores.add_supplies(Regiment.edit_of(state, live[i]), int(shares[i]))
