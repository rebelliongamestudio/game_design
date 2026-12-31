class_name SiegeAssaultErrand
extends SiegeErrand
## SIEGE_ASSAULT: the town is to be stormed.


func carried() -> Dictionary:
	return Msg.make("courier.order.siege_assault", {"town": _town()})


func said() -> Dictionary:
	return Msg.make("letter.order.siege_assault", {"town": _town()})


func _take() -> Dictionary:
	return SiegeOrders.take_assault(data, state, _town(), courier.target)


func _town() -> String:
	return (order as CourierOrder.Assault).town
