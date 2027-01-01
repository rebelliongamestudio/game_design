class_name SupplyPointSetOrder
extends SupplyOrder
## SUPPLY_POINT_SET: a town of the realm is to feed a regiment by wagon (SupplyLines; docs/design/GAME_RULES.md, "Supply").
## params: regiment, town, rate, one of SupplyLines.RATES, with_column (the warrant rides with the march it goes with).


func refusal(_fee: float) -> Dictionary:
	var why := _rider_refusal(__with_column())
	if not Msg.is_ok(why):
		return why
	if not int(params.get("rate", 0)) in SupplyLines.RATES:
		return Msg.make("order.refused.bad_supply_rate")
	# never a town ahead of the column where it stands now: such a line would break the day it flowed
	var code := String(params["regiment"])
	var town := String(params.get("town", ""))
	var marks: Dictionary = SupplyLines.mark_ahead(data, state, code, SupplyLines.eligibility(data, state, code))
	return marks[town] if marks.has(town) else Msg.make("order.refused.not_realm_town", {"town": town})


func carry_out() -> void:
	_feed(data, state, effects, String(params["regiment"]), String(params["town"]), int(params["rate"]), __with_column())


func __with_column() -> bool:
	return bool(params.get("with_column", false))
