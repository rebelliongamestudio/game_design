class_name MarketAhead
extends RefCounted
## What a cart of a pool would fetch two month's ends from today, on a province's market or over the realm: as things
## stand, and with each of the levers handed in (MarketLever). Everything is settled on copies, by the markets' own
## month (ProvinceMarkets.settle_month) and the rents of the two months to come, asked once for all. A lever that is
## an order is carried out on its copy as the order does it (CrownOrder.carry_out), without its fee and what the
## council thinks of it; a law is as if every courier had arrived (LawDecrees.arrive_everywhere). A lever that is
## refused, or that two months cannot show (a building takes longer), is not settled and has no figure (`_tells`).
## `add` hands it one more lever later: the copies and the rents serve that one too.
##
## Left out: what the enemy does next (a seat besieged today stays so and no other is), the orders to come and the
## couriers on the road, what the month's end does before the markets (the gear the army buys there, the purses), and
## what it does after them (a building that stands idle or works again, a rumour, an event). A hazard that is over by
## then is over (Hazard.is_active goes by the month).
##
## It takes longer than a frame has: `step` does a little of it, `_of` all at once. Its pieces are its methods, bound,
## and no lambdas, which would hold it: one that is dropped half way goes with its copies.

## The month's ends it looks over.
const _MONTHS := 2

## Of the figures: what stands for no lever.
const __AS_IT_STANDS := -1

var __repo: DataRepository
var __code := ""
var __pool := ""
## The state as it was when this was asked: never written after.
var __now: StateTx
## The levers that have a figure, by their place among all handed in.
var __levers: Dictionary[int, MarketLever] = {}
var __handed := 0
var __besieged: Array[String] = []
## The realm's rents of each month to come, by province.
var __rents: Array[Dictionary] = []   # each a Dictionary[String, MonthYield]
var __rents_from: GameState   ## the state the rents now asked are read from
var __trial: GameState        ## the copy the markets are now settled on
var __gold: Dictionary[int, int] = {}
var __pieces: Array[Callable] = []


func _init(repo: DataRepository, state: GameState, code: String, pool: String, levers: Array[MarketLever] = []) -> void:
	if code != "" and not state.market.provinces.has(code):
		return
	__repo = repo
	__code = code
	__pool = pool
	__now = StateTx.begin(state)
	__pieces.append(__find_besieged)
	for month in _MONTHS:
		var rents: Dictionary[String, MonthYield] = {}
		__rents.append(rents)
		__pieces.append(__turn_to.bind(month))
		for province: String in __now.work.land.provinces_of(repo.resolve_realm("player_realm")):
			__pieces.append(__ask_rent.bind(month, province))
	__queue(__AS_IT_STANDS)
	for lever in levers:
		add(lever)


static func _of(repo: DataRepository, state: GameState, code: String, pool: String,
		levers: Array[MarketLever] = []) -> MarketAhead:
	var out := MarketAhead.new(repo, state, code, pool, levers)
	while not out.step():
		pass
	return out


## One more lever, to be settled on the same copies and rents as those before it: its place among the levers. A
## decree that was handed in already keeps its place.
func add(lever: MarketLever) -> int:
	for at in __levers:
		var had := __levers[at]
		if lever.law != "" and had.law == lever.law and had.value == lever.value:
			return at
	var at := __handed
	__handed += 1
	if __repo != null and Msg.is_ok(lever.refused) and (lever.request != null or lever.law != ""):
		__levers[at] = lever
		__queue(at)
	return at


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


## Whether the figure for the lever at `lever_index`, or for -1 as things stand, is settled: gold() has it.
func is_told(lever_index := __AS_IT_STANDS) -> bool:
	return __gold.has(lever_index)


## Whether a figure is told for the lever at `lever_index` of those handed in, or for -1 as things stand: known from
## the first.
func _tells(lever_index := __AS_IT_STANDS) -> bool:
	return __repo != null and (lever_index == __AS_IT_STANDS or __levers.has(lever_index))


## The gold a cart two month's ends on, as things stand or with that lever; 0 until it is settled (is_told), and
## where none is told.
func gold(lever_index := __AS_IT_STANDS) -> int:
	return __gold.get(lever_index, 0)


## The pieces of one trial: as things stand, or with the lever at `lever_index`.
func __queue(lever_index: int) -> void:
	__pieces.append(__begin_trial.bind(lever_index))
	for month in _MONTHS:
		__pieces.append(__settle_month.bind(month))
	__pieces.append(__tell.bind(lever_index))


func __find_besieged() -> void:
	__besieged = TownPasses.besieged_seats(__repo, __now.work)


## The rents to be asked next are those of the month `month` months from now: of the state as it is for the month
## under way, else of a copy whose month has turned.
func __turn_to(month: int) -> void:
	__rents_from = __now.work
	if month > 0:
		__rents_from = StateTx.trial(__now.work)
		__rents_from.tick += month


func __ask_rent(month: int, province: String) -> void:
	__rents[month][province] = RealmEconomy.province_rent(__repo, __rents_from, province)


## A copy for the two months of the markets, with the lever at `lever_index` pulled.
func __begin_trial(lever_index: int) -> void:
	__trial = StateTx.trial(__now.work)
	if lever_index != __AS_IT_STANDS:
		__pull(__trial, __levers[lever_index])


func __settle_month(month: int) -> void:
	ProvinceMarkets.settle_month(__repo, __trial, __besieged, __rents[month])


func __tell(lever_index: int) -> void:
	__gold[lever_index] = MarketCauses.gold_a_cart(__repo, __trial, __code, __pool)


func __pull(work: GameState, lever: MarketLever) -> void:
	if lever.request != null:
		CrownOrders.of(__repo, work, lever.request).carry_out()
	else:
		LawDecrees.arrive_everywhere(__repo, work, lever.law, lever.value)
