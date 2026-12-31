extends GutTest
## The markets a reign keeps (MarketData, ProvinceMarket): opened, written and closed by the subject's own methods,
## and saved and copied with the state.

const SuiteData := preload("res://tests/suite_data.gd")

var state: GameState


func before_each() -> void:
	state = SuiteData.campaign(SuiteData.repo(), 44)
	for code: String in state.market.provinces.keys():   # the reign's own: each test opens what it looks at
		state.market.close(code)


static func __market(civil: int, strategic: int) -> ProvinceMarket:
	var out := ProvinceMarket.new()
	out.civil_stock = civil
	out.strategic_stock = strategic
	return out


func test_a_new_market_stands_at_the_base_price() -> void:
	var market := ProvinceMarket.new()
	for pool: String in GoodWorth.POOLS:
		assert_eq(market.stock(pool), 0, pool)
		assert_eq(market.price(pool), 1000, pool)


func test_each_pool_has_its_own_stock_and_price() -> void:
	var market := __market(840, 20)
	market.civil_price = 1100
	market.strategic_price = 900
	assert_eq([market.stock("civil"), market.stock("strategic")], [840, 20])
	assert_eq([market.price("civil"), market.price("strategic")], [1100, 900])


func test_a_pool_is_written_by_its_name() -> void:
	var market := __market(840, 20)
	market.set_stock("civil", 800)
	market.set_stock("strategic", 30)
	market.set_price("civil", 1100)
	market.set_price("strategic", 900)
	assert_eq([market.civil_stock, market.strategic_stock, market.civil_price, market.strategic_price],
		[800, 30, 1100, 900])


func test_a_market_is_opened_written_and_closed() -> void:
	state.market.open("p", __market(840, 20))
	assert_eq(state.market.provinces["p"].civil_stock, 840)
	state.market.market_to_write("p").civil_stock = 800
	assert_eq(state.market.provinces["p"].civil_stock, 800)
	state.market.close("p")
	assert_false(state.market.provinces.has("p"))


func test_there_is_no_market_to_write_where_none_is_open() -> void:
	assert_null(state.market.market_to_write("p"))
	assert_false(state.market.provinces.has("p"))


func test_a_save_gives_the_markets_back() -> void:
	var market := __market(840, 20)
	market.civil_price = 1100
	state.market.open("p", market)
	var loaded := SuiteData.reloaded(state)
	assert_eq(loaded.market.provinces.keys(), ["p"])
	var back := loaded.market.provinces["p"]
	assert_eq([back.civil_stock, back.strategic_stock, back.civil_price, back.strategic_price], [840, 20, 1100, 1000])
	assert_eq(loaded.to_dict(), state.to_dict())


func test_writing_a_copy_leaves_the_market_it_came_from() -> void:
	state.market.open("p", __market(840, 20))
	var copy := state.copy()
	copy.market.market_to_write("p").civil_stock = 1
	assert_eq(state.market.provinces["p"].civil_stock, 840)
	assert_eq(copy.market.provinces["p"].civil_stock, 1)
