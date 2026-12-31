extends GutTest
## ArmyGear (GAME_RULES.md, "Worn gear"): what a month in the field wears out, whose stores make it good, what is
## bought on the provinces' markets and with what gold, and what going without costs.

const SuiteData := preload("res://tests/suite_data.gd")
const ME := CrownTrade.REALM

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
	assert_eq(ArmyGear.wanted(repo, s), 30)
	Regiment.edit_of(s, here).house_service.pay_days.crown_field = 15
	assert_eq(ArmyGear.wanted(repo, s), 15, "half a month")
	Regiment.edit_of(s, here).house_service.pay_days.crown_field = 0
	Regiment.edit_of(s, here).house_service.pay_days.crown_home = 30
	assert_eq(ArmyGear.wanted(repo, s), 0, "at home nothing is worn")


func test_the_army_is_rounded_down_once() -> void:
	__field(here, 333, 30)
	__field(other, 333, 30)
	assert_eq(ArmyGear.wanted(repo, s), 19, "666 men: 19.98, not 9 and 9")


func test_a_houses_men_count_while_they_serve_the_king() -> void:
	__field(serves, 1000, 0)
	Regiment.edit_of(s, serves).house_service.pay_days.house_field = 30
	assert_eq(ArmyGear.wanted(repo, s), 0, "not his to equip")
	Regiment.edit_of(s, serves).house_service.service = Regiment.Service.new(s.absolute_day())
	assert_eq(ArmyGear.wanted(repo, s), 30)


func test_a_foreign_host_wears_nothing_of_ours() -> void:
	assert_false(s.force.foes.is_empty(), "premise: there are foes")
	for code: String in s.force.foes:
		var entry := Regiment.edit_of(s, code)
		entry.house_service.pay_days = Regiment.PayDays.new()
		entry.house_service.pay_days.crown_field = 30
	assert_eq(ArmyGear.wanted(repo, s), 0)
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
	assert_eq([MarketCauses.units(s.market.provinces[home].strategic, "army"),
		MarketCauses.units(s.market.provinces[__elsewhere()].strategic, "army")], [-300, -200])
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
	assert_string_contains(Words.text(NameAnswers.of(repo, s), bought[0].reason), "6.2 carts")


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
	s.realm.treasury = float(ArmyPay.month_bill(repo, s))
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
	s.realm.treasury = float(ArmyPay.month_bill(repo, s) + over)
	var out := ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq(int(s.realm.treasury), ArmyPay.month_bill(repo, s))
	assert_eq(int(__lines(out, "world.month.gear_bought")[0].reason["params"]["goods_as_strategic_carts"]), 400)
	assert_eq(int(__lines(out, "world.month.gear_short")[0].reason["params"]["goods_as_strategic_carts"]), 600)


func test_gold_set_aside_is_not_spent_on_gear() -> void:
	__a_unit_a_man()
	__field(here, 1000, 30)
	__sells(home, 2000)
	Purses.set_aside(s, "a test", 100000 - ArmyPay.month_bill(repo, s))
	ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq(int(s.realm.treasury), 100000)


func test_no_drill_is_lost_under_the_floor() -> void:
	__a_unit_a_man()
	__field(here, 1000, 30)
	s.realm.treasury = 0.0
	var least := int(repo.bal("forage_training_floor"))
	Regiment.edit_of(s, here).training = least
	ArmyGear.settle_month(repo, s, __no_besieged())
	assert_eq(s.force.regiments[here].training, least)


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


## A month with the army abroad and no store to draw on: what MonthAhead says of the purses is what the month does,
## the gear bought in it.
func test_the_forecast_and_the_month_agree() -> void:
	repo.balance["army_gear_permille"] = 3000.0
	var reign := SuiteData.campaign(repo, 42)
	var engine := TickEngine.new(repo)
	engine.advance(reign)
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
	reign.realm.treasury = 100000.0
	var said: Dictionary[int, MonthAhead] = {}
	var report: TickReport = null
	while report == null:
		reign.court.close_event()
		if reign.day in [1, 30]:
			said[reign.day] = MonthAhead.of(repo, reign)
		var out := engine.resolve_day(reign)
		assert_eq(out.status, Progress.COMPLETE)
		if out.status != Progress.COMPLETE:
			return
		report = out.report
	assert_eq(__lines(report.metric_deltas, "world.month.gear_bought").size(), 1, "premise: the month bought gear")
	assert_eq(said.size(), 2)
	for day: int in said:
		for purse: String in ["treasury", "strategic", "lord_strategic"]:
			var did := roundi(report.purses[purse].gained()) if report.purses.has(purse) else 0
			assert_eq(said[day].brings[purse], did, "%s, asked on day %d" % [purse, day])
