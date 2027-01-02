@abstract
class_name AreaTaskOrder
extends CrownOrder
## What a task given to regiments in a circle of the map (ArmyTaskOrder) and its recall (ArmyTaskCancelOrder) have in
## common: ArmyTasks files it under a request id and a courier rides to each regiment. Neither names a target. params of
## both: request_id, task_id.


## The params it may have.
@abstract func fields() -> Array[String]


## Msg.ok(), or why the task cannot be; `told` is filled with the regiments a courier rides to.
@abstract func task_refusal(told: Array[String]) -> Dictionary


func _answered_before() -> OrderOutcome:
	if not params.get("request_id", "") is String:
		return OrderOutcome.refused(request.action_code, _malformed())
	var rid := String(params.get("request_id", ""))
	var task := ArmyTasks.task_by_request(state, rid)
	if task == null:
		return null
	var kept := task.requests[rid].outcome
	if request.target != "" or task.requests[rid].params != params or kept.is_empty() or kept["action_code"] != request.action_code:
		return OrderOutcome.refused(request.action_code, Msg.make("order.refused.request_id_reused_area_task"))
	return OrderOutcome.of_row(kept)


## The free preview decides, in its words; then the chancery must afford the filing and a courier for every regiment
## that needs a new one.
func refusal(_fee: float) -> Dictionary:
	if request.target != "" or not params.get("request_id", null) is String or String(params["request_id"]) == "" \
			or not params.keys().all(func(field: Variant) -> bool: return field in fields()):
		return _malformed()
	var told: Array[String] = []
	var why := task_refusal(told)
	if not Msg.is_ok(why):
		return why
	var gold := OrderCost.gold_of(data, request.action_code) + ArmyTasks.courier_fees(data, state, told)
	if Purses.available_gold(state) < gold:
		return Purses.too_dear(state, gold, Msg.make("order.refused.task_cannot_pay"))
	return Msg.ok()


func _malformed() -> Dictionary:
	return Msg.make("order.refused.task_bad_params")


func _may_fail() -> bool:
	return true


## Files the task that was `issued` under the request, and sends its couriers. `what` they carry, in words.
func _ride_out(issued: ArmyTasks.Issued, what: Dictionary) -> void:
	ArmyTasks.keep_request(state, issued.id, String(params["request_id"]), params)
	for code in issued.units:
		_before_ride(code)
		_send(data, state, effects, code, CourierOrder.AreaWarrant.new(issued.id, issued.revision), what)


## What a regiment is told first of, before its courier sets out.
func _before_ride(_code: String) -> void:
	pass


func file(outcome: OrderOutcome) -> OrderOutcome:
	var kept := outcome.in_whole_numbers()
	ArmyTasks.file_receipt(state, String(params["request_id"]), kept)
	return kept
