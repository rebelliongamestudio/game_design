class_name LettersNews
extends NewsListener
## What those who write to the king hear of (NewsRegister).

const NAME := "letters"


func subject() -> String:
	return NAME


## Of what the letters `heard` today (LettersOfTheDay reads their inbox), the battles called off as the town they were
## fought for fell.
static func battles_called_off(heard: Array[News]) -> Array[BattleNews]:
	var out: Array[BattleNews] = []
	for news in heard:
		if not news is BattleOver:
			NewsBus.not_expected(NAME, news)
		# one that ended in the fighting comes with the rest of its day's news (DayJournal.battles)
		elif not (news as BattleOver).in_the_fighting():
			out.append((news as BattleOver).end)
	return out
