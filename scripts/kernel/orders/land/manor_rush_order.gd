class_name ManorRushOrder
extends ManorOrder
## MANOR_RUSH: gold of the king's own cuts days off a work in progress on a manor of the crown's, at
## `build_rush_gold_per_day`. params besides the manor: building, days.


func unfit(at: int) -> Dictionary:
	if not MapManors.is_crowns(data, state, at):
		return Msg.make("order.refused.manor_not_the_crowns", {"manor": at})
	var building := String(params.get("building", ""))
	if building == "":
		return Msg.make("order.refused.rush_no_building", {"manor": at})
	# 0 is a work whose days are up but which the day step has not turned into a building yet.
	if ManorBuildings.work_days_left(data, state, at, building) <= 0:
		return Msg.make("order.refused.rush_no_work", {"manor": at, "building": building})
	var days := int(params.get("days", 0))
	if days <= 0:
		return Msg.make("order.refused.bad_rush_days")
	var gold := days * __gold_a_day()
	if float(state.metrics.get("lord_gold", 0.0)) < gold:
		return Msg.make("order.refused.rush_purse_short", {"manor": at, "days": days, "price": gold})
	return Msg.ok()


func carry_out() -> void:
	var at := cell()
	var building := String(params["building"])
	var cut := ManorBuildings.rush_work(data, state, at, building, int(params["days"]), Msg.make("manor.reason.hurried"))
	pay("lord_gold", -float(cut * __gold_a_day()), Msg.make("outcome.manor.rush_paid", {"building": building, "manor": at, "days": cut}))
	note("manor", Msg.make("outcome.manor.rushed", {"building": building, "manor": at, "days": cut}))


func __gold_a_day() -> int:
	return int(data.bal("build_rush_gold_per_day"))
