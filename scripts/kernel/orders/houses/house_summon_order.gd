class_name HouseSummonOrder
extends CrownOrder
## HOUSE_SUMMON: a courier rides to a house to call its regiments to the king's service, and it answers when he comes
## (HouseSummons; docs/design/ECONOMY_SYSTEM.md §5). params: house, regiments, all of its own where none is named.


func refusal(fee: float) -> Dictionary:
	var named := str(params.get("house", ""))
	var family := HouseContract.find(data, state, named)
	if family == "":
		return Msg.make("order.refused.no_such_house", {"house": named})
	var wanted: Variant = params.get("regiments", [])
	if not wanted is Array:
		return Msg.make("order.refused.not_house_regiment", {"regiment": str(wanted), "house": family})
	var own := HouseMen.regiments_of(data, state, family)
	for code: Variant in wanted:
		if not str(code) in own or HouseMen.is_kings(data, state, str(code)):
			return Msg.make("order.refused.not_house_regiment", {"regiment": str(code), "house": family})
	var soon := HouseSummons.refusal(data, state, family, wanted)
	return soon if not Msg.is_ok(soon) else _short_of(fee + __riders_fee())


func carry_out() -> void:
	var family := HouseContract.find(data, state, str(params["house"]))
	var rider := HouseSummons.send(data, state, family, params.get("regiments", []))
	pay("treasury", -__riders_fee(), Msg.make("outcome.summons.fee", {"house": family}))
	note("army", Msg.make("outcome.summons.rides", {"house": family, "n": CourierSystem.days_left(data, state, rider)}))


func __riders_fee() -> float:
	return float(CourierKind.fee_of(data, CourierKind.ORDINARY))
