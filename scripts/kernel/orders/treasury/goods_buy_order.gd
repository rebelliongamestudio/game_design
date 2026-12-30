class_name GoodsBuyOrder
extends GoodsTrade
## GOODS_BUY: goods of a pool for the crown's stores, out of the treasury, at their worth and the factor's cut on top,
## or at a market's price (docs/design/ECONOMY_SYSTEM.md §10).


func refusal(fee: float) -> Dictionary:
	var bad := trade_refusal()
	if not Msg.is_ok(bad):
		return bad
	var price := price_of(data, params)
	if Purses.available_gold(state) >= price + fee:
		return Msg.ok()
	var said := {"gold": int(params["gold"]), "pool": String(params["pool"]), "price": price}
	if not params.has("market"):
		return Purses.too_dear(state, price + fee, Msg.make("order.refused.goods_no_gold", said))
	# A market's price is its own basket: the refusal does not name the factor's cut, which a market never takes.
	said["market"] = MarketSystem.market_key(params["market"])
	return Purses.too_dear(state, price + fee, Msg.make("order.refused.goods_no_gold_market", said))


func carry_out() -> void:
	var pool := String(params["pool"])
	var gold := int(params["gold"])
	pay("treasury", float(-price_of(data, params)), Msg.make("outcome.goods.bought", {"gold": gold, "pool": pool, "market": at_market()}))
	pay(crowns_metric(pool), float(gold), Msg.make("outcome.goods.in", {"pool": pool}))


## What the treasury pays for the goods an order's `named` params say, whole gold, before the order's fee.
static func price_of(repo: DataRepository, named: Dictionary) -> int:
	var gold := int(named.get("gold", 0))
	if named.has("market"):
		return MarketSystem.buy_price(repo, MarketSystem.market_key(named["market"]), String(named.get("pool", "")), gold)
	return int(roundf(float(gold) * (1.0 + repo.bal("goods_trade_spread"))))
