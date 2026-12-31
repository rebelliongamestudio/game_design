class_name MarketAhead
extends RefCounted
## What a cart of a pool would fetch two month's ends from today, on a province's market or over the realm: as things
## stand, and with each of the levers handed in (MarketLever). Everything is settled on copies, by the markets' own
## month (ProvinceMarkets.settle_month) and the rents of the two months to come, asked once for all. A lever that is
## an order is carried out on its copy as the order does it (CrownOrder.carry_out), without its fee and what the
## council thinks of it; a law is as if every courier had arrived (LawDecrees.arrive_everywhere). A lever that is
## refused, or that two months cannot show (a building takes longer), is not settled and has no figure (`tells`).
##
## Left out: what the enemy does next (a seat besieged today stays so and no other is), the orders to come and the
## couriers on the road, what the month's end does before the markets (the gear the army buys there, the purses), and
## what it does after them (a building that stands idle or works again, a rumour, an event). A hazard that is over by
## then is over (Hazard.is_active goes by the month).
##
## It takes longer than a frame has: `step` does a little of it, `of` all at once.

## The month's ends it looks over.
const MONTHS := 2

## Of the figures: what stands for no lever.
const __AS_IT_STANDS := -1

var __repo: DataRepository
var __code := ""
var __pool := ""
## The state as it was when this was asked: never written after.
var __now: StateTx
## The levers that have a figure, by their place in the list handed in.
var __levers: Dictionary[int, MarketLever] = {}
var __besieged: Array[String] = []
## The realm's rents of each month to come, by province.
var __rents: Array[Dictionary] = []   # each a Dictionary[String, MonthYield]
var __gold: Dictionary[int, int] = {}
var __pieces: Array[Callable] = []


func _init(repo: DataRepository, state: GameState, code: String, pool: String, levers: Array[MarketLever] = []) -> void:
	if code != "" and not state.market.provinces.has(code):
		return
	__repo = repo
	__code = code
	__pool = pool
	for at in levers.size():
		var lever := levers[at]
		if Msg.is_ok(lever.refused) and (lever.request != null or lever.law != ""):
			__levers[at] = lever
	__now = StateTx.begin(state)
	__pieces.append(func() -> void: __besieged = TownPasses.besieged_seats(repo, __now.work))
	for month in MONTHS:
		__ask_rents(month)
	__settle(__AS_IT_STANDS)
	for at in __levers:
		__settle(at)


static func of(repo: DataRepository, state: GameState, code: String, pool: String,
		levers: Array[MarketLever] = []) -> MarketAhead:
	var out := MarketAhead.new(repo, state, code, pool, levers)
	while not out.step():
		pass
	return out


## Does a little more; true when all is told.
func step() -> bool:
	if __pieces.is_empty():
		return true
	(__pieces.pop_front() as Callable).call()
	if not __pieces.is_empty():
		return false
	__now.rollback()
	return true


func is_done() -> bool:
	return __pieces.is_empty()


## Whether a figure is told for the lever at `lever_index` of those handed in, or for -1 as things stand: known from
## the first.
func tells(lever_index := __AS_IT_STANDS) -> bool:
	return __repo != null and (lever_index == __AS_IT_STANDS or __levers.has(lever_index))


## The gold a cart two month's ends on, as things stand or with that lever; 0 until it is settled, and where none is
## told.
func gold(lever_index := __AS_IT_STANDS) -> int:
	return __gold.get(lever_index, 0)


## The rents of the month `month` months from now, a province a piece: the first is the month under way, the next
## stands on a copy whose month has turned.
func __ask_rents(month: int) -> void:
	var at: Array[GameState] = []
	var rents: Dictionary[String, MonthYield] = {}
	__rents.append(rents)
	__pieces.append(func() -> void:
		var work := __now.work
		if month > 0:
			work = StateTx.trial(work)
			work.tick += month
		at.append(work))
	for province: String in __now.work.land.provinces_of(__repo.resolve_realm("player_realm")):
		__pieces.append(func() -> void: rents[province] = RealmEconomy.province_rent(__repo, at[0], province))


## The two months of the markets with the lever at `lever_index`, on a copy of their own, a month a piece.
func __settle(lever_index: int) -> void:
	var at: Array[GameState] = []
	__pieces.append(func() -> void:
		at.append(StateTx.trial(__now.work))
		if lever_index != __AS_IT_STANDS:
			__pull(at[0], __levers[lever_index]))
	for month in MONTHS:
		__pieces.append(func() -> void: ProvinceMarkets.settle_month(__repo, at[0], __besieged, __rents[month]))
	__pieces.append(func() -> void: __gold[lever_index] = MarketCauses.gold_a_cart(__repo, at[0], __code, __pool))


func __pull(work: GameState, lever: MarketLever) -> void:
	if lever.request != null:
		CrownOrders.of(__repo, work, lever.request).carry_out()
	else:
		LawDecrees.arrive_everywhere(__repo, work, lever.law, lever.value)
