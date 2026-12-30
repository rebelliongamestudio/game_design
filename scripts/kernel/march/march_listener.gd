class_name MarchListener
extends NewsListener
## What the march hears of (NewsRegister): a regiment whose orders have lapsed is sent nothing more (SupplyLines).

const NAME := "march"


func subject() -> String:
	return NAME


func wake(repo: DataRepository, state: GameState, news: News) -> void:
	if news is OrdersLapsed:
		SupplyLines.retire(state, (news as OrdersLapsed).code)
	else:
		super(repo, state, news)
