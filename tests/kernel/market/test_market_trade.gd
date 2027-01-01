extends GutTest
## What goes between the markets of neighbouring provinces in a month (MarketTrade, data/economy/balance.csv
## market_*): from the cheaper to the dearer, less the haul, no more than a road's month, and along open roads only.
## The goods are traded here without a month's making and eating, so that the stocks show the trade alone.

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


## The provinces of the realm that touch `code`, by code.
func __neighbours(code: String) -> Array[String]:
	var out: Array[String] = []
	for other: String in MapManors.province_neighbours(repo).get(code, []):
		if other in __provinces():
			out.append(other)
	out.sort()
	return out


## Two provinces of the realm that touch, the earlier code first.
func __pair() -> Array[String]:
	for code: String in __provinces():
		for other: String in __neighbours(code):
			if __need(code, "civil") > 0 and __need(other, "civil") > 0:
				return [code, other]
	fail_test("no two provinces of the realm touch")
	return ["", ""]


## [end, middle, end]: two roads of one province, the road to the first end coming first in the order of the pairs,
## and the ends not touching one another.
func __chain() -> Array[String]:
	for middle: String in __provinces():
		var near := __neighbours(middle)   # by code, which is the order of the roads of `middle`
		for i in near.size():
			for j in range(i + 1, near.size()):
				if not near[j] in __neighbours(near[i]):
					return [near[i], middle, near[j]]
	fail_test("no province of the realm has two neighbours that do not touch")
	return ["", "", ""]


func __need(code: String, pool: String) -> int:
	return MarketPrice._need(repo, RealmEconomy.people_of(repo, state, code), pool)


func __stock(code: String, pool: String) -> int:
	return state.market.provinces[code].shelf(pool).stock


## The price the stock of `code` asks as it stands.
func __asked(code: String, pool: String) -> int:
	return MarketPrice._asked(repo, MarketPrice._cover(repo, __stock(code, pool), __need(code, pool)))


## Has `code` hold `cover` per mille of its month's need of each pool.
func __hold(code: String, cover: int) -> void:
	for pool: String in GoodWorth.POOLS:
		state.market.market_to_write(code).shelf(pool).stock = __need(code, pool) * cover / 1000


## Has every province hold the normal cover, which asks the base price everywhere.
func __level() -> void:
	for code: String in __provinces():
		__hold(code, int(repo.bal("market_cover_normal")))


## The seats of every province of the realm but `open`: handed in as besieged, the roads of `open` alone stay.
func __all_but(open: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for code: String in __provinces():
		if not code in open:
			out.append(state.land.seat_of(code))
	return out


## Has the province `code` follow the value `value` of `law`.
func __follow(code: String, law: String, value: String) -> void:
	LawsHeld.follow(state, LawsHeld.PROVINCE_PREFIX + code, law, LawVersion.new(value))


## What comes into the dearer of `pair`, by pool in order, from a neighbour that holds twice the normal cover to
## its empty market.
func __came_into(pair: Array[String]) -> Array[int]:
	__hold(pair[0], 2 * int(repo.bal("market_cover_normal")))
	__hold(pair[1], 0)
	var month := __trade(__all_but(pair))[pair[1]]
	var out: Array[int] = []
	for pool: String in GoodWorth.POOLS:
		out.append(month.came[pool])
	return out


## Sets the haul of each pool `by` over what the data has (under it for a negative), never below nothing.
func __haul(by: int) -> void:
	var data := SuiteData.repo()
	for pool: String in GoodWorth.POOLS:
		repo.balance["market_haul_%s" % pool] = maxf(data.bal("market_haul_%s" % pool) + by, 0.0)


## A month's trade: province code -> what came and went there.
func __trade(besieged: Array[String] = []) -> Dictionary[String, ProvinceMarkets.Month]:
	var months: Dictionary[String, ProvinceMarkets.Month] = {}
	for code: String in __provinces():
		months[code] = ProvinceMarkets.Month.of(repo, state, code)
	MarketTrade._settle(repo, state, besieged, months)
	return months


func __assert_untouched(month: ProvinceMarkets.Month, what: String) -> void:
	for pool: String in GoodWorth.POOLS:
		assert_eq([month.came[pool], month.went[pool]], [0, 0], "%s %s" % [what, pool])


func test_goods_go_from_the_cheap_to_the_dear() -> void:
	__level()
	var pair := __pair()
	__hold(pair[0], 2 * int(repo.bal("market_cover_normal")))
	__hold(pair[1], 0)
	var before: Dictionary[String, int] = {}
	for code: String in __provinces():
		for pool: String in GoodWorth.POOLS:
			before[code + pool] = __stock(code, pool)
	var months := __trade()
	for pool: String in GoodWorth.POOLS:
		assert_gt(months[pair[0]].went[pool], 0, "%s: the cheap one sends" % pool)
		assert_gt(months[pair[1]].came[pool], 0, "%s: the dear one gets" % pool)
		var came := 0
		var went := 0
		for code: String in __provinces():
			var month := months[code]
			came += month.came[pool]
			went += month.went[pool]
			assert_eq(__stock(code, pool), before[code + pool] + month.came[pool] - month.went[pool], "%s %s" % [code, pool])
			assert_true(__stock(code, pool) >= 0, "%s %s" % [code, pool])
		assert_eq(came, went, pool)


func test_a_trip_closes_half_the_gap_less_the_pool_s_haul() -> void:
	repo.balance["market_rounds"] = 1.0
	repo.balance["market_road_permille"] = 100000.0   # no road is full
	var pair := __pair()
	var gap := int(repo.bal("market_price_ceiling")) - ProvinceMarket.BASE_PRICE   # empty against the normal cover
	for hauled: String in GoodWorth.POOLS:   # one pool's haul is half the gap, the other's nothing
		for pool: String in GoodWorth.POOLS:
			repo.balance["market_haul_%s" % pool] = float(gap / 2 if pool == hauled else 0)
		__hold(pair[0], int(repo.bal("market_cover_normal")))
		__hold(pair[1], 0)
		__trade(__all_but(pair))
		for pool: String in GoodWorth.POOLS:
			var haul := int(repo.bal("market_haul_%s" % pool))
			var half := gap - (gap - haul) / 2
			var left := __asked(pair[1], pool) - __asked(pair[0], pool)
			assert_between(left, half - 10, half + 10, "%s, haul %d" % [pool, haul])   # 10: whole units


func test_nothing_moves_for_less_than_the_haul() -> void:
	var pair := __pair()
	var normal := int(repo.bal("market_cover_normal"))
	for pool: String in GoodWorth.POOLS:
		var haul := 50
		repo.balance["market_haul_%s" % pool] = float(haul)
		var need := __need(pair[1], pool)
		var stock := need * normal / 1000
		while MarketPrice._asked(repo, MarketPrice._cover(repo, stock - 1, need)) - ProvinceMarket.BASE_PRICE <= haul:
			stock -= 1
		__hold(pair[0], normal)
		state.market.market_to_write(pair[1]).shelf(pool).stock = stock
		var gap := __asked(pair[1], pool) - __asked(pair[0], pool)
		assert_between(gap, 1, haul, pool)
		var months := __trade(__all_but(pair))
		assert_eq([months[pair[1]].came[pool], months[pair[0]].went[pool]], [0, 0], "%s: a gap of %d" % [pool, gap])
		state.market.market_to_write(pair[1]).shelf(pool).stock = 0   # far dearer than the haul
		months = __trade(__all_but(pair))
		assert_gt(months[pair[1]].came[pool], 0, pool)


func test_a_road_carries_no_more_than_its_month() -> void:
	var pair := __pair()
	for permille: int in [int(repo.bal("market_road_permille")), 100]:
		repo.balance["market_road_permille"] = float(permille)
		__hold(pair[0], 60000)
		__hold(pair[1], 0)
		var months := __trade(__all_but(pair))
		for pool: String in GoodWorth.POOLS:
			var least := mini(__need(pair[0], pool), __need(pair[1], pool))
			assert_between(months[pair[0]].went[pool], 1, least * permille / 1000, "%s at %d" % [pool, permille])
			if permille == 100:   # so narrow a road is full on every trip
				var rounds := int(repo.bal("market_rounds"))
				assert_eq(months[pair[0]].went[pool], least * permille / 1000 / rounds * rounds, pool)


## The map's neighbours, listed the other way round.
func __turn_the_neighbours_round() -> void:
	var touching := MapManors.province_neighbours(repo)
	var codes := touching.keys()
	codes.reverse()
	for code: String in codes:
		var near: Array = touching[code]
		near.reverse()
		touching.erase(code)
		touching[code] = near
	repo.derived_cache.drop(&"market_trade")


func test_a_province_sends_no_more_than_it_has_and_the_first_road_is_served_first() -> void:
	repo.balance["market_rounds"] = 1.0
	repo.balance["market_road_permille"] = 1000000.0
	repo.balance["market_price_ceiling"] = 1001.0   # so flat a price that evening it takes more than there is
	for pool: String in GoodWorth.POOLS:
		repo.balance["market_haul_%s" % pool] = 0.0
	var chain := __chain()
	for turn in 2:   # the order the map lists the neighbours in does not matter
		__hold(chain[0], 0)
		__hold(chain[1], 2 * int(repo.bal("market_cover_normal")))
		__hold(chain[2], 0)
		var held := __stock(chain[1], "civil")
		var months := __trade(__all_but(chain))
		assert_eq(months[chain[1]].went["civil"], held, "turn %d" % turn)
		assert_eq(months[chain[0]].came["civil"], held, "turn %d: the road that comes first takes it" % turn)
		assert_eq(months[chain[2]].came["civil"], 0, "turn %d" % turn)
		for pool: String in GoodWorth.POOLS:
			assert_eq(__stock(chain[1], pool), 0, "%s, turn %d" % [pool, turn])
		__turn_the_neighbours_round()


func test_the_roads_of_a_round_are_judged_as_it_begins() -> void:
	repo.balance["market_rounds"] = 1.0
	var chain := __chain()
	var normal := int(repo.bal("market_cover_normal"))
	var second_road_alone: Array[String] = [chain[1], chain[2]]
	var sent: Array[int] = []   # what the full end sends the middle one
	for open: Array[String] in [second_road_alone, chain]:
		__hold(chain[0], 0)
		__hold(chain[1], normal)
		__hold(chain[2], 2 * normal)
		var months := __trade(__all_but(open))
		sent.append(months[chain[2]].went["civil"])
		if open == chain:
			assert_gt(months[chain[0]].came["civil"], 0, "the middle one sends first")
	assert_gt(sent[0], 0)
	assert_eq(sent[1], sent[0], "what the middle one sent does not count against the next road of the same round")


func test_no_goods_pass_a_besieged_or_an_occupied_seat() -> void:
	var pair := __pair()
	var seats: Array[String] = [state.land.seat_of(pair[0]), state.land.seat_of(pair[1])]
	var normal := int(repo.bal("market_cover_normal"))
	assert_true(MarketTrade._is_open(repo, state, [], pair[0], pair[1]))
	for i in 2:
		var besieged: Array[String] = [seats[i]]
		assert_false(MarketTrade._is_open(repo, state, besieged, pair[0], pair[1]), "besieged %d" % i)
		__level()
		__hold(pair[i], 2 * normal if i == 0 else 0)
		var held := __stock(pair[i], "civil")
		var months := __trade(besieged)
		__assert_untouched(months[pair[i]], "besieged %d" % i)
		assert_eq(__stock(pair[i], "civil"), held)
	for i in 2:
		state.land.occupy(Occupation.make(seats[i], repo.resolve_realm("neighbor_realm"),
			repo.resolve_realm("player_realm"), "", "", "", state.absolute_day(), {}))
		assert_false(MarketTrade._is_open(repo, state, [], pair[0], pair[1]), "occupied %d" % i)
		__level()
		__hold(pair[i], 2 * normal if i == 0 else 0)
		var months := __trade()
		__assert_untouched(months[pair[i]], "occupied %d" % i)
		state.land.end_occupation(seats[i])
	assert_true(MarketTrade._is_open(repo, state, [], pair[0], pair[1]))


func test_only_the_seat_cuts_a_province_off() -> void:
	var pair := __pair()
	var besieged: Array[String] = []
	for code: String in pair:
		var towns := state.land.towns_of(code)
		towns.erase(state.land.seat_of(code))
		besieged.append_array(towns)
	assert_gt(besieged.size(), 0, "the pair has towns that are not seats")
	assert_true(MarketTrade._is_open(repo, state, besieged, pair[0], pair[1]))


func test_a_province_without_a_town_keeps_its_roads_open() -> void:
	var pair := __pair()
	var towns := state.land.towns_of(pair[0])
	state.land.join(state.land.manors_of(pair[0]).filter(   # its towns go, each with the manor it stands in
		func(cell: int) -> bool: return repo.manor(cell).burg_code in towns), pair[1])
	assert_eq(state.land.seat_of(pair[0]), "", "no town is left to it")
	assert_true(MarketTrade._is_open(repo, state, [], pair[0], pair[1]))
	__level()
	__hold(pair[1], 0)
	var months := __trade(__all_but(pair))
	for pool: String in GoodWorth.POOLS:
		assert_gt(months[pair[0]].went[pool], 0, pool)
		assert_eq(months[pair[1]].came[pool], months[pair[0]].went[pool], pool)


func test_no_goods_leave_the_realm() -> void:
	var code := __pair()[0]
	var other := __pair()[1]
	assert_true(MapOwnership.set_owner(repo, state, other, repo.resolve_realm("neighbor_realm"), "a test"))
	assert_false(MarketTrade._is_open(repo, state, [], code, other))
	assert_false(MarketTrade._is_open(repo, state, [], other, code))


func test_nothing_moves_to_or_from_a_lost_province_that_is_still_among_the_months() -> void:
	var pair := __pair()
	var codes := __provinces()   # as they are before the loss
	var normal := int(repo.bal("market_cover_normal"))
	for i in 2:   # the one that would send, then the one that would get
		__level()
		__hold(pair[0], 2 * normal)
		__hold(pair[1], 0)
		var held := __stock(pair[i], "civil")
		assert_true(MapOwnership.set_owner(repo, state, pair[i], repo.resolve_realm("neighbor_realm"), "a test"))
		var months: Dictionary[String, ProvinceMarkets.Month] = {}
		for code: String in codes:
			months[code] = ProvinceMarkets.Month.of(repo, state, code)
		MarketTrade._settle(repo, state, [], months)
		__assert_untouched(months[pair[i]], "lost %d" % i)
		assert_eq(__stock(pair[i], "civil"), held, "lost %d" % i)
		assert_true(MapOwnership.set_owner(repo, state, pair[i], repo.resolve_realm("player_realm"), "a test"))


func test_nothing_is_carried_to_or_from_a_province_without_people() -> void:
	var chain := __chain()
	for code: String in [chain[0], chain[1]]:   # two that touch, and no need between them
		state.land.set_people(code, "rural_population", 0)
		state.land.set_people(code, "urban_population", 0)
	__level()
	state.market.market_to_write(chain[0]).shelf("civil").stock = 500
	__hold(chain[2], 0)
	var months := __trade()
	__assert_untouched(months[chain[0]], "no people")
	__assert_untouched(months[chain[1]], "no people")
	assert_eq(__stock(chain[0], "civil"), 500)


func test_a_month_trades_after_the_eating_and_prices_after_the_trade() -> void:
	for pool: String in GoodWorth.POOLS:
		repo.balance["market_share_%s" % pool] = 0.0   # nothing comes on the market
	var pair := __pair()
	__hold(pair[0], 4 * int(repo.bal("market_cover_normal")))
	__hold(pair[1], 0)
	var months := ProvinceMarkets.settle_month(repo, state, __all_but(pair))
	var month := months[pair[1]]
	for pool: String in GoodWorth.POOLS:
		assert_eq(month.eaten[pool], 0, "%s: eaten before anything came" % pool)
		assert_gt(month.came[pool], 0, pool)
		assert_eq(__stock(pair[1], pool), month.came[pool], pool)
		var price := MarketPrice._next(repo, ProvinceMarket.BASE_PRICE, __asked(pair[1], pool))
		assert_eq(state.market.provinces[pair[1]].shelf(pool).price, price, pool)


func test_a_province_with_every_road_cut_eats_itself_down() -> void:
	for pool: String in GoodWorth.POOLS:
		repo.balance["market_share_%s" % pool] = 0.0   # nothing comes on the market
	var code := __pair()[0]
	var besieged: Array[String] = [state.land.seat_of(code)]
	for month in 24:
		for other: String in __provinces():
			if other != code:
				__hold(other, 4 * int(repo.bal("market_cover_normal")))
		__assert_untouched(ProvinceMarkets.settle_month(repo, state, besieged)[code], "month %d" % month)
		for pool: String in GoodWorth.POOLS:
			assert_true(__stock(code, pool) >= 0, "%s, month %d" % [pool, month])
	for pool: String in GoodWorth.POOLS:
		assert_eq(__stock(code, pool), 0, pool)


func test_a_higher_tariff_is_eaten_less_and_carried_less() -> void:
	var pair := __pair()
	var opening := int(WorldLedger.opening_rates(repo)["tariff_rate"])
	assert_gt(opening, 0, "the reign opens with a tariff to lower")
	for at: Array in [[opening + 5, 900], [opening - 1, 1020]]:
		__follow(pair[1], "tariff_rate", str(at[0]))
		var month := ProvinceMarkets.Month.of(repo, state, pair[1])
		assert_eq(month.need["civil"], __need(pair[1], "civil") * int(at[1]) / 1000, "tariff %d" % at[0])
		assert_eq(month.need["strategic"], __need(pair[1], "strategic"), "tariff %d" % at[0])

	repo.balance["market_tariff_demand"] = 0.0   # what is carried alone
	repo.balance["market_rounds"] = 1.0
	repo.balance["market_road_permille"] = 100000.0   # no road is full
	var turned: Array[String] = [pair[1], pair[0]]
	for way: Array[String] in [pair, turned]:   # from the road's first end into its second, and back
		__assert_the_tariff_hauls(way, opening)


## A trip from `way[0]` into `way[1]` costs more or less by the tariff of `way[1]` alone.
func __assert_the_tariff_hauls(way: Array[String], opening: int) -> void:
	var told := "into %s" % way[1]
	repo.balance["market_tariff_haul"] = SuiteData.repo().bal("market_tariff_haul")
	__haul(0)
	for code: String in way:
		__follow(code, "tariff_rate", str(opening))
	var plain := __came_into(way)
	__follow(way[0], "tariff_rate", str(opening + 5))
	assert_eq(__came_into(way), plain, "the sender's tariff adds nothing to a trip, %s" % told)
	__follow(way[1], "tariff_rate", str(opening + 5))
	var taxed := __came_into(way)
	__follow(way[1], "tariff_rate", str(opening))
	__haul(50)
	assert_eq(__came_into(way), taxed, "five points are fifty more on the trip, %s" % told)
	assert_lt(taxed[0], plain[0], told)
	__haul(0)
	__follow(way[1], "tariff_rate", str(opening - 1))
	var eased := __came_into(way)
	__follow(way[1], "tariff_rate", str(opening))
	__haul(-10)
	assert_eq(__came_into(way), eased, "a point under is ten less, %s" % told)
	assert_gt(eased[0], plain[0], told)
	__haul(-1000)
	var free := __came_into(way)
	__haul(0)
	repo.balance["market_tariff_haul"] = 1000.0
	__follow(way[1], "tariff_rate", str(opening - 1))
	assert_eq(__came_into(way), free, "a trip never costs under nothing, %s" % told)


func test_the_kings_road_carries_more() -> void:
	for at: Array in [[[], 1000], [[0], 1500], [[1], 1500], [[0, 1], 2000]]:
		before_each()
		repo.balance["market_road_permille"] = 100.0   # so narrow a road is full on every trip
		var pair := __pair()
		for end: int in at[0]:
			ProvinceRoads.build(state, pair[end])
		__hold(pair[0], 60000)
		__hold(pair[1], 0)
		var months := __trade(__all_but(pair))
		var rounds := int(repo.bal("market_rounds"))
		for pool: String in GoodWorth.POOLS:
			var least := mini(__need(pair[0], pool), __need(pair[1], pool))
			var month_of_road: int = least * 100 * int(at[1]) / 1_000_000
			assert_eq(months[pair[0]].went[pool], month_of_road / rounds * rounds, "%s, roads at %s" % [pool, at[0]])
