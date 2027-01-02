class_name MarketTrade
extends RefCounted
## The goods that go in a month between the markets of provinces that touch, from the cheap to the dear
## (data/economy/balance.csv market_*). For each pool, market_rounds times, every open road (_is_open) is judged by the
## prices that the stocks ask as the round begins (MarketPrice._asked, not the posted ones), the roads in the order of
## the codes of their ends. Where the two ask prices further apart than the trip costs, units go from the cheaper to
## the dearer: as many as would close half of what the gap has over that cost by the steeper line, the one below the
## normal cover, and no more than the road carries in a round or than the cheaper has when the road's turn comes.
## Nobody pays for them: the stocks alone move, and what went over each road in the month is kept (MarketData.roads).
##
## A trip costs the pool's haul, and market_tariff_haul more into a province for each point of its tariff over the
## reign's opening rate (less for each under it), never under nothing. In a month a road carries market_road_permille
## of the smaller neighbour's need, and market_road_built per mille more for each end where the king's road stands.


## Two provinces that touch, `first` the earlier code.
class __Road extends RefCounted:
	var first := ""
	var second := ""


## A province whose roads are open, for one month, and what it has of the pool in hand.
class __End extends RefCounted:
	var market: ProvinceMarket
	var month: ProvinceMarkets.Month
	var tariff_haul := 0   ## what its tariff adds to the haul of a trip into it
	var road := false      ## whether the king's road stands in it
	var haul := 0    ## what a trip into it costs, of the pool in hand
	var need := 0    ## a month's units
	var stock := 0   ## what lies there, written to the market once the pool's rounds are done
	var came := 0
	var went := 0
	var asks := 0    ## what the stock asked as the round began


## A road that is open this month, between its two ends, in the order of its Road.
class __Link extends RefCounted:
	var road: __Road
	var first: __End
	var second: __End
	var carries := 0   ## in a month, millionths of the smaller end's monthly need
	var net := 0       ## the units of the pool in hand that went from `first` to `second`
	var went: Dictionary[String, int] = {}   ## the same of each pool, once its rounds are done


## A month of trade: the stocks of the markets move, the roads keep what went over them, and each province's Month in
## `months` (province code -> Month, its need told) is told what came and went. `besieged`: the towns under siege,
## which the caller hands in.
static func _settle(repo: DataRepository, state: GameState, besieged: Array[String],
		months: Dictionary[String, ProvinceMarkets.Month]) -> void:
	var ends := __ends(repo, state, besieged, months)
	var walked: Array[__End] = ends.values()
	var links := __links(repo, ends)   # which roads are open, worked out once: the rounds look nothing up by a code
	var rounds := int(repo.bal("market_rounds"))
	var normal := int(repo.bal("market_cover_normal"))
	var ceiling := int(repo.bal("market_price_ceiling"))
	var least_price := int(repo.bal("market_price_floor"))
	var slope := ceiling - ProvinceMarket.BASE_PRICE
	for pool: String in GoodWorth.POOLS:   # no pool's trade hangs on another's
		var haul := int(repo.bal("market_haul_%s" % pool))
		for end in walked:
			end.haul = maxi(haul + end.tariff_haul, 0)
			end.need = end.month.need[pool]
			end.stock = end.market.shelf(pool).stock
			end.came = 0
			end.went = 0
		for _round in rounds:
			for end in walked:
				end.asks = MarketPrice._asked_on(MarketPrice._cover(repo, end.stock, end.need), normal, ceiling, least_price)
			for link in links:
				var cheap := link.first
				var dear := link.second
				if cheap.asks > dear.asks:
					cheap = dear
					dear = link.first
				var gap := dear.asks - cheap.asks - dear.haul
				var least := mini(cheap.need, dear.need)
				if gap <= 0 or least == 0:   # a province without people takes and gives nothing
					continue
				@warning_ignore("integer_division")  # whole units, the products first
				var even := gap * normal * cheap.need * dear.need / (1000 * slope * 2 * (cheap.need + dear.need))
				@warning_ignore("integer_division")  # whole units
				var carried := least * link.carries / 1_000_000 / rounds
				var units := mini(mini(even, carried), cheap.stock)
				cheap.stock -= units
				dear.stock += units
				cheap.went += units
				dear.came += units
				link.net += units if cheap == link.first else -units
		for end in walked:
			end.market.shelf(pool).stock = end.stock
			end.month.came[pool] += end.came
			end.month.went[pool] += end.went
		for link in links:
			link.went[pool] = link.net
			link.net = 0
	__keep(state, links)


## Keeps on the markets' data the roads of `links` that something went over.
static func __keep(state: GameState, links: Array[__Link]) -> void:
	var out: Array[MarketRoad] = []
	for link in links:
		if link.went["civil"] == 0 and link.went["strategic"] == 0:
			continue
		var kept := MarketRoad.new()
		kept.first = link.road.first
		kept.second = link.road.second
		kept.civil = link.went["civil"]
		kept.strategic = link.went["strategic"]
		out.append(kept)
	state.market.keep_roads(out)


## Whether goods may pass between the provinces `a` and `b`: both are of the crown's realm, and neither's seat is
## among the `besieged` towns or taken by arms. It does not ask whether the two touch: a road joins only those that do.
static func _is_open(repo: DataRepository, state: GameState, besieged: Array[String], a: String, b: String) -> bool:
	return is_free(repo, state, besieged, a) and is_free(repo, state, besieged, b)


## Whether goods may pass into and out of the province `code`: it is of the crown's realm, and its seat is neither
## among the `besieged` towns nor taken by arms.
static func is_free(repo: DataRepository, state: GameState, besieged: Array[String], code: String) -> bool:
	return __trades(state, besieged, repo.resolve_realm("player_realm"), code)


## Whether the province `code` is of `realm` with its seat free. One without a town has no seat to be cut off.
static func __trades(state: GameState, besieged: Array[String], realm: String, code: String) -> bool:
	if state.land.realm_of(code) != realm:
		return false
	var seat := state.land.seat_of(code)
	return seat == "" or (not seat in besieged and state.land.occupation_of(seat) == null)


## The provinces of `months` whose roads are open, by code.
static func __ends(repo: DataRepository, state: GameState, besieged: Array[String],
		months: Dictionary[String, ProvinceMarkets.Month]) -> Dictionary[String, __End]:
	var realm := repo.resolve_realm("player_realm")
	var out: Dictionary[String, __End] = {}
	for code: String in months:
		if not __trades(state, besieged, realm, code):
			continue
		var end := __End.new()
		end.market = state.market.market_to_write(code)
		end.month = months[code]
		end.tariff_haul = int(repo.bal("market_tariff_haul")) * ProvinceMarkets._tariff_over_opening(repo, state, code)
		end.road = ProvinceRoads.stands(state, code)
		out[code] = end
	return out


## The roads whose two ends are among `ends`, in the order of __roads.
static func __links(repo: DataRepository, ends: Dictionary[String, __End]) -> Array[__Link]:
	var out: Array[__Link] = []
	var road_permille := int(repo.bal("market_road_permille"))
	var built := int(repo.bal("market_road_built"))
	for road in __roads(repo):
		if ends.has(road.first) and ends.has(road.second):
			var link := __Link.new()
			link.road = road
			link.first = ends[road.first]
			link.second = ends[road.second]
			link.carries = road_permille * (1000 + built * (int(link.first.road) + int(link.second.road)))
			out.append(link)
	return out


## Every two provinces that touch, once, in the order of their codes. It is the map's shape, the same in every reign:
## made once for a repository.
static func __roads(repo: DataRepository) -> Array[__Road]:
	var kept := repo.derived_cache.bucket(&"market_trade")
	if kept.is_empty():
		var touching := MapManors.province_neighbours(repo)
		var codes: Array = touching.keys()
		codes.sort()
		var roads: Array[__Road] = []
		for first: String in codes:
			var near: Array = (touching[first] as Array).duplicate()
			near.sort()
			for second: String in near:
				if first < second:
					var road := __Road.new()
					road.first = first
					road.second = second
					roads.append(road)
		kept["roads"] = roads
	return kept["roads"]
