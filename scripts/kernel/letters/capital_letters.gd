class_name CapitalLetters
extends RefCounted
## The letter of the day an enemy sits down before the crown's capital, a foreign host or the rebels: how it stands,
## that the town may fall within days and by what, and whether help is on its way. It stops the clock
## and opens by itself (MissiveBoard.opens_itself), and offers to call regiments back. Of the rebels' siege it says
## too that the war is still to be won. The day's battle letter leaves this siege's beginning to it.

## A letter's kind (Missive.kind); its subject is the capital.
const KIND := "capital_siege"


## Files the letter when the siege of the capital begins among the day's siege `events`.
static func route(repo: DataRepository, state: GameState, events: Array) -> void:
	for e: Dictionary in events:
		if tells(repo, e):
			var town := String(e["town"])
			MissiveLog.add(repo, state, Missive.new(KIND, "credible", state.absolute_day(), MapTargets.on_map(repo, MapTarget.burg(town)),
				Msg.make("letter.title.capital_besieged", {"town": town}), __facts(repo, state, e)))


## Whether event `e` of a siege is told in this letter.
static func tells(repo: DataRepository, e: Dictionary) -> bool:
	return e.get("kind", "") == "siege_begin" and e["town"] == __capital(repo)


## The orders it offers as the siege stands now: to march to the capital, for the regiments nearest to it
## that can still be called (capital_call_back_most at most), whoever is there first at the head.
static func offers(repo: DataRepository, state: GameState) -> Array[OrderOffer]:
	var out: Array[OrderOffer] = []
	var town := __capital(repo)
	var rec := Siege.at_town(state, town)
	if rec == null or rec.defender != repo.resolve_realm("player_realm"):
		return out
	var to := MapManors.burg_px(repo, town)
	for code in __to_call(repo, state, rec):
		var days := MarchForecast.arrival_days(repo, state, code, to)
		if days > 0:
			out.append(OrderOffer.make("ARMY_MARCH", {"regiment": code, "x": to.x, "y": to.y},
				Msg.make("letter.order.call_back_days", {"regiment": code, "town": town, "days": days})))
	out.sort_custom(func(a: OrderOffer, b: OrderOffer) -> bool:
		var one := int(a.label["params"]["days"])
		var two := int(b.label["params"]["days"])
		return one < two if one != two else String(a.request.params["regiment"]) < String(b.request.params["regiment"]))
	return out


## The crown's regiments that could come to the town of `rec` and are not in it or on their way, the nearest first.
static func __to_call(repo: DataRepository, state: GameState, rec: Siege) -> Array[String]:
	var at := MapManors.town_point_m(repo, rec.town)
	var inside := ArmyGround.defenders_of(repo, state, rec.town)
	var out: Array[String] = []
	for code in state.regiments:
		if not code in inside and Units.can_fight(repo, state, code) and Battle.of(state, code) == null \
				and CourierSystem.riding_march(state, code) == null and not __on_its_way(repo, state, rec.town, code) \
				and Msg.is_ok(HouseLevies.order_refusal(repo, state, ActionRequest.make("ARMY_MARCH", {"regiment": code}))):
			out.append(code)
	out.sort_custom(func(a: String, b: String) -> bool:
		var one := MapCoords.dist2(state.regiments[a].at(), at)
		var two := MapCoords.dist2(state.regiments[b].at(), at)
		return one < two if one != two else a < b)
	return out.slice(0, int(repo.bal("capital_call_back_most")))


## Whether regiment `code` marches on `town`. One that only stands near it can still be called in.
static func __on_its_way(repo: DataRepository, state: GameState, town: String, code: String) -> bool:
	return state.regiments[code].order == ArmySystem.ORDER_MARCH and SiegeTerms.is_bound_for(repo, state, town, code)


static func __facts(repo: DataRepository, state: GameState, e: Dictionary) -> Array[Missive.Fact]:
	var rec := Siege.at_town(state, String(e["town"]))
	var no_terms := SiegeTerms.are_forbidden(repo, state, rec.town)
	var out: Array[Missive.Fact] = [MissiveWriter._siege_fact(repo, state, e)]
	out.append(__sentence("fall", "letter.capital.may_fall_no_terms" if no_terms else "letter.capital.may_fall"))
	if not SiegeTerms.relief_comes(repo, state, rec):
		out.append(__sentence("help", "letter.capital.help_none_no_terms" if no_terms else "letter.capital.help_none"))
	elif not no_terms:
		out.append(__sentence("help", "letter.capital.help_coming"))
	if HostMind.is_rebels(state, String(e["host"])):
		out.append(__sentence("war", "letter.capital.still_to_win", {"town": rec.town}))
		out.append(Missive.Said.new("win", Msg.make("letter.label.revolt_win"),
			Msg.make("letter.text.revolt_ways", {"lines": RevoltReport.ways(repo, state, Revolt.WON)})))
	return out


static func __sentence(key: String, line: String, vars := {}) -> Missive.Fact:
	return Missive.Said.new(key, "", Msg.make(line, vars))


static func __capital(repo: DataRepository) -> String:
	var capital := repo.capital_of(repo.resolve_realm("player_realm"))
	return capital.code if capital != null else ""
