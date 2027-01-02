class_name SupplyCarryOrder
extends SupplyOrder
## SUPPLY_CARRY_SET: how many days of food a regiment carries with it (CarryLoad; docs/design/GAME_RULES.md, "Supply").
## params: regiment, days, one of the loads of the table.


func refusal(_fee: float) -> Dictionary:
	var why := _rider_refusal(true)
	if not Msg.is_ok(why):
		return why
	var days := int(params.get("days", 0))
	return Msg.ok() if data.army_carry_loads.any(func(load: CarryLoad) -> bool: return load.days == days) \
		else Msg.make("order.refused.bad_carry_days")


func carry_out() -> void:
	var days := int(params["days"])
	_send(data, state, effects, String(params["regiment"]), CourierOrder.Carry.new(days), Msg.make("outcome.carry.carry_days", {"n": days}))
