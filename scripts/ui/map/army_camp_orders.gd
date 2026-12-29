class_name ArmyCampOrders
extends RefCounted
## The rows on a regiment's camp, as ArmyOrderMenu lays them (ArmyOrderChecks.send_row): make one, or
## train in it and take it down. The clock may run. Static; each takes the menu's session.


## The rows for those of `codes` in the open field and out of battle; [] when none is.
static func rows(session: Session, codes: Array) -> Array:
	var data := session.kernel.data
	var state := session.kernel.state
	var afield := codes.filter(func(code: String) -> bool:
		return state.regiments.has(code) and not session.kernel.units.is_naval(code) \
			and session.kernel.battles.battle_of(code) < 0 and not session.kernel.units.is_quartered(code))
	var encamped := afield.filter(func(code: String) -> bool:
		return CampSystem.is_building(state.regiments[code]) or CampSystem.lives_in(state.regiments[code]))
	var out: Array = []
	if encamped.size() < afield.size():
		out.append(__by_courier(session, CampOrders.PITCH, Msg.make("order.army.camp.label"), Msg.make("order.army.camp.hint"),
			afield.filter(func(code: String) -> bool: return not code in encamped)))
	if not encamped.is_empty():
		out.append(__train(session, encamped))
		out.append(__by_courier(session, CampOrders.STRIKE, Msg.make("order.army.camp_strike.label"),
			Msg.make("order.army.camp_strike.hint"), encamped))
	return out


## The march's {label, hint} for `codes` who all live in camps: that the camps stay standing. {} for others.
static func march_out(session: Session, codes: Array) -> Dictionary:
	var state := session.kernel.state
	if codes.is_empty() or not codes.all(func(code: String) -> bool:
			return state.regiments.has(code) and CampSystem.lives_in(state.regiments[code])):
		return {}
	return {"label": Msg.make("order.army.march_out.label"),
		"hint": Msg.make("order.army.march_out.hint", {"days": int(session.kernel.data.bal("army_camp_abandoned_days"))})}


static func __by_courier(session: Session, action: String, label: Dictionary, hint: Dictionary, codes: Array) -> Dictionary:
	var judged := __judged(session, action, codes)
	return ArmyOrderChecks.send_row(session, label, hint, judged,
		ArmyOrderChecks.gold_of_sends(session, ArmyOrderChecks.sends_of(judged)))


## The drill of these regiments alone: no courier carries it, so its gold is the drill's.
static func __train(session: Session, codes: Array) -> Dictionary:
	var data := session.kernel.data
	var state := session.kernel.state
	var judged := __judged(session, CampOrders.DRILL, codes)
	var gold := 0
	for sent: Array in ArmyOrderChecks.sends_of(judged):
		gold += CampOrders.drill_price(data, state, String((sent[0] as ActionRequest).params["regiment"]))
	return ArmyOrderChecks.send_row(session, Msg.make("order.army.train.label"), Msg.make("order.army.train.hint", {
		"training": int(data.bal("drill_training")), "most": int(data.bal("drill_training_most")),
		"days": int(data.bal("army_camp_training_days"))}), judged, gold)


static func __judged(session: Session, action: String, codes: Array) -> Array:
	return codes.map(func(code: String) -> Dictionary:
		return {"request": ActionRequest.make(action, {"regiment": code}),
			"why": ArmyOrderChecks.refusal(session, false, action, code)})
