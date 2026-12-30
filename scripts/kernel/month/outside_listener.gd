class_name OutsideListener
extends NewsListener
## What the screens are told of (NewsRegister): it goes out of the kernel as the day is over (DayEvents). The one listener
## that is no subject's, and so has a name of its own.

const NAME := "outside"


func subject() -> String:
	return NAME


## What came in a day, by kind, each in the order it did.
class Heard:
	extends RefCounted
	var battles_over: Array[BattleNews] = []
	var raids: Array[RaidTold] = []   ## begun, and spoils paid
	var of_supply: Array[News] = []   ## FedOnTheWay, and what else the Marshal hears (RegimentTold)


## Reads the inbox of the day that is over, which is empty then.
static func of_the_day(state: GameState) -> Heard:
	var out := Heard.new()
	for news in NewsBus.collect(state, NAME):
		if news is BattleOver:
			out.battles_over.append((news as BattleOver).end)
		elif news is RaidTold:
			out.raids.append(news)
		elif news is FedOnTheWay or news is RegimentTold:
			out.of_supply.append(news)
		else:
			NewsBus.not_expected(NAME, news)
	return out
