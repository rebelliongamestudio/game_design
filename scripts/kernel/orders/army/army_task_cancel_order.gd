class_name ArmyTaskCancelOrder
extends AreaTaskOrder
## ARMY_TASK_CANCEL: the regiments of a task are called off it (ArmyTasks.cancel). params: those of AreaTaskOrder.


func fields() -> Array[String]:
	return ["request_id", "task_id"]


func task_refusal(told: Array[String]) -> Dictionary:
	var task := ArmyTask.find(state, str(params.get("task_id", "")))
	if task == null:
		return Msg.make("order.refused.task_no_task")
	told.assign(task.live_units())
	return Msg.ok() if not told.is_empty() else Msg.make("order.refused.task_task_over")


func carry_out() -> void:
	var issued := ArmyTasks.cancel(state, str(params["task_id"]), String(params["request_id"]))
	if issued.is_ok():
		_ride_out(issued, Msg.make("outcome.carry.area_recall"))
	else:
		failed = issued.error
