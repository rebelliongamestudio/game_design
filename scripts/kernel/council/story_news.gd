class_name StoryNews
extends NewsListener
## What the story hears of (NewsRegister): the war's beats turn on the battles the hosts fought (WarBeats).

const NAME := "story"


func subject() -> String:
	return NAME


## The ends of the day's battles, read as the raids' day is over.
static func battles_over(state: GameState) -> Array[BattleNews]:
	var out: Array[BattleNews] = []
	for news in NewsBus.collect(state, NAME):
		# one called off as its town fell never counted here
		if (news as BattleOver).in_the_fighting():
			out.append((news as BattleOver).end)
	return out
