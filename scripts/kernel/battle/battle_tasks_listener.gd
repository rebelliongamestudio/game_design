class_name BattleTasksListener
extends NewsListener
## What the battle tasks hear of (NewsRegister): those of a regiment whose orders have lapsed end (BattleTaskSystem).


func subject() -> String:
	return "battle_tasks"


func wake(_repo: DataRepository, state: GameState, news: News) -> void:
	var lapsed := news as OrdersLapsed
	BattleTaskSystem.clear(state, lapsed.code, lapsed.why)
