class_name SupplyListener
extends NewsListener
## What the supply lines hear of (NewsRegister): a regiment whose orders have lapsed is sent nothing more (SupplyLines).


func subject() -> String:
	return "supply_lines"


func wake(_repo: DataRepository, state: GameState, news: News) -> void:
	SupplyLines.retire(state, (news as OrdersLapsed).code)
