class_name HostHunger
extends RefCounted
## What becomes of a host whose road is cut (HostRoad), or whose depot is empty: by the days of food all its columns hold
## together it goes from rung to rung of HostMind.HUNGER, each of which the crown can see and answer.
##
##   ""       it makes war as it pleases
##   forage   under host_forage_days: it lives off the land besides
##   half     under host_half_ration_days: half rations. It stands where it is, storms nothing, calls nobody up
##   none     less than a day's food: men desert, and after host_empty_days on end it goes home (EnemyAi.STARVED)
##
## A rung down comes at once, a rung up with supply_recovered_days more in hand than it takes. Each column loses heart
## and men by the crown's own rules (ArmyStores.hunger_loss, Desertion). A foray has no rungs: EnemyAi.should_retreat.


## The whole days of food the live columns of `host` hold together; a garrison it left is not counted.
static func days_of(repo: DataRepository, state: GameState, host: String) -> int:
	var supplies := 0
	var use := 0
	for code: String in ArmySystem.live_regiments(repo, state, host):
		supplies += state.foes[code].supplies
		use += ArmyStores.supply_use(repo, Units.row(repo, code, state), state)
	return ArmyStores.days_in_hand(supplies, use)


## The rung a host stands on with `days` of food, that stood on `now`.
static func rung_of(repo: DataRepository, days: int, now: String) -> String:
	var rung := __by_days(repo, days)
	if rung >= HostMind.HUNGER.find(now):
		return HostMind.HUNGER[rung]
	return HostMind.HUNGER[mini(HostMind.HUNGER.find(now), __by_days(repo, days - int(repo.bal("supply_recovered_days"))))]


## The end of a day of `host`, once it has eaten. `fed`: the columns its wagons brought their whole ration.
static func settle_day(repo: DataRepository, state: GameState, host: String, fed: Dictionary[String, bool]) -> void:
	var at_home := true
	for code: String in ArmySystem.live_regiments(repo, state, host):
		if EnemyMuster.fed_by_the_land(repo, state, host, code):
			continue
		at_home = false
		if fed.has(code):
			continue
		var column: Regiment = state.foes[code]
		var loss := ArmyStores.hunger_loss(repo, column.supplies, ArmyStores.supply_use(repo, Units.row(repo, code, state), state))
		if loss > 0:
			Regiment.edit_of(state, code).morale = maxi(0, column.morale - loss)
		if column.supplies <= 0:
			Desertion.daily_loss(repo, state, code)
	var mind := HostMind.of(state, host)
	var days := days_of(repo, state, host)
	var rung := "" if at_home else rung_of(repo, days, mind.hunger)
	var empty := days < 1 and not at_home
	if rung != mind.hunger or empty or mind.empty_days > 0:
		HostMind.edit_of(state, host).end_hungry(rung, empty)


static func __by_days(repo: DataRepository, days: int) -> int:
	if days < 1:
		return 3
	if days < int(repo.bal("host_half_ration_days")):
		return 2
	return 1 if days < int(repo.bal("host_forage_days")) else 0
