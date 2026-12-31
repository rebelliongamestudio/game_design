class_name HostHunger
extends RefCounted
## What becomes of a host whose road is cut (HostRoad), or whose depot is empty: by the days of food all its columns hold
## together it goes from rung to rung of EnemyHost.HUNGER, each of which the crown can see and answer.
##
##   ""       it makes war as it pleases
##   forage   under host_forage_days: it lives off the land besides (_forage_day), and sends for more (HostErrands)
##   half     under host_half_ration_days: half rations. It stands where it is, storms nothing, calls nobody up
##   none     less than a day's food: men desert, and after host_empty_days on end it goes home (EnemyAi.STARVED)
##
## A rung down comes at once, a rung up with supply_recovered_days more in hand than it takes. Each column loses heart
## and men by the crown's own rules (ArmyStores.hunger_loss, Desertion). A foray has no rungs: EnemyAi._should_retreat.


## The whole days of food the live columns of `host` hold together; a garrison it left is not counted.
static func days_of(repo: DataRepository, state: GameState, host: String) -> int:
	var supplies := 0
	var use := 0
	for code: String in ArmySystem.live_regiments(repo, state, host):
		supplies += state.force.foes[code].supplies
		use += ArmyStores.supply_use(repo, Units.row(repo, code, state), state)
	return ArmyStores.days_in_hand(supplies, use)


## The rung a host stands on with `days` of food, that stood on `now`.
static func _rung_of(repo: DataRepository, days: int, now: String) -> String:
	var rung := __by_days(repo, days)
	if rung >= EnemyHost.HUNGER.find(now):
		return EnemyHost.HUNGER[rung]
	return EnemyHost.HUNGER[mini(EnemyHost.HUNGER.find(now), __by_days(repo, days - int(repo.bal("supply_recovered_days"))))]


## The end of a day of `host`, once it has eaten. `fed`: the columns its wagons brought their whole ration.
static func _settle_day(repo: DataRepository, state: GameState, host: String, fed: Dictionary[String, bool]) -> void:
	var at_home := true
	for code: String in ArmySystem.live_regiments(repo, state, host):
		if EnemyMuster._fed_by_the_land(repo, state, host, code):
			continue
		at_home = false
		if fed.has(code):
			continue
		var column: Regiment = state.force.foes[code]
		var loss := ArmyStores.hunger_loss(repo, column.supplies, ArmyStores.supply_use(repo, Units.row(repo, code, state), state))
		if loss > 0:
			ArmyStores.move_morale(Regiment.edit_of(state, code), -loss)
		if column.supplies <= 0:
			Desertion.daily_loss(repo, state, code)
	var was := EnemyHost.of(state, host).hunger
	var days := days_of(repo, state, host)
	var rung := "" if at_home else _rung_of(repo, days, was)
	var empty := days < 1 and not at_home
	if rung != was or empty or state.enemy.mind_of(host).empty_days > 0:
		state.force.host_to_write(host).go_hungry(rung)
		state.enemy.mind_to_write(host)._count_empty(empty)


## What the hungry hosts that eat today take off the land first, each column in the crown's province where it stands, by the
## rules of the crown's own foragers: the day's yield (Forage.day_capacity) shared by need, the land the poorer for it, and its
## manors Raided once it is stripped so far. Together, for several hosts may stand in one province. A column in a battle
## takes nothing.
static func _forage_day(repo: DataRepository, state: GameState) -> void:
	var there: Dictionary[String, Array] = {}
	for host: String in EnemyHost.host_codes(state):
		if EnemyHost.of(state, host).hunger == "" or not state.enemy.mind_of(host)._eats_today(state.absolute_day()):
			continue
		for code: String in ArmySystem.live_regiments(repo, state, host):
			var province := ArmyTerrain.province_of(repo, state, Units.row(repo, code, state))
			if Battle.of(state, code) == null and Forage.land_kind(repo, state, province) == Forage.HOME:
				there.get_or_add(province, []).append(code)
	var provinces: Array = there.keys()
	provinces.sort()
	for province: String in provinces:
		var codes: Array = there[province]
		var needs: Array = codes.map(func(code: String) -> int: return Forage.need_of(repo, state, code))
		var most: int = needs.reduce(func(sum: int, units: int) -> int: return sum + units, 0)
		var taken := mini(most, Forage.day_capacity(repo, state, province, state.day))
		var shares := MilitaryRoster.apportion(needs, taken)   # a poor day split among many: no unit is lost
		for i in codes.size():
			if int(shares[i]) > 0:
				ArmyStores.add_supplies(Regiment.edit_of(state, codes[i]), int(shares[i]))
		Forage.strip(repo, state, province, taken)
		if taken > 0 and Forage.stripped(state, province) >= int(repo.bal("forage_hazard_strip_permille")):
			ArmyConduct.lay_hazard(repo, state, province)


static func __by_days(repo: DataRepository, days: int) -> int:
	if days < 1:
		return 3
	if days < int(repo.bal("host_half_ration_days")):
		return 2
	return 1 if days < int(repo.bal("host_forage_days")) else 0
