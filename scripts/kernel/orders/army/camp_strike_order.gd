class_name CampStrikeOrder
extends RegimentOrder
## ARMY_CAMP_STRIKE: a regiment takes its camp down, once the order has reached it (CampOrders.strike;
## docs/design/GAME_RULES.md, "Camps").


func unfit(reg: Unit) -> Dictionary:
	return CampOrders.strike_refusal(state, reg.regiment_code) if CourierSystem.carries_orders(reg) \
		else Msg.make("order.refused.fleet_no_camp", {"regiment": reg.regiment_code})


func carry_out() -> void:
	_send(data, state, effects, String(params["regiment"]), CourierOrder.new(CampOrders.STRIKE), Msg.make("outcome.carry.camp_strike"))
