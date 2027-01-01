extends GutTest
## Why a price is what it is (MarketCauses, data/economy/balance.csv market_cause_kept): what each market's shelf
## keeps of what moved its stock of late, what the month adds to it, what went over each road (MarketData.roads),
## and the lines in gold a cart that add up to what a price stands over or under the base.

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


func __people(code: String, people: int) -> void:
	state.land.set_people(code, "rural_population", people)
	state.land.set_people(code, "urban_population", 0)


func __need(code: String, pool: String) -> int:
	return ProvinceMarkets.need_of(repo, state, code, pool)


func __shelf(code: String, pool: String) -> MarketShelf:
	return state.market.market_to_write(code).shelf(pool)


## `months` months of the markets, the calendar's tick with them, so that the lean year passes in its time.
func __play(months: int) -> Dictionary[String, ProvinceMarkets.Month]:
	var out: Dictionary[String, ProvinceMarkets.Month] = {}
	for i in months:
		out = ProvinceMarkets.settle_month(repo, state, [])
		state.tick += 1
	return out


## The lines as [cause, gold] each, in the order they come.
func __lines(code: String, pool: String) -> Array:
	return MarketCauses.of(repo, state, code, pool).map(func(line: MarketCauses.Line) -> Array:
		return [line.cause, line.gold])


## The causes a shelf holds as [code, thousandths of a unit] each, in the order of its list.
static func __held(shelf: MarketShelf) -> Array:
	return shelf.causes.map(func(cause: MarketCause) -> Array: return [cause.code, cause.thousandths])


func __sum(code: String, pool: String) -> int:
	var out := 0
	for line in MarketCauses.of(repo, state, code, pool):
		out += line.gold
	return out


## The gold a cart of `pool` there over its base price.
func __over_the_base(code: String, pool: String) -> int:
	var answers := MarketAnswers.new(repo, func() -> GameState: return state)
	return answers.gold_a_cart(code, pool) - GoodsFigure.units_a_cart(pool, repo)


func __seats() -> Array[String]:
	var out: Array[String] = []
	for code: String in __provinces():
		out.append(state.land.seat_of(code))
	return out


func test_a_cause_enters_at_its_place_and_leaves_at_nothing() -> void:
	var shelf := MarketShelf.new()
	MarketCauses._note(shelf, "king", 5)
	MarketCauses._note(shelf, "fields", -3)
	MarketCauses._note(shelf, "trade", 2)
	MarketCauses._note(shelf, "hands", 0)
	assert_eq(__held(shelf), [["fields", -3000], ["trade", 2000], ["king", 5000]])
	MarketCauses._note(shelf, "trade", -2)
	MarketCauses._note(shelf, "king", 1)
	assert_eq(__held(shelf), [["fields", -3000], ["king", 6000]])
	assert_eq([MarketCauses._units(shelf, "king"), MarketCauses._units(shelf, "army")], [6, 0])


func test_an_old_cause_fades() -> void:
	var code := __province()
	MarketCauses._note(__shelf(code, "civil"), "king", 1000)
	__play(1)
	var kept := int(repo.bal("market_cause_kept"))
	assert_eq(MarketCauses._units(state.market.provinces[code].civil, "king"), 1000 * kept / 1000)
	__play(11)
	assert_between(MarketCauses._units(state.market.provinces[code].civil, "king"), 1, 79)
	__play(60)
	assert_false(state.market.provinces[code].civil.causes.any(func(c: MarketCause) -> bool: return c.code == "king"),
		"faded to nothing, it leaves the list")


## What is small against the fading still adds up: a unit a month stands at what a fifth of it lost each month leaves.
func test_a_unit_a_month_does_not_vanish() -> void:
	var code := __province()
	for i in 40:
		__play(1)
		MarketCauses._note(__shelf(code, "civil"), "king", 1)
	assert_between(MarketCauses._units(state.market.provinces[code].civil, "king"), 4, 5)


## Units, more goods positive: the hazards' share of the fields, what the hands turn, what goes by the roads, what
## the price holds back and what the laws take off the need.
func test_the_month_keeps_each_cause() -> void:
	var code := __province()
	__people(code, 1_000_000)
	LawsHeld.follow(state, LawsHeld.PROVINCE_PREFIX + code, "grain_ration", LawVersion.new("ration"))
	for pool: String in GoodWorth.POOLS:
		__shelf(code, pool).price = 1500
		__shelf(code, pool).causes.clear()
	state.market.market_to_write(code).hands = 1200
	var rent := RealmEconomy.realm_province(repo, state, code)
	assert_gt(rent.lost_civil, 0, "the year is lean")
	var month: ProvinceMarkets.Month = ProvinceMarkets.settle_month(repo, state, __seats())[code]   # no road
	for pool: String in GoodWorth.POOLS:
		var need := __need(code, pool)
		var plain := MarketPrice._need(repo, 1_000_000, pool)
		var share := int(repo.bal("market_share_%s" % pool))
		var shelf := state.market.provinces[code].shelf(pool)
		assert_eq(MarketCauses._units(shelf, "fields"), -(rent.lost_of(pool) * share / 1000), pool)
		var comes := MarketHands._shifted(repo, month.rest["civil"], month.rest["strategic"], 1200)
		assert_eq(MarketCauses._units(shelf, "hands"), (comes.x if pool == "civil" else comes.y) - month.rest[pool], pool)
		assert_eq(MarketCauses._units(shelf, "trade"), 0, pool)
		assert_eq(MarketCauses._units(shelf, "thrift"), need - MarketPrice._eaten(repo, need, 1500), pool)
		assert_eq(MarketCauses._units(shelf, "law"),
			MarketPrice._eaten(repo, plain, 1500) - MarketPrice._eaten(repo, need, 1500), pool)
	assert_gt(MarketCauses._units(state.market.provinces[code].civil, "law"), 0, "the ration leaves more")
	assert_eq(MarketCauses._units(state.market.provinces[code].strategic, "law"), 0, "no law of arms")


## What the hands bring is told before a filling market takes its part of it.
func test_the_hands_cause_is_what_the_hands_bring() -> void:
	var code := __province()
	for pool: String in GoodWorth.POOLS:   # a hundredfold rent, on a store that takes nothing over the need
		repo.balance["market_share_%s" % pool] = 100.0 * repo.bal("market_share_%s" % pool)
		__shelf(code, pool).stock = __need(code, pool) * 100
	state.market.market_to_write(code).hands = 1200
	var month: ProvinceMarkets.Month = ProvinceMarkets.settle_month(repo, state, __seats())[code]
	var comes := MarketHands._shifted(repo, month.rest["civil"], month.rest["strategic"], 1200)
	assert_ne(comes.y, month.made["strategic"], "the full market took less than came")
	assert_eq(MarketCauses._units(state.market.provinces[code].strategic, "hands"), comes.y - month.rest["strategic"])


func test_what_came_and_went_is_the_trade_cause() -> void:
	var month := __play(1)
	for code: String in __provinces():
		for pool: String in GoodWorth.POOLS:
			assert_eq(MarketCauses._units(state.market.provinces[code].shelf(pool), "trade"),
				month[code].came[pool] - month[code].went[pool], "%s %s" % [code, pool])


func test_what_went_over_a_road_is_kept() -> void:
	var months := __play(3)
	assert_gt(state.market.roads.size(), 0, "goods go between provinces")
	for code: String in __provinces():
		for pool: String in GoodWorth.POOLS:
			var out := 0
			for road in state.market.roads:
				if road.first == code:
					out += road.units(pool)
				elif road.second == code:
					out -= road.units(pool)
			assert_eq(-out, months[code].came[pool] - months[code].went[pool], "%s %s" % [code, pool])
	var ends: Array = []
	for road in state.market.roads:
		assert_true(road.first < road.second, road.first)
		assert_true(road.civil != 0 or road.strategic != 0, "%s to %s" % [road.first, road.second])
		ends.append(road.first + " " + road.second)
	var sorted := ends.duplicate()
	sorted.sort()
	assert_eq(ends, sorted, "in the order the trade walks its roads")
	ProvinceMarkets.settle_month(repo, state, __seats())
	assert_eq(state.market.roads.size(), 0, "rewritten each month")


func test_the_lines_add_up_to_the_price() -> void:
	var played := 0
	for month: int in [1, 8, 14]:
		__play(month - played)
		played = month
		for pool: String in GoodWorth.POOLS:
			for code: String in __provinces():
				assert_eq(__sum(code, pool), __over_the_base(code, pool), "month %d, %s %s" % [month, code, pool])
			assert_eq(__sum("", pool), __over_the_base("", pool), "month %d, the realm's %s" % [month, pool])


## A cart of civil goods is 20 gold at the base price. A month's need of 20000 against a stock of twice that is
## under the normal cover, where a unit is worth 1000 x 1000 / (20000 x 3000) per mille.
func test_each_cause_says_what_it_is_worth() -> void:
	var code := __province()
	__people(code, 1_000_000)
	assert_eq(__need(code, "civil"), 20000)
	var shelf := __shelf(code, "civil")
	shelf.causes.clear()
	shelf.stock = 40000   # asks 1333
	shelf.price = 1500
	MarketCauses._note(shelf, "king", -6000)    # 100 per mille
	MarketCauses._note(shelf, "trade", 3000)    # -50
	MarketCauses._note(shelf, "law", -1)        # nothing
	# land 283 and step 167 are what is left: 2 - 1 + 5.66 + 3.34 gold, to 10 by the largest remainder
	assert_eq(__lines(code, "civil"), [["land", 6], ["step", 3], ["king", 2], ["trade", -1]])
	MarketCauses._note(shelf, "hands", -6000)   # 100, and the land 100 less
	assert_eq(__lines(code, "civil"), [["land", 4], ["step", 3], ["hands", 2], ["king", 2], ["trade", -1]],
		"like gold in the order of the codes, the land and the step last")


## Over the normal cover a unit is worth 400/1000 of what it is under it. A line of no gold is left out.
func test_a_store_over_the_normal_cover_moves_the_price_less() -> void:
	var code := __province()
	__people(code, 1_000_000)
	var shelf := __shelf(code, "civil")
	shelf.causes.clear()
	shelf.stock = 90000   # asks 800
	shelf.price = 800
	MarketCauses._note(shelf, "trade", 3000)   # -20 per mille, and the land -180: -0.4 and -3.6 gold, to -4
	assert_eq(__lines(code, "civil"), [["land", -4]])


func test_the_realm_weighs_its_provinces_by_their_needs() -> void:
	var codes := __provinces()
	for i in codes.size():
		__people(codes[i], [1_000_000, 3_000_000][i] if i < 2 else 0)
		var shelf := __shelf(codes[i], "civil")
		shelf.causes.clear()
		shelf.stock = __need(codes[i], "civil") * 3   # the normal cover: the base price is asked
		shelf.price = 2000 if i == 1 else 1000
	MarketCauses._note(__shelf(codes[0], "civil"), "king", -6000)   # 100 per mille there, 25 over the realm
	var answers := MarketAnswers.new(repo, func() -> GameState: return state)
	assert_eq(answers.gold_a_cart("", "civil"), 35, "20 and 40 gold, three parts of four the dearer")
	assert_eq(__lines("", "civil"), [["step", 15], ["king", 1], ["land", -1]])


func test_the_lean_year_is_the_first_reason() -> void:
	__play(8)
	var lines := MarketCauses.of(repo, state, "", "civil")
	assert_gt(lines.size(), 0)
	assert_eq(lines[0].cause, "fields")
	assert_gt(lines[0].gold, 0)


func test_without_the_lean_year_the_fields_are_no_reason() -> void:
	Hazards._end_now(state, "dearth")
	__play(8)
	for line in MarketCauses.of(repo, state, "", "civil"):
		assert_ne(line.cause, "fields")


func test_a_province_without_people_has_no_reasons() -> void:
	var code := __province()
	__people(code, 0)
	__play(2)
	for pool: String in GoodWorth.POOLS:
		assert_eq(__lines(code, pool), [], pool)


func test_where_there_is_no_market_there_are_no_reasons() -> void:
	assert_eq(__lines("nowhere", "civil"), [])
	for code: String in __provinces():
		__people(code, 0)
	assert_eq(__lines("", "civil"), [], "nor in a realm without people")
