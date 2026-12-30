class_name DayEvents
extends RefCounted
## What a day that is over brought, from its journal and the month's turn, as the events the kernel tells
## (KernelEvent.OF_A_DAY). They come in the order of the day's phases (DayResolution.PHASES), and of one phase in the
## order its rules wrote them. The columns that arrived in the tactical steps come before the battles that ended in them.

## `works` are the works that came far enough to be news (advanced); `idled` and `hazards` are the month's, empty on any other day
## (TickEngine.newly_idle, month_hazard_news); `outside` what the bus brought (OutsideListener).
static func of(journal: DayJournal, day: int, idled: Array, hazards: Array, works: Array[KernelEvent] = [],
		outside := OutsideListener.Heard.new()) -> Array[KernelEvent]:
	var out: Array[KernelEvent] = []
	for work: Dictionary in journal.works:
		out.append(KernelEvent.WorkFinished.new(int(work["cell"]), String(work["building"])))
	out.append_array(works)
	for said: Dictionary in journal.attacks_ended:
		if not CampBurning.is_end(said):   # the hunt after a foe ends as the day begins
			out.append(KernelEvent.AttackEnded.new(said))
	for ride in journal.couriers:
		out.append(KernelEvent.OfCourier.new(ride.clone() as CourierRide))
	for code: String in journal.arrivals:
		out.append(KernelEvent.ColumnArrived.new(code))
	out.append_array(__battles_over(outside.battles_over))
	for news in journal.sieges:
		var turn := __of_town(news as SiegeNews.Before)
		if turn != null:
			out.append(turn)
	for raid in RaidSystem.news(journal.raids):
		if raid is RaidNews.Begun:
			out.append(KernelEvent.RaidBegan.new((raid as RaidNews.Begun).place))
		else:
			out.append(KernelEvent.RaidSpoils.new((raid as RaidNews.Spoils).place, (raid as RaidNews.Spoils).spoils))
	for said: Dictionary in journal.attacks_ended:
		if CampBurning.is_end(said):   # a camp is burnt once the day's fighting is over
			out.append(KernelEvent.AttackEnded.new(said))
	for news in outside.of_supply:
		var turn := __of_supply(news)
		if turn != null:
			out.append(turn)
	for idle: Dictionary in idled:
		out.append(KernelEvent.BuildingIdle.new(int(idle["cell"]), String(idle["building"]), idle["missing"]))
	for said: Dictionary in hazards:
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
static func __of_town(news: SiegeNews.Before) -> KernelEvent:
	match news.kind if news != null else "":
		"siege_begin": return KernelEvent.TownBesieged.new(news.town, news.host)
		"siege_repulsed": return KernelEvent.StormRepulsed.new(news.town, news.host)
		"siege_lifted": return KernelEvent.SiegeLifted.new(news.town, news.host)
		"siege_fallen": return KernelEvent.TownLost.new(news.town, news.host)
		"siege_liberated": return KernelEvent.TownFreed.new(news.town, news.host)
		"siege_ours_taken": return KernelEvent.TownTaken.new(news.town, news.host)
		"siege_ours_liberated": return KernelEvent.TownGivenUp.new(news.town, news.host)
	return null


## A turn of a supply line, or a column fed on its way; null for what the Marshal's letters alone tell (ArmyLetters).
static func __of_supply(news: News) -> KernelEvent:
	if news is FedOnTheWay:
		var fed: FedOnTheWay = news
		return KernelEvent.ColumnFed.new(fed.regiment, fed.town, fed.units)
	var what := (news as RegimentTold).what
	match what.kind:
		RegimentNews.FRONT: return KernelEvent.SupplyBarred.new(what.regiment, (what as RegimentNews.Supply).town)
		RegimentNews.FRONT_CLEARED: return KernelEvent.SupplyOpenAgain.new(what.regiment, (what as RegimentNews.Supply).town)
	return null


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
