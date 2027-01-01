class_name ArmyTaskOrder
extends AreaTaskOrder
## ARMY_TASK: regiments are given a task in a circle of the map, or the one they have is changed (ArmyTasks;
## docs/design/GAME_RULES.md). params besides those of AreaTaskOrder: kind, one of TaskKind.carried_out, unit_codes,
## center_x_m, center_y_m, radius_m, known_target_id, encounter_policy; a task_id names the task that changes.


func fields() -> Array[String]:
	return ["request_id", "task_id", "kind", "unit_codes", "center_x_m", "center_y_m", "radius_m", "known_target_id", "encounter_policy"]


## A kind that nothing carries out is refused before anything else is asked, as an order that is not built is.
func _answered_before() -> OrderOutcome:
	var answered := super()
	var kind := str(params.get("kind", ""))
	if answered == null and kind in TaskKind.UNBUILT:
		return OrderOutcome.refused(request.action_code, Msg.make("order.refused.not_built", {"action": TaskKind.name_of(data, kind)}))
	return answered


func choices() -> Array[OrderChoice]:
	return [OrderChoice.new("Kinds for %s: %s" % [request.action_code, "|".join(PackedStringArray(TaskKind.carried_out(data)))])]


func task_refusal(told: Array[String]) -> Dictionary:
	if not params.get("unit_codes", null) is Array or not params.get("kind", null) is String \
			or not params.get("center_x_m", null) is int or not params.get("center_y_m", null) is int or not params.get("radius_m", null) is int:
		return _malformed()
	var shown := ArmyTasks.preview(data, state, data.resolve_realm("player_realm"), __asked())
	if not shown.is_ok():
		return shown.error
	told.assign(params["unit_codes"])
	var task_id := str(params.get("task_id", ""))
	if task_id == "":
		return Msg.ok()
	var task := ArmyTask.find(state, task_id)
	if task == null:
		return Msg.make("order.refused.task_no_task")
	var sorted := told.duplicate()
	sorted.sort()
	if sorted != task.held_units():
		return Msg.make("order.refused.task_task_units")
	return Msg.ok() if not task.live_units().is_empty() else Msg.make("order.refused.task_task_over")


func carry_out() -> void:
	var issued := ArmyTasks.issue(data, state, __asked(), String(params["request_id"]))
	if not issued.is_ok():
		failed = issued.error
		return
	var center := Vector2i(int(params["center_x_m"]), int(params["center_y_m"]))
	judged = {"kind": params["kind"], "abroad": int(MarchAbroad.leads(data, state, [MapCoords.metres_to_pack(data, center)]))}
	_ride_out(issued, Msg.make("outcome.carry.area_task", {"kind": ArmyTask.find(state, issued.id).label(data)}))


func _before_ride(code: String) -> void:
	if state.orders.strike_draft(code):
		note("war_draft", Msg.make("outcome.army.draft_set_aside", {"regiment": code}))


## The task as ArmyTasks reads it: the params, its id under the name it has there.
func __asked() -> Dictionary:
	return params.merged({"id": str(params.get("task_id", ""))}, true)
