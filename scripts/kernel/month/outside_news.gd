class_name OutsideNews
extends NewsListener
## What is told outside the kernel hears of here (NewsRegister), and goes out as the day is over (DayEvents).

const NAME := "outside"


func subject() -> String:
	return NAME


## The battles that ended in the day that is over, in the order they did.
static func battles_over(state: GameState) -> Array[BattleNews]:
	var out: Array[BattleNews] = []
	for news in NewsBus.collect(state, NAME):
		if news is BattleOver:
			out.append((news as BattleOver).end)
		else:
			NewsBus.not_expected(NAME, news)
	return out
