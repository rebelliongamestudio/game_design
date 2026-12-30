class_name MarketTrade
extends RefCounted
## The goods that go in a month between the markets of provinces that touch, from the cheap to the dear
## (data/economy/balance.csv market_*). market_rounds times, for each pool, every open road (is_open) is judged by the
## prices that the stocks ask as the round begins (MarketPrice.asked, not the posted ones), the roads in the order of
## the codes of their ends. Where the two ask prices further apart than the pool's haul, units go from the cheaper to
## the dearer: as many as would close half of what the gap has over the haul by the steeper line, the one below the
## normal cover, and no more than the road carries in a round or than the cheaper has when the road's turn comes.
## Nobody pays for them: the stocks alone move.


## Two provinces that touch, `first` the earlier code.
class Road extends RefCounted:
	var first := ""
	var second := ""


## A province whose roads are open, for one month.
class End extends RefCounted:
	var market: ProvinceMarket
	var month: ProvinceMarkets.Month
	var need: Dictionary[String, int] = {}   ## a month's units, by pool
	var asks := 0   ## what the stock of the pool in hand asked as the round began


## A month of trade: the stocks of the markets move, and each province's Month in `months` (province code -> Month) is
## told what came and went. `besieged`: the towns under siege, which the caller hands in.
static func settle(repo: DataRepository, state: GameState, besieged: Array[String],
		months: Dictionary[String, ProvinceMarkets.Month]) -> void:
	var ends := __ends(repo, state, besieged, months)
	var rounds := int(repo.bal("market_rounds"))
	var road_permille := int(repo.bal("market_road_permille"))
	var normal := int(repo.bal("market_cover_normal"))
	var slope := int(repo.bal("market_price_ceiling")) - ProvinceMarket.BASE_PRICE
	var haul: Dictionary[String, int] = {}
	for pool: String in GoodWorth.POOLS:
		haul[pool] = int(repo.bal("market_haul_%s" % pool))
	var roads := __roads(repo)
	for _round in rounds:
		for pool: String in GoodWorth.POOLS:
			for code: String in ends:
				var end := ends[code]
				end.asks = MarketPrice.asked(repo, MarketPrice.cover(repo, end.market.stock(pool), end.need[pool]))
			for road in roads:
				var cheap: End = ends.get(road.first)
				var dear: End = ends.get(road.second)
				if cheap == null or dear == null:
					continue
				if cheap.asks > dear.asks:
					cheap = dear
					dear = ends[road.first]
				var gap := dear.asks - cheap.asks - haul[pool]
				var least := mini(cheap.need[pool], dear.need[pool])
				if gap <= 0 or least == 0:   # a province without people takes and gives nothing
					continue
				@warning_ignore("integer_division")  # whole units, the products first
				var even := gap * normal * cheap.need[pool] * dear.need[pool] \
					/ (1000 * slope * 2 * (cheap.need[pool] + dear.need[pool]))
				@warning_ignore("integer_division")  # whole units
				var carried := least * road_permille / 1000 / rounds
				var units := mini(mini(even, carried), cheap.market.stock(pool))
				cheap.market.set_stock(pool, cheap.market.stock(pool) - units)
				dear.market.set_stock(pool, dear.market.stock(pool) + units)
				cheap.month.went[pool] += units
				dear.month.came[pool] += units


## Whether goods may pass between the provinces `a` and `b`: both are of the crown's realm, and neither's seat is
## among the `besieged` towns or taken by arms. It does not ask whether the two touch: a road joins only those that do.
static func is_open(repo: DataRepository, state: GameState, besieged: Array[String], a: String, b: String) -> bool:
	var realm := repo.resolve_realm("player_realm")
	return __trades(state, besieged, realm, a) and __trades(state, besieged, realm, b)


## Whether the province `code` is of `realm` with its seat free. One without a town has no seat to be cut off.
static func __trades(state: GameState, besieged: Array[String], realm: String, code: String) -> bool:
	if state.land.realm_of(code) != realm:
		return false
	var seat := state.land.seat_of(code)
	return seat == "" or (not seat in besieged and state.land.occupation_of(seat) == null)


## The provinces of `months` whose roads are open, by code.
static func __ends(repo: DataRepository, state: GameState, besieged: Array[String],
		months: Dictionary[String, ProvinceMarkets.Month]) -> Dictionary[String, End]:
	var realm := repo.resolve_realm("player_realm")
	var out: Dictionary[String, End] = {}
	for code: String in months:
		if not __trades(state, besieged, realm, code):
			continue
		var end := End.new()
		end.market = state.market.market_to_write(code)
		end.month = months[code]
		var people := RealmEconomy.people_of(repo, state, code)
		for pool: String in GoodWorth.POOLS:
			end.need[pool] = MarketPrice.need(repo, people, pool)
		out[code] = end
	return out


## Every two provinces that touch, once, in the order of their codes. It is the map's shape, the same in every reign:
## made once for a repository.
static func __roads(repo: DataRepository) -> Array[Road]:
	var kept := repo.derived_cache.bucket(&"market_trade")
	if kept.is_empty():
		var touching := MapManors.province_neighbours(repo)
		var codes: Array = touching.keys()
		codes.sort()
		var roads: Array[Road] = []
		for first: String in codes:
			var near: Array = (touching[first] as Array).duplicate()
			near.sort()
			for second: String in near:
				if first < second:
					var road := Road.new()
					road.first = first
					road.second = second
					roads.append(road)
		kept["roads"] = roads
	return kept["roads"]
