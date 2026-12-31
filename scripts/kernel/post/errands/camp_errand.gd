class_name CampErrand
extends ColumnErrand
## ARMY_CAMP: the regiment halts and makes its camp (CampOrders).


func carried() -> Dictionary:
	return Msg.make("courier.order.camp")


func said() -> Dictionary:
	return Msg.make("letter.order.camp")


func _obey(local: bool) -> Delivery:
	var why := CampOrders.pitch(data, state, courier.target, not local)
	if not Msg.is_ok(why):
		return Delivery.new(Delivery.LAPSED, why)
	_leave_tasks()
	return null
