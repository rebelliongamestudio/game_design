class_name LordGoods
extends RefCounted
## What the goods the king gives of his own come to, as lord of his land (ECONOMY_SYSTEM.md §10): his civil
## goods to the people or to the stores of a town of the realm (GoodsGiveOrder). A gift of goods goes through
## the factor's hands like a sale (GoodsFactor): it is worth what he would pay for it today, and it fills his
## barns, so giving and selling share one market and neither is without end.

const PEOPLE := "people"
const TOWN := "town"


## Why the lord's own purse of goods, or the factor's barns, do not bear `gold` worth; Msg.ok() when they do.
static func refused_amount(repo: DataRepository, state: GameState, metric: String, pool: String, gold: int) -> Dictionary:
	var have := int(state.realm.figure(metric))
	if have < gold:
		if metric.begins_with("lord_"):
			return Msg.make("order.refused.lord_goods_low", {"house": MapManors.crown(state), "pool": pool, "have": have})
		return Msg.make("order.refused.goods_stock_low", {"pool": pool, "have": have})
	return GoodsFactor.refusal(repo, state, pool, gold)


## What `gold` worth of his goods comes to today, whole gold: what the factor would pay.
static func worth(repo: DataRepository, state: GameState, gold: int) -> int:
	return GoodsFactor.pays(repo, state, "civil", gold, GoodsFactor.full_permille(repo))


## The contentment a gift to the people brings today, to a tenth of a point.
static func thanks(repo: DataRepository, state: GameState, gold: int) -> float:
	return snappedf(worth(repo, state, gold) * repo.bal("goods_give_contentment_per_1000") / 1000.0, 0.1)


## What a gift comes to, as the player reads it before he gives.
static func said(repo: DataRepository, state: GameState, req: ActionRequest) -> Dictionary:
	var gold := int(req.params["gold"])
	var why := GoodsFactor.said(repo, state, "civil", GoodsFactor.full_permille(repo))
	if String(req.params["to"]) == PEOPLE:
		return Msg.make("goods.give.people", {"points_tenths": roundi(thanks(repo, state, gold) * 10.0), "why": why})
	return Msg.make("goods.give.town", {"gold": worth(repo, state, gold), "why": why})
