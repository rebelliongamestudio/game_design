class_name SeatErrand
extends ColumnErrand
## ARMY_SEAT: the regiment takes its seat (ArmyGround.take_seat).


func carried() -> Dictionary:
	return Msg.make("courier.order.seat")


func said() -> Dictionary:
	return Msg.make("letter.order.seat")


func _obey(_local: bool) -> Delivery:
	_leave_tasks()
	if _entry() != null:
		ArmyAttack.let_be(Regiment.edit_of(state, courier.target))
		CampBurning.call_off(Regiment.edit_of(state, courier.target))
	if not ArmyGround.take_seat(data, state, courier.target):
		_count()
		return Delivery.new(Delivery.LAPSED)
	BattleMarch.forget(state, courier.target)
	return null
