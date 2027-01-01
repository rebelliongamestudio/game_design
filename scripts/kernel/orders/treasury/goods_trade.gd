@abstract
class_name GoodsTrade
extends CrownOrder
## What the crown's buying (GoodsBuyOrder) and selling (GoodsSellOrder) of goods have in common: the pool, the
## goods, and the market of a province it may name, which does not trade while its seat is besieged or taken by
## arms. params: pool; gold, the goods' worth at the base price, which is
## their units; market, a province's code, left out or "" for the whole realm (CrownTrade).


## Msg.ok(), or that it names no pool, no goods, a market the realm does not have, or one that is cut off.
func _trade_refusal() -> Dictionary:
	if not String(params.get("pool", "")) in ["strategic", "civil"]:
		return Msg.make("order.refused.bad_pool")
	if int(params.get("gold", 0)) <= 0:
		return Msg.make("order.refused.bad_gold_amount")
	return _market_refusal(market_of(params))


## Msg.ok(), or why `market` cannot be traded at: the realm does not have it, or it is cut off.
func _market_refusal(market: String) -> Dictionary:
	if not CrownTrade.has_market(data, state, market):
		return Msg.make("order.refused.no_province_market", {"province": market})
	if market != CrownTrade.REALM \
			and not MarketTrade.is_free(data, state, TownPasses.besieged_seats(data, state), market):
		return Msg.make("order.refused.market_cut_off", {"province": market})
	return Msg.ok()


## The market an order's `named` params say.
static func market_of(named: Dictionary) -> String:
	return str(named.get("market", CrownTrade.REALM))


## The metric that holds a pool of the crown's: strategic -> strategic, civil -> grain.
static func _crowns_metric(pool: String) -> String:
	return "strategic" if pool == "strategic" else "grain"
