class_name GroupsNews
extends NewsListener
## What the king's armies, the groups he selects together, hear of (NewsRegister): who can be in one no longer (ArmyGroups).

const NAME := "army_groups"


func subject() -> String:
	return NAME


## The units that were emptied or left the king's service since this was last asked.
static func gone(state: GameState) -> Array[String]:
	return __units(NewsBus.collect(state, NAME))


## Those whose news still waits to be read.
static func to_come(state: GameState) -> Array[String]:
	return __units(NewsBus.waiting(state, NAME))


static func __units(came: Array[News]) -> Array[String]:
	var out: Array[String] = []
	for news in came:
		if news is UnitEmptied:
			out.append((news as UnitEmptied).code)
		elif news is UnitLeftService:
			out.append((news as UnitLeftService).code)
		else:
			NewsBus.not_expected(NAME, news)
	return out
