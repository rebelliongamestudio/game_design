class_name AreaTasksListener
extends NewsListener
## What the area tasks hear of (NewsRegister): a regiment whose orders have lapsed is under none any more (ArmyTasks).


func subject() -> String:
	return "area_tasks"


func wake(_repo: DataRepository, state: GameState, news: News) -> void:
	var lapsed := news as OrdersLapsed
	ArmyTasks.release(state, lapsed.code, lapsed.why)
