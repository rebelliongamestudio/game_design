extends RefCounted
## An order to a unit in a battle that is still on the road, as a save from before such orders arrived at
## once holds it: given and not yet received, its rider on his way. No fee is taken.


## `req`: a BATTLE_TASK, BATTLE_TASK_CANCEL or BATTLE_ORDER request.
static func send(repo: DataRepository, state: GameState, req: ActionRequest) -> Courier:
	var order: CourierOrder
	if req.action_code == "BATTLE_ORDER":
		var warrant := BattleWarrantOrder.warrant_of(state, req.params)
		if not BattleOrders.issue(repo, state, warrant).is_ok():
			return null
		order = CourierOrder.BattleWarrant.new(warrant.id)
	else:
		var task := (CrownOrders.of(repo, state, req) as UnitTaskOrder).warrant()
		if not BattleTaskSystem.issue_task(repo, state, task).is_ok():
			return null
		order = CourierOrder.UnitWarrant.new(String(task["id"]))
	return CourierSystem.dispatch(repo, state, CourierKind.ORDINARY, String(req.params["regiment"]), order)
