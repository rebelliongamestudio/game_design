class_name GoodsSellOrder
extends GoodsTrade
## GOODS_SELL: goods of a pool out of the crown's stores, or the king's own, into the treasury, to the factor or at a
## market (docs/design/ECONOMY_SYSTEM.md §10). What is sold brings less, the more the factor still holds of what he was
## sold before (GoodsFactor). params besides those of GoodsTrade: from, whose goods they are.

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
	var gold := int(params["gold"])
	var paid := brings(data, state, params)
	pay(__sold_metric(), float(-gold), Msg.make("outcome.goods.out", {"pool": pool}))
	pay("treasury", float(paid), Msg.make("outcome.goods.sold", {"gold": gold, "pool": pool, "market": at_market()}))
	GoodsFactor.take_in(state, pool, gold)


func __sold_metric() -> String:
	var pool := String(params["pool"])
	return "lord_" + pool if String(params.get("from", CROWN)) == LORD else crowns_metric(pool)


## What the goods an order's `named` params say bring the treasury today, whole gold, before the order's fee.
static func brings(repo: DataRepository, live: GameState, named: Dictionary) -> int:
	var pool := String(named.get("pool", ""))
	var gold := int(named.get("gold", 0))
	if named.has("market"):
		return MarketSystem.sell_price(repo, live, MarketSystem.market_key(named["market"]), pool, gold)
	return GoodsFactor.pays(repo, live, pool, gold, full_permille(repo, live, named))


## Their full price, per mille of their worth: what the factor gives, or the market they name, while nothing the crown
## sold lies with him.
static func full_permille(repo: DataRepository, live: GameState, named: Dictionary) -> int:
	if named.has("market"):
		return MarketSystem.sell_permille(repo, live, MarketSystem.market_key(named["market"]), String(named["pool"]))
	return GoodsFactor.full_permille(repo)
