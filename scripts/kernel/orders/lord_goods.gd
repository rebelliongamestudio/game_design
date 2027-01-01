class_name LordGoods
extends RefCounted
## What the goods the king gives of his own come to, as lord of his land (ECONOMY_SYSTEM.md §10): his civil
## goods to the people or to the stores of a town of the realm (GoodsGiveOrder). A gift of goods goes through
## the factor's hands like a sale (GoodsFactor): it is worth what he would pay for it today on the realm's markets,
## and it fills his barns, so giving and selling share one buyer and neither is without end. For a town that worth
## buys arms at their price of the day where the town lies (_arms_for). Goods are counted in units, their worth at the
## base price (CrownTrade).

const _PEOPLE := "people"
const _TOWN := "town"


## Why the lord's own purse of goods, or the factor's barns, do not bear `units` of them; Msg.ok() when they do.
static func _refused_amount(repo: DataRepository, state: GameState, metric: String, pool: String, units: int) -> Dictionary:
	var have := int(state.realm.figure(metric))
	if have < units:
		var held: Variant = GoodsFigure.stored(pool, have)
		if metric.begins_with("lord_"):
			return Msg.make("order.refused.lord_goods_low", {"house": MapManors.crown(state), "pool": pool, "have": held})
		return Msg.make("order.refused.goods_stock_low", {"pool": pool, "have": held})
	return GoodsFactor.refusal(repo, state, pool, units)


## What `units` of his civil goods come to today, whole gold: what the factor would pay.
static func _worth(repo: DataRepository, state: GameState, units: int) -> int:
	return CrownTrade.brings(repo, state, "civil", CrownTrade.REALM, units)


## The strategic goods that `units` of his civil goods become in the stores of `town`: what they are worth today, at
## the day's price of arms in the town's province (ProvinceMarkets.price_at).
static func _arms_for(repo: DataRepository, state: GameState, units: int, town: String) -> int:
	var price := ProvinceMarkets.price_at(repo, state, state.land.province_of_town(town), "strategic")
	@warning_ignore("integer_division")  # whole units, the product first
	return _worth(repo, state, units) * ProvinceMarket.BASE_PRICE / price


## The contentment a gift to the people brings today, to a tenth of a point.
static func _thanks(repo: DataRepository, state: GameState, units: int) -> float:
	return snappedf(_worth(repo, state, units) * repo.bal("goods_give_contentment_per_1000") / 1000.0, 0.1)


## What a gift comes to, as the player reads it before he gives.
static func said(repo: DataRepository, state: GameState, req: ActionRequest) -> Dictionary:
	var units := int(req.params["gold"])
	var why := GoodsFactor.said(repo, state, "civil", CrownTrade.REALM)
	if String(req.params["to"]) == _PEOPLE:
		return Msg.make("goods.give.people", {"points_tenths": roundi(_thanks(repo, state, units) * 10.0), "why": why})
	return Msg.make("goods.give.town",
		{"goods_as_strategic_carts": _arms_for(repo, state, units, str(req.params.get("town", ""))), "why": why})
