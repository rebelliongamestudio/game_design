class_name CampPitchOrder
extends RegimentOrder
## ARMY_CAMP: a regiment makes a camp where it stands, once the order has reached it (CampOrders.pitch;
## docs/design/GAME_RULES.md, "Camps").


func unfit(reg: Unit) -> Dictionary:
	return CampOrders.pitch_refusal(data, state, reg.regiment_code) if CourierSystem.carries_orders(reg) \
		else Msg.make("order.refused.fleet_no_camp", {"regiment": reg.regiment_code})


func carry_out() -> void:
	_send(data, state, effects, String(params["regiment"]), CourierOrder.new(CampOrders.PITCH), Msg.make("outcome.carry.camp"))
