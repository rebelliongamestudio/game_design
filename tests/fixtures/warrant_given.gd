extends RefCounted
## An order to a unit in a battle, given and not yet received: the step before it is carried out, which the game takes
## in one go. No fee is taken.


## `req`: a BATTLE_TASK, BATTLE_TASK_CANCEL or BATTLE_ORDER request. The order's id.
static func give(repo: DataRepository, state: GameState, req: ActionRequest) -> String:
	if req.action_code == "BATTLE_ORDER":
		var warrant := BattleWarrantOrder.warrant_of(state, req.params)
		return warrant.id if BattleOrders.issue(repo, state, warrant).is_ok() else ""
	var task := (CrownOrders.of(repo, state, req) as UnitTaskOrder).warrant()
	return String(task["id"]) if BattleTaskSystem.issue_task(repo, state, task).is_ok() else ""
