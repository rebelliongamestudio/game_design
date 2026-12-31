extends GutTest
## The working hands of a province (MarketHands, data/economy/balance.csv market_hands_*): which way the two prices
## ask them, what they turn of what comes on the market, and the month that does both; and a full market
## (market_full_cover), which brings no more of its own than it eats. Hands are per mille of those at rest.

const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository
var state: GameState


func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 44)
	ProvinceMarkets.open_reign(repo, state)


func __provinces() -> Array[String]:
	var out := state.land.provinces_of(repo.resolve_realm("player_realm"))
	out.sort()
	return out


## The province of the realm with the most strategic goods in its rent, of those with civil goods in it too.
func __province() -> String:
	var out := ""
	var most := 0
	for code: String in __provinces():
		var rent := RealmEconomy.realm_province(repo, state, code)
		if rent.civil > 0 and rent.strategic > most:
			out = code
			most = rent.strategic
	assert_ne(out, "", "a province of the realm has rent of both pools")
	return out


func __need(code: String, pool: String) -> int:
	return ProvinceMarkets.need_of(repo, state, code, pool)


## What the province's rent brings on its market with the hands at rest.
func __at_rest(code: String, pool: String) -> int:
	return RealmEconomy.realm_province(repo, state, code).of(pool) * int(repo.bal("market_share_%s" % pool)) / 1000


## Has the province `code` hold `cover` per mille of its month's need of each pool.
func __hold(code: String, cover: int) -> void:
	for pool: String in GoodWorth.POOLS:
		state.market.market_to_write(code).shelf(pool).stock = __need(code, pool) * cover / 1000


## The month with the roads of `code` cut.
func __settle_cut_off(code: String) -> ProvinceMarkets.Month:
	var besieged: Array[String] = [state.land.seat_of(code)]
	return ProvinceMarkets.settle_month(repo, state, besieged)[code]


func test_equal_prices_ask_for_todays_hands() -> void:
	assert_eq(MarketHands.asked(repo, 1300, 1300), 1000)


func test_hands_go_where_more_is_earned_and_no_further_than_the_benches() -> void:
	assert_eq(MarketHands.asked(repo, 1000, 1250), 1250)
	assert_eq(MarketHands.asked(repo, 1000, 2000), 1500)
	assert_eq(MarketHands.asked(repo, 1600, 900), 600)
	assert_eq(MarketHands.next(repo, 1000, 1250), 1050)
	assert_eq(MarketHands.next(repo, 1000, 600), 950)
	assert_eq(MarketHands.next(repo, 1000, 1020), 1020)


func test_arms_take_bread_with_them() -> void:
	assert_eq(MarketHands.shifted(repo, 4000, 250, 1000), Vector2i(4000, 250))
	assert_eq(MarketHands.shifted(repo, 4000, 250, 1200), Vector2i(3500, 300))
	assert_eq(MarketHands.shifted(repo, 4000, 250, 800), Vector2i(4500, 200))
	assert_eq(MarketHands.shifted(repo, 1000, 500, 1500), Vector2i(700, 750))   # held at the reach
	assert_eq(MarketHands.shifted(repo, 1000, 500, 600), Vector2i(1300, 300))
	assert_eq(MarketHands.shifted(repo, 1000, 0, 1500), Vector2i(1000, 0))


func test_a_market_opens_with_its_hands_at_rest() -> void:
	for code: String in __provinces():
		assert_eq(state.market.provinces[code].hands, 1000, code)


func test_a_month_brings_what_the_hands_turn() -> void:
	var code := __province()
	state.market.market_to_write(code).hands = 1200
	var rest_civil := __at_rest(code, "civil")
	var rest_strategic := __at_rest(code, "strategic")
	var month := __settle_cut_off(code)
	assert_eq([month.rest["civil"], month.rest["strategic"]], [rest_civil, rest_strategic])
	var comes := MarketHands.shifted(repo, rest_civil, rest_strategic, 1200)
	assert_eq(Vector2i(month.made["civil"], month.made["strategic"]), comes)
	assert_gt(comes.y, rest_strategic, "more arms")
	assert_lt(comes.x, rest_civil, "and less bread")


func test_the_hands_step_at_the_month_s_end_from_the_new_prices() -> void:
	var code := __province()
	state.market.market_to_write(code).strategic.price = 1600
	state.market.market_to_write(code).strategic.stock = 0
	var month := __settle_cut_off(code)
	for pool: String in GoodWorth.POOLS:
		assert_eq(month.made[pool], month.rest[pool], "%s came by the hands as the month began" % pool)
	var market := state.market.provinces[code]
	var asked := MarketHands.asked(repo, market.civil.price, market.strategic.price)
	assert_gt(asked, 1000 + int(repo.bal("market_hands_step")), "the arms are dear")
	assert_eq(market.hands, MarketHands.next(repo, 1000, asked))


func test_a_full_market_brings_no_more_than_it_eats() -> void:
	for pool: String in GoodWorth.POOLS:   # so much of the rent that more comes than is needed
		repo.balance["market_share_%s" % pool] = 100.0 * repo.bal("market_share_%s" % pool)
	var code := __province()
	for cover: int in [7000, int(repo.bal("market_full_cover"))]:
		__hold(code, cover)
		for pool: String in GoodWorth.POOLS:   # to the unit, where the need does not divide
			var shelf := state.market.market_to_write(code).shelf(pool)
			shelf.stock = (__need(code, pool) * cover + 999) / 1000
		var month := __settle_cut_off(code)
		for pool: String in GoodWorth.POOLS:
			assert_gt(month.rest[pool], __need(code, pool), "%s: the rent brings more than is needed" % pool)
			assert_eq(month.made[pool], __need(code, pool), "%s at %d" % [pool, cover])
	__hold(code, int(repo.bal("market_full_cover")) - 100)
	var month := __settle_cut_off(code)
	for pool: String in GoodWorth.POOLS:
		assert_eq(month.made[pool], month.rest[pool], "%s: a market with room takes it all" % pool)


func test_a_full_market_takes_what_is_less_than_its_need() -> void:
	for pool: String in GoodWorth.POOLS:   # a tenth of the rent
		repo.balance["market_share_%s" % pool] = repo.bal("market_share_%s" % pool) / 10.0
	var code := __province()
	__hold(code, 7000)
	var month := __settle_cut_off(code)
	for pool: String in GoodWorth.POOLS:
		assert_lt(month.rest[pool], __need(code, pool), pool)
		assert_eq(month.made[pool], month.rest[pool], pool)
