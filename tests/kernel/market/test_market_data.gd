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
	out.civil.stock = civil
	out.strategic.stock = strategic
	return out


## A market's two shelves, each as [stock, price, before].
static func __shelves(market: ProvinceMarket) -> Array:
	return GoodWorth.POOLS.map(func(pool: String) -> Array:
		var shelf := market.shelf(pool)
		return [shelf.stock, shelf.price, shelf.before])


func test_a_new_market_stands_at_the_base_price() -> void:
	assert_eq(__shelves(ProvinceMarket.new()), [[0, 1000, 1000], [0, 1000, 1000]])
	assert_eq(ProvinceMarket.new().hands, 1000, "and with its hands at rest")


func test_each_pool_has_a_shelf_of_its_own() -> void:
	var market := __market(840, 20)
	assert_same(market.shelf("civil"), market.civil)
	assert_same(market.shelf("strategic"), market.strategic)
	market.shelf("civil").price = 1100
	market.shelf("strategic").price = 900
	assert_eq(__shelves(market), [[840, 1100, 1000], [20, 900, 1000]])


func test_a_market_is_opened_written_and_closed() -> void:
	state.market.open("p", __market(840, 20))
	assert_eq(state.market.provinces["p"].civil.stock, 840)
	state.market.market_to_write("p").civil.stock = 800
	assert_eq(state.market.provinces["p"].civil.stock, 800)
	state.market.close("p")
	assert_false(state.market.provinces.has("p"))


func test_there_is_no_market_to_write_where_none_is_open() -> void:
	assert_null(state.market.market_to_write("p"))
	assert_false(state.market.provinces.has("p"))


func test_a_save_gives_the_markets_back() -> void:
	var market := __market(840, 20)
	market.civil.price = 1100
	market.civil.before = 1000
	market.strategic.before = 950
	market.hands = 1150
	MarketCauses._note(market.civil, "fields", -30)
	MarketCauses._note(market.civil, "king", 5)
	state.market.open("p", market)
	var road := MarketRoad.new()
	road.first = "p"
	road.second = "q"
	road.civil = -7
	road.strategic = 2
	state.market.keep_roads([road])
	state.market.keep_barns("civil", 120)
	state.market.keep_barns("strategic", 7)
	var loaded := SuiteData.reloaded(state)
	assert_eq(loaded.market.provinces.keys(), ["p"])
	assert_eq(__shelves(loaded.market.provinces["p"]), [[840, 1100, 1000], [20, 1000, 950]])
	assert_eq(loaded.market.provinces["p"].hands, 1150)
	assert_eq(loaded.market.provinces["p"].civil.causes.map(func(c: MarketCause) -> Array: return [c.code, c.thousandths]),
		[["fields", -30_000], ["king", 5000]])
	var back := loaded.market.roads[0]
	assert_eq([back.first, back.second, back.units("civil"), back.units("strategic")], ["p", "q", -7, 2])
	assert_eq([loaded.market.barns_of("civil"), loaded.market.barns_of("strategic")], [120, 7])
	assert_eq(loaded.to_dict(), state.to_dict())


func test_writing_a_copy_leaves_the_market_it_came_from() -> void:
	state.market.open("p", __market(840, 20))
	MarketCauses._note(state.market.market_to_write("p").civil, "king", 5)
	var copy := state.copy()
	MarketCauses._note(copy.market.market_to_write("p").civil, "king", 3)
	assert_eq([MarketCauses._units(state.market.provinces["p"].civil, "king"),
		MarketCauses._units(copy.market.provinces["p"].civil, "king")], [5, 8])
	copy.market.market_to_write("p").civil.stock = 1
	copy.market.market_to_write("p").hands = 1500
	assert_eq([state.market.provinces["p"].hands, copy.market.provinces["p"].hands], [1000, 1500])
	assert_eq(state.market.provinces["p"].civil.stock, 840)
	assert_eq(copy.market.provinces["p"].civil.stock, 1)


func test_a_write_to_a_shelf_shows_in_the_markets_hash() -> void:
	state.market.open("p", __market(840, 20))
	var was := state.fingerprints()
	state.market.market_to_write("p").strategic.before = 900
	var now := state.fingerprints()
	assert_eq(now.keys().filter(func(f: String) -> bool: return now[f] != was[f]), ["provinces"])
