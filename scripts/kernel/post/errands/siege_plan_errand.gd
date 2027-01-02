class_name SiegePlanErrand
extends SiegeErrand
## SIEGE_PLAN: how the men before the town are divided. The newest plan stands (Siege.plan_order).


func carried() -> Dictionary:
	return Msg.make("courier.order.siege_plan", {"town": _town()})


func said() -> Dictionary:
	return Msg.make("letter.order.siege_plan", {"town": _town()})


func _arrive(local: bool) -> Delivery:
	var siege := Siege.at_town(state, _town())
	return _stale() if siege != null and siege.plan_order > courier.id else super(local)


func _take() -> Dictionary:
	return SiegeOrders.take_plan(data, state, _town(), courier.target, (order as CourierOrder.SiegePlan).alloc, courier.id)


func _town() -> String:
	return (order as CourierOrder.SiegePlan).town
