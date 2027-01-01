class_name WasteErrand
extends Errand
## PROVINCE_WASTE: the province he rides to is laid waste (ScorchedLand).


func title() -> Dictionary:
	return Msg.make("courier.title.waste", {"province": courier.wastes()})


func carried() -> Dictionary:
	return Msg.make("courier.order.waste")


func _close() -> CourierRide:
	return ScorchedLand.arrive(data, state, courier)
