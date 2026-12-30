class_name LettersNews
extends NewsListener
## What those who write to the king hear of (NewsRegister).

const NAME := "letters"


func subject() -> String:
	return NAME


## What the letters have heard in a day, by kind, each in the order it came.
class Heard:
	extends RefCounted
	var called_off: Array[BattleNews] = []     ## the battles called off as the town they were fought for fell
	var of_regiments: Array[RegimentNews] = []   ## what the Marshal hears of his regiments


## Reads the letters' inbox, which is empty then (LettersOfTheDay).
static func of_the_day(state: GameState) -> Heard:
	var out := Heard.new()
	for news in NewsBus.collect(state, NAME):
		if news is RegimentTold:
			out.of_regiments.append((news as RegimentTold).what)
		elif not news is BattleOver:
			NewsBus.not_expected(NAME, news)
		# one that ended in the fighting comes with the rest of its day's news (DayJournal.battles)
		elif not (news as BattleOver).in_the_fighting():
			out.called_off.append((news as BattleOver).end)
	return out
