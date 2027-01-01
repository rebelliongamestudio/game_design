class_name ArmyMarchOrder
extends CrownOrder
## ARMY_MARCH: a regiment sent somewhere. A column's order rides to it by courier (CourierOrder.March, which
## CourierArrivals gives it); a fleet sails at once. params: regiment; x, y (pack px), or `foe`, a unit to
## attack, or `burn`, an enemy's camp; waypoints, [[x, y], …] or Vector2s.


func refusal(_fee: float) -> Dictionary:
	return __refusal(true)


## Whose regiment, whether it can march, and where to: never the purse.
func _place_refusal() -> Dictionary:
	return __refusal(false)


func __refusal(check_purse: bool) -> Dictionary:
	var why := ActionValidators._regiment_refusal(data, state, request, check_purse)
	if not Msg.is_ok(why):
		return why
	var code := String(params.get("regiment", ""))
	var reg := Units.row(data, code, state)
	if state.force.military_rosters.has(code) and not MilitaryCommanders.is_led(data, state, code):
		return Msg.make("order.refused.needs_commander", {"regiment": code})
	if ArmyRoute.base_pace_km(data, reg) <= 0:
		return Msg.make("order.refused.no_troops", {"regiment": code})
	var foe := String(params.get("foe", ""))
	var burn := String(params.get("burn", ""))
	if burn != "":
		why = CampBurning.refusal(data, state, code, burn)
	elif foe != "":
		why = ArmyAttack.refusal(data, state, reg, foe)
	if not Msg.is_ok(why):
		return why
	var goal := __goal(reg)
	why = ActionValidators._place_refusal(data, reg, goal, "order.refused.off_map", "order.refused.march_into_sea")
	if not Msg.is_ok(why):
		return why
	# its waypoints, each checked as the end is
	var through := __waypoints()
	if through.size() > int(data.bal("army_march_waypoints_max")):
		return Msg.make("order.refused.too_many_waypoints", {"max": int(data.bal("army_march_waypoints_max"))})
	for at: Vector2 in through:
		why = ActionValidators._place_refusal(data, reg, at, "order.refused.waypoint_off_map", "order.refused.march_through_sea")
		if not Msg.is_ok(why):
			return why
	if through.is_empty() and Units.position_of(data, state, reg).distance_to(goal) < 1.0:
		return Msg.make("order.refused.already_there", {"regiment": code})
	return Msg.ok()


func carry_out() -> void:
	var code := String(params["regiment"])
	var reg := Units.row(data, code, state)
	if state.orders.strike_draft(code):
		note("war_draft", Msg.make("outcome.army.draft_set_aside", {"regiment": code}))
	var goal := __goal(reg)
	var through := __waypoints().map(func(w: Vector2) -> Vector2: return ArmyRoute.march_end(data, reg, w))
	judged = {"abroad": int(MarchAbroad.leads(data, state, [goal] + through))}
	if CourierSystem.carries_orders(reg):
		var burn := String(params.get("burn", ""))
		var march := CourierOrder.March.new(MapCoords.pack_to_metres(data, goal), String(params.get("foe", "")),
			through.map(func(w: Vector2) -> Vector2i: return MapCoords.pack_to_metres(data, w)), burn)
		_send(data, state, effects, code, march, Msg.make("outcome.carry.march" if burn == "" else "outcome.carry.burn"))
	else:
		ArmyRoute.set_march(data, state, code, goal, through)
		var days := MarchForecast.days_out(data, state, code)
		note("army", MarchForecast.never_why(state, [code]) if days == MarchForecast.NEVER \
			else Msg.make("outcome.army.takes_the_road", {"regiment": code, "n": days}))


## Where it is to go, in pack px: the camp it burns, the foe it attacks, or the ground nearest the named point.
func __goal(reg: Unit) -> Vector2:
	var burn := String(params.get("burn", ""))
	if burn != "":
		return EnemyFood.camp_px(data, state, burn)
	var foe := String(params.get("foe", ""))
	if foe != "":
		return MapCoords.metres_to_pack(data, Units.at_m(data, state, foe))
	return ArmyRoute.march_end(data, reg, Vector2(float(params.get("x", -1.0)), float(params.get("y", -1.0))))


func __waypoints() -> Array:
	var out: Array = []
	for w: Variant in params.get("waypoints", []):
		out.append(w if w is Vector2 else Vector2(float(w[0]), float(w[1])))
	return out
