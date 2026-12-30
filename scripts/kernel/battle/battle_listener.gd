class_name BattleListener
extends NewsListener
## What the battles hear of (NewsRegister): the battle tasks of a regiment whose orders have lapsed end (BattleTaskSystem).

const __NAME := "battle"


func subject() -> String:
	return __NAME


func wake(repo: DataRepository, state: GameState, news: News) -> void:
	if news is OrdersLapsed:
		var lapsed := news as OrdersLapsed
		BattleTaskSystem._clear(state, lapsed.code, lapsed.why)
	else:
		super(repo, state, news)
