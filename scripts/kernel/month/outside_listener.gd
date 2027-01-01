class_name OutsideListener
extends NewsListener
## What the screens are told of (NewsRegister): it goes out of the kernel as the day is over (DayEvents). The one listener
## that is no subject's, and so has a name of its own.

const _NAME := "outside"


func subject() -> String:
	return _NAME


## What came in a day, by kind, each in the order it did.
class Heard:
	extends RefCounted
	var buildings_done: Array[BuildingStands] = []
	var battles_over: Array[BattleNews] = []
	var sieges: Array[SiegeNews] = []   ## what happened at the towns
	var raids: Array[RaidTold] = []   ## begun, and spoils paid
	var attacks_over: Array[Dictionary] = []   ## how each ended, a message (AttackOver)
	var camp_errands_over: Array[Dictionary] = []   ## the same (CampBurningOver)
	var rides: Array[CourierRide] = []
	var arrivals: Array[String] = []   ## the regiments that came to rest
	var of_supply: Array[News] = []   ## FedOnTheWay, LineBarred and LineOpenAgain
	var buildings_idle: Array[BuildingIdles] = []
	var hazards: Array[Dictionary] = []   ## what they did, messages (HazardTold)


## Reads the inbox of the day that is over, which is empty then.
static func _of_the_day(state: GameState) -> Heard:
	var out := Heard.new()
	for news in NewsBus.collect(state, _NAME):
		if news is BattleOver:
			out.battles_over.append((news as BattleOver).end)
		elif news is SiegeTold:
			out.sieges.append((news as SiegeTold).what)
		elif news is RaidTold:
			out.raids.append(news)
		elif news is AttackOver:
			out.attacks_over.append((news as AttackOver).said)
		elif news is CampBurningOver:
			out.camp_errands_over.append((news as CampBurningOver).said)
		elif news is CourierTold:
			out.rides.append((news as CourierTold).ride)
		elif news is RegimentArrived:
			out.arrivals.append((news as RegimentArrived).regiment)
		elif news is FedOnTheWay or news is LineBarred or news is LineOpenAgain:
			out.of_supply.append(news)
		elif news is BuildingStands:
			out.buildings_done.append(news)
		elif news is BuildingIdles:
			out.buildings_idle.append(news)
		elif news is HazardTold:
			out.hazards.append((news as HazardTold).said)
		else:
			NewsBus.not_expected(_NAME, news)
	return out
