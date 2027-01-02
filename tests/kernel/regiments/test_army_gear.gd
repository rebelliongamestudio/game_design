extends GutTest
## ArmyGear (GAME_RULES.md, "Worn gear"): what a month in the field wears out, whose stores make it good, what is
## bought on the provinces' markets and with what gold, and what going without costs.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
const ME := CrownTrade.REALM
## The months of the army's food that the stores keep from gear while there is any to buy, and the fewer they keep
## before the men go without, in the tests about it; the others keep none.
const KEPT := 12.0
const LEAST := 6.0

var repo: DataRepository
var s: GameState
var home := ""       # a province of the crown's own house
var here := ""       # a crown regiment raised there
var other := ""      # a second of the crown's
var serves := ""     # a regiment of House Harrow


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 44)
	HouseLevies.ensure(repo, s)
	s.force.military_rosters.clear()
	s.force.military_cohorts.clear()
	s.force.military_events.clear()
	s.tick = 2
	s.day = 1
	repo.arms["infantry"].crew = 1
	repo.balance["army_gear_food_kept"] = 0.0
	for province: String in MapManors.controlled_provinces(repo, s):
		var raised := __raised_in(province)
		if raised.size() >= 2:
			home = province
			here = raised[0]
			other = raised[1]
			break
	for province: String in HouseContract.provinces_of(repo, s, "Harrow"):
		var raised := __raised_in(province)
		if not raised.is_empty():
			serves = raised[0]
			break
	assert_ne(here, "")
	assert_ne(other, "")
	assert_ne(serves, "")
	for pool: String in ["strategic", "lord_strategic"]:
		s.realm.set_figure(pool, 0.0)
	s.realm.treasury = 100000.0
	for code: String in __markets():
		__shelf(code).price = ProvinceMarket.BASE_PRICE
		__shelf(code).causes.clear()
		__sells(code, 0)


## The land regiments of a parent regiment raised in `province`, not royal, in code order.
func __raised_in(province: String) -> Array[String]:
	var out: Array[String] = []
	var codes: Array = s.force.regiments.keys()
	codes.sort()
	for code: String in codes:
		var row := Units.row(repo, code, s)
		if row.province_code == province and not row.is_royal and not row.is_naval and row.parent_code != "" \
				and Regiment.militia_town_of(s, code) == "":
			out.append(code)
	return out


## `men` under `code`'s banner, who have lived `days` of the month in the field, standing in `province`.
func __field(code: String, men: int, days: int, province := "") -> void:
	var row := s.force.unit_to_write(code)
	for arm: String in repo.arms:
		row.set_men(arm, 0)
	row.set_men("infantry", men)
	s.land.set_people(home, "rural_population", 100000)
	var recruits: Array[MilitaryCohort] = [MilitaryCohort.of("c_" + code, code, home, "rural_population", "commoner", men)]
	assert_true(MilitaryRoster.mobilize(repo, s, "raise:" + code, recruits, "Gear test enlistment").is_ok())
	var cells: Array = s.land.manors_of(province if province != "" else home)
	var at := MapCoords.pack_to_metres(repo, MapCoords.cell_center(repo, repo.cells[int(cells[0])]))
	var entry := Regiment.edit_of(s, code)
	entry.x_m = at.x
	entry.y_m = at.y
	entry.training = 20
	entry.house_service.pay_days = Regiment.PayDays.new()
	entry.house_service.pay_days.crown_field = days


## A man wears out a whole unit in a month in the field: the figures of a test are its men.
func __a_unit_a_man() -> void:
	repo.balance["army_gear_permille"] = 1000.0


func __markets() -> Array[String]:
	var out := s.land.provinces_of(repo.resolve_realm("player_realm"))
	out.sort()
	return out


func __shelf(code: String) -> MarketShelf:
	return s.market.market_to_write(code).strategic


## Leaves `units` of strategic goods for sale in the province `code`, over what its market keeps.
func __sells(code: String, units: int) -> void:
	var kept := ProvinceMarkets.need_of(repo, s, code, "strategic") * int(repo.bal("market_keeps")) / 1000
	__shelf(code).stock = kept + units


## Another province of the realm than `home`, the `nth` by code.
func __elsewhere(nth := 0) -> String:
	return __markets().filter(func(code: String) -> bool: return code != home)[nth]


func __stock(code: String) -> int:
	return s.market.provinces[code].strategic.stock


func __lines(out: Array[Change.OfMetric], key: String) -> Array:
	return out.filter(func(line: Change.OfMetric) -> bool: return Msg.key_of(line.reason) == key)


func __no_besieged() -> Array[String]:
	return []


func test_a_thousand_men_a_month_in_the_field() -> void:
	__field(here, 1000, 30)
	assert_eq(ArmyGear._wanted(repo, s), 30)
	Regiment.edit_of(s, here).house_service.pay_days.crown_field = 15
	assert_eq(ArmyGear._wanted(repo, s), 15, "half a month")
	Regiment.edit_of(s, here).house_service.pay_days.crown_field = 0
	Regiment.edit_of(s, here).house_service.pay_days.crown_home = 30
	assert_eq(ArmyGear._wanted(repo, s), 0, "at home nothing is worn")


func test_the_army_is_rounded_down_once() -> void:
	__field(here, 333, 30)
	__field(other, 333, 30)
	assert_eq(ArmyGear._wanted(repo, s), 19, "666 men: 19.98, not 9 and 9")


func test_a_houses_men_count_while_they_serve_the_king() -> void:
	__field(serves, 1000, 0)
	Regiment.edit_of(s, serves).house_service.pay_days.house_field = 30
	assert_eq(ArmyGear._wanted(repo, s), 0, "not his to equip")
	Regiment.edit_of(s, serves).house_service.service = Regiment.Service.new(s.absolute_day())
	assert_eq(ArmyGear._wanted(repo, s), 30)


func test_a_foreign_host_wears_nothing_of_ours() -> void:
	assert_false(s.force.foes.is_empty(), "premise: there are foes")
	for code: String in s.force.foes:
		var entry := Regiment.edit_of(s, code)
		entry.house_service.pay_days = Regiment.PayDays.new()
		entry.house_service.pay_days.crown_field = 30
	assert_eq(ArmyGear._wanted(repo, s), 0)
	assert_eq(ArmyGear.settle_month(repo, s, __no_besieged()), [] as Array[Change.OfMetric])


func test_the_crowns_stores_go_first_then_his_own_then_the_market() -> void:
	__a_unit_a_man()
	__field(here, 1000, 30)
	s.realm.strategic = 300.0
	s.realm.lord_strategic = 200.0
	__sells(home, 300)
	__sells(__elsewhere(), 1000)
	__shelf(__elsewhere()).price = 500
	var cost := CrownTrade.cost(repo, s, "strategic", home, 300) + CrownTrade.cost(repo, s, "strategic", __elsewhere(), 200)
	var stocks := [__stock(home), __stock(__elsewhere())]
	var out := ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq([int(s.realm.strategic), int(s.realm.lord_strategic)], [0, 0])
	assert_eq([stocks[0] - __stock(home), stocks[1] - __stock(__elsewhere())], [300, 200],
		"his own province first, though it is the dearer")
	assert_eq([MarketCauses._units(s.market.provinces[home].strategic, "army"),
		MarketCauses._units(s.market.provinces[__elsewhere()].strategic, "army")], [-300, -200])
	assert_eq(int(s.realm.treasury), 100000 - cost)
	var stores := __lines(out, "world.month.gear_stores")
	assert_eq(stores.map(func(line: Change.OfMetric) -> Array: return [line.metric, int(line.delta)]),
		[["strategic", -300], ["lord_strategic", -200]])
	var bought := __lines(out, "world.month.gear_bought")
	assert_eq(bought.size(), 1)
	assert_eq([bought[0].metric, int(bought[0].delta), int(bought[0].reason["params"]["goods_as_strategic_carts"])],
		["treasury", -cost, 500])
	assert_eq(out.size(), 3)
	assert_eq(s.force.regiments[here].training, 20)
	assert_string_contains(Words.text(NameAnswers._of(repo, s), bought[0].reason), "6.2 carts")


func test_what_his_stores_cover_is_not_bought() -> void:
	__a_unit_a_man()
	__field(here, 100, 30)
	s.realm.strategic = 500.0
	__sells(home, 500)
	var out := ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq(int(s.realm.strategic), 400)
	assert_eq(int(s.realm.treasury), 100000)
	assert_eq(out.size(), 1)


func test_a_regiment_abroad_buys_the_cheapest_first() -> void:
	__a_unit_a_man()
	var abroad := ""
	for province: String in repo.provinces:
		if s.land.realm_of(province) != repo.resolve_realm("player_realm") and not s.land.manors_of(province).is_empty():
			abroad = province
			break
	__field(here, 500, 30, abroad)
	assert_eq(Units.province_now(repo, s, Units.row(repo, here, s)), abroad, "premise")
	__sells(home, 200)
	__sells(__elsewhere(), 200)
	__sells(__elsewhere(1), 200)
	__shelf(home).price = 1200
	__shelf(__elsewhere()).price = 700
	__shelf(__elsewhere(1)).price = 700
	var stocks := [__stock(home), __stock(__elsewhere()), __stock(__elsewhere(1))]
	ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq([stocks[0] - __stock(home), stocks[1] - __stock(__elsewhere()), stocks[2] - __stock(__elsewhere(1))],
		[100, 200, 200], "the cheapest first, ties by code, and no more than each has for sale")


## Gold that runs short is spent in order: what each regiment's own province has, then the cheapest first, though
## the dearer one of the first pass sells to the second pass too.
func test_short_gold_buys_at_home_and_then_the_cheapest() -> void:
	__a_unit_a_man()
	var abroad := ""
	for province: String in repo.provinces:
		if s.land.realm_of(province) != repo.resolve_realm("player_realm") and not s.land.manors_of(province).is_empty():
			abroad = province
			break
	__field(here, 500, 30)
	__field(other, 500, 30, abroad)
	__sells(home, 2000)
	__sells(__elsewhere(), 200)
	__shelf(home).price = 1500
	__shelf(__elsewhere()).price = 700
	var gold := CrownTrade.cost(repo, s, "strategic", home, 500) \
		+ CrownTrade.cost(repo, s, "strategic", __elsewhere(), 200)
	s.realm.treasury = float(ArmyPay._due_at_close(repo, s) + gold)
	var stocks := [__stock(home), __stock(__elsewhere())]
	ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq([stocks[0] - __stock(home), stocks[1] - __stock(__elsewhere())], [500, 200])


func test_a_besieged_or_held_seat_sells_the_army_nothing() -> void:
	__a_unit_a_man()
	__field(here, 500, 30)
	__sells(home, 1000)
	__sells(__elsewhere(), 1000)
	var start := s.copy()
	var seat := s.land.seat_of(home)
	for held: bool in [false, true]:
		s = start.copy()
		var besieged: Array[String] = []
		if held:
			s.land.occupy(Occupation.make(seat, repo.resolve_realm("raider_realm"), repo.resolve_realm("player_realm"),
				"", "", "", s.absolute_day(), {}))
		else:
			besieged.append(seat)
		var stocks := [__stock(home), __stock(__elsewhere())]
		ArmyGear.settle_month(repo, s, besieged)
		assert_eq([stocks[0] - __stock(home), stocks[1] - __stock(__elsewhere())], [0, 500], "held %s" % held)


func test_the_mens_pay_is_not_spent_on_gear() -> void:
	__a_unit_a_man()
	__field(here, 1000, 30)
	__sells(home, 2000)
	s.realm.treasury = float(ArmyPay._due_at_close(repo, s))
	assert_gt(s.realm.treasury, 0.0, "premise: he has men to pay")
	var bill := int(s.realm.treasury)
	var stock := __stock(home)
	var out := ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq([int(s.realm.treasury), __stock(home)], [bill, stock], "nothing bought")
	assert_eq(s.force.regiments[here].training, 19)
	var short := __lines(out, "world.month.gear_short")
	assert_eq(short.size(), 1)
	assert_eq([short[0].metric, int(short[0].reason["params"]["goods_as_strategic_carts"])], [ArmyTraining.FIGURE, 1000])
	assert_lt(short[0].delta, 0.0)
	assert_eq(out.size(), 1)


func test_what_the_treasury_holds_over_the_pay_is_spent_and_no_more() -> void:
	__a_unit_a_man()
	__field(here, 1000, 30)
	__sells(home, 2000)
	var over := CrownTrade.cost(repo, s, "strategic", home, 400)
	s.realm.treasury = float(ArmyPay._due_at_close(repo, s) + over)
	var out := ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq(int(s.realm.treasury), ArmyPay._due_at_close(repo, s))
	assert_eq(int(__lines(out, "world.month.gear_bought")[0].reason["params"]["goods_as_strategic_carts"]), 400)
	assert_eq(int(__lines(out, "world.month.gear_short")[0].reason["params"]["goods_as_strategic_carts"]), 600)


## The pay is for the days lived, not for where the men stand: an army home on the month's last days is owed for
## its weeks abroad, and the same regiments are paid as when no gear is worn at all.
func test_an_army_home_at_the_months_end_keeps_its_pay() -> void:
	__field(here, 1000, 28)
	Regiment.edit_of(s, here).house_service.pay_days.crown_home = 2
	__sells(home, 2000)
	var pay := ArmyPay.settle_month(repo, s.copy()).crown
	assert_gt(pay, ArmyPay.month_bill(repo, s), "premise: the days abroad cost more than a month at home")
	s.realm.treasury = float(pay)
	var start := s.copy()
	for permille: float in [0.0, 1000.0]:
		s = start.copy()
		repo.balance["army_gear_permille"] = permille
		ArmyGear.settle_month(repo, s, __no_besieged())
		var paid := ArmyPay.settle_month(repo, s)
		assert_eq([paid.crown, paid.owed], [pay, 0], "gear worn %s permille" % permille)


func test_what_the_crown_owes_its_men_is_not_spent_on_gear() -> void:
	__a_unit_a_man()
	__field(here, 1000, 30)
	__sells(home, 2000)
	Regiment.edit_of(s, here).house_service.owed = 700
	var pay := ArmyPay.settle_month(repo, s.copy()).crown
	s.realm.treasury = float(pay + CrownTrade.cost(repo, s, "strategic", home, 400))
	var out := ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq(int(__lines(out, "world.month.gear_bought")[0].reason["params"]["goods_as_strategic_carts"]), 400)
	var paid := ArmyPay.settle_month(repo, s)
	assert_eq([paid.crown, paid.owed], [pay, 0])


func test_gold_set_aside_is_not_spent_on_gear() -> void:
	__a_unit_a_man()
	__field(here, 1000, 30)
	__sells(home, 2000)
	Purses.set_aside(s, "a test", 100000 - ArmyPay._due_at_close(repo, s))
	ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq(int(s.realm.treasury), 100000)


func test_no_drill_is_lost_under_the_floor() -> void:
	__a_unit_a_man()
	__field(here, 1000, 30)
	s.realm.treasury = 0.0
	var least := int(repo.bal("forage_training_floor"))
	Regiment.edit_of(s, here).training = least
	var out := ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq(s.force.regiments[here].training, least)
	assert_eq(__lines(out, "world.month.gear_short"), [], "nobody lost, so nothing says they did")
	assert_eq(ArmyGear.short_in(out), 0)
	__field(other, 3, 30)
	out = ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq(s.force.regiments[other].training, 19)
	assert_eq(__lines(out, "world.month.gear_short").size(), 1, "one regiment of them lost, though the mean hardly moves")
	assert_eq(ArmyGear.short_in(out), 1003)


## What is missing falls on the regiments by their part of the wear: one unit on the larger, a large want on both.
func test_what_is_short_falls_on_the_regiments_by_their_part() -> void:
	__a_unit_a_man()
	__field(here, 100, 30)
	__field(other, 300, 30)
	s.realm.treasury = 0.0
	s.realm.strategic = 399.0
	ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq([s.force.regiments[here].training, s.force.regiments[other].training], [20, 19])
	s.realm.strategic = 0.0
	ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq([s.force.regiments[here].training, s.force.regiments[other].training], [19, 18])


## The gold of goods that KEPT months of the food of the regiments `codes` come to.
func __food(codes: Array[String]) -> int:
	var units := 0
	for code: String in codes:
		units += ArmyStores.supply_use(repo, Units.row(repo, code, s), s)
	return TownStores.gold_of_units(repo, units * int(KEPT))


func __goods_of(out: Array[Change.OfMetric], key: String) -> int:
	var lines := __lines(out, key)
	return 0 if lines.is_empty() else int(lines[0].reason["params"]["goods_as_strategic_carts"])


func test_the_armys_food_is_never_taken_for_gear() -> void:
	__a_unit_a_man()
	repo.balance["army_gear_food_kept"] = KEPT
	__field(here, 1000, 30)
	var food := __food([here])
	assert_gt(food, 30, "premise: a year's food")
	s.realm.strategic = float(food - 20)
	s.realm.lord_strategic = 10.0
	__sells(home, 2000)
	var out := ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq([int(s.realm.strategic), int(s.realm.lord_strategic)], [food - 20, 10])
	assert_eq(__lines(out, "world.month.gear_stores"), [])
	assert_eq(__goods_of(out, "world.month.gear_bought"), 1000)


func test_what_lies_over_the_armys_food_goes_first() -> void:
	__a_unit_a_man()
	repo.balance["army_gear_food_kept"] = KEPT
	__field(here, 1000, 30)
	var food := __food([here])
	s.realm.strategic = 100.0
	s.realm.lord_strategic = float(food + 150)
	__sells(home, 2000)
	var out := ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq([int(s.realm.strategic), int(s.realm.lord_strategic)], [0, food],
		"the crown's first, then his own, and a year's food is left")
	assert_eq(__goods_of(out, "world.month.gear_bought"), 750)


## The crown's goods all lie in the besieged town, and his own lie elsewhere: none of the first is free to take.
func test_what_lies_in_a_besieged_town_is_neither_free_nor_taken() -> void:
	__a_unit_a_man()
	__field(here, 1000, 30)
	var town := s.land.seat_of(__elsewhere())
	var open := s.land.seat_of(home)
	SuiteData.no_stores(s)
	SuiteData.store_in(s, town, 4000, 1000)
	SuiteData.store_in(s, open, 0, 3000)
	TownStores.sync_metrics(repo, s)
	__sells(home, 2000)
	var besieged: Array[String] = [town]
	var out := ArmyGear.settle_month(repo, s, besieged)
	assert_eq([int(s.realm.strategic), int(s.realm.lord_strategic)], [400, 100])
	assert_eq(__lines(out, "world.month.gear_stores").map(func(line: Change.OfMetric) -> Array:
		return [line.metric, int(line.delta)]), [["lord_strategic", -300]])
	assert_eq(__goods_of(out, "world.month.gear_bought"), 700)


## A thousand men a month abroad with the game's own wear, a year and six months of their food kept from it and
## nothing for sale: the gold of goods that one month of their food comes to.
func __a_month_in_the_field_with_food_kept() -> int:
	repo.balance["army_gear_food_kept"] = KEPT
	repo.balance["army_gear_food_least"] = LEAST
	__field(here, 1000, 30)
	for code: String in __markets():
		__sells(code, 0)   # anew: the men's province has other people to keep its goods for
	var month := TownStores.gold_of_units(repo, ArmyStores.supply_use(repo, Units.row(repo, here, s), s))
	assert_between(ArmyGear._wanted(repo, s), 10, month * 3, "premise: a month's wear is some months of food at most")
	return month


## With nothing for sale, or no gold over the men's pay, the food is broken into before the men go without.
func test_with_none_to_be_bought_the_food_is_broken_into() -> void:
	var month := __a_month_in_the_field_with_food_kept()
	var wear := ArmyGear._wanted(repo, s)
	var start := s.copy()
	for gold: bool in [true, false]:
		s = start.copy()
		if not gold:
			__sells(home, 2000)
			s.realm.treasury = float(ArmyPay._due_at_close(repo, s))
		s.realm.strategic = float(month * 10)
		var stock := __stock(home)
		var out := ArmyGear.settle_month(repo, s, __no_besieged())
		var told := "nothing for sale" if gold else "no gold for it"
		assert_eq(int(s.realm.strategic), month * 10 - wear, told)
		assert_eq(s.force.regiments[here].training, 20, told + ": nobody goes without")
		assert_eq([__stock(home), __lines(out, "world.month.gear_bought"), __lines(out, "world.month.gear_short")],
			[stock, [], []], told)


## Down to six months of food and no further: what is missing then costs training, and nothing of a besieged town
## makes it up.
func test_the_last_months_of_food_are_never_taken_for_gear() -> void:
	var month := __a_month_in_the_field_with_food_kept()
	var town := s.land.seat_of(__elsewhere())
	SuiteData.no_stores(s)
	SuiteData.store_in(s, town, month * 100 * TownStores.units_per_gold(repo), 0)
	TownStores.sync_metrics(repo, s)
	var shut := int(s.realm.strategic)
	var besieged: Array[String] = [town]
	var start := s.copy()
	for gold: bool in [true, false]:
		s = start.copy()
		if not gold:
			__sells(home, 2000)
			s.realm.treasury = float(ArmyPay._due_at_close(repo, s))
		s.realm.lord_strategic = float(month * 6)
		var out := ArmyGear.settle_month(repo, s, besieged)
		var told := "nothing for sale" if gold else "no gold for it"
		assert_eq([int(s.realm.strategic), int(s.realm.lord_strategic)], [shut, month * 6], told + ": the food untouched")
		assert_eq(s.force.regiments[here].training, 19, told)
		assert_eq(__goods_of(out, "world.month.gear_short"), ArmyGear._wanted(repo, s), told)


func test_what_the_markets_sell_is_bought_before_the_food_is_touched() -> void:
	var month := __a_month_in_the_field_with_food_kept()
	__sells(home, 2000)
	s.realm.strategic = float(month * 10)
	var out := ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq(int(s.realm.strategic), month * 10)
	assert_eq(__goods_of(out, "world.month.gear_bought"), ArmyGear._wanted(repo, s))
	assert_eq(__lines(out, "world.month.gear_stores"), [])


## What a store gives over the year's food and what it gives of it afterwards are one line.
func test_a_store_has_one_line_for_both_its_takings() -> void:
	var month := __a_month_in_the_field_with_food_kept()
	var wear := ArmyGear._wanted(repo, s)
	s.realm.strategic = float(month * int(KEPT) + 10)
	var out := ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq(__lines(out, "world.month.gear_stores").map(func(line: Change.OfMetric) -> Array:
		return [line.metric, int(line.delta)]), [["strategic", -wear]])


## A month with the army abroad and no store to draw on: what MonthAhead says of the purses is what the month does,
## the gear bought in it.
func test_the_forecast_and_the_month_agree() -> void:
	var reign := __abroad_reign(100000.0)
	var report := __forecast_and_month(reign)
	assert_eq(__lines(report.metric_deltas, "world.month.gear_bought").size(), 1, "premise: the month bought gear")


## The same with little over the men's pay: less gear is bought than a full treasury buys, the men are paid, and the
## Marshal's report of the month says what was missing.
func test_the_forecast_and_the_month_agree_when_gear_goes_short() -> void:
	var rich := __abroad_reign(100000.0)
	var spent := __forecast_and_month(rich)
	var gear := -int(__lines(spent.metric_deltas, "world.month.gear_bought")[0].delta)
	@warning_ignore("integer_division")  # half of the gear's gold
	var reign := __abroad_reign(100000.0 - rich.realm.treasury - gear / 2)
	var report := __forecast_and_month(reign)
	var bought := __lines(report.metric_deltas, "world.month.gear_bought")
	assert_eq(bought.size(), 1, "premise: some was bought")
	assert_lt(-int(bought[0].delta), gear, "premise: the gold ran out before the markets did")
	assert_eq(__lines(report.metric_deltas, "world.month.gear_short").size(), 1, "premise: some went short")
	var owed := 0
	for code: String in reign.force.regiments:
		owed += reign.force.regiments[code].house_service.owed
	assert_eq(owed, 0, "the men's pay was kept back")
	var letters := reign.post.missives.filter(func(m: Missive) -> bool: return m.kind == "supply_month")
	var said: Array = (letters.back() as Missive).facts.filter(func(f: Missive.Fact) -> bool: return f.key.begins_with("needs_")) \
		.map(func(f: Missive.Fact) -> String: return Words.fact_line(NameAnswers._of(repo, reign), f))
	assert_string_contains(" ".join(said), "gear")


## Stores under a year of the army's food: the month buys all the gear and leaves them.
func test_the_forecast_and_the_month_agree_with_stores_kept_as_food() -> void:
	repo.balance["army_gear_food_kept"] = 1000.0   # more food than any stores of this reign
	var reign := __abroad_reign(100000.0)
	__stores(reign, TownStores.depot(repo, reign), 2000, 1000)
	var report := __forecast_and_month(reign)
	assert_eq(__lines(report.metric_deltas, "world.month.gear_stores"), [], "the food is left")
	assert_eq(__lines(report.metric_deltas, "world.month.gear_bought").size(), 1)


## Stores over it: what is over goes first, and the rest is bought.
func test_the_forecast_and_the_month_agree_when_the_surplus_goes_first() -> void:
	repo.balance["army_gear_food_kept"] = KEPT
	var reign := __abroad_reign(100000.0)
	var food := 0
	for code: String in ArmyTraining.under_orders(repo, reign):
		food += ArmyStores.supply_use(repo, Units.row(repo, code, reign), reign)
	food = TownStores.gold_of_units(repo, food * int(KEPT))
	repo.balance["army_gear_permille"] = 100.0   # no more than the stores' surplus and the markets make good
	__stores(reign, TownStores.depot(repo, reign), (food + 100) * TownStores.units_per_gold(repo), 0)
	var report := __forecast_and_month(reign)
	var taken := 0
	for line: Change.OfMetric in __lines(report.metric_deltas, "world.month.gear_stores"):
		taken -= int(line.delta)
	assert_gte(taken, 100, "what lay over the food")
	assert_eq(int(reign.realm.strategic) + int(reign.realm.lord_strategic), food, "and the food is left")
	assert_eq(__lines(report.metric_deltas, "world.month.gear_bought").size(), 1, "premise: the rest was bought")


## Nothing for sale and the stores all food: it is broken into, in the forecast as in the month.
func test_the_forecast_and_the_month_agree_when_the_food_is_broken_into() -> void:
	repo.balance["army_gear_food_kept"] = 1000.0
	repo.balance["army_gear_food_least"] = 1.0
	var reign := __abroad_reign(100000.0)
	repo.balance["army_gear_permille"] = 100.0
	for code: String in reign.market.provinces.keys():
		reign.market.market_to_write(code).strategic.stock = 0
	__stores(reign, TownStores.depot(repo, reign), 60000, 0)
	var report := __forecast_and_month(reign)
	assert_eq(__lines(report.metric_deltas, "world.month.gear_stores").size(), 1, "premise: the food was broken into")
	assert_eq(__lines(report.metric_deltas, "world.month.gear_short"), [], "and nobody went without")


## The raiders lie before a town full of goods on the month's last day: it keeps every unit while the army abroad
## has its gear made good.
func test_the_forecast_and_the_month_agree_with_a_town_besieged() -> void:
	var reign := __abroad_reign(100000.0)
	var town := ""   # the seat with the most goods a month but the depot: its besiegers let them in
	var inflow := TownStores._month_inflow(repo, reign)
	for code: String in inflow:
		if code != TownStores.depot(repo, reign) and reign.land.seat_of(reign.land.province_of_town(code)) == code \
				and (town == "" or inflow[code].crown + inflow[code].lord > inflow[town].crown + inflow[town].lord):
			town = code
	assert_gt(inflow[town].crown + inflow[town].lord, 10, "premise: its month is worth telling apart")
	__stores(reign, town, 60000, 40000)
	__stores(reign, TownStores.depot(repo, reign), 300, 200)
	var guard := ArmyTraining.under_orders(repo, reign)[0]   # an empty town would open its gates at once
	Play.place(repo, reign, guard, Play.town_m(repo, town), ArmySystem.ORDER_GARRISON)
	Regiment.edit_of(reign, guard).stance = "hold"
	var eats := ArmyStores.supply_use(repo, Units.row(repo, guard, reign), reign)
	ArmyStores.set_supplies(Regiment.edit_of(reign, guard), ArmyStores.max_units(repo, eats))
	reign.day = Calendar.DAYS_PER_TICK - 1
	Play.storm_rest(repo, 100)   # it is not stormed and not offered terms: it is only shut in
	Play.no_terms(repo)
	for role: String in repo.ai_doctrines:   # every man to the ladders and none to the ways: its goods still come in
		for tactic: String in AiDoctrine.SIEGE_TACTICS:
			repo.ai_doctrines[role].siege_shares[tactic] = 1000 if tactic == "ladders" else 0
	__besiege(reign, town)
	reign.court.close_event()   # a day of the siege, after which the enemy's war is known to every page
	assert_eq(TickEngine.new(repo).resolve_day(reign).status, Progress.COMPLETE)
	assert_gt(int(SiegeBlockade.open_shares(repo, reign).get(town, 0)), 0, "premise: a way is open")
	var report := __forecast_and_month(reign)
	assert_true(TownPasses.is_besieged(repo, reign, town), "premise: still besieged")
	var held := TownStores.stock_of(reign, town)
	assert_gte(held.crown, 60000 - eats, "the crown's, but for what its guard ate")
	assert_gte(held.lord, 40000, "his own")
	assert_eq(__lines(report.metric_deltas, "world.month.gear_bought").size(), 1, "premise: the month bought gear")


func __stores(reign: GameState, town: String, crown: int, lord: int) -> void:
	SuiteData.store_in(reign, town, crown, lord)
	TownStores.sync_metrics(repo, reign)


## The raiders' main host in siege before `town`.
func __besiege(of: GameState, town: String) -> void:
	var at := Play.town_m(repo, town)
	var host := Play.host(repo, "main")
	for regiment: String in EnemyHost.regiments_of(of, host):
		Play.place(repo, of, regiment, at, ArmySystem.ORDER_GARRISON)
	HostIntent.turn(repo, of, host, EnemyHost.MODE_SIEGE, "test")
	of.force.host_to_write(host).aim(EnemyHost.KIND_TOWN, town)
	EnemyHostMarch.ensure_deployments(repo, of)
	SiegeOpening.ensure_for(repo, of, host)
	assert_true(TownPasses.is_besieged(repo, of, town), "premise: besieged")


## A reign a month in, its levy summoned and all of it standing abroad, with `treasury` gold and no goods anywhere.
func __abroad_reign(treasury: float) -> GameState:
	repo.balance["army_gear_permille"] = 3000.0
	var reign := SuiteData.campaign(repo, 42)
	TickEngine.new(repo).advance(reign)
	SuiteData.summoned(repo, reign)
	var abroad := ""
	for province: String in repo.provinces:
		if reign.land.realm_of(province) == repo.resolve_realm("neighbor_realm") and not reign.land.manors_of(province).is_empty():
			abroad = province
			break
	var cell := int(reign.land.manors_of(abroad)[0])
	var at := MapCoords.pack_to_metres(repo, MapCoords.cell_center(repo, repo.cells[cell]))
	for code: String in ArmyTraining.under_orders(repo, reign):
		var entry := Regiment.edit_of(reign, code)
		entry.x_m = at.x
		entry.y_m = at.y
		entry.camp_town = ""
		entry.order = ArmySystem.ORDER_GARRISON
	for town: String in TownStores.realm_towns(repo, reign):
		for pool: String in TownStock.POOLS:
			reign.land.stock_to_fill(town).put(pool, 0)
	reign.realm.strategic = 0.0
	reign.realm.lord_strategic = 0.0
	reign.realm.treasury = treasury
	return reign


## Plays `reign` to the month's end, asking MonthAhead of the purses on the first and last day still to come, and
## holds what it says against what the month did.
func __forecast_and_month(reign: GameState) -> TickReport:
	var engine := TickEngine.new(repo)
	var said: Dictionary[int, MonthAhead] = {}
	var report: TickReport = null
	var asked := 2 if reign.day == 1 else 1
	while report == null:
		reign.court.close_event()
		if reign.day in [1, 30]:
			said[reign.day] = MonthAhead._of(repo, reign)
		var out := engine.resolve_day(reign)
		assert_eq(out.status, Progress.COMPLETE)
		if out.status != Progress.COMPLETE:
			return TickReport.new()
		report = out.report
	assert_eq(said.size(), asked)
	for day: int in said:
		for purse: String in ["treasury", "strategic", "lord_strategic"]:
			var did := roundi(report.purses[purse].gained()) if report.purses.has(purse) else 0
			assert_eq(said[day].brings[purse], did, "%s, asked on day %d" % [purse, day])
	return report
