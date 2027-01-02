class_name DayEvents
extends RefCounted
## What a day that is over brought, as the events the kernel tells
## (KernelEvent.OF_A_DAY). They come in the order of the day's phases (DayResolution.PHASES), and of one phase in the
## order its rules wrote them. The columns that arrived in the tactical steps come before the battles that ended in them.

## `outside` is what the bus brought (OutsideListener), `works` the works that came far enough to be news (advanced).
static func of(day: int, outside: OutsideListener.Heard, works: Array[KernelEvent] = []) -> Array[KernelEvent]:
	var out: Array[KernelEvent] = []
	for news in outside.buildings_done:
		out.append(KernelEvent.WorkFinished.new(news.cell, news.building))
	out.append_array(works)
	for said in outside.attacks_over:   # the hunt after a foe ends as the day begins
		out.append(KernelEvent.AttackEnded.new(said))
	for ride in outside.rides:
		out.append(KernelEvent.OfCourier.new(ride))
	for code in outside.arrivals:
		out.append(KernelEvent.ColumnArrived.new(code))
	out.append_array(__battles_over(outside.battles_over))
	for news in outside.sieges:
		var turn := __of_town(news)
		if turn != null:
			out.append(turn)
	for raid in outside.raids:
		if raid is SpoilsPaid:
			out.append(KernelEvent.RaidSpoils.new(raid.place, (raid as SpoilsPaid).spoils))
		else:
			out.append(KernelEvent.RaidBegan.new(raid.place))
	for said in outside.camp_errands_over:   # a camp is burnt once the day's fighting is over
		out.append(KernelEvent.AttackEnded.new(said))
	for news in outside.of_supply:
		out.append(__of_supply(news))
	for news in outside.buildings_idle:
		out.append(KernelEvent.BuildingIdle.new(news.cell, news.building, news.missing))
	for said in outside.hazards:
		out.append(KernelEvent.HazardNews.new(said))
	for event in out:
		event.day = day
	return out


static func __battles_over(news: Array[BattleNews]) -> Array[KernelEvent]:
	var out: Array[KernelEvent] = []
	for over: BattleNews.Over in news:
		out.append(KernelEvent.BattleEnded.new(over.battle_id, over.field.town if over.field != null else "", over.winner))
	return out


## A turn of a siege; null for the quiet days, the breaches and the terms, which are told by letter alone.
static func __of_town(told: SiegeNews) -> KernelEvent:
	if told is SiegeNews.Passed:
		return KernelEvent.TownPassed.new(told.town, (told as SiegeNews.Passed).to)
	var news := told as SiegeNews.Before
	match news.kind if news != null else "":
		"siege_begin": return KernelEvent.TownBesieged.new(news.town, news.host)
		"siege_repulsed": return KernelEvent.StormRepulsed.new(news.town, news.host)
		"siege_lifted": return KernelEvent.SiegeLifted.new(news.town, news.host)
		"siege_fallen": return KernelEvent.TownLost.new(news.town, news.host, (news as SiegeNews.Fall).won_back_by)
		"siege_liberated": return KernelEvent.TownFreed.new(news.town, news.host)
		"siege_ours_taken": return KernelEvent.TownTaken.new(news.town, news.host, (news as SiegeNews.Fall).won_back_by != "")
		"siege_ours_liberated": return KernelEvent.TownGivenUp.new(news.town, news.host)
	return null


## A turn of a supply line, or a column fed on its way.
static func __of_supply(news: News) -> KernelEvent:
	if news is FedOnTheWay:
		var fed: FedOnTheWay = news
		return KernelEvent.ColumnFed.new(fed.regiment, fed.town, fed.units)
	if news is LineBarred:
		return KernelEvent.SupplyBarred.new((news as LineBarred).regiment, (news as LineBarred).town)
	return KernelEvent.SupplyOpenAgain.new((news as LineOpenAgain).regiment, (news as LineOpenAgain).town)


## The works under way that have passed a share that is news since `start`, by manor and building.
static func advanced(repo: DataRepository, state: GameState, start: DayStart) -> Array[KernelEvent]:
	var before := __shares(start.works, Calendar.absolute_day(start.tick, start.day))
	var now := __shares(state.land.works_under_way(), state.absolute_day())
	var keys := now.keys()
	keys.sort()
	var out: Array[KernelEvent] = []
	for key: String in keys:
		for mark: float in [repo.bal("news_build_milestone_1"), repo.bal("news_build_milestone_2")]:
			if before.get(key, 0.0) < mark and now[key] >= mark and now[key] < 1.0:
				out.append(KernelEvent.WorkAdvanced.new(int(key.get_slice("|", 0)), key.get_slice("|", 1), roundi(mark * 100.0)))
	return out


## Every work's share done on `today`: "cell|building" -> 0..1.
static func __shares(works: Array[ManorWork], today: int) -> Dictionary[String, float]:
	var out: Dictionary[String, float] = {}
	for work in works:
		out["%d|%s" % [work.cell, work.building]] = work.progress(today)
	return out
