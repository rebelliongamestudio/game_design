class_name WarEconomy
extends RefCounted
## The war economy on the WAR ROOM's sheet: the markets and their food price, and the
## pack's trade flows laid on the road network; its works are TownOutput's. Public and
## static; pure. The flows are facts of the pack, kept on the repository, as
## MapEconomy's are; the food price of a market of the realm is the reign's.


## A market of the pack at its centre town.
class _Market:
	extends RefCounted
	var id := ""
	var burg := ""
	var at := Vector2.ZERO   ## pack px


## A stretch of road that trade passes on.
class Segment:
	extends RefCounted
	var poly := PackedVector2Array()   ## pack px
	var tier := 0                      ## trade_tier
	var kind := ""                     ## "road" or "trail"


## The pack's markets, ids in numeric order.
static func _markets(repo: DataRepository) -> Array[_Market]:
	var ids: Array = repo.market_towns.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	var out: Array[_Market] = []
	for id: String in ids:
		var burg := repo.market_towns[id]
		if not repo.burgs.has(burg):
			continue
		var market := _Market.new()
		market.id = id
		market.burg = burg
		market.at = repo.burgs[burg].at
		out.append(market)
	return out


## The market centred on this town, "" when none is.
static func market_of_town(repo: DataRepository, burg: String) -> String:
	for m in _markets(repo):
		if m.burg == burg:
			return m.id
	return ""


## The food price of the market `market_id` against the goods' base prices (goods_economy.csv), per mille. A market
## town in a province with a market of ours (state.market) has the posted price of civil goods there. Any other, and
## every one with no `state`, has the pack's: stock-weighted over its food-tagged goods, 1000 when it holds no food.
static func _food_price_permille(repo: DataRepository, state: GameState, market_id: String) -> int:
	if state != null and repo.market_towns.has(market_id):
		var province := state.land.province_of_town(repo.market_towns[market_id])
		if ProvinceMarkets.market_of(state, province) != null:
			return ProvinceMarkets.posted_price(state, province, "civil")
	var paid := 0.0
	var list := 0.0
	for row: MarketGood in MarketSystem.goods_of_market(repo, market_id):
		var good := row.good_code
		if not repo.goods.has(good) or not repo.goods[good].is_food():
			continue
		paid += row.stock * row.price
		list += row.stock * float(repo.goods_economy_of(good).price_gold)
	return 1000 if list <= 0.0 else roundi(paid / list * 1000.0)


## The pack's trade laid on the road network: {Vector2i(a, b) (RoadGraph node ids,
## a < b): gold a month}. Every deal has a market on one side; its month (units x
## price, the gold MarketSystem counts) is summed per market–town pair (a market
## buying from a market: its centre town), rounded once, and laid on every segment
## of the shortest road from the market's centre town — one tree per market,
## markets in numeric order. A town farther than courier_offroad_max_km from the
## network, or not reached, adds nothing.
static func trade_flows(repo: DataRepository) -> Dictionary:
	var kept := repo.derived_cache.bucket(&"war_economy")
	if kept.has("flows"):
		return kept["flows"]
	var centre: Dictionary = {}
	for m in _markets(repo):
		centre[m.id] = m.burg
	var pairs: Dictionary = {}   # market id -> {town: gold}
	for d in repo.deals:
		var market := ""
		var other := ""
		var other_type := ""
		if d.seller_type == TradeDeal.MARKET:
			market = d.seller
			other = d.buyer
			other_type = d.buyer_type
		elif d.buyer_type == TradeDeal.MARKET:
			market = d.buyer
			other = d.seller
			other_type = d.seller_type
		if not centre.has(market):
			continue
		var town := String(centre.get(other, "")) if other_type == "market" else other
		if not repo.burgs.has(town) or town == String(centre[market]):
			continue
		if not pairs.has(market):
			pairs[market] = {}
		pairs[market][town] = float((pairs[market] as Dictionary).get(town, 0.0)) + d.worth()
	var g := RoadGraph.of_pack(repo)
	var reach := repo.bal("courier_offroad_max_km") * 1000.0
	var node_of: Dictionary = {}   # town -> node, -1 off the roads
	var out: Dictionary = {}
	var ids: Array = pairs.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	for id: String in ids:
		var start := _node_of(repo, g, String(centre[id]), reach, node_of)
		if start < 0:
			continue
		var tree := g.shortest(start)
		var towns: Array = (pairs[id] as Dictionary).keys()
		towns.sort()
		for town: String in towns:
			var gold := roundi(float(pairs[id][town]))
			var goal := _node_of(repo, g, town, reach, node_of)
			if gold <= 0 or goal < 0 or goal == start or tree.dist[goal] < 0:
				continue
			var at := goal
			while tree.prev[at] >= 0:
				var p := tree.prev[at]
				var seg := Vector2i(mini(p, at), maxi(p, at))
				out[seg] = int(out.get(seg, 0)) + gold
				at = p
	kept["flows"] = out
	return out


static func _node_of(repo: DataRepository, g: RoadGraph, town: String, reach: float, memo: Dictionary) -> int:
	if memo.has(town):
		return int(memo[town])
	var at := MapManors.town_point_m(repo, town)
	var node := g.nearest(at)
	if node >= 0 and Vector2(at).distance_to(Vector2(g.nodes[node])) > reach:
		node = -1
	memo[town] = node
	return node


## A segment's weight on the sheet, 0..3 by war_trade_tier<N>_gold.
static func _trade_tier(repo: DataRepository, gold: int) -> int:
	var tier := 0
	for n in [1, 2, 3]:
		if float(gold) >= repo.bal("war_trade_tier%d_gold" % n):
			tier = n
	return tier


## The drawn segments (tier >= 1) with an end inside `rect`,
## in the flows' own order.
static func trade_segments(repo: DataRepository, rect: Rect2) -> Array[Segment]:
	var g := RoadGraph.of_pack(repo)
	var flows := trade_flows(repo)
	var out: Array[Segment] = []
	for seg: Vector2i in flows:
		var tier := _trade_tier(repo, int(flows[seg]))
		if tier <= 0:
			continue
		var a := MapCoords.metres_to_pack(repo, g.nodes[seg.x])
		var b := MapCoords.metres_to_pack(repo, g.nodes[seg.y])
		if rect.has_point(a) or rect.has_point(b):
			# the edge's own kind: a trail keeps its dashes however busy it is
			var one := Segment.new()
			one.poly = PackedVector2Array([a, b])
			one.tier = tier
			one.kind = g.kind_between(seg.x, seg.y)
			out.append(one)
	return out


## The gold a month on the flow segment nearest `at` (pack px) within
## army_road_reach_m; 0 when no trade road is that near. The first of equals wins.
static func _trade_at(repo: DataRepository, at: Vector2) -> int:
	var g := RoadGraph.of_pack(repo)
	var flows := trade_flows(repo)
	var m := Vector2(MapCoords.pack_to_metres(repo, at))
	var reach := repo.bal("army_road_reach_m")
	var best := INF
	var gold := 0
	for seg: Vector2i in flows:
		var d := m.distance_to(Geometry2D.get_closest_point_to_segment(m, Vector2(g.nodes[seg.x]), Vector2(g.nodes[seg.y])))
		if d <= reach and d < best:
			best = d
			gold = int(flows[seg])
	return gold
