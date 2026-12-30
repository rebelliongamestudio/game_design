class_name DayEvents
extends RefCounted
## What a day that is over brought, from its journal and the month's turn, as the events the kernel tells
## (KernelEvent.OF_A_DAY). They come in the order of the day's phases (DayResolution.PHASES), and of one phase in the
## order its rules wrote them. The columns that arrived in the tactical steps come before the battles that ended in them.

## `idled` and `hazards` are the month's, empty on any other day (TickEngine.newly_idle, month_hazard_news).
static func of(journal: DayJournal, day: int, idled: Array, hazards: Array) -> Array[KernelEvent]:
	var out: Array[KernelEvent] = []
	for work: Dictionary in journal.works:
		out.append(KernelEvent.WorkFinished.new(int(work["cell"]), String(work["building"])))
	for said: Dictionary in journal.attacks_ended:
		if not CampBurning.is_end(said):   # the hunt after a foe ends as the day begins
			out.append(KernelEvent.AttackEnded.new(said))
	for row: Dictionary in journal.couriers:
		out.append(KernelEvent.OfCourier.new(row))
	for code: String in journal.arrivals:
		out.append(KernelEvent.ColumnArrived.new(code))
	out.append_array(__battles_over(journal.battles))
	out.append_array(__battles_over(SiegeSystem.battles_called_off(journal.sieges)))
	for news in journal.sieges:
		var turn := __of_town(news as SiegeNews.Before)
		if turn != null:
			out.append(turn)
	for raid: Dictionary in RaidSystem.news(journal.raids):
		out.append(KernelEvent.RaidBegan.new(raid["place"]) if String(raid["kind"]) == "raid_begin" \
			else KernelEvent.RaidSpoils.new(raid["place"], int(raid["spoils"])))
	for said: Dictionary in journal.attacks_ended:
		if CampBurning.is_end(said):   # a camp is burnt once the day's fighting is over
			out.append(KernelEvent.AttackEnded.new(said))
	for row: Dictionary in journal.supply:
		var turn := __of_supply(row)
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
	for one in news:
		if one is BattleNews.Over:
			var over: BattleNews.Over = one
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


## A turn of a supply line; null for what the Marshal's letters alone tell (ArmyLetters).
static func __of_supply(row: Dictionary) -> KernelEvent:
	match String(row["type"]):
		TownsOnTheWay.FED: return KernelEvent.ColumnFed.new(row["regiment"], row["town"], int(row["units"]))
		"front": return KernelEvent.SupplyBarred.new(row["regiment"], row["town"])
		"front_cleared": return KernelEvent.SupplyOpenAgain.new(row["regiment"], row["town"])
	return null
