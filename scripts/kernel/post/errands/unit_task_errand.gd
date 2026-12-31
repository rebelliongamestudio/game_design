class_name UnitTaskErrand
extends Errand
## BATTLE_TASK: a regiment's task in a battle has reached it (BattleTaskSystem). No receipt tells of it.


func has_receipt() -> bool:
	return false


func arrive(_local: bool) -> Delivery:
	var id := (order as CourierOrder.UnitWarrant).unit_task_id
	var task := BattleTaskSystem.task_by_id(state, id)
	if task == null:
		return Delivery.new(Delivery.LAPSED, Msg.make("order.refused.unit_task_unknown_warrant"))
	if task.request.unit != courier.target:
		return Delivery.new(Delivery.LAPSED, Msg.make("order.refused.unit_task_other_recipient"))
	task = BattleTaskSystem.deliver_task(data, state, id)
	return Delivery.new(Delivery.DELIVERED if task.status == UnitTask.RECEIVED else Delivery.LAPSED, task.reason)
