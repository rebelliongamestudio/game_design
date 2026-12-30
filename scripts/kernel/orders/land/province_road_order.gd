class_name ProvinceRoadOrder
extends CrownOrder
## BUILD_ECONOMIC: a province's road, built once out of the king's own purse (ProvinceRoads; docs/design/MANOR_SYSTEM.md).
## params: project, which is ProvinceRoads.PROJECT, and province.


func refusal(_fee: float) -> Dictionary:
	if params.get("project", "") != ProvinceRoads.PROJECT:
		return Msg.make("order.refused.bad_project")
	return ProvinceRoads.refusal(data, state, str(params.get("province", "")), state.metrics["lord_gold"])


func carry_out() -> void:
	var province := ProvinceRoads.find(data, str(params["province"]))
	var gain := ProvinceRoads.gain_of(data, state, province)
	pay("lord_gold", -float(ProvinceRoads.price_of(data, state, province)),
		Msg.make("outcome.build.road", {"province": province, "gold": Msg.grouped(gain)}))
	ProvinceRoads.build(state, province)
