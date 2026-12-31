class_name ManorBuildOrder
extends ManorOrder
## MANOR_BUILD: a building begun on a manor of the crown's, for civil goods of the king's own.
## params: building, and manor or cell; with neither, the crown's best site for it, in `province` if that is named.


func refusal(_fee: float) -> Dictionary:
	var building := str(params.get("building", ""))
	var at := __site()
	if at < 0:
		return no_manor() if __names_manor() else __no_site()
	if not MapManors.in_players_realm(data, state, at):
		return Msg.make("order.refused.manor_outside_realm", {"manor": at})
	var bad := unfit(at)
	if not Msg.is_ok(bad):
		return bad
	var civil := data.manor_buildings[building].civil_cost
	if int(state.realm.lord_civil) < civil:
		return Msg.make("order.refused.building_no_civil", {"manor": at, "building": building, "need_as_civil_cost": civil})
	return Msg.ok()


## Why the manor `at`, which lies in the king's realm, cannot take the building, whatever his purse and goods hold;
## Msg.ok() when only its price is left to ask.
func unfit(at: int) -> Dictionary:
	var building := str(params.get("building", ""))
	if not MapManors.is_crowns(data, state, at):
		return Msg.make("order.refused.manor_not_crowns", {"manor": at})
	# Building needs the province, not just the manor: the crown improves the land it controls.
	if not MapManors.crown_controls(data, state, state.land.province_of(at)):
		return Msg.make("order.refused.manor_province_uncontrolled", {"manor": at})
	if not data.manor_buildings.has(building):
		return Msg.make("order.refused.no_building", {"building_id": building})
	# The ground and the buildings it needs come first.
	var blocked := ManorBuildings.building_blocked(data, state, at, building)
	if not Msg.is_ok(blocked):
		return blocked
	if ManorBuildings.has_building(state, at, building):
		return Msg.make("order.refused.building_exists", {"manor": at, "building": building})
	if ManorBuildings.is_building(state, at, building):
		return Msg.make("order.refused.building_underway", {"manor": at, "building": building})
	if ManorBuildings.free_slots(data, state, at) <= 0:
		return Msg.make("order.refused.manor_no_room", {"manor": at, "used": ManorBuildings.slots_used(state, at),
			"slots": ManorBuildings.slots_of(data, at)})
	return Msg.ok()


func carry_out() -> void:
	var at := __site()
	var building := str(params["building"])
	var rises := data.manor_buildings[building]
	pay("lord_civil", -float(rises.civil_cost), Msg.make("outcome.manor.build_paid", {"building": building, "manor": at}))
	ManorBuildings.start_work(data, state, at, building, Msg.make("manor.reason.begun"))
	note("manor", Msg.make("outcome.manor.build_begun", {"building": building, "manor": at, "days": rises.build_days}))


## The first manor of `province` in the king's realm that could take the building but for what it costs; -1 for
## none.
func site_but_for_price(province: String) -> int:
	for at: int in state.land.manors_of(province):
		if MapManors.in_players_realm(data, state, at) and Msg.is_ok(unfit(at)):
			return at
	return -1


## The manor it is built on; -1 when there is none, or no such province.
func __site() -> int:
	if __names_manor():
		return cell()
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
