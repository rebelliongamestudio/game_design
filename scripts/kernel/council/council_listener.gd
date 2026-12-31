class_name CouncilListener
extends NewsListener
## What the council and its story hear of (NewsRegister): the war's beats turn on the battles the hosts fought
## and the towns they took (WarBeats), its factions on who is dead or gone (FactionCourse), and events of the story on a realm's development (DevelopmentFlags) and on what ours has mastered.

const NAME := "council"


## The name it listens by.
func subject() -> String:
	return NAME


## At once: what the king orders next may ask the story's flags already.
func wake(repo: DataRepository, state: GameState, news: News) -> void:
	if news is DevelopmentTierMoved:
		DevelopmentFlags._raise(repo, state, news as DevelopmentTierMoved)
	elif news is ThingMastered:
		EventState.set_down(state, Learnings.FLAG + (news as ThingMastered).thing)
	elif news is TownFell:
		WarBeats._hear_of_a_town(repo, state, news as TownFell)
	elif news is PersonGone:
		FactionCourse._lose(repo, state, (news as PersonGone).who)
	else:
		super(repo, state, news)


## What came of the day's battles, read as the raids' day is over.
class Heard:
	extends RefCounted
	var over: Array[BattleNews.Over] = []
	var left: Array[UnitLeft] = []


static func _of_battles(state: GameState) -> Heard:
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
