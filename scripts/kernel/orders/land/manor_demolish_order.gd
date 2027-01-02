class_name ManorDemolishOrder
extends ManorOrder
## MANOR_DEMOLISH: a building on a manor of the crown's is pulled down, or one that is being built is left. A build is bought
## with civil goods, so what comes back of it is goods. params besides the manor: building.


func unfit(at: int) -> Dictionary:
	var why := _not_crowns(at)
	if not Msg.is_ok(why):
		return why
	var building := String(params.get("building", ""))
	if not data.manor_buildings.has(building):
		return Msg.make("order.refused.no_building", {"building_id": building})
	if not ManorBuildings.has_building(state, at, building) and not ManorBuildings.is_building(state, at, building):
		return Msg.make("order.refused.no_building_there", {"manor": at, "building": building})
	return Msg.ok()


func carry_out() -> void:
	var at := cell()
	var building := String(params["building"])
	var stood := ManorBuildings.has_building(state, at, building)
	var refund := ManorBuildings.demolish(data, state, at, building,
		Msg.make("manor.reason.pulled_down" if stood else "manor.reason.work_stopped"))
	pay("lord_civil", maxf(refund, 0.0), Msg.make("outcome.manor.refund", {"building": building, "manor": at}))
	note("manor", Msg.make("outcome.manor.pulled_down" if stood else "outcome.manor.left_unbuilt", {"building": building, "manor": at}))
