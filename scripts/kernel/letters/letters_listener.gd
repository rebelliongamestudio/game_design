class_name LettersListener
extends NewsListener
## What those who write to the king hear of (NewsRegister):
## the news of the war and the sieges in the evening (_of_the_day), the rest as it happens (wake).

const _NAME := "letters"


func subject() -> String:
	return _NAME


## What is written as it happens.
func wake(repo: DataRepository, state: GameState, news: News) -> void:
	if news is ThingMastered:
		MissiveLog.add(repo, state, MonthLetters._mastered(repo, state, repo.learnings[(news as ThingMastered).thing]))
	elif news is LearningOpens:
		MissiveLog.add(repo, state, MonthLetters._learning_open(repo, state, repo.learnings[(news as LearningOpens).thing]))
	elif news is AttackOver:
		MissiveLog.add(repo, state, OrderLetters.attack_ended(repo, state, (news as AttackOver).said))
	elif news is CampBurningOver:
		MissiveLog.add(repo, state, OrderLetters.camp_burning(repo, state, (news as CampBurningOver).said))
	elif news is NoRoomForCamp:
		MissiveLog.add(repo, state, OrderLetters.no_camp(repo, state, (news as NoRoomForCamp).regiment, (news as NoRoomForCamp).why))
	elif news is HostGathers:
		MissiveLog.add(repo, state, SightLetters.raid_rumour(repo, state, EnemyHost.home_m(repo, state, (news as HostGathers).host)))
	elif news is DuesWithheld:
		MissiveLog.add(repo, state, MonthLetters._dues_withheld(repo, state, (news as DuesWithheld).families))
	else:
		super(repo, state, news)


## What the letters have heard in a day, by kind, each in the order it came.
class Heard:
	extends RefCounted
	var called_off: Array[BattleNews] = []     ## the battles called off as the town they were fought for fell
	var of_regiments: Array[RegimentNews] = []   ## what the Marshal hears of his regiments
	var sieges: Array[SiegeNews] = []    ## what happened at the towns
	var raids: Array[RaidTold] = []      ## raids begun and spoils paid
	var of_hosts: Array[HostNews] = []   ## what the enemy's hosts did, in the order it is told in (__of_hosts)


## Reads the letters' inbox, which is empty then (LettersOfTheDay).
static func _of_the_day(state: GameState) -> Heard:
	var out := Heard.new()
	var hosts: Array[HostTold] = []
	for news in NewsBus.collect(state, _NAME):
		if news is HostTold:
			hosts.append(news)
		elif news is SiegeTold:
			out.sieges.append((news as SiegeTold).what)
		elif news is RaidTold:
			out.raids.append(news)
		elif news is RegimentTold:
			out.of_regiments.append((news as RegimentTold).what)
		elif news is LineBarred:
			out.of_regiments.append(RegimentNews.of_supply(RegimentNews.FRONT, (news as LineBarred).regiment, (news as LineBarred).town))
		elif news is LineOpenAgain:
			out.of_regiments.append(RegimentNews.of_supply(RegimentNews.FRONT_CLEARED, (news as LineOpenAgain).regiment, (news as LineOpenAgain).town))
		elif not news is BattleOver:
			NewsBus.not_expected(_NAME, news)
		# one that ended in the fighting comes with the rest of its day's news (DayJournal.battles)
		elif not (news as BattleOver).in_the_fighting():
			out.called_off.append((news as BattleOver).end)
	out.of_hosts = __of_hosts(hosts)
	return out


## What the spies brought came in the morning and is told in the evening, before what was seen that day of a host's
## food. What the king knows for himself (HostNews.Turn.cause) is not told.
static func __of_hosts(told: Array[HostTold]) -> Array[HostNews]:
	var out: Array[HostNews] = []
	var from_spies: Array[HostNews] = []
	var seen: Array[HostNews] = []
	for news in told:
		var turn := news.what as HostNews.Turn
		if turn != null and turn.cause != "":
			continue
		var phase := DayResolution.PHASES[news.step] if news.step >= 0 else ""
		(from_spies if phase == "COURIERS" else seen if phase == "REPORTS" else out).append(news.what)
	return out + from_spies + seen
