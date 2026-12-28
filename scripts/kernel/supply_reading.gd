class_name SupplyReading
extends RefCounted
## What the Marshal's letter on supplies tells the king who reads it now, beside what was written: the towns that
## can take over from one that runs low (SupplyRelief), and the supply orders that would help. Working it out
## takes longer than a frame has: `step` does a little of it, `of` all at once. It reads one state from the first
## step to the last, so whoever spreads it over days gives it a copy (`StateTx.trial`).

## The events after which a new supply order can help the regiment.
const HELPED: Array[String] = ["low", "empty", "cut", "front", "cancelled", "order_lost"]
const MOST_ORDERS := 3  ## offered under one letter
const MOST_DAYS := 999  ## a town's stores are not told as lasting longer

var facts: Array[Missive.Fact] = []
## Unchecked (MissiveBoard checks them): one for each town that takes over from a low one, then one a regiment.
## None for one that a town feeds, whose order is on its way, or that is not the king's to command.
var orders: Array[OrderOffer] = []

var __repo: DataRepository
var __state: GameState
var __named: Array[String] = []  ## the towns the letter is about, still to be asked whether they run low
var __low: Array[String] = []  ## those that do, still to be relieved
var __search: SupplyRelief.Search
var __hungry: Array[String] = []  ## the regiments of the letter still to be helped
var __runs: Dictionary[String, bool] = {}  ## town -> whether it runs low, of those asked


## The letter's towns are those it names, and those its hungry regiments draw on.
func _init(repo: DataRepository, state: GameState, news: Missive.SupplyNews) -> void:
	__repo = repo
	__state = state
	for one in news.about:
		var kind := one.get_slice("@", 0)
		var code := one.get_slice("@", 1)
		var town := code if kind == "town_low" else ""
		if kind in HELPED:
			if state.regiments.has(code) and not code in __hungry:
				__hungry.append(code)
			if SupplyLines.state_of(state, code) == SupplyLines.FLOWING:
				town = SupplyLines.town_of(state, code)
		if town != "" and not town in __named:
			__named.append(town)


static func of(repo: DataRepository, state: GameState, news: Missive.SupplyNews) -> SupplyReading:
	var out := SupplyReading.new(repo, state, news)
	while not out.step():
		pass
	return out


## Does a little more; true when all is told.
func step() -> bool:
	if not __named.is_empty():
		var town: String = __named.pop_front()
		if __runs_low(town):
			__low.append(town)
	elif __search != null:
		if __search.step():
			__tell(__search.plan)
			__search = null
	elif not __low.is_empty():
		__search = SupplyRelief.Search.new(__repo, __state, __low.pop_front())
	elif not __hungry.is_empty() and orders.size() < MOST_ORDERS:
		var order := __order_for(__hungry.pop_front())
		if order != null:
			orders.append(order)
	else:
		return true
	return false


func __runs_low(town: String) -> bool:
	if not __runs.has(town):
		__runs[town] = SupplyRelief.runs_low(__repo, __state, town)
	return __runs[town]


func __tell(plan: SupplyRelief.Plan) -> void:
	for share: SupplyRelief.Share in plan.shares.slice(0, MOST_ORDERS):
		var n := share.regiments.size()
		var holds := {"town": share.town, "days": mini(share.days, MOST_DAYS)}
		var said := Msg.make("letter.supply.next_town_some", holds.merged({"n": n}))
		if plan.left.is_empty() and plan.shares.size() == 1:
			said = Msg.make("letter.supply.next_town_one" if n == 1 else "letter.supply.next_town_all", holds)
		facts.append(Missive.Said.new("next_%d" % facts.size(), Msg.make("letter.label.next_town"), said))
	if not plan.left.is_empty():
		var label := Msg.make("letter.label.next_town")
		if not plan.shares.is_empty():
			label = Msg.make("letter.label.next_town_rest", {"n": plan.left.size()})
		facts.append(Missive.Said.new("next_%d" % facts.size(), label, plan.why))
	for share in plan.shares:
		if orders.size() < MOST_ORDERS:
			orders.append(__change_of(plan, share))


## The order that feeds `code`: more from its own town while that line flows, else the nearest town
## behind it whose road is open and whose stores feed it for supply_warn_town_days. null when there is none, or none is wanted.
func __order_for(code: String) -> OrderOffer:
	if SupplyLines.home_town(__repo, __state, code) != "" or not HouseMen.is_kings(__repo, __state, code):
		return null
	var line := SupplyLines.line(__state, code)
	var how := SupplyLines.state_of(__state, code)
	if how in [SupplyLines.ORDERED, SupplyLines.RIDING] or (line != null and line.pending != null):
		return null
	if how == SupplyLines.FLOWING:
		var most := int(SupplyLines.RATES.max())
		if line.rate >= most:
			return null
		if __runs_low(line.town):
			return null   # its town has no more to give: the next one takes over (SupplyRelief)
		return __order(code, line.town, most, "letter.order.supply_more")
	var towns := SupplyLines.mark_ahead(__repo, __state, code, SupplyLines.eligibility(__repo, __state, code))
	var use := ArmyStores.supply_use(__repo, Units.row(__repo, code, __state), __state)
	for town: String in SupplyLines.rear_order(__repo, __state, code, towns):
		if not Msg.is_ok(towns[town]):
			return null
		if TownStores.days_of_stock(__state, town, use) < int(__repo.bal("supply_warn_town_days")):
			continue
		var road := SupplyLines.road_px(__repo, __state, code, town)
		if SupplyLines.siege_cut(__repo, __state, code, road).is_empty() and SupplyLines.cut_point(__repo, __state, road).is_empty():
			return __order(code, town, 1000, "letter.order.supply_regiment")
	return null


## The order that sends the regiments of `share` to its town, with what it costs.
func __change_of(plan: SupplyRelief.Plan, share: SupplyRelief.Share) -> OrderOffer:
	var n := share.regiments.size()
	var label := Msg.make("letter.order.supply_some", {"n": n, "town": share.town})
	if n == 1:
		label = Msg.make("letter.order.supply_regiment", {"regiment": share.regiments[0], "town": share.town})
	elif plan.left.is_empty() and plan.shares.size() == 1:
		label = Msg.make("letter.order.supply_all", {"n": n, "town": share.town})
	var request := SupplyRelief.order_of(plan.from, share)
	var offer := OrderOffer.make(request.action_code, request.params, label)
	offer.hint = Msg.make("letter.order.supply_hint", {"gold": SupplyRelief.gold_of(__repo, __state, share.regiments)})
	return offer


static func __order(code: String, town: String, rate: int, label: String) -> OrderOffer:
	return OrderOffer.make("SUPPLY_POINT_SET", {"regiment": code, "town": town, "rate": rate},
		Msg.make(label, {"regiment": code, "town": town}))
