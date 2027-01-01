class_name ArmySeatOrder
extends RegimentOrder
## ARMY_SEAT: a regiment that camps by a town of the crown's takes its seat (ArmySeats; docs/design/GAME_RULES.md).


func unfit(reg: Unit) -> Dictionary:
	var code := reg.regiment_code
	if not CourierSystem.carries_orders(reg):
		return Msg.make("order.refused.seat_no_town", {"regiment": code})
	var town := ArmySeats.camped_by(data, state, code)
	if town == "":
		return Msg.make("order.refused.seat_not_camped", {"regiment": code})
	return Msg.ok() if ArmySeats.seat_of(data, state, town) != code \
		else Msg.make("order.refused.seat_already_held", {"regiment": code, "town": town})


func carry_out() -> void:
	_send(data, state, effects, String(params["regiment"]), CourierOrder.new("ARMY_SEAT"), Msg.make("outcome.carry.seat"))
