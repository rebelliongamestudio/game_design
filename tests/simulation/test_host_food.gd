extends GutTest
## Explicit opt-in: the table of tools/balance/host_food.gd, which the enemy's supply rules are weighed
## by: a row for each camp of a main or reserve host and each of the crown's towns the enemy could take
## from there.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
const HostFood := preload("res://tools/balance/host_food.gd")

const SEED := 3

var repo: DataRepository
var state: GameState


func before_all() -> void:
	repo = Play.open_on_invasion(SuiteData.repo())


func before_each() -> void:
	state = SuiteData.campaign(repo, SEED)


func test_every_row_says_what_the_army_needs_and_the_town_gives() -> void:
	var rows := HostFood.rows(repo, state)
	assert_gt(rows.size(), 0)
	for row: Dictionary in rows:
		assert_gt(int(row["need"]), 0)
		assert_gte(int(row["inflow"]), 0)
		assert_gt(int(row["km"]), 0)


func test_the_main_and_reserve_camps_have_rows_and_the_raiders_none() -> void:
	var hosts := {}
	for row: Dictionary in HostFood.rows(repo, state):
		hosts[row["host"]] = true
		assert_true(TownStores.is_realm_town(repo, state, row["town"]), "%s is the crown's" % row["town"])
	assert_true(hosts.has(Play.host(repo, RaidHost.ROLE_MAIN)), "the main host")
	assert_true(hosts.has(Play.host(repo, RaidHost.ROLE_RESERVE)), "the reserve")
	assert_false(hosts.has(Play.host(repo, RaidHost.ROLE_RAIDER)), "raiders have no road")


func test_every_row_holds_the_kernels_own_figures() -> void:
	var inflows := 0
	var stocks := 0
	for row: Dictionary in HostFood.rows(repo, state):
		var host := EnemyHost.row_of(repo, state, row["host"])
		var town := String(row["town"])
		var units := ArmySystem.host_units(repo, state, host)
		var route := SupplyLines.road_between_px(repo, town, host.start_px)
		assert_eq(int(row["km"]), SupplyLines.road_km(repo, route), town)
		assert_eq(int(row["loss_permille"]), RoadLoss.of(repo, state, units[0], route).whole(repo, int(row["km"])), town)
		var need := 0
		for code: String in units:
			need += ArmyStores.supply_use(repo, Units.row(repo, code, state), state)
		assert_eq(int(row["need"]), need, town)
		var gold := 0
		for cell: int in SiegeSystem._taken_cells(repo, state, town):
			gold += int(RealmEconomy.line_of(repo, state, cell)["strategic"])
		assert_eq(int(row["inflow"]), gold * TownStores.units_per_gold(repo), town)
		assert_eq(int(row["stock"]), TownStores.stock_of(state, town).total(), town)
		inflows += 1 if int(row["inflow"]) > 0 else 0
		stocks += 1 if int(row["stock"]) > 0 else 0
	assert_gt(inflows, 0, "some town's manors make something")
	assert_gt(stocks, 0, "some town has stores")


func test_days_worth_and_reach_are_the_enemys_own() -> void:
	var all := HostFood.rows(repo, state)
	for host: String in [Play.host(repo, RaidHost.ROLE_MAIN), Play.host(repo, RaidHost.ROLE_RESERVE)]:
		var open: Array = EnemyTargets._candidates(repo, state, host).filter(
			func(c: EnemyTargets.Target) -> bool: return c.kind == EnemyHost.KIND_TOWN).map(
			func(c: EnemyTargets.Target) -> String: return c.id)
		var reached: Array = []
		for row: Dictionary in __rows_of(all, host):
			var weighed := __weighed(host, row["town"])
			assert_eq(int(row.get("days", -1)), weighed.distance_days, "%s: %s" % [host, row["town"]])
			assert_eq(int(row["worth"]), weighed.score, "%s: %s" % [host, row["town"]])
			if row.get("reachable", false):
				reached.append(row["town"])
		open.sort()
		reached.sort()
		assert_eq(reached, open, "%s: in reach are the towns the enemy could choose" % host)


func test_the_towns_out_of_reach_stand_last_and_each_group_the_most_wanted_first() -> void:
	var tight := Play.open_on_invasion(SuiteData.repo())
	var opening := SuiteData.campaign(tight, SEED)
	var main := Play.host(tight, RaidHost.ROLE_MAIN)
	var days: Array = __rows_of(HostFood.rows(tight, opening), main).map(
		func(row: Dictionary) -> int: return int(row.get("days", 0)))
	days.sort()
	@warning_ignore("integer_division")  # the middle town's march
	var horizon := int(days[days.size() / 2])
	tight.balance["ai_supply_margin_days"] += EnemyTargets._supply_reach_days(tight, opening, main) - horizon
	var told: Array[String] = []
	var last: Dictionary = {}
	var in_reach := 0
	var beyond := 0
	for row: Dictionary in HostFood.rows(tight, opening):
		if told.is_empty() or told.back() != row["host"]:
			assert_does_not_have(told, row["host"], "a host's rows stand together")
			told.append(row["host"])
		elif last.get("reachable", false) == row.get("reachable", false):
			assert_lte(int(row["worth"]), int(last["worth"]), "%s: %s" % [row["host"], row["town"]])
		else:
			assert_true(last.get("reachable", false), "%s: %s is in reach, after one that is not" % [row["host"], row["town"]])
		if row["host"] == main:
			assert_eq(row.get("reachable", false), int(row.get("days", 0)) <= horizon, row["town"])
			in_reach += 1 if row.get("reachable", false) else 0
			beyond += 0 if row.get("reachable", false) else 1
		last = row
	assert_gt(in_reach, 0, "some town in reach")
	assert_gt(beyond, 0, "some town out of reach")


func test_a_regiment_beside_the_road_is_counted_and_the_towns_own_is_not() -> void:
	var main := Play.host(repo, RaidHost.ROLE_MAIN)
	var camp := EnemyHost.row_of(repo, state, main).start_px
	var farthest: Dictionary = {}
	for row: Dictionary in HostFood.rows(repo, state):
		if row["host"] == main and (farthest.is_empty() or int(row["km"]) > int(farthest["km"])):
			farthest = row
	var town := String(farthest["town"])
	Play.park_army(repo, state, MapCoords.pack_to_metres(repo, camp))
	var unit := ""
	for code: String in Play.land_regiments(repo):
		if unit == "" and Units.can_fight(repo, state, code):
			unit = code
	Play.place(repo, state, unit, Play.town_m(repo, town), ArmySystem.ORDER_GARRISON)
	var held := int(__row(HostFood.rows(repo, state), main, town)["garrisons"])
	var route := SupplyLines.road_between_px(repo, town, camp)
	@warning_ignore("integer_division")  # the middle point of the road
	var middle := route[route.size() / 2]
	Play.place(repo, state, unit, MapCoords.pack_to_metres(repo, middle), ArmySystem.ORDER_STANDBY)
	assert_eq(int(__row(HostFood.rows(repo, state), main, town)["garrisons"]), held + 1)


func test_a_host_not_yet_in_its_camp_is_measured_and_the_campaign_is_left_as_it_was() -> void:
	var pack := SuiteData.loaded()
	var opening := SuiteData.campaign(pack, SEED)
	var main := Play.host(pack, RaidHost.ROLE_MAIN)
	assert_false(opening.force.hosts.has(main), "the pack's main host camps later")
	var before := opening.to_dict()
	var rows := HostFood.rows(pack, opening)
	assert_false(__rows_of(rows, main).is_empty())
	assert_eq(opening.to_dict(), before)


## What the enemy makes of `town` from where `host` stands, no other host's claim on it.
func __weighed(host: String, town: String) -> EnemyTargets.Target:
	var weighing := state.copy()
	var record := weighing.force.host_to_write(host)
	record.target_kind = EnemyHost.KIND_TOWN
	record.target_id = town
	return EnemyTargets.weigh_target(repo, weighing, host)


func __rows_of(rows: Array[Dictionary], host: String) -> Array:
	return rows.filter(func(row: Dictionary) -> bool: return row["host"] == host)


func __row(rows: Array[Dictionary], host: String, town: String) -> Dictionary:
	for row: Dictionary in __rows_of(rows, host):
		if row["town"] == town:
			return row
	return {}
