class_name BattleTaskCancelOrder
extends UnitTaskOrder
## BATTLE_TASK_CANCEL: the task a regiment has in a battle is taken back, and it fights with its side again
## (BattleTaskSystem). params: those of UnitTaskOrder.


func warrant() -> Dictionary:
	return _warrant_params("cancel")


func carried() -> Dictionary:
	return Msg.make("outcome.carry.task_cancel")
