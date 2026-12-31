class_name CampStrikeErrand
extends ColumnErrand
## ARMY_CAMP_STRIKE: the regiment takes its camp down (CampOrders).


func carried() -> Dictionary:
	return Msg.make("courier.order.camp_strike")


func said() -> Dictionary:
	return Msg.make("letter.order.camp_strike")


func _obey(local: bool) -> Delivery:
	var why := CampOrders.strike(state, courier.target, not local)
	return null if Msg.is_ok(why) else Delivery.new(Delivery.LAPSED, why)
