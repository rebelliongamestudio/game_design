class_name SupplyReading
extends RefCounted
## What the Marshal's letter on supplies tells the king who reads it now, beside what was written: how its
## regiments stand (ArmyPlight), the towns that can take over from one that runs low (SupplyRelief), and the orders
## that would help. Working it out takes longer than a frame has: `step` does a little of it, `of` all at once. It
## reads one state from the first step to the last, so whoever spreads it over days gives it a copy
## (`StateTx.trial`).

const __MOST_TOWNS := 3  ## named as able to take over from one that runs low

var facts: Array[Missive.Fact] = []
## Unchecked (MissiveBoard checks them): one for each town that takes over from a low one or feeds those that no
## town does, more from a regiment's own town, and what is left when no town can feed it (ArmyPlight). None for one
## that a town feeds, whose order is on its way, that is not the king's to command or that is no more.
var orders: Array[OrderOffer] = []

var __repo: DataRepository
var __state: GameState
var __news: Missive.SupplyNews
var __named: Array[String] = []  ## the towns the letter is about, still to be asked whether they run low
var __low: Array[String] = []  ## those that do, still to be relieved
var __asked: Array[String] = []  ## the regiments of the letter, still to be asked whether a town feeds them
var __unfed: Array[String] = []  ## those that no town does, still to be found one
var __search: SupplyRelief.Search
var __plans: Array[SupplyRelief.Plan] = []
var __hungry: Array[String] = []  ## the regiments told of for hunger, still to be asked whether their town can send more
var __runs: Dictionary[String, bool] = {}  ## town -> whether it runs low, of those asked
var __plight: ArmyPlight


## The letter's towns are those it names, and those its regiments draw on, hungry or losing men.
func _init(repo: DataRepository, state: GameState, news: Missive.SupplyNews) -> void:
	__repo = repo
	__state = state
	__news = news
	__asked = ArmyPlight._named(news)
	for one in news.about:
		var kind := one.get_slice("@", 0)
		var code := one.get_slice("@", 1)
		var town := code if kind == "town_low" else ""
		if kind in ArmyPlight._HUNGER and state.force.regiments.has(code) and not code in __hungry:
			__hungry.append(code)
		if kind in ArmyPlight._HUNGER or kind in ArmyPlight._DESERTERS:
			if SupplyLines.state_of(state, code) == SupplyLines.FLOWING:
				town = SupplyLines.town_of(state, code)
		if town != "" and not town in __named:
			__named.append(town)


static func _of(repo: DataRepository, state: GameState, news: Missive.SupplyNews) -> SupplyReading:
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
	elif not __asked.is_empty():
		var code: String = __asked.pop_front()
		if ArmyPlight._is_to_feed(__repo, __state, __news, code):
			__unfed.append(code)
	elif __search != null:
		if __search.step():
			__plans.append(__search.plan)
			__tell(__search.plan)
			__search = null
	elif not __low.is_empty():
		__search = SupplyRelief.Search.new(__repo, __state, __low.pop_front())
	elif not __unfed.is_empty():
		__search = SupplyRelief.Search.new(__repo, __state, SupplyRelief.UNFED, __unfed)
		__unfed = []
	elif not __hungry.is_empty():
		var order := __more_for(__hungry.pop_front())
		if order != null:
			orders.append(order)
	elif __plight == null:
		__plight = ArmyPlight.new(__repo, __state, __news, __plans)
	elif __plight.step():
		facts = __plight.facts + facts
		orders.append_array(__plight.orders)
		return true
	return false


func __runs_low(town: String) -> bool:
	if not __runs.has(town):
		__runs[town] = SupplyRelief.runs_low(__repo, __state, town)
	return __runs[town]


## The order for each town of `plan`, and what the letter says of those that take over from a low one; of a regiment
## that no town feeds its own line says it (ArmyPlight).
func __tell(plan: SupplyRelief.Plan) -> void:
	for share in plan.shares:
		orders.append(__change_of(plan, share))
	if plan.from == SupplyRelief.UNFED:
		return
	for share: SupplyRelief.Share in plan.shares.slice(0, __MOST_TOWNS):
		var n := share.regiments.size()
		var words := {"town": share.town, "days": mini(share.days, ArmyPlight._MOST_DAYS)}
		var said := Msg.make("letter.supply.next_town_some", words.merged({"n": n}))
		if plan.left.is_empty() and plan.shares.size() == 1:
			said = Msg.make("letter.supply.next_town_one" if n == 1 else "letter.supply.next_town_all", words)
		facts.append(Missive.Said.new("next_%d" % facts.size(), Msg.make("letter.label.next_town"), said))
	if not plan.left.is_empty():
		var label := Msg.make("letter.label.next_town")
		if not plan.shares.is_empty():
			label = Msg.make("letter.label.next_town_rest", {"n": plan.left.size()})
		facts.append(Missive.Said.new("next_%d" % facts.size(), label, plan.why))


## More for `code` from its own town while that line flows and the town has it to give; null for any other.
func __more_for(code: String) -> OrderOffer:
	var line := SupplyLines.line(__state, code)
	var most := int(SupplyLines.RATES.max())
	if line == null or line.state != SupplyLines.FLOWING or line.pending != null or line.rate >= most \
			or SupplyLines.home_town(__repo, __state, code) != "" or not HouseMen.is_kings(__repo, __state, code) \
			or ArmySystem.fit_count(__repo, __state, code) <= 0 or __runs_low(line.town):
		return null
	return OrderOffer.make("SUPPLY_POINT_SET", {"regiment": code, "town": line.town, "rate": most},
		Msg.make("letter.order.supply_more", {"regiment": code, "town": line.town}))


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
