class_name SupplyTownChangeOrder
extends CrownOrder
## SUPPLY_TOWN_CHANGE: one town takes over the regiments that draw on another, or that no town feeds (SupplyRelief finds
## which). Each gets the supply point it would get by an order of its own, a warrant and a courier each, told in two lines
## and not in two a regiment. params: from, a town or SupplyRelief.UNFED, town, regiments; each keeps the load of its line.


func refusal(fee: float) -> Dictionary:
	var from := str(params.get("from", ""))
	var town := str(params.get("town", ""))
	var regiments: Variant = params.get("regiments", [])
	if not regiments is Array or (regiments as Array).is_empty():
		return Msg.make("order.refused.none_draw_on", {"town": from if from != SupplyRelief.UNFED else town})
	if not TownStores.is_realm_town(data, state, town):
		return Msg.make("order.refused.not_realm_town", {"town": town})
	var drawing := SupplyRelief.fed_by(data, state, from)
	for code: Variant in regiments:
		if from == SupplyRelief.UNFED:
			if not SupplyRelief.is_unfed(data, state, str(code)):
				return Msg.make("order.refused.is_fed", {"regiment": str(code)})
		elif not str(code) in drawing:
			return Msg.make("order.refused.not_drawing", {"regiment": str(code), "town": from})
		var why := SupplyLines.may_supply(data, state, str(code), town)
		if not Msg.is_ok(why):
			return why
	return short_of(fee + SupplyRelief.gold_of(data, state, regiments))


func carry_out() -> void:
	var town := String(params["town"])
	var regiments: Array = params["regiments"]
	var gold := SupplyRelief.gold_of(data, state, regiments)
	var said := {"n": regiments.size(), "town": town}
	var each: Array[Effect] = []   # what each would tell by itself
	move(state, each, "treasury", -OrderCost.gold_of(data, "SUPPLY_POINT_SET") * regiments.size(), Msg.make("outcome.supply.town_change_paid", said))
	for code: String in regiments:
		SupplyOrder.feed(data, state, each, code, town, SupplyRelief.rate_of(state, code), false)
	effects.append(Change.OfMetric.new("treasury", -float(gold), Msg.make("outcome.supply.town_change_paid", said)))
	note("army", Msg.make("outcome.supply.town_change", said))
