class_name ArmyOrderChecks
extends RefCounted
## What ArmyOrderMenu asks before it offers or gives an order: why a row is
## refused (the clock must be paused to plan a march; a draft is checked for its
## place only), a regiment's name and supply rate, a route row's words, whether
## a march may end where it is aimed (and which waypoints to keep), and the
## requests a confirmed march sends. Static; each takes the menu's session.


## `fee` is the gold the row's order takes, for a hint that names it.
static func route_row(session: Session, key: String, fee := 0) -> Dictionary:
	return {"label": Words.say(session.kernel.data, session.kernel.state, "order.route.%s.label" % key), "hint": Words.say(session.kernel.data, session.kernel.state, "order.route.%s.hint" % key,
		{"fee": fee}), "why": ""}


## A fleet's orders take no courier yet (CourierSystem.carries_orders), so
## its COMMIT and Cancel march read the rows that promise none.
static func row_key(session: Session, key: String, code: String) -> String:
	var reg := Units.row(session.kernel.data, code, session.kernel.state)
	if reg != null and not CourierSystem.carries_orders(reg) \
			and key in ArmyOrderMenu.FLEET_ROWS:
		return key + "_fleet"
	return key


## Why a route cannot be planned now (a message), Msg.ok() on a paused clock.
static func paused_reason(session: Session) -> Dictionary:
	return Msg.ok() if session.clock.speed <= 0 else Msg.make("order.route.paused_only.hint")


## Why the kernel would refuse this order (its message), Msg.ok() when it would take it. MARCH is
## asked about a destination it has not been given yet, so it is asked
## without one — the questions that do not need a destination (is it mine,
## has it anyone under arms, can the chest pay) are the ones worth asking
## before the player aims.
static func refusal(session: Session, drafting: bool, action_code: String, code: String, params: Dictionary = {}) -> Dictionary:
	if action_code == "ARMY_MARCH" and not Msg.is_ok(paused_reason(session)):
		return paused_reason(session)
	var req := ActionRequest.make(action_code, params.merged({"regiment": code}, true))
	if action_code == "ARMY_MARCH":
		var here := Units.position_of(session.kernel.data, session.kernel.state,
			Units.row(session.kernel.data, code, session.kernel.state))
		req.params["x"] = here.x
		req.params["y"] = here.y   # where it stands: "already there" is no reason against a march
	# a draft costs nothing until sealed: in the war room only the place can refuse it
	var err := session.kernel.engine.actions.validate_place(req, session.kernel.state) if drafting \
		else session.kernel.engine.actions.validate(req, session.kernel.state)
	# The one refusal a MARCH cannot answer yet is about the ground it has not
	# been aimed at; everything else is a real reason to grey the row out.
	if action_code == "ARMY_MARCH" and Msg.key_of(err) in ["order.refused.march_into_sea", "order.refused.fleet_inland", "order.refused.off_map",
			"order.refused.already_there"]:
		return Msg.ok()
	return err


## Those of `codes` that can take a march now, and why each other one stays (code -> a message).
static func who_goes(session: Session, drafting: bool, codes: Array) -> Dictionary:
	var going: Array = []
	var staying: Dictionary[String, Dictionary] = {}
	for code: String in codes:
		var why := refusal(session, drafting, "ARMY_MARCH", code)
		if Msg.is_ok(why):
			going.append(code)
		else:
			staying[code] = why
	return {"going": going, "staying": staying}


## The row that sends `codes` to `at`, {} for none: to besiege the town there where it is one of a realm we
## are at war with. Greyed while the clock runs, and when none of them can take a march.
static func march_here_row(session: Session, codes: Array, at: Vector2) -> Dictionary:
	if codes.is_empty():
		return {}
	var data := session.kernel.data
	var state := session.kernel.state
	var going: Array = who_goes(session, false, codes)["going"]
	var why := Msg.ok() if not going.is_empty() else refusal(session, false, "ARMY_MARCH", String(codes[0]))
	var town := ArmyTerrain.town_at(data, at)
	var siege := town != "" and ArmySieges.can_besiege(data, state, data.resolve_realm("player_realm"), town)
	var said := {"n": maxi(going.size(), 1)}
	return {"label": Words.say(data, state, "ui.map.army.besiege_here" if siege else "ui.map.army.march_here", said),
		"hint": Words.say(data, state, "ui.map.army.besiege_here_hint" if siege else "ui.map.army.march_here_hint"),
		"why": Words.text(data, state, why)}


## The confirm's warning to a small force whose way passes an enemy it could not retreat from
## (SmallForceMarch); "" for none. `curve`: the route as it is drawn, in pack px.
static func danger_words(session: Session, codes: Array, curve: PackedVector2Array) -> String:
	var way: Array[Vector2i] = []
	for at in curve:
		way.append(MapCoords.pack_to_metres(session.kernel.data, at))
	var said := SmallForceMarch.warning(session.kernel.data, session.kernel.state, codes, way)
	return "" if Msg.is_ok(said) else Words.text(session.kernel.data, session.kernel.state, said)


## The confirm's lines on the units of the selection that stay (who_goes): the houses' own together,
## named while they are few, then each other one with its reason.
static func staying_words(session: Session, staying: Dictionary[String, Dictionary]) -> String:
	var data := session.kernel.data
	var state := session.kernel.state
	var lines: Array[String] = []
	var of_houses := staying.keys().filter(func(code: String) -> bool:
		return Msg.key_of(staying[code]) == "order.refused.house_regiment")
	if of_houses.size() > int(data.bal("map_named_units_max")):
		lines.append(Words.say(data, state, "ui.map.army.stay_houses_many", {"n": of_houses.size()}))
	elif not of_houses.is_empty():
		lines.append(Words.say(data, state, "ui.map.army.stay_houses", {"regiments": MissiveWriter.names_of(of_houses)}))
	for code in staying:
		if not code in of_houses:
			lines.append(Words.text(data, state, refused_one(code, staying[code])))
	return "\n".join(lines)


## What is said of `code`, one of several units, that an order was refused for `why`: the reason under the
## unit's name, or alone where it names the unit itself.
static func refused_one(code: String, why: Dictionary) -> Dictionary:
	return why if __names(why, code) else Msg.make("ui.map.army.refused_one", {"regiment": code, "why": why})


static func __names(said: Dictionary, code: String) -> bool:
	var params: Dictionary = said.get("params", {})
	return params.get("regiment") is String and params["regiment"] == code \
		or params.values().any(func(one: Variant) -> bool: return Msg.is_message(one) and __names(one, code))


## The unit of `codes` that makes the least way in a day, "" for none: the days shown while a march of
## several is aimed are its.
static func slowest(session: Session, codes: Array) -> String:
	var out := ""
	for code: String in codes:
		if out == "" or ArmyRoute.day_march_m(session.kernel.data, session.kernel.state, code) \
				< ArmyRoute.day_march_m(session.kernel.data, session.kernel.state, out):
			out = code
	return out


## The confirm's button that sends a spy to `town`, while nobody has written of it and none rides there.
static func spy_row(session: Session, town: String) -> Dictionary:
	var data := session.kernel.data
	var state := session.kernel.state
	return {"label": Words.say(data, state, "ui.map.army.send_spy"),
		"hint": Words.say(data, state, "ui.map.spy.send", {"n": CourierSystem.spy_eta_days(data, state, data.burgs[town].at),
			"gold": spy_gold(data)}),
		"why": Words.text(data, state, session.kernel.engine.actions.validate(spy_req(data, town), state))}


static func spy_req(data: DataRepository, town: String) -> ActionRequest:
	return ActionRequest.make("SPY_SEND", {"x": data.burgs[town].at.x, "y": data.burgs[town].at.y})


## All the gold a spy takes: the order's own cost and his fee.
static func spy_gold(data: DataRepository) -> int:
	return int(OrderCost.gold_of(data, "SPY_SEND")) + CourierSystem.fee_gold(data, CourierKind.SPY)


## The confirm's row that has `codes` besiege `town`: greyed with the reason where the kernel would
## refuse it, its hint naming the gold where it is an order and no draft; `spy`, the button that sends the spy
## a siege wants first, where one can be sent. {} where no town of a realm we are at war with is meant ("").
static func siege_row(session: Session, codes: Array, town: String, drafting: bool, carry := -1, supply := "") -> Dictionary:
	var data := session.kernel.data
	var state := session.kernel.state
	var realm := data.resolve_realm("player_realm")
	if town == "" or codes.is_empty() or not ArmySieges.can_besiege(data, state, realm, town):
		return {}
	var why: Variant = ArmySieges.unknown_refusal(data, state, town)
	var spy := spy_row(session, town) if Msg.key_of(why) == "order.refused.task_siege_unknown" else {}
	if Msg.is_ok(why):
		why = ArmyTasks.preview(data, state, realm, ArmySieges.order_for(data, state, codes, town).params).error
	var row := {"label": Words.say(data, state, "order.route.besiege.label", {"town": town}),
		"hint": Words.say(data, state, "order.route.besiege.hint"), "why": Words.text(data, state, why), "spy": spy}
	if not drafting and row["why"] == "":
		var fee := 0
		for code: String in codes:
			fee += ActionValidators.fee_for(data, state, code)
		for req in siege_reqs(session, codes, town, carry, supply):
			fee += int(OrderCost.gold_of(data, req.action_code))
			why = session.kernel.engine.actions.validate(req, state)
			if row["why"] == "" and not Msg.is_ok(why):
				row["why"] = Words.text(data, state, why)
		row["hint"] = Words.say(data, state, "order.route.besiege.hint_now", {"fee": fee})
	return row


## The orders by which `codes` besiege `town` together: each unit's supply town and load where they are
## new to it (stores_reqs), then the siege.
static func siege_reqs(session: Session, codes: Array, town: String, carry: int, supply: String) -> Array[ActionRequest]:
	var out: Array[ActionRequest] = []
	for code: String in codes:
		out.append_array(stores_reqs(session, code, carry, supply))
	out.append(ArmySieges.order_for(session.kernel.data, session.kernel.state, codes, town))
	return out


static func name_of(session: Session, code: String) -> String:
	return Units.label_of(session.kernel.data, code, session.kernel.state, code)


## The rate a new supply point runs at: the line's own, else supply_rate_default.
static func rate_of(session: Session, code: String) -> int:
	var line := SupplyLines.line(session.kernel.state, code)
	return line.rate if line != null else int(session.kernel.data.bal("supply_rate_default"))


static func place_why(session: Session, code: String, to: Vector2, wps: Array) -> Dictionary:
	var params := {"regiment": code, "x": to.x, "y": to.y}
	if not wps.is_empty():
		params["waypoints"] = wps.map(func(w: Vector2) -> Array: return [w.x, w.y])
	return session.kernel.engine.actions.validate_place(ActionRequest.make("ARMY_MARCH", params), session.kernel.state)


## A drawn route checked as the map checks one: {wps, why} — the waypoints a
## regiment cannot be sent to dropped (said once), `why` Msg.ok() when the end is good.
static func fit_route(session: Session, code: String, dest: Vector2, route: Array) -> Dictionary:
	var why := place_why(session, code, dest, route)
	if Msg.is_ok(why):
		return {"wps": route, "why": why}
	var end_why := place_why(session, code, dest, [])
	if not Msg.is_ok(end_why):
		return {"wps": route, "why": end_why}
	var kept: Array = route.filter(func(w: Vector2) -> bool: return Msg.is_ok(place_why(session, code, w, [])))
	why = place_why(session, code, dest, kept)
	if Msg.is_ok(why) and kept.size() < route.size():
		var n := route.size() - kept.size()
		session.publish_news(Msg.make("ui.map.army.waypoints_left_out", {"regiment": code, "n": n}))
	return {"wps": kept, "why": why}


## SUPPLY_POINT_SET when `town` is not the line's of `c` already, and SUPPLY_CARRY_SET when `carry`
## changes its load. The warrant rides `with_column`: with the courier of the order that follows.
static func stores_reqs(session: Session, c: String, carry: int, town: String) -> Array[ActionRequest]:
	var out: Array[ActionRequest] = []
	if town != "" and town != SupplyLines.town_of(session.kernel.state, c):
		out.append(ActionRequest.make("SUPPLY_POINT_SET", {"regiment": c, "town": town, "rate": rate_of(session, c),
			"with_column": true}))
	if carry >= 0 and carry != ArmyStores.carry_of(session.kernel.data, Units.record_or_start(session.kernel.data, session.kernel.state, c)):
		out.append(ActionRequest.make("SUPPLY_CARRY_SET", {"regiment": c, "days": carry}))
	return out


## A unit's Confirm: its supply town and load where they are new to it (stores_reqs), then ARMY_MARCH
## to `to` through `pairs` (waypoints as [x, y]) — ONE courier to the regiment carrying them all (the
## wagons leave the town when he reaches the column).
static func march_reqs(session: Session, c: String, to: Vector2, pairs: Array, carry: int, town := "") -> Array:
	var params := {"regiment": c, "x": to.x, "y": to.y}
	if not pairs.is_empty():
		params["waypoints"] = pairs.duplicate(true)
	var out: Array = []
	out.append_array(stores_reqs(session, c, carry, town))
	out.append(ActionRequest.make("ARMY_MARCH", params))
	return out


## What a confirmed march would send: `sends`, each unit's requests (march_reqs) where the kernel
## takes them all, and `refused`, [code, why] (a message) for the others. Each goes to its own of
## `places` (code -> pack px), a unit with none to `to`.
static func march_sends(session: Session, codes: Array, to: Vector2, places: Dictionary, pairs: Array, carry: int, town := "") -> Dictionary:
	var sends: Array = []
	var refused: Array = []
	for c: String in codes:
		var reqs := march_reqs(session, c, places.get(c, to), pairs, carry, town)
		var why := Msg.ok()
		for req: ActionRequest in reqs:
			why = session.kernel.engine.actions.validate(req, session.kernel.state)
			if not Msg.is_ok(why):
				break
		if Msg.is_ok(why):
			sends.append(reqs)
		else:
			refused.append([c, why])
	return {"sends": sends, "refused": refused}


## The gold `sends` take together: each order's own cost, and one courier a unit, who carries
## all of the unit's orders (none while it is in a battle).
static func gold_of_sends(session: Session, sends: Array) -> int:
	var gold := 0
	for reqs: Array in sends:
		gold += ActionValidators.fee_for(session.kernel.data, session.kernel.state, String((reqs[0] as ActionRequest).params["regiment"]))
		for req: ActionRequest in reqs:
			gold += int(OrderCost.gold_of(session.kernel.data, req.action_code))
	return gold


## A menu's row for one order to several units, {label, tip, off, requests}: its words with the `gold`
## it takes from the treasury, what it does or why it is off, and one request for each unit that can obey.
## `judged`: {request, why} of each unit.
static func send_row(session: Session, label: Dictionary, hint: Dictionary, judged: Array, gold: int) -> Dictionary:
	var able := __able(judged)
	var data := session.kernel.data
	var state := session.kernel.state
	return {"label": Words.text(data, state, label if gold == 0 else Msg.make("order.foe.with_cost", {"order": label, "gold": gold})),
		"tip": Words.text(data, state, hint if not able.is_empty() else judged[0]["why"]),
		"off": able.is_empty(), "requests": able.map(func(j: Dictionary) -> ActionRequest: return j["request"])}


## What is priced of `judged`: the requests of those that can obey, or of all where none can.
static func sends_of(judged: Array) -> Array:
	var able := __able(judged)
	return (judged if able.is_empty() else able).filter(func(j: Dictionary) -> bool: return j["request"] != null) \
		.map(func(j: Dictionary) -> Array: return [j["request"]])


static func __able(judged: Array) -> Array:
	return judged.filter(func(j: Dictionary) -> bool: return Msg.is_ok(j["why"]))
