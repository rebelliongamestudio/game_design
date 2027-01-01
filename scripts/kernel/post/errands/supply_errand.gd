class_name SupplyErrand
extends Errand
## SUPPLY_POINT_SET and SUPPLY_POINT_CLEAR: the town a regiment draws on, or no longer does (SupplyLines). It rides to that
## town or to the column.


func title() -> Dictionary:
	return super() if courier.to_town() == "" else Msg.make("courier.title.to_town", {"town": courier.to_town()})


func carried() -> Dictionary:
	return Msg.make("courier.order.supply", {"regiment": courier.target})


func said() -> Dictionary:
	var supply := order as CourierOrder.Supply
	return Msg.make("letter.order.supply_withdrawn") if __clears() \
		else Msg.make("letter.order.supply_from", {"town": supply.town, "times": "%.1f" % (float(supply.rate) / 1000.0)})


func _give_here() -> void:
	var supply := order as CourierOrder.Supply
	if not __clears():
		SupplyLines.order_set(state, courier.target, supply.town, supply.rate, courier.id)


func _arrive(_local: bool) -> Delivery:
	var done := SupplyLines.take_clear(state, courier) if __clears() \
		else SupplyLines.take_set(data, state, courier, (order as CourierOrder.Supply).to_town != "")
	match done.type:
		Delivery.STALE:
			return _stale()
		Delivery.DELIVERED:
			done.said = said()
	return done


func __clears() -> bool:
	return order.action_code == "SUPPLY_POINT_CLEAR"
