class_name RegimentsListener
extends NewsListener
## What the regiments' subject hears of (NewsRegister): a regiment whose orders have lapsed is under no area task any more
## (ArmyTasks), and who was emptied or left the king's service may stand in no army of his (ArmyGroups).

const __NAME := "regiments"


func subject() -> String:
	return __NAME


func wake(repo: DataRepository, state: GameState, news: News) -> void:
	if news is OrdersLapsed:
		var lapsed := news as OrdersLapsed
		ArmyTasks._forget(state, lapsed.code, lapsed.why)
	else:
		super(repo, state, news)


## The units that were emptied or left the king's service since this was last asked.
static func _gone(state: GameState) -> Array[String]:
	var out: Array[String] = []
	for news in NewsBus.collect(state, __NAME):
		if news is UnitEmptied:
			out.append((news as UnitEmptied).code)
		elif news is UnitLeftService:
			out.append((news as UnitLeftService).code)
		else:
			NewsBus.not_expected(__NAME, news)
	return out
