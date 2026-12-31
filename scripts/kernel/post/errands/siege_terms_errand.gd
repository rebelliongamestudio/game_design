class_name SiegeTermsErrand
extends SiegeErrand
## SIEGE_TERMS: what the town is offered to open its gates.


func carried() -> Dictionary:
	return Msg.make("courier.order.siege_terms", {"town": _town()})


func said() -> Dictionary:
	return Msg.make("letter.order.siege_terms", {"town": _town()})


func _take() -> Dictionary:
	return SiegeOrders.take_terms(data, state, _town(), courier.target, (order as CourierOrder.Terms).offer)


func _town() -> String:
	return (order as CourierOrder.Terms).town
