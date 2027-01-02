class_name EnemyHostMarch
extends RefCounted
## A raider host on the ground: its meals, stationing at a town and the
## column that occupies it, a halted column, and its deployments before a
## battle. EnemyAi decides
## where it marches.

## Deduct after all battles, from the current custody holders, once per day. What the land gives the hungry (HostHunger)
## and what its road brings a host (HostRoad) come first, so that it eats today's bread today; then the day's hunger.
## A road cut today or open again is told (HostNews.Food), of a host that is at war still: one beaten to the last man or on its way home has no more use for it.
static func eat_day(repo: DataRepository, state: GameState) -> void:
	HostHunger._forage_day(repo, state)
	var foes: SupplyLines.Foes = null
	for code: String in EnemyHost.host_codes(state):
		var host := EnemyHost.of(state, code)
		var mind := state.enemy.mind_of(code)
		if not mind._eats_today(state.absolute_day()):
			continue
		if HostRoad.has_one(repo, state, code):
			if foes == null:
				foes = HostRoad.blockers(repo, state)   # nobody moves while the hosts eat
			var was := mind.cut
			var fed := _bring_food(repo, state, code, foes)
			var cut := state.enemy.mind_of(code).cut
			if (was == null) != (cut == null) and host.mode in EnemyHost.TARGETING and HostRoad.lead_of(repo, state, code) != "":
				var road: HostNews.Food = HostNews.of(HostNews.FOOD, code, state.absolute_day())
				road.news = EnemyFood.OPEN if cut == null else EnemyFood.CUT
				road.by = was.by if cut == null else cut.by
				NewsBus.post(repo, state, HostTold.of(road))
			__eat(repo, state, code, int(repo.bal("host_half_ration_permille")) if host.is_weak() else 1000)
			HostHunger._settle_day(repo, state, code, fed)
		else:
			__eat(repo, state, code)
		state.enemy.mind_to_write(code)._ate(state.absolute_day())

## Today's wagons come to `host` (HostRoad), past what of the crown's stands on its road (`foes`, HostRoad.blockers); a cut
## begun or ended is noted on its mind. The columns that were brought their day's whole ration, code -> true.
static func _bring_food(repo: DataRepository, state: GameState, host: String, foes: SupplyLines.Foes) -> Dictionary[String, bool]:
	var road := HostRoad._of(repo, state, host, foes)
	__note_cut(repo, state, host, road)
	return HostRoad._deliver_day(repo, state, host, road)


static func __note_cut(repo: DataRepository, state: GameState, host: String, road: HostRoad) -> void:
	var was := state.enemy.mind_of(host).cut
	if road == null or road.cut == null:
		if was != null:
			state.enemy.mind_to_write(host)._road_open()
		return
	var at := MapCoords.pack_to_metres(repo, road.cut.at)
	if was == null or was.at() != at or was.by != road.cut.unit:
		state.enemy.mind_to_write(host)._road_cut(at, road.cut.unit)


## A day's meal for every foe of the host (ArmyStores.eat_one), `permille` of a whole one.
static func __eat(repo: DataRepository, state: GameState, host_code: String, permille := 1000) -> void:
	for c: String in EnemyHost.regiments_of(state, host_code):
		var reg := Units.row(repo, c, state)
		if reg != null and not EnemyMuster._fed_by_the_land(repo, state, host_code, c):
			ArmyStores.eat_one(repo, state, reg, Regiment.edit_of(state, c), permille)

## `host` leaves the town it holds of its own will: its columns there fill their trains from the town's stores, and burn
## what they cannot carry. A host beaten there has no time for it, and the crown finds the stores as they are.
static func empty_town(repo: DataRepository, state: GameState, host: String) -> void:
	var held := SiegeSystem.occupation_of_host(state, host)
	if held == null or held.stores <= 0 or state.enemy.mind_of(host).field_lost_day >= 0:
		return
	var there := ArmySystem.live_regiments(repo, state, host).filter(func(code: String) -> bool:
		return SiegeGround.at_town(repo, state, code, held.town))
	if there.is_empty():
		return
	var rooms: Array = there.map(func(code: String) -> int:
		return maxi(0, ArmyStores.max_units(repo, ArmyStores.supply_use(repo, Units.row(repo, code, state), state)) - state.force.foes[code].supplies))
	var room: int = rooms.reduce(func(sum: int, units: int) -> int: return sum + units, 0)
	var shares := MilitaryRoster.apportion(rooms, mini(room, held.stores))
	for i in there.size():
		if int(shares[i]) > 0:
			ArmyStores.add_supplies(Regiment.edit_of(state, there[i]), int(shares[i]))
	state.land.occupation_to_write(held.town).put_stores(0)


## Each of the host's columns has at least the supplies it would start a campaign with, off the land: the rebels'.
static func _fill_stores(repo: DataRepository, state: GameState, host: String) -> void:
	for code: String in ArmySystem.live_regiments(repo, state, host):
		var full := ArmySystem.starting_state(repo, Units.row(repo, code, state), state)
		var entry := Regiment.edit_of(state, code)
		ArmyStores.set_supplies(entry, maxi(entry.supplies, full.supplies))


## Whether `code` marches for a place outside `town`: it is on an errand (HostErrands), and does not stop there.
static func _bound_elsewhere(repo: DataRepository, state: GameState, code: String, town: String) -> bool:
	var column := state.force.foes[code]
	return column.order == ArmySystem.ORDER_MARCH and not MapCoords.within_m(Vector2i(column.dest_x_m, column.dest_y_m),
		MapManors.target_point_m(repo, EnemyHost.KIND_TOWN, town), int(round(CampSlots.town_reach_m(repo, town))))


## Stop only arrived columns; distant frozen routes keep their daily budget.
static func _station_at_town(repo: DataRepository, state: GameState, code: String,
		town: String, occupation: String) -> bool:
	if Battle.of(state, code) != null or state.force.foes[code].tie.disengaging != 0:
		return false
	if code == occupation and BattleContacts.town_contact(repo, state, town, code) == "":
		return false
	if not SiegeGround.at_town(repo, state, code, town):
		return false
	var entry := Regiment.edit_of(state, code)
	ArmyRoute.stand(entry)
	ArmyRoute.clear_route(entry)
	return true


## One nearest available column takes possession of an abandoned siege target.
## Other camps hold; equal distances use stable code order.
static func _occupation_column(repo: DataRepository, state: GameState, host: String, to: Vector2i) -> String:
	var chosen := ""
	var best := 0
	for c: String in ArmySystem.live_regiments(repo, state, host):
		var e: Regiment = state.force.foes[c]
		if e.tie.disengaging != 0 or Battle.of(state, c) != null:
			continue
		var dx := e.x_m - to.x
		var dy := e.y_m - to.y
		var distance := dx * dx + dy * dy
		if chosen == "" or distance < best or (distance == best and c < chosen):
			chosen = c
			best = distance
	return chosen


## A host that is at a siege and has no deployment yet gets one, from where its columns really stand, and the town's
## record is opened when it has none (SiegeOpening), as for a siege already running. No time passes and no day's cursor
## is touched. Called before the day's battles; in a reign that is played every such host has its deployment already.
static func ensure_deployments(repo: DataRepository, state: GameState) -> void:
	var begun: Array[String] = []
	for h: String in EnemyHost.host_codes(state):
		var found := EnemyHost.of(state, h)
		if found.mode not in [EnemyHost.MODE_DEPLOYING, EnemyHost.MODE_SIEGE] or found.deployment != null:
			continue
		begun.append(h)
		_start_deployment(repo, state, h)
		if EnemyHost.of(state, h).mode == EnemyHost.MODE_SIEGE:
			HostIntent.turn(repo, state, h, EnemyHost.MODE_DEPLOYING, "restoring deployment from actual column positions")
		_update_deployment(repo, state, h)
	for h in begun:
		SiegeOpening.ensure_for(repo, state, h, false)


static func _start_deployment(_repo: DataRepository, state: GameState, host: String) -> void:
	state.force.host_to_write(host).start_deployment(state.absolute_day())


## Establishing a siege is a physical deployment, not a roll call of every
## original column. Late columns keep marching and contribute only on arrival.
static func _update_deployment(repo: DataRepository, state: GameState, host: String) -> void:
	var town := EnemyHost.of(state, host).deployment.town
	for c: String in ArmySystem.live_regiments(repo, state, host):
		if not SiegeGround.deployed_at(repo, state, c, town):
			continue
		state.force.host_to_write(host).complete_deployment(state.absolute_day())
		HostIntent.turn(repo, state, host, EnemyHost.MODE_SIEGE, "leading columns deployed at the town")
		return


## A reserve follows its main host: out of a SIEGE when the main host goes
## home (WITHDRAW, RETREAT) or holds the town it took (HOLD); out of a HOLD
## when the main host goes home. Run by settle_day and again at the end of
## EnemyAi.step_day, so a reserve follows its main host home the SAME day,
## before the day's battles (a host going home strikes no more blows).
static func follow_main(repo: DataRepository, state: GameState) -> void:
	var lead := EnemyHost.main_host(repo, state)
	if lead == "":
		return
	var main_mode: String = state.force.hosts[lead].mode
	for h: String in EnemyHost.host_codes(state):
		if EnemyHost.role_of(repo, state, h) != RaidHost.ROLE_RESERVE:
			continue
		var mode: String = state.force.hosts[h].mode
		if mode == EnemyHost.MODE_SIEGE and main_mode == EnemyHost.MODE_HOLD:
			HostIntent.turn(repo, state, h, EnemyHost.MODE_HOLD, "holds the town with the main host")
			Siege.drop(state, h)
		elif mode in [EnemyHost.MODE_DEPLOYING, EnemyHost.MODE_SIEGE, EnemyHost.MODE_HOLD] and main_mode in [EnemyHost.MODE_WITHDRAW, EnemyHost.MODE_RETREAT]:
			BattleRetreat.send_host_home(repo, state, h, main_mode, "the main host is going home")
