class_name GoodsSellOrder
extends GoodsTrade
## GOODS_SELL: goods of a pool out of the crown's stores, or the king's own, into the treasury, at a market's price
## less the spread (docs/design/ECONOMY_SYSTEM.md §10). What is sold brings less, the more the factor still holds of
## what he was sold before (GoodsFactor), and lies on the market at once. params besides those of GoodsTrade: from,
## whose goods they are.

## The crown's, where `from` does not say, or the king's own as lord of his land. The treasury is paid for both.
const CROWN := "crown"
const LORD := "lord"


func refusal(_fee: float) -> Dictionary:
	var bad := trade_refusal()
	if not Msg.is_ok(bad):
		return bad
	if not String(params.get("from", CROWN)) in [CROWN, LORD]:
		return Msg.make("order.refused.bad_pool")
	return LordGoods.refused_amount(data, state, __sold_metric(), String(params["pool"]), int(params["gold"]))


func carry_out() -> void:
	var pool := String(params["pool"])
	var units := int(params["gold"])
	var market := market_of(params)
	var paid := brings(data, state, params)
	var cart := CrownTrade.cart_brings(data, state, pool, market)   # as the sale begins
	pay(__sold_metric(), float(-units), Msg.make("outcome.goods.out", {"pool": pool}))
	pay("treasury", float(paid), Msg.make("outcome.goods.sold", {
		"goods": GoodsFigure.stored(pool, units), "pool": pool, "where": CrownTrade.place(market), "price": cart}))
	GoodsFactor.take_in(state, pool, units)
	CrownTrade.put(data, state, pool, market, units)


func __sold_metric() -> String:
	var pool := String(params["pool"])
	return "lord_" + pool if String(params.get("from", CROWN)) == LORD else crowns_metric(pool)


## What the goods an order's `named` params say bring the treasury today, whole gold, before the order's fee.
static func brings(repo: DataRepository, live: GameState, named: Dictionary) -> int:
	return CrownTrade.brings(repo, live, String(named.get("pool", "")), market_of(named), int(named.get("gold", 0)))
