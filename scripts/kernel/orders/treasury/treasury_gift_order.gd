class_name TreasuryGiftOrder
extends CrownOrder
## TREASURY_GIFT: the king gives gold from his own purse to the treasury (docs/design/ECONOMY_SYSTEM.md §10). No order
## takes it back. params: gold.


func refusal(_fee: float) -> Dictionary:
	var gold := int(params.get("gold", 0))
	if gold <= 0:
		return Msg.make("order.refused.bad_gold_amount")
	var have := int(state.metrics["lord_gold"])
	if have < gold:
		return Msg.make("order.refused.own_gold_low", {"house": MapManors.crown(state), "have": Msg.grouped(have)})
	return Msg.ok()


func carry_out() -> void:
	var gold := float(int(params["gold"]))
	pay("lord_gold", -gold, Msg.make("outcome.own_gold.given"))
	pay("treasury", gold, Msg.make("outcome.own_gold.received", {"house": MapManors.crown(state)}))
