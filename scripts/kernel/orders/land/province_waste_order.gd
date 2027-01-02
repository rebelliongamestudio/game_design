class_name ProvinceWasteOrder
extends CrownOrder
## PROVINCE_WASTE: a courier rides to a province of the realm to have its land laid waste before an enemy, and it burns the
## day he arrives (ScorchedLand, which the province's card asks too). params: province.


func refusal(fee: float) -> Dictionary:
	var kept := ScorchedLand.refusal(data, state, String(params.get("province", "")))
	return kept if not Msg.is_ok(kept) else _short_of(fee + __riders_fee())


func carry_out() -> void:
	var province := String(params["province"])
	var rider := ScorchedLand.send(data, state, province)
	pay("treasury", -__riders_fee(), Msg.make("outcome.waste.fee", {"province": province}))
	note("army", Msg.make("outcome.waste.rides", {"province": province, "n": CourierSystem.days_left(data, state, rider)}))


func __riders_fee() -> float:
	return float(CourierKind.fee_of(data, CourierKind.ORDINARY))
