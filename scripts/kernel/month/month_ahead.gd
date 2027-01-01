class_name MonthAhead
extends RefCounted
## What the month under way will have done to each purse when it closes, as things stand now: its days to come
## are taken to cost what the last thirty days did, and then the month's own end is settled on a copy
## (TickEngine._purse_pieces). It takes longer than a frame has: `step` does a little of it, `of` all at once.

## The costs a purse pays day by day, by the reasons of their lines (SupplyLines): the carters, whom the wagons need
## whatever the treasury holds; the stock bought, which a treasury under nothing buys none of; and what the
## regiments draw from the towns, which is never more than is there.
const __CARTERS := "world.month.carters"
const __STOCK := "world.month.stock_bought"
const __DRAWN := "world.month.army_supply"
const __DAILY: Array[String] = [__CARTERS, __STOCK, __DRAWN]

## What it brings each purse (Purses.ALL), all paid that can be: the figure of the month once it has closed
## (PurseMonth.gained).
var brings: Dictionary[String, int] = {}
## The pay the crown will still owe its men then.
var unpaid := 0

var __tx: StateTx
var __pieces: Array[Callable] = []


func _init(repo: DataRepository, state: GameState) -> void:
	__tx = StateTx.begin(state)
	var work := __tx.work
	__pieces = [func() -> void: __days_to_come(repo, work)]
	__pieces.append_array(TickEngine.new(repo)._purse_pieces(work))


static func _of(repo: DataRepository, state: GameState) -> MonthAhead:
	var out := MonthAhead.new(repo, state)
	while not out.step():
		pass
	return out


## Whether the treasury cannot pay what it is asked: it holds nothing, or owes the men their pay.
static func _is_short(state: GameState) -> bool:
	return state.realm.treasury <= 0.0 or __owed(state) > 0


## Whether a month of the reign has been lived and closed: the opening tick settles none.
static func _has_lived_a_month(state: GameState) -> bool:
	return state.tick > 1


## Does a little more; true when all is told.
func step() -> bool:
	if __pieces.is_empty():
		return true
	(__pieces.pop_front() as Callable).call()
	if not __pieces.is_empty():
		return false
	for purse: String in Purses.ALL:
		var month: PurseMonth = __tx.work.realm.purse_month.get(purse)
		brings[purse] = roundi(month.gained()) if month != null else 0
	unpaid = __owed(__tx.work)
	__tx.rollback()
	return true


static func __days_to_come(repo: DataRepository, work: GameState) -> void:
	var left := Calendar.DAYS_PER_TICK - work.day + 1   # the day under way ends too
	for purse: String in Purses.ALL:
		for why: String in __DAILY:
			if why == __STOCK and work.realm.treasury <= 0.0:
				continue
			var cost := roundf(__a_day(work, purse, why) * left)
			if why == __DRAWN:
				cost = maxf(cost, -maxf(work.realm.figure(purse), 0.0))
			Purses.move(work, purse, cost, Msg.make(why))
	ArmyPay.step_day(repo, work, left)


## What a day to come is taken to move `purse` for `why`: a day of the last thirty, those before this month's
## first at what the month closed last moved a day. With no month lived, a day of this one's so far.
static func __a_day(state: GameState, purse: String, why: String) -> float:
	var gone := state.day - 1
	var sum := __moved(state.realm.purse_month.get(purse), why)
	if _has_lived_a_month(state) and state.month_report != null:
		var before := __moved(state.month_report.purses.get(purse), why)
		return (sum + before * (Calendar.DAYS_PER_TICK - gone) / Calendar.DAYS_PER_TICK) / Calendar.DAYS_PER_TICK
	return sum / gone if gone > 0 else 0.0


static func __moved(month: PurseMonth, why: String) -> float:
	var sum := 0.0
	if month != null:
		for line in month.lines:
			if Msg.key_of(line.reason) == why:
				sum += line.delta
	return sum


static func __owed(state: GameState) -> int:
	var sum := 0
	for code: String in state.force.regiments:
		sum += (state.force.regiments[code] as Regiment).house_service.owed
	return sum
