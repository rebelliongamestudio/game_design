class_name GroupsNews
extends NewsListener
## What the king's armies, the groups he selects together, hear of (NewsRegister): who can be in one no longer (ArmyGroups).

const NAME := "army_groups"


func subject() -> String:
	return NAME


## The units that were emptied or left the king's service since this was last asked.
static func gone(state: GameState) -> Array[String]:
	var out: Array[String] = []
	for news in NewsBus.collect(state, NAME):
		if news is UnitEmptied:
			out.append((news as UnitEmptied).code)
		elif news is UnitLeftService:
			out.append((news as UnitLeftService).code)
		else:
			NewsBus.not_expected(NAME, news)
	return out
