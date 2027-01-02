extends GutTest
## The markets of the provinces in a reign (ProvinceMarkets, run by CampaignFactory and by the month) and what the
## kernel answers about them (`kernel.market`, MarketAnswers).

const SuiteData := preload("res://tests/suite_data.gd")
const RunDir := preload("res://tests/run_dir.gd")
const Play := preload("res://tests/invasion_play.gd")

var k: Kernel


func before_each() -> void:
	k = __kernel(SuiteData.repo())
	__ask(k, &"start_campaign", [44])


## DEV MODE is a static: one test's switch must not outlive it.
func after_each() -> void:
	DevMode.on = false


func __kernel(repo: DataRepository) -> Kernel:
	var out := Kernel.new(repo)
	out.campaign_maker = SuiteData.campaign
	return out


func __ask(on: Kernel, kind: StringName, args: Array = []) -> Variant:
	var id := on.post(kind, args)
	on.step()
	for out in on.drain_outbox():
		if out.id == id:
			return out.reply
	return null


func __provinces() -> Array[String]:
	var out := k.state.land.provinces_of(k.data.resolve_realm("player_realm"))
	out.sort()
	return out


func __need(code: String, pool: String) -> int:
	return MarketPrice._need(k.data, RealmEconomy.people_of(k.data, k.state, code), pool)


## Every market's stocks and prices, by province code.
func __markets(on: Kernel) -> Dictionary:
	var out := {}
	for code: String in on.state.market.provinces:
		var market: ProvinceMarket = on.state.market.provinces[code]
		out[code] = [market.civil.stock, market.strategic.stock, market.civil.price, market.strategic.price]
	return out


func test_a_new_reign_has_the_markets_as_they_open() -> void:
	var codes := __provinces()
	assert_gt(codes.size(), 1)
	assert_eq(k.market.provinces(), codes)
	for code: String in codes:
		for pool: String in GoodWorth.POOLS:
			var market := k.state.market.provinces[code]
			assert_gt(__need(code, pool), 0, "%s %s" % [code, pool])
			assert_eq(market.shelf(pool).stock, __need(code, pool) * int(k.data.bal("market_open_cover")) / 1000, "%s %s" % [code, pool])
			assert_eq(market.shelf(pool).price, ProvinceMarket.BASE_PRICE, "%s %s" % [code, pool])
			assert_eq(k.market.cover(code, pool), int(k.data.bal("market_open_cover")), "%s %s" % [code, pool])


func test_a_month_played_moves_the_markets() -> void:
	var before := __markets(k)
	__ask(k, &"next_tick")
	assert_eq(__markets(k).keys(), before.keys())
	assert_ne(__markets(k), before)


func test_a_cart_fetches_the_base_price_at_the_market_s_price() -> void:
	var code := __provinces()[0]
	# the price, per mille of the base price -> gold for a cart of civil goods, of strategic goods; half a gold goes up
	for asked: Array in [[1000, 20, 80], [1450, 29, 116], [1025, 21, 82], [1024, 20, 82]]:
		__ask(k, &"fixture", [func(s: GameState) -> void:
			for pool: String in GoodWorth.POOLS:
				s.market.market_to_write(code).shelf(pool).price = asked[0]])
		assert_eq([k.market.gold_a_cart(code, "civil"), k.market.gold_a_cart(code, "strategic")], [asked[1], asked[2]], str(asked[0]))


func test_a_cover_is_what_lies_there_against_the_month_s_need() -> void:
	var code := __provinces()[0]
	__ask(k, &"fixture", [func(s: GameState) -> void: s.market.market_to_write(code).shelf("civil").stock = __need(code, "civil") * 2])
	assert_eq(k.market.cover(code, "civil"), 2000)


func test_the_realm_s_cover_is_all_its_stock_over_all_its_need() -> void:
	for pool: String in GoodWorth.POOLS:
		var stock := 0
		var need := 0
		for code: String in __provinces():
			stock += k.state.market.provinces[code].shelf(pool).stock
			need += ProvinceMarkets.need_of(k.data, k.state, code, pool)
		@warning_ignore("integer_division")  # whole per mille
		assert_eq(k.market.cover("", pool), stock * 1000 / need, pool)


func test_a_province_without_a_market_answers_nothing() -> void:
	var abroad := k.state.land.provinces_of(k.data.resolve_realm("neighbor_realm"))[0]
	assert_does_not_have(k.market.provinces(), abroad)
	for code: String in [abroad, "nowhere"]:
		for pool: String in GoodWorth.POOLS:
			assert_eq([k.market.cover(code, pool), k.market.gold_a_cart(code, pool)], [0, 0], "%s %s" % [code, pool])


func test_the_base_price_of_a_cart_is_its_units_worth() -> void:
	for pool: String in GoodWorth.POOLS:
		assert_eq(k.market.base_gold(pool), GoodsFigure.units_a_cart(pool, k.data), pool)
		__ask(k, &"fixture", [func(s: GameState) -> void:
			for code: String in s.market.provinces.keys():
				s.market.market_to_write(code).shelf(pool).price = ProvinceMarket.BASE_PRICE])
		assert_eq(k.market.gold_a_cart("", pool), k.market.base_gold(pool), pool)


func test_a_cover_is_worded_in_months_to_one_decimal() -> void:
	assert_eq(GoodsFigure.months_of_cover(2300), "2.3")
	assert_eq(GoodsFigure.months_of_cover(0), "0.0")
	assert_eq(GoodsFigure.months_of_cover(12000), "12.0")


## A province the crown has lost keeps its market till the month's turn: nobody is answered it from the day it goes.
func test_a_province_lost_is_answered_no_more() -> void:
	var code := __provinces()[0]
	var other := k.data.resolve_realm("neighbor_realm")
	__ask(k, &"fixture", [func(s: GameState) -> void: MapOwnership.set_owner(k.data, s, code, other, "a test conquest")])
	assert_true(k.state.market.provinces.has(code), "premise: its market still stands")
	assert_eq(k.market.provinces(), __provinces())
	assert_does_not_have(k.market.provinces(), code)
	for pool: String in GoodWorth.POOLS:
		assert_eq(k.market.levers(code, pool).size(), 0, pool)


func test_a_realm_with_no_market_has_no_levers() -> void:
	__ask(k, &"fixture", [func(s: GameState) -> void:
		for code: String in s.market.provinces.keys():
			s.market.close(code)])
	assert_eq(k.market.provinces(), [] as Array[String])
	for pool: String in GoodWorth.POOLS:
		assert_eq(k.market.levers("", pool).size(), 0, pool)


func test_the_trend_is_today_s_price_less_that_of_a_month_ago() -> void:
	var codes := __provinces()
	__ask(k, &"fixture", [func(s: GameState) -> void:
		for code: String in s.market.provinces.keys():
			var shelf := s.market.market_to_write(code).shelf("civil")
			shelf.before = 1000
			shelf.price = 1500 if code == codes[0] else 1250])
	assert_eq(k.market.trend(codes[0], "civil"), 10, "from 20 gold a cart to 30")
	assert_eq(k.market.trend(codes[1], "civil"), 5)
	assert_eq(k.market.trend("", "civil"), k.market.gold_a_cart("", "civil") - 20, "the realm, weighed alike both times")
	assert_between(k.market.trend("", "civil"), 5, 10)
	assert_eq(k.market.trend("nowhere", "civil"), 0)


func test_why_a_price_is_what_it_is() -> void:
	__ask(k, &"next_tick")
	for code: String in ["", __provinces()[0]]:
		var lines := k.market.why(code, "civil")
		assert_gt(lines.size(), 0)
		var sum := 0
		for line: MarketCauses.Line in lines:
			sum += line.gold
		assert_eq(sum, k.market.gold_a_cart(code, "civil") - 20, "%s: the lines make up the price" % code)


## A seat the crown's own siege record stands before: nothing comes on any market here, so that an empty one
## stays empty while its roads are closed and fills while they are open.
func test_a_besieged_seat_s_roads_are_closed_through_the_month() -> void:
	var repo := SuiteData.repo()
	for pool: String in GoodWorth.POOLS:
		repo.balance["market_share_%s" % pool] = 0.0
	for besieged: bool in [true, false]:
		k = __kernel(repo)
		__ask(k, &"start_campaign", [44])
		var codes := __provinces()
		var realm := k.data.resolve_realm("player_realm")
		var touching := MapManors.province_neighbours(k.data)
		var code: String = codes.filter(func(c: String) -> bool: return k.state.land.seat_of(c) != "" \
			and __need(c, "civil") > 0 and (touching.get(c, []) as Array).any(func(o: String) -> bool: return o in codes))[0]
		var seat := k.state.land.seat_of(code)
		var unit: String = Play.land_regiments(k.data, 200)[0]
		__ask(k, &"fixture", [func(s: GameState) -> void:
			for other: String in codes:
				for pool: String in GoodWorth.POOLS:
					s.market.market_to_write(other).shelf(pool).stock = 0 if other == code else __need(other, pool) * 12
			if besieged:
				Play.place(k.data, s, unit, Play.town_m(k.data, seat), ArmySystem.ORDER_GARRISON)
				var siege := Siege.new()
				siege.town = seat
				siege.attacker = realm
				siege.units.assign([unit])
				s.siege.put("s", siege)])
		assert_eq(TownPasses.is_besieged(k.data, k.state, seat), besieged)
		__ask(k, &"next_tick")
		for pool: String in GoodWorth.POOLS:
			var stock := k.state.market.provinces[code].shelf(pool).stock
			if besieged:
				assert_eq(stock, 0, "%s: nothing reaches a besieged seat" % pool)
			else:
				assert_gt(stock, 0, pool)


func test_a_reign_loaded_inside_a_month_goes_on_to_the_same_markets() -> void:
	__ask(k, &"next_tick")
	while k.state.day < 17:
		var reply: DayReply = __ask(k, &"advance_day")
		assert_eq(reply.status, Progress.COMPLETE)
		if reply.status != Progress.COMPLETE:
			return
	var path := RunDir.dir("market_answers").path_join("day17.json")
	assert_true(__ask(k, &"save_campaign", [path]))
	var loaded := __kernel(SuiteData.repo())
	assert_eq(__ask(loaded, &"load_campaign", [path]), Kernel.Result.OK)
	var saved_at := __markets(k)
	var to := k.state.tick + 2
	DevMode.on = true
	for on: Kernel in [k, loaded]:
		while on.state.tick < to:
			var run: Answer = __ask(on, &"dev_run_on", [to])
			assert_true(run.is_ok(), str(run.error))
			if not run.is_ok():
				return
	assert_ne(__markets(k), saved_at, "the markets moved")
	assert_eq(__markets(loaded), __markets(k))
	assert_eq(loaded.state.market.fingerprints(), k.state.market.fingerprints())
	assert_eq(SaveLoad._state_hash(loaded.state), SaveLoad._state_hash(k.state), "the whole of the reign, as a save has it")
