class_name SiegeListener
extends NewsListener
## What the sieges hear of (NewsRegister): what was fought at the towns in a day, which tells whether a storm was
## (SiegeSystem).

const __NAME := "siege"


func subject() -> String:
	return __NAME


## What was fought at the towns since this was last asked.
static func _fights(state: GameState) -> Array[FoughtAtTown]:
	var out: Array[FoughtAtTown] = []
	for news in NewsBus.collect(state, __NAME):
		if news is FoughtAtTown:
			out.append(news)
		else:
			NewsBus.not_expected(__NAME, news)
	return out
