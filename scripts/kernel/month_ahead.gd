class_name MonthAhead
extends RefCounted
## What the month under way will have done to the treasury when it closes, as things stand now: its days to come
## are taken to cost what the days so far did, and then the month's own end is settled on a copy
## (TickEngine.treasury_pieces). It takes longer than a frame has: `step` does a little of it, `of` all at once.

## The daily costs of the treasury, by the reasons of their lines (SupplyLines): the carters, whom the wagons need
## whatever the treasury holds, and the stock bought, which a treasury under nothing buys none of.
const CARTERS := "world.month.carters"
const STOCK := "world.month.stock_bought"

## What it brings, all paid that can be: the figure of the month once it has closed (PurseMonth.gained).
var brings := 0
## The pay the crown will still owe its men then.
var unpaid := 0

var __tx: StateTx
var __pieces: Array[Callable] = []


func _init(repo: DataRepository, state: GameState) -> void:
	__tx = StateTx.begin(state)
	var work := __tx.work
	__pieces = [func() -> void: __days_to_come(repo, work)]
	__pieces.append_array(TickEngine.new(repo).treasury_pieces(work))


static func of(repo: DataRepository, state: GameState) -> MonthAhead:
	var out := MonthAhead.new(repo, state)
	while not out.step():
		pass
	return out


## Whether the treasury cannot pay what it is asked: it holds nothing, or owes the men their pay.
static func is_short(state: GameState) -> bool:
	return float(state.metrics["treasury"]) <= 0.0 or __owed(state) > 0


## Does a little more; true when all is told.
func step() -> bool:
	if __pieces.is_empty():
		return true
	(__pieces.pop_front() as Callable).call()
	if not __pieces.is_empty():
		return false
	var month: PurseMonth = __tx.work.purse_month.get("treasury")
	brings = roundi(month.gained()) if month != null else 0
	unpaid = __owed(__tx.work)
	__tx.rollback()
	return true


static func __days_to_come(repo: DataRepository, work: GameState) -> void:
	var left := Calendar.DAYS_PER_TICK - work.day + 1   # the day under way ends too
	var month: PurseMonth = work.purse_month.get("treasury")
	if month != null and work.day > 1:
		for line in month.lines.duplicate():
			var why := Msg.key_of(line.reason)
			if why == CARTERS or (why == STOCK and float(work.metrics["treasury"]) > 0.0):
				Purses.move(work, "treasury", roundf(line.delta * left / (work.day - 1)), line.reason)
	ArmyPay.step_day(repo, work, left)


static func __owed(state: GameState) -> int:
	var sum := 0
	for code: String in state.regiments:
		sum += (state.regiments[code] as Regiment).house_service.owed
	return sum
