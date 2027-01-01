class_name MarchListener
extends NewsListener
## What the march hears of (NewsRegister): a regiment whose orders have lapsed is sent nothing more
## (SupplyLines) and goes nowhere for a task any more (ArmyRoute).

const __NAME := "march"


func subject() -> String:
	return __NAME


func wake(repo: DataRepository, state: GameState, news: News) -> void:
	if news is OrdersLapsed:
		var code := (news as OrdersLapsed).code
		SupplyLines._retire(state, code)
		ArmyRoute.end_errand(state, code)
	else:
		super(repo, state, news)
