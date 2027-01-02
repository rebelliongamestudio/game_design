@abstract
class_name UnitTaskOrder
extends CrownOrder
## What a task given to one regiment in a battle (BattleTaskOrder) and its recall (BattleTaskCancelOrder) have in common: a
## warrant that BattleTaskSystem issues and a courier carries. Neither names a target. params of both: request_id,
## regiment, battle_id.

## False where a page asks before the king has seen the target: its condition is left out (BattleTaskSystem.refusal_of).
var is_target_seen := true


## The warrant it asks for: a UnitTask.Request's fields.
@abstract func warrant() -> Dictionary


## What the courier carries, in words.
@abstract func carried() -> Dictionary


## The params it may have.
func fields() -> Array[String]:
	return ["request_id", "regiment", "battle_id"]


func _answered_before() -> OrderOutcome:
	if not params.get("request_id", "") is String:
		return OrderOutcome.refused(request.action_code, Msg.make("order.refused.task_request_id_not_text"))
	var task := BattleTaskSystem.task_by_id(state, String(params.get("request_id", "")))
	if task == null:
		return null
	if request.target != "" or task.action_params != params or task.action_outcome.get("action_code", "") != request.action_code:
		return OrderOutcome.refused(request.action_code, Msg.make("order.refused.request_id_reused_unit_task"))
	return OrderOutcome.of_row(task.action_outcome)


## Msg.ok(), or what is wrong with the order as it is written: before anything is asked of the battle.
func _form_refusal() -> Dictionary:
	if request.target != "":
		return Msg.make("order.refused.task_has_no_target")
	return Msg.ok() if params.keys().all(func(field: Variant) -> bool: return field in fields()) \
		else Msg.make("order.refused.task_unknown_param")


func refusal(_fee: float) -> Dictionary:
	var why := _form_refusal()
	if Msg.is_ok(why):
		why = BattleTaskSystem.refusal_of(data, state, warrant(), is_target_seen)
	return why if not Msg.is_ok(why) else _unit_refusal(String(params["regiment"]))


## Msg.ok(), or that `code` is no column of the crown's.
func _unit_refusal(code: String) -> Dictionary:
	return Msg.ok() if Units.realm_of(data, code, state) == data.resolve_realm("player_realm") \
			and CourierSystem.carries_orders(Units.row(data, code, state)) \
		else Msg.make("order.refused.field_unit_not_yours")


func _may_fail() -> bool:
	return true


func carry_out() -> void:
	var asked := warrant()
	var issued := BattleTaskSystem.issue_task(data, state, asked)
	if not issued.is_ok():
		failed = issued.error
		return
	_send(data, state, effects, String(params["regiment"]), CourierOrder.UnitWarrant.new(String(asked["id"])), carried())


func file(outcome: OrderOutcome) -> OrderOutcome:
	var kept := outcome.in_whole_numbers()
	var task := BattleTaskSystem.edit_task(state, String(params["request_id"]))
	task.action_params = params.duplicate(true)
	task.action_outcome = kept.to_dict()
	return kept


## The warrant for `task`, with what both kinds of it name. A model may give a value of the wrong kind:
## BattleTaskSystem.refusal_of says so.
func _warrant_params(task: Variant) -> Dictionary:
	return {"id": params.get("request_id", ""), "unit": params.get("regiment", ""), "battle_id": params.get("battle_id", -1),
		"task": task, "formation": "", "target_unit": params.get("target_unit", ""), "source": "player", "issuer": "",
		"max_route_m": 0, "region": ""}
