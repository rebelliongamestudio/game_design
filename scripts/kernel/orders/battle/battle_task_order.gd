class_name BattleTaskOrder
extends UnitTaskOrder
## BATTLE_TASK: one regiment in a battle is given a task of its own (BattleTaskSystem; docs/design/GAME_RULES.md,
## "Battles"). params besides those of UnitTaskOrder: task, target_unit, formation, max_route_m, region.

const __BOUNDS: Array[String] = ["formation", "max_route_m", "region"]


func fields() -> Array[String]:
	return super() + (["task", "target_unit"] as Array[String]) + __BOUNDS


func _form_refusal() -> Dictionary:
	if request.target == "" and str(params.get("task", "")) == "cancel":
		return Msg.make("order.refused.task_use_cancel")
	return super()


func _unit_refusal(code: String) -> Dictionary:
	return Msg.make("order.refused.unit_task_leaving") if BattleEngagement.leaving(state, Battle.of(state, code), code) else super(code)


func warrant() -> Dictionary:
	var asked := _warrant_params(params.get("task", ""))
	for field: String in __BOUNDS:
		asked[field] = params.get(field, asked[field])
	return asked


func carried() -> Dictionary:
	return Msg.make("outcome.carry.task", {"task": BattleOrderRule.word(data, String(params["task"]))})
