class_name CouncilListener
extends NewsListener
## What the council and its story hear of (NewsRegister): the war's beats turn on the battles the hosts fought (WarBeats).

const NAME := "council"


func subject() -> String:
	return NAME


## What came of the day's battles, read as the raids' day is over.
class Heard:
	extends RefCounted
	var over: Array[BattleNews.Over] = []
	var left: Array[UnitLeft] = []


static func of_battles(state: GameState) -> Heard:
	var out := Heard.new()
	for news in NewsBus.collect(state, NAME):
		if news is UnitLeft:
			out.left.append(news)
		elif not news is BattleOver:
			NewsBus.not_expected(NAME, news)
		# one called off as its town fell never counted here
		elif (news as BattleOver).in_the_fighting():
			out.over.append((news as BattleOver).end)
	return out
