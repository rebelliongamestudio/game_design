class_name MarchErrand
extends ColumnErrand
## ARMY_MARCH: to a place, after a foe, or to burn a host's camp.


func carried() -> Dictionary:
	var march := order as CourierOrder.March
	if march.foe != "":
		return Msg.make("courier.order.attack", {"foe": ArmyAttack.name_of(data, state, march.foe)})
	return Msg.make("courier.order.burn" if march.burn != "" else "courier.order.march")


func said() -> Dictionary:
	var march := order as CourierOrder.March
	if march.foe != "":
		return Msg.make("letter.order.attack", {"foe": ArmyAttack.name_of(data, state, march.foe)})
	return Msg.make("letter.order.burn" if march.burn != "" else "letter.order.march")


func _obey(_local: bool) -> Delivery:
	var code := courier.target
	if state.force.military_rosters.has(code) and not MilitaryCommanders.is_led(data, state, code):
		return Delivery.new(Delivery.LAPSED, Msg.make("courier.said.no_commander"))
	_leave_tasks()
	var march := order as CourierOrder.March
	ArmyRoute.set_march_m(data, state, code, march.dest(), march.waypoints())
	if march.foe != "" and _entry() != null:
		ArmyAttack.follow(Regiment.edit_of(state, code), march.foe)
	if march.burn != "" and _entry() != null:
		CampBurning.send(Regiment.edit_of(state, code), march.burn)
	return null
