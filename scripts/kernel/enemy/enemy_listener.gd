class_name EnemyListener
extends NewsListener
## What the enemy's hosts hear of (NewsRegister): a host whose columns were driven from a battle pays its spoils (RaidSystem).

const __NAME := "enemy"


## The name the bus keeps its inbox under.
func subject() -> String:
	return __NAME


## The units that left a battle since the raids' last day.
static func _units_left(state: GameState) -> Array[UnitLeft]:
	var out: Array[UnitLeft] = []
	for news in NewsBus.collect(state, __NAME):
		if news is UnitLeft:
			out.append(news)
		else:
			NewsBus.not_expected(__NAME, news)
	return out
