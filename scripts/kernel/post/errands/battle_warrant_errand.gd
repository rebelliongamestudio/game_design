class_name BattleWarrantErrand
extends Errand
## BATTLE_ORDER: one of the king's orders for a battle has reached its commander (BattleOrders). A battle's warrants are
## nobody else's: no receipt tells of them.


func has_receipt() -> bool:
	return false


func arrive(_local: bool) -> Delivery:
	var id := (order as CourierOrder.BattleWarrant).battle_order_id
	if BattleOrder.find(state, id) == null:
		return Delivery.new(Delivery.LAPSED, Msg.make("order.refused.warrant_unknown"))
	var fought := BattleOrders.deliver(data, state, id)
	return Delivery.new(Delivery.DELIVERED if fought.status == BattleOrder.DELIVERED else Delivery.LAPSED, fought.reason)
