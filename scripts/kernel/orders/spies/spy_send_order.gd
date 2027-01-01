class_name SpySendOrder
extends CrownOrder
## SPY_SEND: a spy rides to a point of the map and comes back with what he saw (SpySystem; docs/design/GAME_RULES.md).
## params: x and y, in pixels of the pack.


func refusal(fee: float) -> Dictionary:
	var to := Vector2(float(params.get("x", -1.0)), float(params.get("y", -1.0)))
	var w := float(data.map_info.get("width", "0"))
	var h := float(data.map_info.get("height", "0"))
	if to.x < 0.0 or to.y < 0.0 or (w > 0.0 and to.x > w) or (h > 0.0 and to.y > h):
		return Msg.make("order.refused.off_map")
	if data.bal("spy_refuse_controlled") > 0.0 and SpySystem.is_controlled(data, state, to):
		return Msg.make("order.refused.spy_own_lands")
	var riding := CourierSystem.spy_bound_for(data, state, to)
	if riding != null:
		return Msg.make("order.refused.spy_rides", {"place": MapManors.place_label(data, state, to),
			"days": maxi(CourierSystem.days_left(data, state, riding), 1)})
	var gold := fee + __riders_fee()
	if Purses.available_gold(state) < gold:
		return Purses.too_dear(state, gold, Msg.make("order.refused.spy_no_fee"))
	# One who rides longer than courier_max_days is lost with his fee.
	var days := CourierSystem.eta_days_to(data, state, CourierKind.SPY, to)
	if days > int(data.bal("courier_max_days")):
		return Msg.make("order.refused.spy_too_far", {"max_days": int(data.bal("courier_max_days")), "days": days})
	return Msg.ok()


func carry_out() -> void:
	var to := Vector2(float(params["x"]), float(params["y"]))
	var place: Variant = MapManors.place_label(data, state, to)
	var rider := CourierSystem.dispatch_spy(data, state, to)
	pay("treasury", -__riders_fee(), Msg.make("outcome.spy.fee", {"place": place}))
	note("intel", Msg.make("outcome.spy.rides", {"place": place, "n": CourierSystem.days_left(data, state, rider)}))


func __riders_fee() -> float:
	return float(CourierKind.fee_of(data, CourierKind.SPY))
