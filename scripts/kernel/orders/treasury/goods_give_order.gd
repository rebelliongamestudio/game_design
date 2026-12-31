class_name GoodsGiveOrder
extends CrownOrder
## GOODS_GIVE: the king gives civil goods of his own, to the people or to the stores of a town of the realm
## (docs/design/ECONOMY_SYSTEM.md §10); what a gift is worth: LordGoods. params: gold, to (LordGoods.PEOPLE or TOWN), town.


func refusal(_fee: float) -> Dictionary:
	var gold := int(params.get("gold", 0))
	if gold <= 0:
		return Msg.make("order.refused.bad_gold_amount")
	match str(params.get("to", "")):
		LordGoods.PEOPLE:
			pass
		LordGoods.TOWN:
			var town := str(params.get("town", ""))
			if not TownStores.is_realm_town(data, state, town):
				return Msg.make("order.refused.not_realm_town")
			if SiegeGround.besieged(data, state, town):
				return Msg.make("order.refused.give_town_besieged", {"town": town})
		_:
			return Msg.make("order.refused.give_to_whom")
	return LordGoods.refused_amount(data, state, "lord_civil", "civil", gold)


## What the gift is worth is asked before any of it moves.
func carry_out() -> void:
	var gold := int(params["gold"])
	var worth := LordGoods.worth(data, state, gold)
	var thanks := LordGoods.thanks(data, state, gold)
	pay("lord_civil", -float(gold), Msg.make("outcome.goods.given", {"goods": GoodsFigure.stored("civil", gold)}))
	if String(params["to"]) == LordGoods.PEOPLE:
		pay("peasant_contentment", thanks, Msg.make("outcome.goods.people_fed"))
		CrownTrade.put(data, state, "civil", CrownTrade.REALM, gold)   # as a sale without a name
	else:
		var town := str(params["town"])   # a number where the LEDGER names it
		TownStores.add(state, town, "crown", worth * TownStores.units_per_gold(data))
		pay("strategic", float(worth), Msg.make("outcome.goods.town_stocked", {"town": town}))
	GoodsFactor.take_in(state, "civil", gold)
