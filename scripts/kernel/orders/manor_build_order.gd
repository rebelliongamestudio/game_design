class_name ManorBuildOrder
extends CrownOrder
## MANOR_BUILD: a building begun on a manor of the crown's, for civil goods of the king's own.
## params: building, and manor or cell; with neither, the crown's best site for it, in `province` if that is named.


func refusal(_fee: float) -> Dictionary:
	var building := str(params.get("building", ""))
	var cell := __site()
	if cell < 0:
		return ActionValidators.no_manor(request) if __names_manor() else __no_site()
	if not MapManors.in_players_realm(data, state, cell):
		return Msg.make("order.refused.manor_outside_realm", {"manor": cell})
	if not MapManors.is_crowns(data, state, cell):
		return Msg.make("order.refused.manor_not_crowns", {"manor": cell})
	# Building needs the province, not just the manor: the crown improves the land it controls.
	if not MapManors.crown_controls(data, state, MapManors.province_of(data, cell, state)):
		return Msg.make("order.refused.manor_province_uncontrolled", {"manor": cell})
	if not data.manor_buildings.has(building):
		return Msg.make("order.refused.no_building", {"building_id": building})
	# The ground and the buildings it needs come first.
	var blocked := ManorBuildings.building_blocked(data, state, cell, building)
	if not Msg.is_ok(blocked):
		return blocked
	if ManorBuildings.has_building(state, cell, building):
		return Msg.make("order.refused.building_exists", {"manor": cell, "building": building})
	if ManorBuildings.is_building(state, cell, building):
		return Msg.make("order.refused.building_underway", {"manor": cell, "building": building})
	if ManorBuildings.free_slots(data, state, cell) <= 0:
		return Msg.make("order.refused.manor_no_room", {"manor": cell, "used": ManorBuildings.slots_used(state, cell),
			"slots": ManorBuildings.slots_of(data, cell)})
	var civil := data.manor_buildings[building].civil_cost
	if int(state.metrics.get("lord_civil", 0.0)) < civil:
		return Msg.make("order.refused.building_no_civil", {"manor": cell, "building": building, "need": civil})
	return Msg.ok()


func carry_out() -> void:
	var cell := __site()
	var building := str(params["building"])
	var rises := data.manor_buildings[building]
	pay("lord_civil", -float(rises.civil_cost), Msg.make("outcome.manor.build_paid", {"building": building, "manor": cell}))
	ManorBuildings.start_work(data, state, cell, building, Msg.make("manor.reason.begun"))
	note("manor", Msg.make("outcome.manor.build_begun", {"building": building, "manor": cell, "days": rises.build_days}))


## The manor it is built on; -1 when there is none, or no such province.
func __site() -> int:
	if __names_manor():
		return ActionValidators.manor_of(data, request)
	var named := str(params.get("province", ""))
	var province := ProvinceRoads.find(data, named)
	return -1 if named != "" and province == "" else ManorBuildings.first_site(data, state, str(params.get("building", "")), province)


func __names_manor() -> bool:
	return str(params.get("manor", params.get("cell", ""))) != ""


## Why no manor of the crown's can take the building.
func __no_site() -> Dictionary:
	var building := str(params.get("building", ""))
	if not data.manor_buildings.has(building):
		return Msg.make("order.refused.no_building", {"building_id": building})
	var province := ProvinceRoads.find(data, str(params.get("province", "")))
	if province == "":
		return Msg.make("order.refused.no_site", {"building": building})
	return Msg.make("order.refused.no_site_in", {"building": building, "province": province})
