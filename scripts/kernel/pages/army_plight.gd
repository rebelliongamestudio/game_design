class_name ArmyPlight
extends RefCounted
## How a regiment stands that a letter of the Marshal's names for hunger or deserters, as the king reads it: its
## men and its food, why it goes short or loses men, and what he can order for it when no supply order helps. A
## letter keeps the news of its day; this is worked out when it is read (SupplyReading), one regiment a `step`, and
## nothing of it is kept.

## The news of a supply line or of hunger, which a new supply order can answer.
const _HUNGER: Array[String] = ["low", "empty", "cut", "front", "cancelled", "order_lost"]
const _DESERTERS: Array[String] = ["deserting", "deserting_big"]
const _LAW := "desertion_penalty"
const _HARSHEST := "hanging"
const _MOST_DAYS := 999  ## a town's stores are not told as lasting longer

## What is wrong and what helps, once for all whom it is said of alike, then a line of numbers for each of them.
var facts: Array[Missive.Fact] = []
## Unchecked: back to the nearest town for each that no town can feed where it stands, and the harshest law where
## men desert.
var orders: Array[OrderOffer] = []

var __repo: DataRepository
var __state: GameState
var __news: Missive.SupplyNews
var __plans: Array[SupplyRelief.Plan] = []
var __waiting: Array[String] = []  ## the regiments still to be told of
var __alike: Dictionary[Dictionary, Array] = {}  ## what is said -> the regiments
var __each: Array[Missive.Fact] = []
var __leave := false  ## whether men still slip away from any of them


## The regiments that a letter of `news` names for hunger or deserters, each once.
static func _named(news: Missive.SupplyNews) -> Array[String]:
	var out: Array[String] = []
	for one in news.about:
		var code := one.get_slice("@", 1)
		if (one.get_slice("@", 0) in _HUNGER or one.get_slice("@", 0) in _DESERTERS) and not code in out:
			out.append(code)
	return out


## Whether `code` goes short and no town feeds it: a supply order can find it one.
static func _is_to_feed(repo: DataRepository, state: GameState, news: Missive.SupplyNews, code: String) -> bool:
	return SupplyRelief.is_unfed(repo, state, code) and (__told_of(news, code, _HUNGER) or __goes_short(repo, state, code))


## `plans` are the towns found for the letter's regiments (SupplyReading).
func _init(repo: DataRepository, state: GameState, news: Missive.SupplyNews, plans: Array[SupplyRelief.Plan]) -> void:
	__repo = repo
	__state = state
	__news = news
	__plans = plans
	__waiting = _named(news)


## Tells of one regiment more; true when all is told.
func step() -> bool:
	if __waiting.is_empty():
		__finish()
		return true
	var code: String = __waiting.pop_front()
	var deserts := __told_of(__news, code, _DESERTERS)
	var name := Msg.make("words.regiment", {"regiment": code})
	__each.append(Missive.Said.new("now_" + code, name, __numbers(__repo, __state, code, deserts)))
	var said := __trouble(__repo, __state, code, deserts, __plans)
	if not Msg.is_ok(said):
		(__alike.get_or_add(said, []) as Array).append(name)
	var town := __refuge(__repo, __state, code) if __plans.any(func(plan: SupplyRelief.Plan) -> bool:
		return plan.from == SupplyRelief.UNFED and code in plan.left) else ""
	if town != "":
		var at := Burg.px_of(__repo, town)
		orders.append(OrderOffer.make("ARMY_MARCH", {"regiment": code, "x": at.x, "y": at.y},
			Msg.make("letter.order.call_back", {"regiment": code, "town": town})))
	__leave = __leave or (deserts and not __leaving(__repo, __state, code).is_empty())
	return false


func __finish() -> void:
	for said in __alike:
		var of := Msg.make("letter.label.now") if __alike.size() == 1 \
			else Msg.make("letter.label.now_of", {"who": Msg.list(__alike[said])})
		facts.append(Missive.Said.new("today_%d" % facts.size(), of, said))
	facts.append_array(__each)
	if __leave and LawSystem.decreed(__repo, __state, _LAW) != _HARSHEST:
		var law := OrderOffer.make("LAW_SET", {"law": _LAW, "value": _HARSHEST}, Msg.make("letter.order.hang_deserters"))
		law.hint = Msg.make("letter.order.hang_deserters_hint", {"gold": LawDecrees.refusal_of(__repo, __state, _LAW, _HARSHEST).price})
		orders.append(law)


static func __told_of(news: Missive.SupplyNews, code: String, types: Array[String]) -> bool:
	return types.any(func(type: String) -> bool: return "%s@%s" % [type, code] in news.about)


static func __days(repo: DataRepository, state: GameState, code: String) -> int:
	return ArmyStores.days_in_hand(state.force.regiments[code].supplies, ArmyStores.supply_use(repo, Units.row(repo, code, state), state))


static func __goes_short(repo: DataRepository, state: GameState, code: String) -> bool:
	return __days(repo, state, code) < int(repo.bal("army_supply_low_days"))


## How many men `code` has, with how much food, and how many deserted.
static func __numbers(repo: DataRepository, state: GameState, code: String, deserts: bool) -> Dictionary:
	if not __lives(repo, state, code):
		return Msg.make("letter.now.gone")
	var days := __days(repo, state, code)
	var men := Msg.make("letter.now.men" if days > 0 else "letter.now.men_no_food",
		{"men": ArmySystem.fit_count(repo, state, code), "days": days})
	return __sentences([men, Msg.make("letter.now.deserted", {"men": Desertion.total(state, code)})]) if deserts else men


## Why `code` loses men, why it goes short and what helps, sentence by sentence; Msg.ok() when nothing is wrong.
static func __trouble(repo: DataRepository, state: GameState, code: String, deserts: bool, plans: Array[SupplyRelief.Plan]) -> Dictionary:
	if not __lives(repo, state, code):
		return Msg.ok()
	var said: Array[Dictionary] = []
	if deserts:
		var why := __leaving(repo, state, code)
		said.append(Msg.make("letter.now.leaving", {"why": Msg.list(why)}) if not why.is_empty() else Msg.make("letter.now.stay"))
	if __goes_short(repo, state, code) or SupplyRelief.is_unfed(repo, state, code):
		said.append(__why_short(repo, state, code))
		said.append_array(__help(repo, state, code, plans))
	return __sentences(said) if not said.is_empty() else Msg.ok()


static func __sentences(said: Array[Dictionary]) -> Dictionary:
	return said.reduce(func(whole: Dictionary, next: Dictionary) -> Dictionary:
		return Msg.make("letter.now.and_then", {"first": whole, "then": next}))


static func __lives(repo: DataRepository, state: GameState, code: String) -> bool:
	return state.force.regiments.has(code) and ArmySystem.fit_count(repo, state, code) > 0


## Why men still slip away from `code`; none on land that is not the crown's own, where nobody deserts.
static func __leaving(repo: DataRepository, state: GameState, code: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var reg := Units.row(repo, code, state)
	if reg == null or not state.force.regiments.has(code) \
			or Forage.land_kind(repo, state, ArmyTerrain.province_of(repo, state, reg)) != Forage.HOME:
		return out
	# only what its sentence says, so that regiments of which the same is said are told of together (`facts`)
	var words := {"morale": {"morale": state.force.regiments[code].morale}, "unpaid": {"months": state.force.regiments[code].house_service.owed_months}}
	for reason in Desertion.reasons(repo, state, code, SupplyLines.feeds(state, code)):
		out.append(Msg.make("letter.now.leaving_" + reason, words.get(reason, {})))
	return out


static func __why_short(repo: DataRepository, state: GameState, code: String) -> Dictionary:
	var home := SupplyLines.home_town(repo, state, code)
	if home != "":
		return Msg.make("letter.now.camp_feeds" if TownStores.stock_of(state, home).total() > 0 else "letter.now.camp_empty", {"town": home})
	var line := SupplyLines.line(state, code)
	if line == null:
		return Msg.make("letter.now.no_town")
	var words := {"town": line.town}
	if line.pending != null:
		return Msg.make("letter.now.ordered", {"town": line.pending.town})
	match line.state:
		SupplyLines.ORDERED:
			return Msg.make("letter.now.ordered", words)
		SupplyLines.RIDING:
			return Msg.make("letter.now.riding", words)
		SupplyLines.FRONT:
			return Msg.make("letter.now.front", words)
		SupplyLines.CUT:
			var cut := RoadCut.of(repo, state, code)
			return Msg.make("letter.now.cut", words.merged({"place": MapManors.place_label(repo, state, cut.at),
				"who": cut.who(state), "help": cut.help()}))
	if SupplyRelief.runs_low(repo, state, line.town):
		return Msg.make("letter.now.town_low", words)
	if line.rate < 1000:
		@warning_ignore("integer_division")  # rates are whole per cents
		return Msg.make("letter.now.light_load", words.merged({"percent": line.rate / 10}))
	return Msg.make("letter.now.fed", words)


## Which town can feed `code`, or why none can and where it can go.
static func __help(repo: DataRepository, state: GameState, code: String, plans: Array[SupplyRelief.Plan]) -> Array[Dictionary]:
	var share := __share_of(code, plans)
	if share != null:
		return [Msg.make("letter.supply.next_town_all", {"town": share.town, "days": mini(share.days, _MOST_DAYS)})]
	for plan in plans:
		if code in plan.left:
			var out: Array[Dictionary] = [plan.why]
			var town := __refuge(repo, state, code) if plan.from == SupplyRelief.UNFED else ""
			if town != "":
				out.append(Msg.make("letter.now.call_back", {"town": town}))
			return out
	return []


static func __share_of(code: String, plans: Array[SupplyRelief.Plan]) -> SupplyRelief.Share:
	for plan in plans:
		for share in plan.shares:
			if code in share.regiments:
				return share
	return null


## The nearest realm town with stores that nobody besieges, where `code` would be fed; "" for none.
static func __refuge(repo: DataRepository, state: GameState, code: String) -> String:
	return TownStores.nearest(repo, Units.position_of(repo, state, Units.row(repo, code, state)),
		TownStores.realm_towns(repo, state).filter(func(town: String) -> bool:
			return TownStores.stock_of(state, town).total() > 0 and not SiegeGround.besieged(repo, state, town)))
