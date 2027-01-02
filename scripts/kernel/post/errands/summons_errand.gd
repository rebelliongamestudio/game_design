class_name SummonsErrand
extends Errand
## HOUSE_SUMMON: a house is called on, and answers the day he arrives (HouseSummons).


func title() -> Dictionary:
	return Msg.make("courier.title.to_house", {"house": (order as CourierOrder.Summons).house})


func carried() -> Dictionary:
	return Msg.make("courier.order.summons")


func _close() -> CourierRide:
	HouseSummons.arrive(data, state, (order as CourierOrder.Summons).house)
	return CourierSystem.event_of(CourierRide.DELIVERED, courier)
