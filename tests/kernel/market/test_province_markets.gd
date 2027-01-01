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
	return MarketPrice._need(repo, RealmEconomy.people_of(repo, state, code), pool)


## The units that last `cover` per mille of a month against a month's need of `need`.
func __stock_for(need: int, cover: int) -> int:
	return need * cover / 1000


## The tariff the reign opened with.
func __opening_tariff() -> int:
	return int(WorldLedger.opening_rates(repo)["tariff_rate"])


## Has the province `code` follow the value `value` of `law`.
func __follow(code: String, law: String, value: String) -> void:
	LawsHeld.follow(state, LawsHeld.PROVINCE_PREFIX + code, law, LawVersion.new(value))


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
			assert_eq(market.shelf(pool).stock, stock, "%s %s" % [code, pool])
			assert_eq(market.shelf(pool).price, 1000, "%s %s" % [code, pool])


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
		assert_eq(state.market.provinces[code].shelf(pool).stock, opened + made - need, pool)


func test_what_is_eaten_goes_by_the_price_of_the_month_past() -> void:
	ProvinceMarkets.open_reign(repo, state)
	var code := __province()
	state.market.market_to_write(code).shelf("civil").price = 2000
	var month := __settle_cut_off(code)
	assert_eq(month.eaten["civil"], MarketPrice._eaten(repo, __need(code, "civil"), 2000))
	assert_lt(month.eaten["civil"], __need(code, "civil"))
	assert_eq(month.eaten["strategic"], __need(code, "strategic"))


func test_each_price_takes_its_step_from_the_stock_as_it_stands() -> void:
	ProvinceMarkets.open_reign(repo, state)
	var code := __province()
	for pool: String in GoodWorth.POOLS:   # far more than the normal cover
		state.market.market_to_write(code).shelf(pool).stock = __need(code, pool) * 100
	__settle_cut_off(code)
	var market := state.market.provinces[code]
	for pool: String in GoodWorth.POOLS:
		var asked := MarketPrice._asked(repo, MarketPrice._cover(repo, market.shelf(pool).stock, __need(code, pool)))
		assert_ne(asked, 1000, "%s: the stock left asks another price" % pool)
		assert_eq(market.shelf(pool).price, MarketPrice._next(repo, 1000, asked), pool)


func test_a_shelf_keeps_the_price_of_a_month_ago() -> void:
	ProvinceMarkets.open_reign(repo, state)
	var code := __province()
	state.market.market_to_write(code).civil.price = 1800
	__settle_cut_off(code)
	var civil := state.market.provinces[code].civil
	assert_eq(civil.before, 1800)
	assert_ne(civil.price, 1800, "the price has taken a step")
	var stepped := civil.price
	__settle_cut_off(code)
	assert_eq(state.market.provinces[code].civil.before, stepped)


func test_an_empty_market_is_short_and_never_below_nothing() -> void:
	repo.balance["market_share_civil"] = 0.0   # nothing comes on the market
	repo.balance["market_share_strategic"] = 0.0
	ProvinceMarkets.open_reign(repo, state)
	var code := __province()
	for pool: String in GoodWorth.POOLS:
		state.market.market_to_write(code).shelf(pool).stock = 0
	var month := __settle_cut_off(code)
	for pool: String in GoodWorth.POOLS:
		assert_eq(month.made[pool], 0, pool)
		assert_eq(month.eaten[pool], 0, pool)
		assert_eq(month.short[pool], __need(code, pool), pool)
		assert_eq(state.market.provinces[code].shelf(pool).stock, 0, pool)
		var stepped := MarketPrice._next(repo, ProvinceMarket.BASE_PRICE, MarketPrice._asked(repo, 0))
		assert_gt(stepped, ProvinceMarket.BASE_PRICE, pool)
		assert_eq(state.market.provinces[code].shelf(pool).price, stepped, pool)
	var price := state.market.provinces[code].shelf("civil").price
	month = __settle_cut_off(code)
	assert_eq(month.short["civil"], MarketPrice._eaten(repo, __need(code, "civil"), price))


func test_a_market_with_less_than_is_wanted_is_eaten_bare() -> void:
	repo.balance["market_share_civil"] = 0.0
	ProvinceMarkets.open_reign(repo, state)
	var code := __province()
	state.market.market_to_write(code).shelf("civil").stock = 5
	var month := __settle_cut_off(code)
	assert_eq([month.eaten["civil"], month.short["civil"]], [5, __need(code, "civil") - 5])
	assert_eq(state.market.provinces[code].shelf("civil").stock, 0)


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
		assert_eq(market.shelf(pool).price, ProvinceMarket.BASE_PRICE, pool)


func test_a_lost_province_has_no_market_and_opens_anew() -> void:
	ProvinceMarkets.open_reign(repo, state)
	var code := __province()
	state.market.market_to_write(code).shelf("civil").price = 1800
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
		assert_eq(market.shelf(pool).stock, opened + month.made[pool] - need, pool)
		var asked := MarketPrice._asked(repo, MarketPrice._cover(repo, market.shelf(pool).stock, need))
		assert_eq(market.shelf(pool).price, MarketPrice._next(repo, 1000, asked), pool)


func test_the_market_moves_nothing_but_itself() -> void:
	ProvinceMarkets.open_reign(repo, state)
	var before := state.to_dict().duplicate(true)
	var rng := state.rng.to_dict()
	ProvinceMarkets.settle_month(repo, state, [])
	var after := state.to_dict().duplicate(true)
	assert_ne(after["provinces"], before["provinces"], "the markets moved")
	for key: String in ["provinces", "roads"]:   # the save's keys of MarketData
		before.erase(key)
		after.erase(key)
	assert_eq(after, before)
	assert_eq(state.rng.to_dict(), rng)


## The opening rates, the grain law on `market` and no road: the markets go as they would were no law and no road
## to reach them.
func test_the_opening_laws_change_nothing() -> void:
	ProvinceMarkets.open_reign(repo, state)
	var untouched := state.copy()
	var plain := SuiteData.repo()
	plain.balance["market_tariff_demand"] = 0.0
	plain.balance["market_tariff_haul"] = 0.0
	plain.balance["market_ration_need"] = 1000.0
	plain.balance["market_road_built"] = 0.0
	var months := ProvinceMarkets.settle_month(repo, state, [])
	ProvinceMarkets.settle_month(plain, untouched, [])
	for code: String in __provinces():
		assert_eq(LawSystem.value(repo, state, "tariff_rate", code), str(__opening_tariff()), code)
		assert_eq(LawSystem.value(repo, state, "grain_ration", code), "market", code)
		assert_false(ProvinceRoads.stands(state, code), code)
		for pool: String in GoodWorth.POOLS:
			assert_eq(months[code].need[pool], __need(code, pool), "%s %s" % [code, pool])
	assert_eq(state.market.fingerprints(), untouched.market.fingerprints())


func test_a_ration_is_a_fifth_less() -> void:
	ProvinceMarkets.open_reign(repo, state)
	var code := __province()
	__follow(code, "grain_ration", "ration")
	var need := __need(code, "civil") * 800 / 1000
	var made := RealmEconomy.realm_province(repo, state, code).civil * int(repo.bal("market_share_civil")) / 1000
	var normal := int(repo.bal("market_cover_normal"))
	# so much that the normal cover of the rationed need is left, which asks the base price
	state.market.market_to_write(code).shelf("civil").stock = __stock_for(need, normal) + need - made
	var month := __settle_cut_off(code)
	assert_eq([month.need["civil"], month.eaten["civil"]], [need, need])
	assert_eq(month.need["strategic"], __need(code, "strategic"), "the law is of civil goods")
	assert_eq(state.market.provinces[code].shelf("civil").stock, __stock_for(need, normal))
	assert_eq(state.market.provinces[code].shelf("civil").price, ProvinceMarket.BASE_PRICE)
	__follow(code, "grain_ration", "release")
	assert_eq(ProvinceMarkets.Month.of(repo, state, code).need["civil"], __need(code, "civil"), "as the market")
	__follow(code, "grain_ration", "ration")
	__follow(code, "tariff_rate", str(__opening_tariff() + 5))
	assert_eq(ProvinceMarkets.Month.of(repo, state, code).need["civil"], __need(code, "civil") * 900 / 1000 * 800 / 1000,
		"under a dearer tariff too")


func test_every_reader_takes_the_need_under_the_laws() -> void:
	var code := __province()
	__follow(code, "grain_ration", "ration")
	ProvinceMarkets.open_reign(repo, state)
	var need := __need(code, "civil") * 800 / 1000
	var stock := __stock_for(need, int(repo.bal("market_open_cover")))
	assert_eq(state.market.provinces[code].shelf("civil").stock, stock, "the opening of a market")
	var answers := MarketAnswers.new(repo, func() -> GameState: return state)
	assert_eq(answers.cover(code, "civil"), MarketPrice._cover(repo, stock, need), "the cover asked for")
	assert_eq(DevNumbers._figure_at(repo, state, "market.%s.civil_stock" % code).most, 100.0 * need, "DEV MODE's limit")
