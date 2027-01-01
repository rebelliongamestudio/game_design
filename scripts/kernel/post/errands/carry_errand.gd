class_name CarryErrand
extends Errand
## SUPPLY_CARRY_SET: how many days of stores a regiment carries. It has its own newest-wins count (`carry_order_id`).


func carried() -> Dictionary:
	return Msg.make("courier.order.carry", {"n": (order as CourierOrder.Carry).days})


func said() -> Dictionary:
	return Msg.make("letter.order.carry", {"days": (order as CourierOrder.Carry).days})


func _arrive(local: bool) -> Delivery:
	var entry: Regiment = state.force.regiments.get(courier.target)
	if entry == null or entry.carry_order_id > courier.id:
		return _stale()
	ArmyStores.set_load(Regiment.edit_of(state, courier.target), (order as CourierOrder.Carry).days, courier.id)
	return super(local)
