class_name RaidListener
extends NewsListener
## What the raids hear of (NewsRegister): a host whose columns were driven from a battle pays its spoils (RaidSystem).

const NAME := "raids"


func subject() -> String:
	return NAME


## The units that left a battle since the raids' last day.
static func units_left(state: GameState) -> Array[UnitLeft]:
	var out: Array[UnitLeft] = []
	for news in NewsBus.collect(state, NAME):
		if news is UnitLeft:
			out.append(news)
		else:
			NewsBus.not_expected(NAME, news)
	return out
