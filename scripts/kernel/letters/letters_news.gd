class_name LettersNews
extends NewsListener
## What those who write to the king hear of (NewsRegister).

const NAME := "letters"


func subject() -> String:
	return NAME


## The battles called off today as the town they were fought for fell, read as the day's letters are written.
static func battles_called_off(state: GameState) -> Array[BattleNews]:
	var out: Array[BattleNews] = []
	for news in NewsBus.collect(state, NAME):
		# one that ended in the fighting comes with the rest of its day's news (DayJournal.battles)
		if not (news as BattleOver).in_the_fighting():
			out.append((news as BattleOver).end)
	return out
