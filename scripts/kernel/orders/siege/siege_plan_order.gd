class_name SiegePlanOrder
extends SiegeOrder
## SIEGE_PLAN: how the men before a town are divided among the ways to take it (SiegeTactics). params: town, alloc, tactic
## -> men.


func siege_refusal(town: String) -> Dictionary:
	var alloc: Variant = params.get("alloc", {})
	if not alloc is Dictionary:
		return Msg.make("order.refused.task_bad_params")
	if SiegeOrders.of(data, state, town) == null:
		return Msg.make("order.refused.siege_none", {"town": town})
	var why: Variant = SiegeTactics.refusal(alloc, SiegeTactics.pool(data, state, Siege.of_town(state, town)))
	return Msg.ok() if Msg.is_blank(why) else why as Dictionary


func carried(town: String) -> CourierOrder:
	return CourierOrder.SiegePlan.new(town, SiegeTactics.whole(params["alloc"]))


func said(town: String) -> Dictionary:
	return Msg.make("outcome.carry.siege_plan", {"town": town})
