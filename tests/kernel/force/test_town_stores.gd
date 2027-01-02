extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
## Town stores.

var repo: DataRepository
var s: GameState

func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 42)
	SuiteData.no_stores(s)  # these tests lay the stores by hand

func test_apportion_is_largest_remainder_with_ties_by_code() -> void:
	assert_eq(TownStores.apportion(10, {"a": 1, "b": 1, "c": 1}), {"a": 4, "b": 3, "c": 3})
	assert_eq(TownStores.apportion(7, {"a": 0, "b": 0}), {"a": 4, "b": 3}, "no weight: shared evenly")
	assert_eq(TownStores.apportion(0, {"a": 5}), {"a": 0})

func test_units_and_gold_convert_at_the_supply_price() -> void:
	# army_supply_gold_permille 100: a gold is 10 units
	@warning_ignore("integer_division")
	assert_eq(TownStores.units_per_gold(repo), 1000 / int(repo.bal("army_supply_gold_permille")))
	@warning_ignore("integer_division")
	assert_eq(TownStores.gold_of_units(repo, 129), 129 * int(repo.bal("army_supply_gold_permille")) / 1000)

func test_every_realm_manor_feeds_the_nearest_town_of_its_province() -> void:
	var c := TownStores.catchment(repo, s)
	assert_false(c.is_empty())
	for cell: int in c:
		var burg := String(c[cell])
		assert_true(TownStores.is_realm_town(repo, s, burg), burg)
		var prov := s.land.province_of(cell)
		var here := MapCoords.cell_center(repo, repo.cells[cell])
		var best := ""
		var best_d := INF
		for b: String in TownStores.realm_towns(repo, s):
			if repo.burgs[b].province_code != prov:
				continue
			var d := here.distance_squared_to(repo.burgs[b].at)
			if d < best_d or (d == best_d and b < best):
				best_d = d
				best = b
		if best != "":
			assert_eq(burg, best, "cell %d" % cell)

func test_apportion_with_unequal_weights_and_a_small_total() -> void:
	assert_eq(TownStores.apportion(10, {"a": 1, "b": 2}), {"a": 3, "b": 7})
	assert_eq(TownStores.apportion(1, {"a": 1, "b": 1, "c": 1}), {"a": 1, "b": 0, "c": 0})

func test_take_from_no_town_creates_nothing() -> void:
	assert_eq(TownStores.take(s, "", "crown", 5), 0)
	assert_eq(TownStores.take(s, "no_such_burg", "crown", 5), 0)
	assert_eq(s.land.town("no_such_burg"), null)

func _other_kingdom() -> String:
	var mine := repo.resolve_realm("player_realm")
	var k := repo.resolve_realm("raider_realm")
	if k != mine and repo.kingdoms.has(k):
		return k
	var codes: Array = repo.kingdoms.keys()
	codes.sort()
	for c: String in codes:
		if c != mine:
			return c
	return ""

func _town_in_other_province(towns: Array) -> String:
	var first := repo.burgs[towns[0]].province_code
	for t: String in towns:
		if repo.burgs[t].province_code != first:
			return t
	return ""

func test_a_lost_town_takes_its_stores_with_it() -> void:
	var towns: Array = TownStores.realm_towns(repo, s)
	var keep: String = towns[0]
	var lose := _town_in_other_province(towns)
	assert_ne(lose, "", "the pack has realm towns in two provinces")
	SuiteData.store_in(s, keep, 3000, 0, 0)
	SuiteData.store_in(s, lose, 1000, 0, 0)
	TownStores.sync_metrics(repo, s)
	var was := int(s.realm.strategic)
	assert_eq(was, TownStores.gold_of_units(repo, 4000))
	var prov := repo.burgs[lose].province_code
	assert_true(MapOwnership.set_owner(repo, s, prov, _other_kingdom(), "test"))
	s.realm.strategic = float(was)
	TownStores.reconcile(repo, s)
	assert_false(s.land.town(lose).stock != null, "the lost town's entry is gone")
	assert_eq(int(s.realm.strategic), TownStores.gold_of_units(repo, 3000))
	assert_eq(TownStores._total(s, "crown"), 3000)

func test_the_catchment_follows_a_province_lost() -> void:
	var towns: Array = TownStores.realm_towns(repo, s)
	var lose := _town_in_other_province(towns)
	var prov := repo.burgs[lose].province_code
	var lost_manors: Array = s.land.manors_of(prov)
	assert_false(lost_manors.is_empty())
	var c := TownStores.catchment(repo, s)
	for cell: int in lost_manors:
		assert_true(c.has(cell))
	assert_true(MapOwnership.set_owner(repo, s, prov, _other_kingdom(), "test"))
	c = TownStores.catchment(repo, s)
	for cell: int in lost_manors:
		assert_false(c.has(cell), "cell %d" % cell)

func test_a_fall_is_taken_in_proportion_to_stock() -> void:
	var towns: Array = TownStores.realm_towns(repo, s)
	SuiteData.store_in(s, towns[0], 3000, 0, 0)
	SuiteData.store_in(s, towns[1], 1000, 0, 0)
	TownStores.sync_metrics(repo, s)
	s.realm.strategic = s.realm.strategic - 100.0
	TownStores.reconcile(repo, s)
	assert_eq(TownStores.stock_of(s, towns[0]).crown, 2250)
	assert_eq(TownStores.stock_of(s, towns[1]).crown, 750)

func test_take_never_goes_below_empty() -> void:
	var b: String = TownStores.realm_towns(repo, s)[0]
	SuiteData.store_in(s, b, 5, 0, 0)
	assert_eq(TownStores.take(s, b, "crown", 8), 5)
	assert_eq(TownStores.stock_of(s, b).crown, 0)

## Two towns, the first besieged, each with goods of both pools.
func __two_towns() -> Array:
	var towns: Array = TownStores.realm_towns(repo, s)
	SuiteData.store_in(s, towns[0], 3000, 1000)
	SuiteData.store_in(s, towns[1], 1000, 2000)
	TownStores.sync_metrics(repo, s)
	return [towns[0], towns[1]]


func __held(town: String) -> Array:
	return [TownStores.stock_of(s, town).crown, TownStores.stock_of(s, town).lord]


func test_a_fall_is_not_taken_from_a_besieged_town_while_others_hold_goods() -> void:
	var towns := __two_towns()
	s.realm.strategic -= 50.0
	s.realm.lord_strategic -= 150.0
	var besieged: Array[String] = [towns[0]]
	TownStores.reconcile(repo, s, besieged)
	assert_eq(__held(towns[0]), [3000, 1000], "not a unit")
	assert_eq(__held(towns[1]), [500, 500])
	assert_eq([int(s.realm.strategic), int(s.realm.lord_strategic)], [350, 150])


func test_what_no_other_town_can_bear_comes_out_of_the_besieged_one() -> void:
	var towns := __two_towns()
	s.realm.strategic = 100.0
	var besieged: Array[String] = [towns[0]]
	TownStores.reconcile(repo, s, besieged)
	assert_eq(__held(towns[1])[0], 0)
	assert_eq(__held(towns[0]), [1000, 1000])
	assert_eq(int(s.realm.strategic), 100, "the purse and the towns agree")


## The day's supply hands the towns under siege to the count.
func test_the_supply_day_leaves_a_besieged_towns_goods() -> void:
	var depot := TownStores.depot(repo, s)
	var town := ""
	for code: String in TownStores.realm_towns(repo, s):
		if code != depot and ArmySeats.seat_of(repo, s, code) == "":
			town = code
			break
	assert_ne(town, "", "premise: a town no regiment lies in")
	SuiteData.store_in(s, town, 3000, 0)
	SuiteData.store_in(s, depot, 1000, 0)
	TownStores.sync_metrics(repo, s)
	var at := Play.town_m(repo, town)
	var host := Play.host(repo, "main")
	for regiment: String in EnemyHost.regiments_of(s, host):
		Play.place(repo, s, regiment, at, ArmySystem.ORDER_GARRISON)
	HostIntent.turn(repo, s, host, EnemyHost.MODE_SIEGE, "test")
	s.force.host_to_write(host).aim(EnemyHost.KIND_TOWN, town)
	EnemyHostMarch.ensure_deployments(repo, s)
	assert_true(TownPasses.is_besieged(repo, s, town), "premise: besieged")
	s.realm.strategic -= 50.0
	TownStores.reconcile(repo, s, TownPasses.besieged_towns(repo, s))
	assert_eq(TownStores.stock_of(s, town).crown, 3000)
	assert_lte(TownStores.stock_of(s, depot).crown, 500)


func test_reconcile_follows_a_metric_moved_elsewhere() -> void:
	var towns: Array = TownStores.realm_towns(repo, s)
	SuiteData.store_in(s, towns[0], 1000, 0, 0)
	SuiteData.store_in(s, towns[1], 1000, 0, 0)
	TownStores.sync_metrics(repo, s)
	var before := TownStores._total(s, "crown")
	# an order cost takes 20 gold of the crown's strategic goods (LEVY_RAISE)
	s.realm.strategic = s.realm.strategic - 20.0
	TownStores.reconcile(repo, s)
	assert_eq(TownStores._total(s, "crown"), before - 20 * TownStores.units_per_gold(repo))
	assert_eq(int(s.realm.strategic), TownStores.gold_of_units(repo, TownStores._total(s, "crown")))
	for b: String in s.land.stocked_towns():
		assert_true(int(s.land.town(b).stock["crown"]) >= 0)
	# an event gives 7 gold: it lands in the depot
	var depot := TownStores.depot(repo, s)
	var had := TownStores.stock_of(s, depot).crown
	s.realm.strategic = s.realm.strategic + 7.0
	TownStores.reconcile(repo, s)
	assert_eq(TownStores.stock_of(s, depot).crown, had + 7 * TownStores.units_per_gold(repo))

func test_the_stores_survive_the_save() -> void:
	var b: String = TownStores.realm_towns(repo, s)[0]
	SuiteData.store_in(s, b, 11, 22, 33)
	var back := SuiteData.reloaded(s)
	assert_eq(TownStores.stock_of(back, b).to_dict(), {"crown": 11, "lord": 22, "house": 33})

func test_days_of_stock_is_the_month_over_the_draw() -> void:
	var town := TownStores.depot(repo, s)
	SuiteData.store_in(s, town, 100, 50, 10)
	assert_eq(TownStores.days_of_stock(s, town, 160), 30, "a month's draw lasts a month")
	assert_eq(TownStores.days_of_stock(s, town, 80), 60)
	assert_eq(TownStores.days_of_stock(s, town, 0), 160 * Calendar.DAYS_PER_TICK, "no draw is read as 1 a month")
	assert_eq(TownStores.days_of_stock(s, "nowhere", 80), 0)
