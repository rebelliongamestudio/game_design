class_name SupplyPointClearOrder
extends SupplyOrder
## SUPPLY_POINT_CLEAR: the town that feeds a regiment is to send no more wagons (SupplyLines). params: regiment.


func refusal(_fee: float) -> Dictionary:
	var why := _rider_refusal(false)
	if not Msg.is_ok(why):
		return why
	var code := String(params["regiment"])
	return Msg.ok() if SupplyLines.line(state, code) != null else Msg.make("order.refused.no_supply_point", {"regiment": code})


func carry_out() -> void:
	var code := String(params["regiment"])
	var town := SupplyLines.town_of(state, code)
	var sent := _ride(data, state, effects, code, CourierOrder.Supply.new("SUPPLY_POINT_CLEAR", town), town, false,
		Msg.make("outcome.carry.stop_wagons", {"town": town}), Msg.make("outcome.carry.to_town_stop", {"town": town}))
	SupplyLines.rides_with(state, code, sent.order_id)
