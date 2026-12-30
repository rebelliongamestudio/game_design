class_name OutsideListener
extends NewsListener
## What the screens are told of (NewsRegister): it goes out of the kernel as the day is over (DayEvents). The one listener
## that is no subject's, and so has a name of its own.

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
