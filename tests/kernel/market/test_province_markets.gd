extends GutTest
## The month of the provinces' markets (ProvinceMarkets): which provinces have one, what comes on it, what is
## eaten of it and where its price goes. A province whose own seat is handed in as besieged has its roads cut: what
## it has is what it makes.

const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository
var state: GameState


func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 44)


func __provinces() -> Array[String]:
	var out := state.land.provinces_of(repo.resolve_realm("player_realm"))
	out.sort()
	return out


## A province of the realm whose rent has goods of both pools.
func __province() -> String:
	for code: String in __provinces():
		var rent := RealmEconomy.realm_province(repo, state, code)
		if rent.civil > 0 and rent.strategic > 0:
			return code
	fail_test("no province of the realm has rent of both pools")
	return ""


func __need(code: String, pool: String) -> int:
	return MarketPrice.need(repo, RealmEconomy.people_of(repo, state, code), pool)


## The units that last `cover` per mille of a month against a month's need of `need`.
func __stock_for(need: int, cover: int) -> int:
	return need * cover / 1000


## The month with the roads of `code` cut.
func __settle_cut_off(code: String) -> ProvinceMarkets.Month:
	var besieged: Array[String] = [state.land.seat_of(code)]
	return ProvinceMarkets.settle_month(repo, state, besieged)[code]


func test_every_province_of_the_realm_opens_with_the_opening_months() -> void:
	ProvinceMarkets.open_reign(repo, state)
	var codes := __provinces()
	assert_gt(codes.size(), 1, "the realm has provinces")
	assert_eq(Array(state.market.provinces.keys()), Array(codes))
	for code: String in codes:
		var market := state.market.provinces[code]
		assert_gt(__need(code, "civil"), 0, code)
		for pool: String in GoodWorth.POOLS:
			var stock := __stock_for(__need(code, pool), int(repo.bal("market_open_cover")))
			assert_eq(market.stock(pool), stock, "%s %s" % [code, pool])
			assert_eq(market.price(pool), 1000, "%s %s" % [code, pool])


func test_a_month_makes_and_eats() -> void:
	ProvinceMarkets.open_reign(repo, state)
	var code := __province()
	var rent := RealmEconomy.realm_province(repo, state, code)
	var month := __settle_cut_off(code)
	for pool: String in GoodWorth.POOLS:
		var need := __need(code, pool)
		var made := rent.of(pool) * int(repo.bal("market_share_%s" % pool)) / 1000
		assert_gt(made, 0, pool)
		assert_eq(month.made[pool], made, pool)
		assert_eq(month.eaten[pool], need, pool)   # at the base price
		assert_eq(month.short[pool], 0, pool)
		assert_eq([month.came[pool], month.went[pool]], [0, 0], pool)
		var opened := __stock_for(need, int(repo.bal("market_open_cover")))
		assert_eq(state.market.provinces[code].stock(pool), opened + made - need, pool)


func test_what_is_eaten_goes_by_the_price_of_the_month_past() -> void:
	ProvinceMarkets.open_reign(repo, state)
	var code := __province()
	state.market.market_to_write(code).set_price("civil", 2000)
	var month := __settle_cut_off(code)
	assert_eq(month.eaten["civil"], MarketPrice.eaten(repo, __need(code, "civil"), 2000))
	assert_lt(month.eaten["civil"], __need(code, "civil"))
	assert_eq(month.eaten["strategic"], __need(code, "strategic"))


func test_each_price_takes_its_step_from_the_stock_as_it_stands() -> void:
	ProvinceMarkets.open_reign(repo, state)
	var code := __province()
	for pool: String in GoodWorth.POOLS:   # far more than the normal cover
		state.market.market_to_write(code).set_stock(pool, __need(code, pool) * 100)
	__settle_cut_off(code)
	var market := state.market.provinces[code]
	for pool: String in GoodWorth.POOLS:
		var asked := MarketPrice.asked(repo, MarketPrice.cover(repo, market.stock(pool), __need(code, pool)))
		assert_ne(asked, 1000, "%s: the stock left asks another price" % pool)
		assert_eq(market.price(pool), MarketPrice.next(repo, 1000, asked), pool)


func test_an_empty_market_is_short_and_never_below_nothing() -> void:
	repo.balance["market_share_civil"] = 0.0   # nothing comes on the market
	repo.balance["market_share_strategic"] = 0.0
	ProvinceMarkets.open_reign(repo, state)
	var code := __province()
	for pool: String in GoodWorth.POOLS:
		state.market.market_to_write(code).set_stock(pool, 0)
	var month := __settle_cut_off(code)
	for pool: String in GoodWorth.POOLS:
		assert_eq(month.made[pool], 0, pool)
		assert_eq(month.eaten[pool], 0, pool)
		assert_eq(month.short[pool], __need(code, pool), pool)
		assert_eq(state.market.provinces[code].stock(pool), 0, pool)
		var stepped := MarketPrice.next(repo, ProvinceMarket.BASE_PRICE, MarketPrice.asked(repo, 0))
		assert_gt(stepped, ProvinceMarket.BASE_PRICE, pool)
		assert_eq(state.market.provinces[code].price(pool), stepped, pool)
	var price := state.market.provinces[code].price("civil")
	month = __settle_cut_off(code)
	assert_eq(month.short["civil"], MarketPrice.eaten(repo, __need(code, "civil"), price))


func test_a_market_with_less_than_is_wanted_is_eaten_bare() -> void:
	repo.balance["market_share_civil"] = 0.0
	ProvinceMarkets.open_reign(repo, state)
	var code := __province()
	state.market.market_to_write(code).set_stock("civil", 5)
	var month := __settle_cut_off(code)
	assert_eq([month.eaten["civil"], month.short["civil"]], [5, __need(code, "civil") - 5])
	assert_eq(state.market.provinces[code].stock("civil"), 0)


func test_a_province_without_people_eats_nothing_and_keeps_the_base_price() -> void:
	var code := __province()
	state.land.set_people(code, "rural_population", 0)
	state.land.set_people(code, "urban_population", 0)
	ProvinceMarkets.open_reign(repo, state)
	var month := __settle_cut_off(code)
	var market := state.market.provinces[code]
	for pool: String in GoodWorth.POOLS:
		assert_eq(__need(code, pool), 0, pool)
		assert_eq([month.eaten[pool], month.short[pool]], [0, 0], pool)
		assert_eq(market.price(pool), ProvinceMarket.BASE_PRICE, pool)


func test_a_lost_province_has_no_market_and_opens_anew() -> void:
	ProvinceMarkets.open_reign(repo, state)
	var code := __province()
	state.market.market_to_write(code).set_price("civil", 1800)
	assert_true(MapOwnership.set_owner(repo, state, code, repo.resolve_realm("neighbor_realm"), "a test"))
	var months := ProvinceMarkets.settle_month(repo, state, [])
	assert_false(state.market.provinces.has(code))
	assert_false(months.has(code))
	assert_eq(Array(months.keys()), Array(__provinces()))
	assert_true(MapOwnership.set_owner(repo, state, code, repo.resolve_realm("player_realm"), "a test"))
	var month := __settle_cut_off(code)
	var market := state.market.provinces[code]
	for pool: String in GoodWorth.POOLS:
		var need := __need(code, pool)
		assert_eq(month.eaten[pool], need, "%s: it opens at the base price" % pool)
		var opened := __stock_for(need, int(repo.bal("market_cover_normal")))
		assert_eq(market.stock(pool), opened + month.made[pool] - need, pool)
		var asked := MarketPrice.asked(repo, MarketPrice.cover(repo, market.stock(pool), need))
		assert_eq(market.price(pool), MarketPrice.next(repo, 1000, asked), pool)


func test_the_market_moves_nothing_but_itself() -> void:
	ProvinceMarkets.open_reign(repo, state)
	var before := state.to_dict().duplicate(true)
	var rng := state.rng.to_dict()
	ProvinceMarkets.settle_month(repo, state, [])
	var after := state.to_dict().duplicate(true)
	assert_ne(after["provinces"], before["provinces"], "the markets moved")
	before.erase("provinces")   # the save's key of MarketData
	after.erase("provinces")
	assert_eq(after, before)
	assert_eq(state.rng.to_dict(), rng)
