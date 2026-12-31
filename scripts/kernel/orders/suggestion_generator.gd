class_name SuggestionGenerator
extends RefCounted

var data: DataRepository
var actions: ActionSystem

func _init(d: DataRepository, a: ActionSystem) -> void:
	data = d
	actions = a

const MOST := 3
## Fewer than this from the month's concerns, and the standing menu fills up to it.
const FEWEST := 2

## The month's orders to propose, MOST at the most. Each concern in turn, the gravest
## first, brings its first two answers from different ministers: where two of them would
## meet one trouble in opposite ways, the king hears both. An order that rests (resting)
## is passed over. Each carries its `source`: "concern" when a concern of the month
## raised it, "standing" for the menu's. The conversation stage offers only the former
## as replies; the court's order bar shows both. `treasury_income` is the month's (TickReport.income),
## null when it is not known. None in a phase in which the council only reminds (CouncilPhase).
func generate(state: GameState, concerns: Array[Concern], treasury_income: Variant = null) -> Array[Suggestion]:
	var out: Array[Suggestion] = []
	if not CouncilPhase.of(data, state).proposes:
		return out
	for concern: Concern in concerns:
		var heard: Array[String] = []
		for cand: Suggestion in _candidates_for(concern, state, treasury_income):
			if out.size() >= MOST or heard.size() >= 2:
				break
			# whose answer it is; `seat` is who speaks it when that chair is empty
			var from := cand.seat
			if from in heard or not __may_propose(state, out, cand):
				continue
			heard.append(from)
			if not state.people.council.has(from):
				cand.seat = concern.seat
			out.append(cand)
	# The menu turns over: what was proposed longest ago comes first.
	var menu := _standing_menu(state)
	var place := {}
	for i in menu.size():
		place[order_key(menu[i].request)] = i
	menu.sort_custom(func(a: Suggestion, b: Suggestion) -> bool:
		var one := order_key(a.request)
		var two := order_key(b.request)
		var before := int(state.orders.advice.get(one, -1))
		var after := int(state.orders.advice.get(two, -1))
		return before < after if before != after else int(place[one]) < int(place[two]))
	for cand: Suggestion in menu:
		if out.size() >= FEWEST:
			break
		if __may_propose(state, out, cand):
			cand.seat = EmptySeats.speaker(data, state, cand.seat)
			cand.source = Suggestion.STANDING
			out.append(cand)
	return out


func __may_propose(state: GameState, out: Array[Suggestion], cand: Suggestion) -> bool:
	var key := order_key(cand.request)
	return not resting(state, key) and Msg.is_ok(actions.validate(cand.request, state)) \
		and not out.any(func(s: Suggestion) -> bool: return order_key(s.request) == key)


## The month's orders as they can be proposed now, by order_key, in the report's order. Which
## orders the council has for the month is settled at its close; whether one is still
## proposed, for how much and in what words is worked out when it is said: an order whose
## trouble is over, or that the crown can no longer give, is not here. `concerns` are today's
## (ConcernScanner.today). A king who has just let the council only remind is offered none of them.
static func today(data: DataRepository, state: GameState, report: TickReport, concerns: Array[Concern]) -> Dictionary[String, Suggestion]:
	if not CouncilPhase.of(data, state).proposes:
		return {}
	var generator := SuggestionGenerator.new(data, ActionSystem.new(data))
	var answers: Dictionary[String, Suggestion] = {}
	var settled := not report.metric_deltas.is_empty()   # else it is told as it was written
	if settled:
		for concern: Concern in concerns:
			for cand: Suggestion in generator._candidates_for(concern, state, report.income("treasury")):
				answers.get_or_add(order_key(cand.request), cand)
	var out: Dictionary[String, Suggestion] = {}
	for sug: Suggestion in report.suggestions:
		var key := order_key(sug.request)
		var now := sug
		if settled and sug.source == Suggestion.OF_A_CONCERN:
			if not answers.has(key):
				continue
			now = answers[key].from_seat(sug.seat)
		if holds(data, state, now):
			out[key] = now
	return out


## Whether the crown may still give what `sug` proposes: asked of an offer that is already
## on the sheet (today for those about to be shown).
static func holds(data: DataRepository, state: GameState, sug: Suggestion) -> bool:
	return Msg.is_ok(ActionSystem.new(data).validate(sug.request, state))


## Whether an order was proposed so lately (advice_rest_months) that it is not proposed again.
func resting(state: GameState, key: String) -> bool:
	return state.orders.advice.has(key) and state.tick - int(state.orders.advice[key]) <= int(data.bal("advice_rest_months"))


## Writes down what the council proposed this month (OrdersData.advice).
static func remember(state: GameState, suggestions: Array[Suggestion]) -> void:
	for sug: Suggestion in suggestions:
		state.orders.note_advice(order_key(sug.request), state.tick)


## What makes two proposals the same advice: the order, and of its params the law and the
## value it would take, the faction, the works, the goods, the candidate for a seat, the house called to arms, the
## town besieged. The gold of a purchase and the member bought out of a faction do not make a new one.
static func order_key(req: ActionRequest) -> String:
	var parts: Array[String] = [req.action_code]
	for param: String in ["law", "value", "faction", "project", "building", "pool", "candidate", "from", "to", "house", "known_target_id"]:
		if req.params.has(param):
			parts.append(str(req.params[param]))
	return ":".join(parts)

## The id of the councillor who proposed such an order this month, "" for nobody.
static func adviser(state: GameState, req: ActionRequest) -> String:
	return String(state.people.council.get(adviser_seat(state.month_report, req), ""))


## The seat he holds in the month's `report`.
static func adviser_seat(report: TickReport, req: ActionRequest) -> String:
	if report != null:
		var key := order_key(req)
		for sug: Suggestion in report.suggestions:
			if order_key(sug.request) == key:
				return sug.seat
	return ""


## A LAW_SET suggestion from the decreed value: a range law's `step` (+1 or
## -1) clamped to its range, or a choice's `value`. [] when it would change
## nothing (the law already stands there), so no suggestion re-sends a decree.
func _law_sug(state: GameState, seat: String, law: String, step: int, value: String,
		pitch_key: String) -> Array[Suggestion]:
	var d := LawRule.def(data, law)
	if d == null:
		return []
	var now := LawSystem.decreed(data, state, law)
	var to := value
	if d.is_range():
		to = d.nearest(int(now) + step)
	if to == now:
		return []
	return [_sug(seat, ActionRequest.make(CourierOrder.Decree.ACTION, {"law": law, "value": to}), pitch_key)]

## A suggestion; its tradeoff is the line order.tradeoff.<told>, the pitch's own unless another is named,
## with `said` for its params.
func _sug(seat: String, req: ActionRequest, pitch_key: String, said: Dictionary = {}, told := "") -> Suggestion:
	return Suggestion.new(seat, req, pitch_key, Msg.make("order.tradeoff." + (told if told != "" else pitch_key), said))


## The cheapest order against a faction that the crown can give now: the member who costs
## least to buy away, else half of what it asks, else all of it. [] when there is none.
func _faction_sug(state: GameState, seat: String, faction: String) -> Array[Suggestion]:
	var bought: Array = []
	var granted: Array = []
	for offer in FactionOrders.offers(data, state, faction):
		var request := offer.request
		if not Msg.is_ok(actions.validate(request, state)):
			continue
		if request.action_code == FactionOrders.SPLIT:
			bought.append(request)
		elif request.params["terms"] == FactionOrders.PART:
			granted.push_front(request)
		else:
			granted.append(request)
	var label: Variant = data.factions[faction].named()
	if not bought.is_empty():
		var price := func(request: ActionRequest) -> int:
			return FactionOrders.price_of(data, state, faction, String(request.params["character"]))
		bought.sort_custom(func(a: ActionRequest, b: ActionRequest) -> bool:
			return price.call(a) < price.call(b) if price.call(a) != price.call(b) else a.params["character"] < b.params["character"])
		return [_sug(seat, bought[0], "faction_split", {"character": String(bought[0].params["character"]),
			"gold": Msg.grouped(price.call(bought[0]) + int(OrderCost.gold_of(data, FactionOrders.SPLIT))), "faction": label})]
	if granted.is_empty():
		return []
	var decree := FactionOrders.decree_params(data, state, granted[0].params)
	return [_sug(seat, granted[0], "faction_" + String(granted[0].params["terms"]),
		{"law_label": String(decree["law"]), "value_word": String(decree["value"]), "faction": label})]

## The answers to a concern, the first two seats' first (generate).
func _candidates_for(concern: Concern, state: GameState, treasury_income: Variant = null) -> Array[Suggestion]:
	match concern.metric:
		"grain":
			return __ration(state) \
				+ __buy_grain(state, concern, treasury_income) \
				+ __granary(state)
		"treasury", "treasury_months":
			return __own_gold(state, concern, treasury_income) + _law_sug(state, "steward", "tax_rate", 1, "", "raise_tax") \
				+ _law_sug(state, "chancellor", "church_policy", 0, "tithe", "tithe_church") \
				+ __sell_grain(state)
		"unrest":
			return _law_sug(state, "chancellor", "tax_rate", -1, "", "ease_tax") \
				+ _law_sug(state, "marshal", "justice_severity", 1, "", "harsh_justice") \
				+ _law_sug(state, "marshal", "no_havoc", 0, "on", "forbid_havoc")
		"peasant_contentment":
			return _law_sug(state, "chaplain", "grain_ration", 0, "release", "open_stores") \
				+ _law_sug(state, "chancellor", "justice_severity", -1, "", "gentle_justice") \
				+ _law_sug(state, "marshal", "protect_women", 0, "on", "protect_villages") \
				+ _law_sug(state, "chaplain", "no_havoc", 0, "on", "forbid_havoc") \
				+ __feed_people(state) + __grant_relief(state)
		"church_opinion":
			return _law_sug(state, "chaplain", "church_policy", 0, "endow", "endow_church") \
				+ _law_sug(state, "marshal", "protect_church", 0, "on", "protect_church")
		"army_quality":
			return [_sug("marshal", ActionRequest.make("LEVY_RAISE"), "raise_levies")]
		"legitimacy":
			var out: Array[Suggestion] = [_sug("spymaster", ActionRequest.make("SPY_MISSION", {"target": "rumors"}), "quiet_rumors")]
			return out + _law_sug(state, "marshal", "envoys", 0, "on", "honour_envoys")
		ConcernScanner.EMPTY_SEATS:
			return __recruits(state)
		ConcernScanner.OPEN_TOWNS:
			return __wall_town(state)
		ConcernScanner.TAKEN_TOWN, ConcernScanner.TAKEN_TOWN_CALL:
			return __win_back(state)
		"faction":
			return _faction_sug(state, concern.seat, concern.faction)
	return []


## Who could have the first empty seat, each put forward by the minister who would have them.
func __recruits(state: GameState) -> Array[Suggestion]:
	var out: Array[Suggestion] = []
	for seat: String in CouncilSeats.to_fill(data, state).slice(0, 1):
		for row in CouncilSeats.open_rows(data, state, seat):
			var who := row.candidate
			var sug := _sug(row.put_forward_by,
				ActionRequest.make(CouncilSeats.RECRUIT, {"seat": seat, "candidate": who}), "recruit",
				{"character": who, "seat": seat, "gold": Msg.grouped(row.gold + int(OrderCost.gold_of(data, CouncilSeats.RECRUIT)))})
			sug.pitch_key = "recruit_" + who   # each has a line of their own; what it costs reads alike
			out.append(sug)
	return out


## The ration of the court's table; the offer says what it saves in a month, as LAWS does.
func __ration(state: GameState) -> Array[Suggestion]:
	var offers := _law_sug(state, "steward", "grain_ration", 0, "ration", "grain_ration")
	if not offers.is_empty():
		var now := RealmEconomy.ration_of(data, state)
		var then := RealmEconomy.ration_under(data, state, "ration")
		offers[0].tradeoff = Msg.make("order.tradeoff.grain_ration",
			{"now_as_civil_cost": int(now), "then_as_civil_cost": int(then), "saved_as_civil_cost": int(now - then)})
	return offers


## The grain that would close the gap to the concern's line, as far as the purse goes; the offer says
## how far from that line it leaves the stores. Where the price leaves the purse short of the bond's
## gold, it says so and by how much; once the bond's figures are noted no purchase counts for it, and
## none is offered. Nor is one while the stores reach the line by themselves before the winter.
func __buy_grain(state: GameState, concern: Concern, treasury_income: Variant) -> Array[Suggestion]:
	if Bond.is_noted(state) or concern.in_time:
		return []
	var market := CrownTrade.REALM
	var most := int(state.realm.treasury * data.bal("advice_trade_permille")
		/ CrownTrade.buy_permille(data, state, "civil", market))
	var gold := __in_steps(mini(mini(most, ceili(concern.line - concern.value)),
		CrownTrade.for_sale(data, state, "civil", market)))
	if gold == 0:
		return []
	var req := ActionRequest.make("GOODS_BUY", {"pool": "civil", "gold": gold})
	var purse: ConcernScanner.BondPurse = null
	if treasury_income != null:
		purse = ConcernScanner.bond_purse(state, data, int(treasury_income))
	var words := {"goods_as_civil_carts": gold, "what": __stores_after(concern, gold, purse != null),
		"price": CrownTrade.cart_cost(data, state, "civil", market), "where": CrownTrade.place(market)}
	if purse != null:
		var left := purse.gold - CrownTrade.cost(data, state, "civil", market, gold) \
			- int(OrderCost.gold_of(data, req.action_code))
		if left < purse.line:
			words.merge({"purse": Msg.grouped(left), "line": Msg.grouped(purse.line)})
			return [_sug("chancellor", req, "buy_grain_bond", words, "dear_grain_bond")]
	return [_sug("chancellor", req, "buy_grain", words, "dear_grain")]


## How far from the concern's line `goods` more leave the stores: today, or on the day the bond falls
## due, which is what its row weighs while the bond stands.
func __stores_after(concern: Concern, goods: int, for_the_bond: bool) -> Dictionary:
	var short := ceili(concern.line - concern.value) - goods
	var said := {"stores_line_as_civil_carts": int(concern.line)}
	if short <= 0:
		return Msg.make("order.tradeoff.stores_enough", said)
	said["short_as_civil_cost"] = short
	return Msg.make("order.tradeoff.stores_short_bond" if for_the_bond else "order.tradeoff.stores_short", said)


## The king's own gold for the treasury, when it is about to miss the men's pay: what keeps the pay for as
## long as the Steward looks ahead (steward_treasury_warn_months), as far as his purse goes. [] while the
## treasury is only low.
func __own_gold(state: GameState, concern: Concern, treasury_income: Variant) -> Array[Suggestion]:
	if concern.metric != "treasury_months" or treasury_income == null:
		return []
	var drain := ArmyPay.month_bill(data, state) - int(treasury_income)
	var short := drain * int(data.bal("steward_treasury_warn_months")) - int(state.realm.treasury)
	var have := int(state.realm.lord_gold)
	var gold := mini(__in_steps(have), __in_steps(short + int(data.bal("advice_trade_step")) - 1))
	if gold == 0:
		return []
	return [_sug("steward", ActionRequest.make("TREASURY_GIFT", {"gold": gold}), "own_gold",
		{"gold": Msg.grouped(gold), "have": Msg.grouped(have), "house": MapManors.crown(state)})]


## The grain the realm can spare: what stands above the Steward's line for it; the king's own goods where
## it can spare none. No more than the factor sells on in a month, so that his price stays up.
func __sell_grain(state: GameState) -> Array[Suggestion]:
	var gold := __for_the_factor(state, "grain", ConcernScanner.line_of(state, data, "grain"))
	var pitch := "sell_grain"
	var params := {"pool": "civil", "gold": gold}
	if gold == 0:
		params["gold"] = __for_the_factor(state, "lord_civil", 0.0)
		params["from"] = GoodsSellOrder.LORD
		pitch = "sell_own_goods"
	if params["gold"] == 0:
		return []
	var req := ActionRequest.make("GOODS_SELL", params)
	var paid := Msg.grouped(GoodsSellOrder.brings(data, state, req.params) - int(OrderCost.gold_of(data, req.action_code)))
	var why := GoodsFactor.said(data, state, "civil", CrownTrade.REALM)
	var offer := _sug("steward", req, pitch)
	offer.tradeoff = Msg.make("order.tradeoff.sell_grain_at", {"gold": paid, "why": why}) if gold > 0 \
		else Msg.make("order.tradeoff.sell_own_goods", {"gold": paid, "why": why})
	return [offer]


## The king's own goods to the people, as much as the factor sells on in a month.
func __feed_people(state: GameState) -> Array[Suggestion]:
	var gold := __for_the_factor(state, "lord_civil", 0.0)
	if gold == 0:
		return []
	var req := ActionRequest.make("GOODS_GIVE", {"gold": gold, "to": LordGoods.PEOPLE})
	return [_sug("chaplain", req, "give_to_people",
		{"goods_as_civil_carts": gold, "what": LordGoods.said(data, state, req)})]


## A royal relief, while it leaves the treasury over the line the Steward worries at, the bond's among them.
func __grant_relief(state: GameState) -> Array[Suggestion]:
	var gold := int(data.bal("relief_gold"))
	if int(state.realm.treasury) - gold < ConcernScanner.line_of(state, data, "treasury"):
		return []
	return [_sug("chaplain", ActionRequest.make("ROYAL_RELIEF"), "royal_relief", {"gold": Msg.grouped(gold),
		"points_signed": int(data.bal("relief_contentment")), "months": data.actions["ROYAL_RELIEF"].cooldown_ticks})]


## What a minister would put on the market of a purse of goods today, in whole steps: what stands over
## `line`, at most the share he advises and what the factor sells on in a month, and only what he takes.
func __for_the_factor(state: GameState, metric: String, line: float) -> int:
	var stock: float = state.realm.figure(metric)
	var most := mini(int(stock * data.bal("advice_trade_permille") / 1000.0), GoodsFactor.a_month(data, state))
	return __in_steps(mini(mini(int(stock - line), most), GoodsFactor.room(data, state, "civil")))


## `gold` in whole steps of advice_trade_step, 0 when it is less than one.
@warning_ignore("integer_division")  # whole steps
func __in_steps(gold: int) -> int:
	var step := int(data.bal("advice_trade_step"))
	return maxi(gold, 0) / step * step


## A wall for the open town nearest to the raider realm's, while it leaves the treasury over the line the
## Steward worries at.
func __wall_town(state: GameState) -> Array[Suggestion]:
	var gold := TownWalls.price(data, state)
	var town := TownWalls.most_exposed(data, state, Siege.towns(state))
	if town == "" or int(state.realm.treasury) - gold < ConcernScanner.line_of(state, data, "treasury"):
		return []
	return [_sug("marshal", ActionRequest.make("TOWN_WALL", {"town": town}), "wall_town",
		{"town": town, "gold": Msg.grouped(gold), "days": TownWalls.days_of_work(data, state)})]


## The next step to win back a town the enemy took: the siege, or a house called to arms for it.
func __win_back(state: GameState) -> Array[Suggestion]:
	var plan := WinBack.of(data, state)
	if plan == null:
		return []
	return [_sug(WinBack.SEAT, plan.request(data, state), "win_back_" + plan.step, plan.words())]


## A granary on the crown's best manor for one: what it costs, what it brings a month and to whose stores, and
## what it adds to the crown's at the prologue's harvest. [] when no manor can take one.
func __granary(state: GameState) -> Array[Suggestion]:
	var offer := RealmOrders.granary(data, state)
	if not offer.request.params.has("manor"):
		return []
	var share := 0 if EventState.has_flag(state, "c0_harvest_counted") else ManorBuildings.harvest_share(data, state)
	return [_sug("steward", offer.request, "build_granary", offer.label["params"].merged({"harvest_as_civil_carts": int(share)}),
		"granary_harvest" if share > 0 else "granary_works")]


## A road where it brings the king most, among those his own purse can pay. [] when there is none.
func __road(state: GameState) -> Array[Suggestion]:
	for province in ProvinceRoads.sites(data, state):
		var price := ProvinceRoads.price_of(data, state, province)
		if price <= state.realm.lord_gold:
			return [_sug("steward", ActionRequest.make("BUILD_ECONOMIC", {"project": ProvinceRoads.PROJECT, "province": province}),
				"build_road", {"price": Msg.grouped(price), "gain": Msg.grouped(ProvinceRoads.gain_of(data, state, province)), "province": province})]
	return []


## What a minister would see done when nothing presses.
func _standing_menu(state: GameState) -> Array[Suggestion]:
	var out: Array[Suggestion] = [_sug("marshal", ActionRequest.make("LEVY_RAISE"), "raise_levies")]
	out.append_array(__road(state))
	out.append_array(_law_sug(state, "chaplain", "church_policy", 0, "endow", "endow_church"))
	out.append_array(_law_sug(state, "chancellor", "patronage", 0, "scholars", "keep_scholars"))
	out.append_array(_law_sug(state, "steward", "guild_charter", 0, "granted", "charter_guilds"))
	out.append_array(_law_sug(state, "marshal", "tournaments", 0, "on", "hold_tournaments"))
	out.append(_sug("spymaster", ActionRequest.make("SPY_MISSION", {"target": "rumors"}), "quiet_rumors"))
	return out
