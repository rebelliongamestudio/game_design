class_name SiegeOrders
extends RefCounted
## What the king tells the commander of his own siege: how to divide the men (SIEGE_PLAN), to storm the
## town (SIEGE_ASSAULT) and what terms to offer it (SIEGE_TERMS). Each has a refusal that says why, and is
## asked again on the day it reaches the camp, since the siege goes on while the courier rides.


## The crown's siege of `town` with a unit of its own at the town, null for none.
static func of(repo: DataRepository, state: GameState, town: String) -> Siege:
	var id := Siege.of_town(state, town)
	if id == "" or state.sieges[id].attacker != repo.resolve_realm("player_realm") or not SiegeSystem.record_active(repo, state, id):
		return null
	return state.sieges[id]


## The town whose siege the crown can command from the card of `kind` and `code` (a town's, or a
## besieger's own); "" for any other card.
static func town_on_card(repo: DataRepository, state: GameState, kind: String, code: String) -> String:
	var town := code if kind == "burg" else (SiegeGround.investing(state, code) if kind == "army" else "")
	return town if town != "" and of(repo, state, town) != null else ""


## The unit whose commander leads the siege, whom its orders reach: of those stationed at the town the
## one with the most fit men, ties in code order. "" for no siege.
static func commander(repo: DataRepository, state: GameState, town: String) -> String:
	var lead := ""
	var most := 0
	for code: String in SiegeGround.stationed(repo, state, Siege.of_town(state, town)):
		var men := ArmySystem.fit_count(repo, state, code)
		if men > most:
			lead = code
			most = men
	return lead


## Why `alloc` (tactic -> men) cannot be the men's division before `town` now; Msg.ok() when it can.
static func plan_refusal(repo: DataRepository, state: GameState, town: String, alloc: Dictionary) -> Dictionary:
	if of(repo, state, town) == null:
		return Msg.make("order.refused.siege_none", {"town": town})
	if alloc.has(SiegeTactics.MINE):
		return Msg.make("order.refused.not_built", {"action": SiegeTactics.word(SiegeTactics.MINE)})
	var why: Variant = SiegeTactics.refusal(alloc, SiegeTactics.pool(repo, state, Siege.of_town(state, town)))
	return Msg.ok() if Msg.is_blank(why) else why as Dictionary


## Why the king cannot send the order to storm `town` now: what keeps the town from being stormed, or
## the same order still on the road; Msg.ok() when he can.
static func storm_refusal(repo: DataRepository, state: GameState, town: String) -> Dictionary:
	var why := assault_refusal(repo, state, town)
	if not Msg.is_ok(why):
		return why
	for courier in state.couriers:
		if courier.orders.any(func(order: CourierOrder) -> bool: return order is CourierOrder.Assault and order.town == town):
			return Msg.make("order.refused.siege_storm_rides", {"town": town, "days": maxi(CourierSystem.days_left(repo, state, courier), 1)})
	return Msg.ok()


## Why the town cannot be stormed on an order that is there; Msg.ok() when it can.
static func assault_refusal(repo: DataRepository, state: GameState, town: String) -> Dictionary:
	var rec := of(repo, state, town)
	if rec == null:
		return Msg.make("order.refused.siege_none", {"town": town})
	if rec.has_agreed():
		return Msg.make("order.refused.siege_agreed", {"town": town})
	if rec.assault_due or rec.assault:
		return Msg.make("order.refused.siege_storm_ordered", {"town": town})
	if not SiegeStorm.possible(repo, state, rec):
		return Msg.make("order.refused.siege_no_way_in", {"town": town})
	if not SiegeStorm.has_food(repo, state, Siege.of_town(state, town)):
		return Msg.make("order.refused.siege_storm_no_food", {"town": town})
	return Msg.ok()


## The terms an order asks for; null when it names none that can be offered.
static func offer_of(repo: DataRepository, params: Dictionary) -> SiegeOffer:
	var respite: Variant = params.get("respite", 0)
	var gold: Variant = params.get("gold", 0)
	var spared: Variant = params.get("spared", false)
	if not str(params.get("garrison", "")) in SiegeOffer.GARRISON or not spared is bool or not GameState.is_whole_count(gold) \
			or not GameState.is_whole_count(respite) or not int(respite) in [0, int(repo.bal("siege_terms_respite_days"))]:
		return null
	return SiegeOffer.make(str(params["garrison"]), spared, int(respite), int(gold))


## `offer` as it goes to the town: an army whose laws forbid plunder spares it anyhow, and says so.
static func as_offered(repo: DataRepository, state: GameState, town: String, offer: SiegeOffer) -> SiegeOffer:
	var out := offer.clone()
	out.spared = offer.spared or not plunders(repo, state, town)
	return out


## Whether the army before `town` would sack it: the law its first unit follows (SiegeSystem._sack).
static func plunders(repo: DataRepository, state: GameState, town: String) -> bool:
	var rec := Siege.at_town(state, town)
	return rec != null and not rec.units.is_empty() and CampLaws.value(repo, state, "plunder", rec.units[0]) == "allow"


## Why `offer` cannot be put to `town` now; Msg.ok() when it can.
static func terms_refusal(repo: DataRepository, state: GameState, town: String, offer: SiegeOffer) -> Dictionary:
	var rec := of(repo, state, town)
	if rec == null:
		return Msg.make("order.refused.siege_none", {"town": town})
	if offer == null:
		return Msg.make("order.refused.task_bad_params")
	if rec.has_agreed():
		return Msg.make("order.refused.siege_agreed", {"town": town})
	if rec.assault_due or rec.assault or BattleContacts.battle_at(state, town) != null:
		return Msg.make("order.refused.siege_storm_ordered", {"town": town})
	if offer.garrison == SiegeOffer.CAPTIVE and CampLaws.value(repo, state, "quarter", commander(repo, state, town)) != "give":
		return Msg.make("order.refused.siege_terms_quarter")
	if offer.gold > SiegeTerms.most_gold(repo, state, town):
		return Msg.make("order.refused.siege_terms_gold", {"gold": SiegeTerms.most_gold(repo, state, town)})
	if offer.gold > Purses.available_gold(state):
		return Purses.too_dear(state, offer.gold, Msg.make("order.refused.siege_terms_unpaid", {"gold": offer.gold}))
	var last := rec.terms
	if last != null and last.answer == SiegeOffer.REFUSED and last.same_as(as_offered(repo, state, town, offer)):
		var days := last.day + int(repo.bal("siege_terms_again_days")) - state.absolute_day()
		if days > 0 and not rec.history.any(func(line: Siege.Line) -> bool: return line.kind == "breach" and line.day >= last.day):
			return Msg.make("order.refused.siege_terms_same", {"town": town, "days": days})
	return Msg.ok()


## The division reaches `code` before `town` by courier `courier`: it stands from today, cut to the men
## there are now. Msg.ok(), or why it does not.
static func take_plan(repo: DataRepository, state: GameState, town: String, code: String, alloc: Dictionary, courier: int) -> Dictionary:
	var rec := of(repo, state, town)
	if rec == null or not code in rec.units:
		return Msg.make("order.refused.siege_none", {"town": town})
	var id := Siege.of_town(state, town)
	var plan := SiegeTactics.whole(alloc)
	SiegeTactics.cut(plan, SiegeTactics.pool(repo, state, id))
	rec = Siege.edit_of(state, id)
	rec.set_plan(plan)
	rec.set_plan_order(courier)
	return Msg.ok()


## The order to storm reaches `code` before `town`: the storm is owed, and goes in with tomorrow's
## battles. Msg.ok(), or why it does not.
static func take_assault(repo: DataRepository, state: GameState, town: String, code: String) -> Dictionary:
	var why := assault_refusal(repo, state, town)
	if not Msg.is_ok(why):
		return why
	if not code in Siege.at_town(state, town).units:
		return Msg.make("order.refused.siege_none", {"town": town})
	Siege.edit_of(state, Siege.of_town(state, town)).owe_assault(true)
	return Msg.ok()


## The terms reach `code` before `town`: a herald puts them to it, and it answers as the day's sieges are
## settled. Msg.ok(), or why not.
static func take_terms(repo: DataRepository, state: GameState, town: String, code: String, offer: SiegeOffer) -> Dictionary:
	var why := terms_refusal(repo, state, town, offer)
	if not Msg.is_ok(why):
		return why
	if not code in Siege.at_town(state, town).units:
		return Msg.make("order.refused.siege_none", {"town": town})
	Siege.edit_of(state, Siege.of_town(state, town)).put_terms(as_offered(repo, state, town, offer), state.absolute_day(),
		SiegeSystem.starving(repo, state, town))
	return Msg.ok()
