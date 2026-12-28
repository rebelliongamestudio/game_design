class_name SiegeTerms
extends RefCounted
## The terms a besieger puts to a town, either side's (Siege.terms, a SiegeOffer): what the town
## answers and why, the days it waits for a relief, and the day its gates open.
##
## A town hears of terms only once it has come to something: its walls are broken, or a good part of
## its food is gone and nobody comes to its help (an open town has no walls to lose: only hunger); of
## captivity only when it is nearly starving (data/battle/siege_terms.csv). Then it weighs them in points (`weigh`, balance.csv siege_terms_*),
## with no dice: a town of the crown's by its commander, where its laws let him, or by the king
## himself if he is in it. While an agreement stands nobody storms, batters or mends; the ways stay
## shut. It is off when help that was not there on the day it agreed reaches the town, or when the gold does
## not come.

## The kind of the day's question to a king in a town that is offered terms, and of its notice to him that
## what he agreed to is off.
const KIND := DayResolution.SIEGE_QUESTION
const ACCEPT := "accept"
const REFUSE := "refuse"
const ON := "continue"   ## the notice's one answer


# --- What the town answers ---------------------------------------------------------

## Why `offer` is refused by the town of record `id` as it stands, a message; Msg.ok() when it is taken.
static func objection(repo: DataRepository, state: GameState, id: String, offer: SiegeOffer) -> Dictionary:
	var rec: Siege = state.sieges[id]
	if rec.defender == repo.resolve_realm("player_realm") and are_forbidden(repo, state, rec.town):
		return Msg.make("siege.terms.no.law")
	var relief := relief_comes(repo, state, rec)
	if __takes(repo, state, id, offer, relief):
		return Msg.ok()
	if relief and __takes(repo, state, id, offer, false):
		return Msg.make("siege.terms.no.relief")
	var milder := offer.clone()
	milder.garrison = SiegeOffer.ARMED
	if offer.garrison != SiegeOffer.ARMED and __takes(repo, state, id, milder, relief):
		return Msg.make("siege.terms.no.hard")
	if not rec.breach and food_permille(repo, state, rec) > repo.siege_terms[SiegeOffer.ARMED].food_permille:
		return Msg.make("siege.terms.no.walls" if rec.integrity >= 1000 else "siege.terms.no.bread")
	return Msg.make("siege.terms.no.relief" if relief else "siege.terms.no.fight")


## Whether the laws of the garrison of `town`, one of the crown's, forbid it to give the town up.
static func are_forbidden(repo: DataRepository, state: GameState, town: String) -> bool:
	var defenders := ArmyGround.defenders_of(repo, state, town)
	return not defenders.is_empty() and CampLaws.value(repo, state, "own_surrender", String(defenders[0])) == "forbid"


## Whether the town would take `offer`, with a relief on its way or not.
static func __takes(repo: DataRepository, state: GameState, id: String, offer: SiegeOffer, relief: bool) -> bool:
	var rec: Siege = state.sieges[id]
	var rule := repo.siege_terms[offer.garrison]
	var broken := rule.breach_opens and rec.breach
	var hungry := food_permille(repo, state, rec) <= rule.food_permille and (not relief or offer.respite > 0)
	return (broken or hungry) and weigh(repo, state, id, offer, relief) >= rule.demand


## The points that speak for taking `offer`: the broken walls, the hunger, the men's hearts, the odds of a storm,
## a relief on its way, and what the terms promise.
@warning_ignore("integer_division")  # whole points
static func weigh(repo: DataRepository, state: GameState, id: String, offer: SiegeOffer, relief: bool) -> int:
	var rec: Siege = state.sieges[id]
	var points := int(repo.bal("siege_terms_walls")) * (1000 - rec.standing_integrity()) / 1000 \
		if TownWalls.is_fortified(repo, state, rec.town) else 0
	points += int(repo.bal("siege_terms_hunger")) * (1000 - food_permille(repo, state, rec)) / 1000
	points += int(repo.bal("siege_terms_per_morale")) * (100 - SiegeBlockade.mean_morale(repo, state, rec.town))
	points += int(repo.bal("siege_terms_odds_permille")) * (SiegeStorm.odds(repo, state, id) - 500) / 1000
	if relief:
		points -= int(repo.bal("siege_terms_relief_respite" if offer.respite > 0 else "siege_terms_relief"))
	if offer.spared:
		points += int(repo.bal("siege_terms_spared"))
	if offer.respite > 0:
		points += int(repo.bal("siege_terms_respite"))
	if offer.gold > 0:
		var most := most_gold(repo, state, rec.town)
		points += int(repo.bal("siege_terms_gold")) * mini(offer.gold, most) / maxi(most, 1)
	return points


## What the town has left to eat, per mille of a full store: any town but the crown's its record's stores, of
## what they were when the siege began; one of the crown's its stores and what its garrison carries, of
## siege_terms_full_days of food.
@warning_ignore("integer_division")  # whole days' food
static func food_permille(repo: DataRepository, state: GameState, rec: Siege) -> int:
	var days := TownMilitia.works_rule(repo, state, rec.town).stores_days
	if rec.defender == repo.resolve_realm("player_realm"):
		days = int(repo.bal("siege_terms_full_days"))
	var full := SiegeBlockade.need(repo, state, rec.town) * days
	return clampi(__food(repo, state, rec) * 1000 / full, 0, 1000) if full > 0 else 1000


## The whole days the town of `rec` can eat from what it has now, if nothing more comes in.
@warning_ignore("integer_division")  # whole days
static func food_days(repo: DataRepository, state: GameState, rec: Siege) -> int:
	return __food(repo, state, rec) / maxi(SiegeBlockade.need(repo, state, rec.town), 1)


## What the town of `rec` has to eat, supply units (food_permille says whose).
static func __food(repo: DataRepository, state: GameState, rec: Siege) -> int:
	if rec.defender != repo.resolve_realm("player_realm"):
		return rec.stores
	var units := TownStores.stock_of(state, rec.town).total()
	for code: String in ArmyGround.defenders_of(repo, state, rec.town):
		units += state.regiments[code].supplies
	return units


## The most gold that moves the town, whole tens.
static func most_gold(repo: DataRepository, state: GameState, town: String) -> int:
	var cell := MapManors.target_cell(repo, HostMind.KIND_TOWN, town)
	var month := ManorBars.month_of(repo, state, cell) if cell >= 0 else 0
	@warning_ignore("integer_division")
	return maxi(0, month) * int(repo.bal("siege_terms_gold_permille")) / 10000 * 10


## Whether help is on its way to the town of `rec`: a host of its realm that means to relieve it, or, for a
## town of the crown's, a regiment that marches on it or lies before it outside.
static func relief_comes(repo: DataRepository, state: GameState, rec: Siege) -> bool:
	if rec.defender != repo.resolve_realm("player_realm"):
		return HostMind.host_codes(state).any(func(host: String) -> bool:
			var mind := HostMind.of(state, host)
			return mind.target_kind == HostMind.KIND_RELIEF and mind.target_id == rec.town \
				and SiegeSystem.kingdom_of(repo, state, host) == rec.defender)
	var inside := ArmyGround.defenders_of(repo, state, rec.town)
	return state.regiments.keys().any(func(code: String) -> bool:
		return not code in inside and is_bound_for(repo, state, rec.town, code) and Units.can_fight(repo, state, code) \
			and not Units.is_naval(repo, code, state) and state.regiments[code].tie.disengaging == 0)


## Whether the crown's regiment `code` marches on `town`, or stands at it.
static func is_bound_for(repo: DataRepository, state: GameState, town: String, code: String) -> bool:
	var unit := state.regiments[code]
	var bound := Vector2i(unit.dest_x_m, unit.dest_y_m) if unit.order == ArmySystem.ORDER_MARCH else unit.at()
	return MapCoords.within_m(bound, MapManors.town_point_m(repo, town), int(repo.bal("army_spread_reach_m")))


## The help that has come to the town of `rec` since it agreed: men of its realm who were not there that day
## (SiegeOffer.inside) and stand at the town, or at a way into it that no besieger holds. Those on their way out
## of a fight or home bring none.
static func help_at(repo: DataRepository, state: GameState, rec: Siege) -> Array:
	var ways := rec.entries.values().filter(func(way: Siege.Entry) -> bool: return way.closed_by == "")
	return __stand_by(repo, state, rec, ways).filter(func(code: String) -> bool:
		var unit := Units.record(state, code)
		return not code in rec.terms.inside and Units.can_fight(repo, state, code) and unit.garrison_of == "" \
			and unit.tie.disengaging == 0 and not HostMind.homeward(state, code))


## The men of its realm who are there on the day the town of `rec` agrees, in code order: those who hold it, and
## those who stand at it or at a way into it, shut or open, in whatever state they are. None of them is help that
## comes later.
static func there(repo: DataRepository, state: GameState, rec: Siege) -> Array:
	var out := ArmyGround.defenders_of(repo, state, rec.town)
	for code: String in __stand_by(repo, state, rec, rec.entries.values()):
		if not code in out:
			out.append(code)
	out.sort()
	return out


## The units of the realm of the town of `rec` that stand at it or at one of `ways`, none of them by sea.
static func __stand_by(repo: DataRepository, state: GameState, rec: Siege, ways: Array) -> Array:
	var table := state.regiments if rec.defender == repo.resolve_realm("player_realm") else state.foes
	var reach := int(repo.bal("siege_entry_reach_m"))
	return table.keys().filter(func(code: String) -> bool:
		var unit: Regiment = table[code]
		return Units.realm_of(repo, code, state) == rec.defender and (SiegeGround.at_town(repo, state, code, rec.town)
			or ways.any(func(way: Siege.Entry) -> bool:
				return way.group != Siege.SEA and MapCoords.within_m(unit.at(), Vector2i(way.x_m, way.y_m), reach))))


# --- The day of the terms ----------------------------------------------------------

## The terms of record `id` on this day of its siege: an offer that waits is answered, an agreement that a
## relief or a missing payment undoes is off; while a relief still fights for it the gates stay shut.
## Events, named with `prefix`: terms_agreed, terms_refused and terms_off. True when the gates open today.
static func day(repo: DataRepository, state: GameState, id: String, prefix: String, lead: String, events: Array) -> bool:
	var offer := state.sieges[id].terms
	if offer == null:
		return false
	var today := state.absolute_day()
	if offer.waits():
		var why := objection(repo, state, id, offer)
		offer = Siege.edit_of(state, id).write_terms()
		if Msg.is_ok(why):
			offer.agree(today, there(repo, state, state.sieges[id]))
		else:
			offer.refuse(why)
		events.append(__told(state, id, prefix + ("terms_agreed" if offer.stands() else "terms_refused"), lead))
	if not offer.stands():
		return false
	var off := undone(repo, state, state.sieges[id])
	if not Msg.is_ok(off):
		Siege.edit_of(state, id).write_terms().fall_through(off)
		events.append(__told(state, id, prefix + "terms_off", lead))
		return false
	return today >= offer.falls_on and help_at(repo, state, state.sieges[id]).is_empty()


## Why the agreement of `rec`, which stands, is off today, a message: help has come and is not held up in a
## fight, or the gold is not there on the day. Msg.ok() while neither is so.
static func undone(repo: DataRepository, state: GameState, rec: Siege) -> Dictionary:
	if help_at(repo, state, rec).any(func(code: String) -> bool: return Battle.of(state, code) == null):
		return Msg.make("siege.terms.off.relieved")
	if state.absolute_day() >= rec.terms.falls_on and rec.terms.gold > Purses.available_gold(state):
		return Msg.make("siege.terms.off.gold")
	return Msg.ok()


static func __told(state: GameState, id: String, kind: String, lead: String) -> Dictionary:
	var offer := state.sieges[id].terms
	return {"kind": kind, "host": lead, "town": state.sieges[id].town, "day": state.absolute_day(),
		"garrison": offer.garrison, "days": maxi(offer.falls_on - state.absolute_day(), 0), "reason": offer.reason}


## The gates of record `id`'s town open as agreed: the gold is paid, a garrison that gives itself up is
## the besieger's, and a king who was in the town rides out. Refused, with nothing moved, when nobody is
## there to take it.
static func open_gates(repo: DataRepository, state: GameState, id: String) -> Answer:
	var rec: Siege = state.sieges[id]
	var offer := rec.terms
	if offer.garrison == SiegeOffer.CAPTIVE:
		var out := SiegeBlockade.hand_over(repo, state, id, Msg.make("army.personnel.siege_terms", {"town": rec.town}))
		if not out.is_ok():
			return out
	if offer.gold > 0:   # only the crown pays: a host offers none
		WorldLedger.apply(repo, state, "metrics.treasury", -float(offer.gold),
			Msg.make("world.reason.siege_terms", {"town": rec.town}), "siege_terms", true)
	if king_answers(repo, state, rec):
		KingSystem.leave_town(repo, state, rec.town)
	return Answer.new()


## `code` leaves the town at `place_m` as `offer` says: it marches to its nearest town, and `besiegers` let
## it go. Without its arms it has little heart left.
static func march_out(repo: DataRepository, state: GameState, code: String, place_m: Vector2i, offer: SiegeOffer, besiegers: Array) -> void:
	BattleRetreat.march_out(repo, state, code, place_m)
	BattleBreak.let_go(repo, state, code, besiegers)
	var left := repo.siege_terms[offer.garrison].morale
	if left >= 0:
		var unit := Regiment.edit_of(state, code)
		unit.morale = mini(unit.morale, left)


# --- What a host offers, and the king in the town -----------------------------------

## A host that could storm the town of record `id` today offers terms first, if its doctrine has any
## (ai_doctrines.csv `terms_garrison`): once, and once more when the town has nothing left to eat. True when
## it put them today.
static func host_offers(repo: DataRepository, state: GameState, id: String) -> bool:
	var rec: Siege = state.sieges[id]
	var garrison := HostMind.doctrine_of(repo, state, SiegeGround.lead_of(repo, state, rec.town)).terms_garrison
	var starving := SiegeSystem.starving(repo, state, rec.town)
	if garrison == "" or rec.terms != null and (rec.terms.hungry or not starving):
		return false
	Siege.edit_of(state, id).put_terms(SiegeOffer.make(garrison, true), state.absolute_day(), starving)
	return true


## Whether the king is himself in the town of `rec`, one of his own: he answers for it.
static func king_answers(repo: DataRepository, state: GameState, rec: Siege) -> bool:
	return rec.defender == repo.resolve_realm("player_realm") and state.king_state.is_placed() \
		and CampSlots.in_reach(repo, rec.town, KingSystem.position(state))


## The question the day waits on before its sieges are settled: the first town, in the order of its siege,
## whose king is in it and has terms before him, or one of the king's whose agreement is off today, which he is
## told once (`undone`; the day of its siege then ends it). A commander's agreement opens its gates the same
## day, so one that still stood was the king's own word. {} for none.
static func question(repo: DataRepository, state: GameState) -> Dictionary:
	var ids := state.sieges.keys()
	ids.sort()
	for id: String in ids:
		var rec: Siege = state.sieges[id]
		if rec.terms == null:
			continue
		if rec.terms.waits() and king_answers(repo, state, rec):
			return {"token": "siege-terms:%s:%d" % [id, rec.terms.day], "kind": KIND, "siege": id,
				"choices": [ACCEPT, REFUSE], "selected": ""}
		var token := "siege-terms-off:%s:%d" % [id, state.absolute_day()]
		if rec.terms.stands() and rec.defender == repo.resolve_realm("player_realm") \
				and (state.day_resolution == null or not token in state.day_resolution.consumed_tokens) and not Msg.is_ok(undone(repo, state, rec)):
			return {"token": token, "kind": KIND, "siege": id, "choices": [ON], "selected": ""}
	return {}


## The king's answer to `pending`.
static func choose(repo: DataRepository, state: GameState, pending: Dictionary, choice: String) -> DecisionReply:
	var rec: Siege = state.sieges.get(String(pending.get("siege", "")))
	if rec == null or rec.terms == null or not (rec.terms.waits() or rec.terms.stands()):
		return DecisionReply.new(DecisionReply.STALE)
	if rec.terms.stands():   # the notice that it is off
		return DecisionReply.new() if choice == ON else DecisionReply.new(DecisionReply.INVALID)
	if not choice in [ACCEPT, REFUSE]:
		return DecisionReply.new(DecisionReply.INVALID)
	var offer := Siege.edit_of(state, String(pending["siege"])).write_terms()
	if choice == ACCEPT:
		offer.agree(state.absolute_day(), there(repo, state, rec))
	else:
		offer.refuse(Msg.make("siege.terms.no.king"))
	return DecisionReply.new()
