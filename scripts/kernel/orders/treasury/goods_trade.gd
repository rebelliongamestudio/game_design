@abstract
class_name GoodsTrade
extends CrownOrder
## What the crown's buying (GoodsBuyOrder) and selling (GoodsSellOrder) of goods have in common: the pool, the sum,
## and a market of the realm it may name instead of the factor. params: pool, gold, what the goods are worth; market.


## Msg.ok(), or that it names no pool, no sum, or a market the realm does not hold now.
func trade_refusal() -> Dictionary:
	if not String(params.get("pool", "")) in ["strategic", "civil"]:
		return Msg.make("order.refused.bad_pool")
	if int(params.get("gold", 0)) <= 0:
		return Msg.make("order.refused.bad_gold_amount")
	if params.has("market") and not MarketSystem.is_realm_market(data, state, params["market"]):
		return Msg.make("order.refused.no_realm_market", {"market_id": MarketSystem.market_key(params["market"])})
	return Msg.ok()


## " at <the market's town>" for a trade at a market (a message), else "".
func at_market() -> Variant:
	if not params.has("market"):
		return ""
	return Msg.make("outcome.goods.at_market", {"town": String(data.market_towns.get(MarketSystem.market_key(params["market"]), ""))})


## The metric that holds a pool of the crown's: strategic -> strategic, civil -> grain.
static func crowns_metric(pool: String) -> String:
	return "strategic" if pool == "strategic" else "grain"
