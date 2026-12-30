extends GutTest
## A town a foe has taken feeds its holder and no longer the crown (TownStores): its stores pass to him
## (Occupation.stores), the month's goods of the manors he holds go to him, and what is left comes back
## with the town. The town is taken by hand (as test_siege_sides).

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var repo: DataRepository
var main: String
var town: String
var crown_unit: String
## Manor cell -> the house that held it before the capture.
var before: Dictionary = {}


func before_each() -> void:
	repo = SuiteData.open_country(SuiteData.repo())
	main = Play.host(repo, "main")


## A campaign with the main host before a town the crown garrisons, whose manors make strategic goods;
## every other regiment of the crown's stands at the depot.
func _before_the_fall() -> GameState:
	var s := SuiteData.campaign(repo, 7)
	s.tick = 1
	var depot := TownStores.depot(repo, s)
	var garrison := ""
	town = ""
	for c: String in Play.land_regiments(repo):
		var seat := ArmySeats.seated_in(repo, s, c)
		if seat != "" and seat != depot and _strategic_of(s, SiegeSystem._taken_cells(repo, s, seat)) > 0:
			town = seat
			garrison = c
			break
	assert_ne(town, "", "a garrisoned town whose manors make strategic goods")
	var at := Play.town_m(repo, town)
	for c: String in s.regiments.keys():
		if c != garrison:
			Play.place(repo, s, c, Play.town_m(repo, depot), ArmySystem.ORDER_STANDBY)
		if c != garrison and crown_unit == "" and ArmySystem.fit_count(repo, s, c) > 0:
			crown_unit = c
	Play.place(repo, s, garrison, at, ArmySystem.ORDER_GARRISON)
	for c: String in EnemyHost.regiments_of(s, main):
		Play.place(repo, s, c, at, ArmySystem.ORDER_GARRISON)
	var record: EnemyHost = s.force.hosts[main]
	HostIntent.turn(repo, s, main, EnemyHost.MODE_SIEGE, "test")
	record.aim(EnemyHost.KIND_TOWN, town)
	EnemyHostMarch._ensure_deployments(repo, s)
	before = {}
	for cell: int in SiegeSystem._taken_cells(repo, s, town):
		before[cell] = MapManors.owner_of(repo, s, cell)
	return s


## The town's stores laid by hand, the two metrics synced to them.
func _stock(s: GameState, crown: int, lord: int, house: int) -> void:
	SuiteData.store_in(s, town, crown, lord, house)
	TownStores.sync_metrics(repo, s)


func _fall(s: GameState) -> void:
	HostSieges.settle_day(repo, s, Play.storm_won(repo, s, town))
	assert_true(s.land.occupation_of(town) != null, "the town is taken")


func _strategic_of(s: GameState, cells: Array) -> int:
	var gold := 0
	for cell: int in cells:
		gold += int(RealmEconomy.line_of(repo, s, cell)["strategic"])
	return gold


## `permille` of the strategic goods of `cells`, rounded down at each manor.
func _share_of(s: GameState, cells: Array, permille: int) -> int:
	var gold := 0
	for cell: int in cells:
		@warning_ignore("integer_division")
		gold += _strategic_of(s, [cell]) * permille / 1000
	return gold


## The raider realm's ruling house, which holds what its hosts take.
func _their_house() -> String:
	return MapProvince.house_name_of(repo, repo.capital_of(repo.resolve_realm("raider_realm")).province_code)


## The first of the taken manors that makes strategic goods.
func _a_making_manor(s: GameState) -> int:
	for cell: int in before:
		if _strategic_of(s, [cell]) > 0:
			return cell
	fail_test("a taken manor that makes strategic goods")
	return -1


## Every manor's strategic goods of the month reach exactly one side: what the realm's towns take in
## (crown, lord and the houses) and what the land foes hold makes is what the realm's manors make.
func _assert_every_manor_reaches_one_side(s: GameState) -> void:
	var cells: Array = []
	for prov: String in s.land.provinces_of(repo.resolve_realm("player_realm")):
		cells.append_array(s.land.manors_of(prov))
	var got := 0
	var inflow := TownStores.month_inflow(repo, s)
	for t: String in inflow:
		got += inflow[t].total()
	for t: String in s.land.occupied_towns():
		if s.land.occupation_of(t).occupier != repo.resolve_realm("player_realm"):
			got += HeldLand.makes(repo, s, t).strategic
	assert_eq(got, _strategic_of(s, cells), "crown + lord + houses + holders = what the manors make")


func _assert_metrics_are_the_towns(s: GameState) -> void:
	assert_eq(int(s.metrics["strategic"]), TownStores.gold_of_units(repo, TownStores.total(s, "crown")), "crown")
	assert_eq(int(s.metrics["lord_strategic"]), TownStores.gold_of_units(repo, TownStores.total(s, "lord")), "lord")


func test_a_taken_town_hands_its_stores_to_the_host_once() -> void:
	var s := _before_the_fall()
	_stock(s, 500, 300, 200)
	_fall(s)
	assert_eq(s.land.occupation_of(town).stores, 1000, "the three pools as one")
	assert_false(s.land.town(town).stock != null)
	_assert_metrics_are_the_towns(s)
	assert_true(s.realm.purse_month["strategic"].lines.any(
		func(line: Variant) -> bool: return Msg.key_of(line.reason) == "world.month.town_lost"), "told in the purse")
	SupplyLines.day_step(repo, s, s.post.couriers)
	TownStores.reconcile(repo, s)
	assert_eq(s.land.occupation_of(town).stores, 1000, "handed once")


func test_a_taken_town_is_none_of_the_realms() -> void:
	var s := _before_the_fall()
	var depot := TownStores.depot(repo, s)
	# read before the fall, so what is cached on the same state must give way
	assert_true(TownStores.catchment(repo, s).values().has(town))
	assert_true(TownStores.nearest_first(repo, s, depot).has(town))
	_fall(s)
	assert_false(TownStores.is_realm_town(repo, s, town))
	assert_false(TownStores.realm_towns(repo, s).has(town))
	assert_false(TownStores.nearest_first(repo, s, depot).has(town))
	var caught := TownStores.catchment(repo, s)
	assert_false(caught.values().has(town), "no manor sends to it")
	for cell: int in before:
		assert_false(caught.has(cell), "manor %d is the holder's" % cell)


## A writer that records the occupation after the manors moved: the caches must see it all the same.
func test_an_occupation_alone_moves_what_is_cached() -> void:
	var s := _before_the_fall()
	var depot := TownStores.depot(repo, s)
	var cells := {}
	for cell: int in before:
		cells[str(cell)] = before[cell]
		MapManors.set_owner(repo, s, cell, _their_house(), "test")
	var purses := RealmEconomy.purses(repo, s)
	assert_true(TownStores.catchment(repo, s).values().has(town))
	assert_true(TownStores.nearest_first(repo, s, depot).has(town))
	s.land.occupy(Occupation.make(town, repo.resolve_realm("raider_realm"), repo.resolve_realm("player_realm"),
		_their_house(), main, "a test", s.absolute_day(), cells))
	assert_false(TownStores.catchment(repo, s).values().has(town))
	assert_false(TownStores.nearest_first(repo, s, depot).has(town))
	var now := RealmEconomy.purses(repo, s)
	assert_lt(now.lord.strategic * 1000 + now.crown.strategic, purses.lord.strategic * 1000 + purses.crown.strategic)


func test_a_line_from_a_taken_town_is_cancelled_that_day() -> void:
	var s := _before_the_fall()
	var line := SupplyLines._new_record(town, 1000, 1)
	line.state = SupplyLines.FLOWING
	s.march.set_line(crown_unit, line)
	_fall(s)
	var said := SupplyLines.day_step(repo, s, s.post.couriers).filter(
		func(e: RegimentNews) -> bool: return e.regiment == crown_unit)
	assert_eq(said.map(func(e: RegimentNews) -> String: return e.kind), ["cancelled"])
	assert_false(s.march.supply_lines.has(crown_unit))


func test_the_months_goods_of_its_manors_go_to_the_holder() -> void:
	var s := _before_the_fall()
	_fall(s)
	var month := TownStores.month_of_occupied(repo, s, town)
	assert_eq(month, _share_of(s, before.keys(), 300) * TownStores.units_per_gold(repo))
	assert_gt(month, 0)
	var had := s.land.occupation_of(town).stores
	TownStores.deposit_month(repo, s, SiegeBlockade.open_shares(repo, s))
	assert_eq(s.land.occupation_of(town).stores, had + month)
	assert_false(s.land.town(town).stock != null)
	for cell: int in before:
		if int(RealmEconomy.line_of(repo, s, cell)["strategic"]) > 0:
			assert_true(MapManors.set_owner(repo, s, cell, String(before[cell]), "test"))
			break
	assert_lt(TownStores.month_of_occupied(repo, s, town), month, "a manor it lost gives it nothing")


## As MANOR_BUY leaves it: the crown's again while the town is still the holder's.
func test_a_manor_bought_back_pays_the_crown_and_its_towns() -> void:
	var s := _before_the_fall()
	_fall(s)
	var cell := _a_making_manor(s)
	var gold := _strategic_of(s, [cell])
	var held := TownStores.month_of_occupied(repo, s, town)
	# read before, so what is cached on the same state must give way
	assert_false(TownStores.catchment(repo, s).has(cell))
	var had := RealmEconomy.realm(repo, s).whole.strategic
	assert_true(MapManors.set_owner(repo, s, cell, MapManors.crown(s), "test"))
	var to := String(TownStores.catchment(repo, s).get(cell, ""))
	assert_ne(to, town)
	assert_true(TownStores.is_realm_town(repo, s, to), "its goods land in a town the realm holds")
	assert_eq(RealmEconomy.realm(repo, s).whole.strategic, had + gold)
	assert_eq(TownStores.month_of_occupied(repo, s, town), held - _share_of(s, [cell], 300) * TownStores.units_per_gold(repo))
	_assert_every_manor_reaches_one_side(s)


## A revolt that ends brings the province home a day before the crown's hold of the town does.
func test_a_town_the_crown_occupies_in_the_realm_loses_nothing() -> void:
	var s := _before_the_fall()
	var cells := {}
	for cell: int in before:
		cells[str(cell)] = before[cell]
		MapManors.set_owner(repo, s, cell, MapManors.crown(s), "test")
	s.land.occupy(Occupation.make(town, repo.resolve_realm("player_realm"),
		repo.resolve_realm("raider_realm"), MapManors.crown(s), "", "a test", s.absolute_day(), cells))
	assert_true(TownStores.is_realm_town(repo, s, town))
	for cell: int in before:
		assert_true(TownStores.catchment(repo, s).has(cell), "manor %d sends to a town" % cell)
	_assert_every_manor_reaches_one_side(s)
	TownStores.deposit_month(repo, s, SiegeBlockade.open_shares(repo, s))
	assert_eq(s.land.occupation_of(town).stores, 0)


## A manor bought back and taken again with another town stands in both occupations.
func test_a_manor_two_occupations_list_is_counted_once() -> void:
	var s := _before_the_fall()
	_fall(s)
	_assert_every_manor_reaches_one_side(s)
	var cell := _a_making_manor(s)
	var occ := s.land.occupation_of(town)
	var other := TownStores.depot(repo, s)
	s.land.occupy(Occupation.make(other, occ.occupier, occ.from, occ.house, "", "a test",
		s.absolute_day(), {str(cell): before[cell]}))
	_assert_every_manor_reaches_one_side(s)


## The first month after the fall: what the crown is credited with is what its towns take in, and both
## are what the manors no one occupies make.
func test_the_crown_is_credited_what_its_towns_take_in() -> void:
	var s := _before_the_fall()
	TownStores.sync_metrics(repo, s)
	RealmEconomy.purses(repo, s)   # read before the fall
	_fall(s)
	assert_gt(_strategic_of(s, before.keys()), 0, "the occupied manors make something to leave out")
	var p := RealmEconomy.purses(repo, s)
	var lord := 0
	var crown := 0
	var inflow := TownStores.month_inflow(repo, s)
	for t: String in inflow:
		lord += inflow[t].lord
		crown += inflow[t].crown
	assert_false(inflow.has(town))
	assert_eq(lord, p.lord.strategic)
	assert_eq(crown, p.crown.strategic)
	var own: Array = []
	var rest: Array = []
	for cell: int in TownStores.catchment(repo, s):
		(own if MapManors.crown_controls(repo, s, s.land.province_of(cell)) else rest).append(cell)
	assert_eq(p.lord.strategic, _strategic_of(s, own), "the lord's")
	assert_eq(p.crown.strategic, roundi(repo.bal("crown_share_permille") / 1000.0 * _strategic_of(s, rest)), "the crown's")
	TickEngine.new(repo)._settle_economy(s, TickReport.new())
	_assert_metrics_are_the_towns(s)


func test_an_occupied_manor_of_the_crowns_own_province_gives_the_lord_nothing() -> void:
	var s := SuiteData.campaign(repo, 7)
	var home := MapManors.home_province(repo, s)
	var cell := -1
	for one: int in s.land.manors_of(home):
		if _strategic_of(s, [one]) > 0:
			cell = one
			break
	assert_ne(cell, -1, "a manor of the crown's province that makes strategic goods")
	var had := RealmEconomy.purses(repo, s).lord.strategic
	var at := repo.provinces[home].capital_burg
	var was := MapManors.owner_of(repo, s, cell)
	MapManors.set_owner(repo, s, cell, _their_house(), "test")
	s.land.occupy(Occupation.make(at, repo.resolve_realm("raider_realm"), repo.resolve_realm("player_realm"),
		_their_house(), "", "a test", s.absolute_day(), {str(cell): was}))
	assert_eq(RealmEconomy.purses(repo, s).lord.strategic, had - _strategic_of(s, [cell]))


func test_a_town_the_crown_storms_back_returns_what_is_left() -> void:
	var s := _before_the_fall()
	_stock(s, 500, 300, 200)
	_fall(s)
	s.land.occupation_to_write(town).put_stores(700)
	Play.place(repo, s, crown_unit, Play.town_m(repo, town), ArmySystem.ORDER_GARRISON)
	SiegeOpening.open_units(repo, s, town, repo.resolve_realm("player_realm"), [crown_unit], "task_test")
	HostSieges.settle_day(repo, s, Play.storm_won(repo, s, town))
	assert_false(s.land.occupation_of(town) != null, "the crown's again")
	assert_eq(TownStores.stock_of(s, town).to_dict(), {"crown": 700, "lord": 0, "house": 0})
	_assert_metrics_are_the_towns(s)


func test_a_host_that_leaves_gives_back_what_is_left() -> void:
	var s := _before_the_fall()
	_stock(s, 500, 300, 200)
	_fall(s)
	SiegeSystem.liberate(repo, s, main, "gone home", [])
	assert_false(s.land.occupation_of(town) != null)
	assert_eq(TownStores.stock_of(s, town).crown, 1000)
	_assert_metrics_are_the_towns(s)


## A save from before the holder had stores keeps the town's entry: it is the holder's, not lost.
func test_an_entry_left_on_a_taken_town_goes_to_its_holder() -> void:
	var s := _before_the_fall()
	_fall(s)
	s.land.occupation_to_write(town).put_stores(5)
	_stock(s, 500, 300, 200)
	TownStores.reconcile(repo, s)
	assert_eq(s.land.occupation_of(town).stores, 1005)
	assert_false(s.land.town(town).stock != null)
	_assert_metrics_are_the_towns(s)


func test_with_every_town_taken_goods_are_dropped() -> void:
	var s := SuiteData.campaign(repo, 7)
	var raider := repo.resolve_realm("raider_realm")
	var towns := TownStores.realm_towns(repo, s)
	for t: String in towns:
		s.land.occupy(Occupation.make(t, raider, repo.resolve_realm("player_realm"), "", "", "a test", s.absolute_day(), {}))
	assert_eq(TownStores.realm_towns(repo, s), [])
	assert_eq(TownStores.depot(repo, s), "")
	assert_eq(TownStores.catchment(repo, s), {})
	TownStores.deposit_month(repo, s, SiegeBlockade.open_shares(repo, s))
	TownStores.reconcile(repo, s)
	Purses.move(s, "strategic", 50.0, "a test")
	TownStores.reconcile(repo, s)
	assert_eq(s.land.stocked_towns().size(), 0)
	assert_eq(int(s.metrics["strategic"]), 0)
	assert_eq(int(s.metrics["lord_strategic"]), 0)
	assert_not_null(SightLetters.raid_rumour(repo, s, Play.town_m(repo, String(towns[0]))))


func test_a_foreign_town_the_crown_occupies_stays_as_it_was() -> void:
	var s := SuiteData.campaign(repo, 7)
	var raider := repo.resolve_realm("raider_realm")
	var player := repo.resolve_realm("player_realm")
	var codes: Array = repo.burgs.keys()
	codes.sort()
	var theirs := ""
	for t: String in codes:
		if MapOwnership.town_holder(repo, s, t) == raider:
			theirs = t
			break
	var cells := {}
	for cell: int in SiegeSystem._taken_cells(repo, s, theirs):
		cells[str(cell)] = MapManors.owner_of(repo, s, cell)
		MapManors.set_owner(repo, s, cell, MapManors.crown(s), "test")
	s.land.occupy(Occupation.make(theirs, player, raider, MapManors.crown(s), "", "a test", s.absolute_day(), cells))
	assert_false(TownStores.is_realm_town(repo, s, theirs))
	TownStores.deposit_month(repo, s, SiegeBlockade.open_shares(repo, s))
	assert_eq(s.land.occupation_of(theirs).stores, 0)
	assert_false(s.land.town(theirs).stock != null)


func test_the_save_keeps_the_stores() -> void:
	var s := _before_the_fall()
	_stock(s, 0, 0, 0)
	_fall(s)
	assert_false(s.land.occupation_of(town).to_dict().has("stores"), "written only when not 0")
	s.land.occupation_to_write(town).put_stores(1234)
	var back := SuiteData.reloaded(s)
	assert_eq(back.land.occupation_of(town).stores, 1234)
	assert_eq(back.to_dict(), s.to_dict())
