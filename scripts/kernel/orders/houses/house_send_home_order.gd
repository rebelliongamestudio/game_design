class_name HouseSendHomeOrder
extends CrownOrder
## HOUSE_SEND_HOME: a house's men who serve the king march home (HouseLevies.send_home; docs/design/ECONOMY_SYSTEM.md §5).
## params: house, regiments, all that serve where none is named.


func refusal(_fee: float) -> Dictionary:
	var house := str(params.get("house", ""))
	var family := HouseContract.find(data, state, house)
	if family == "":
		return Msg.make("order.refused.no_such_house", {"house": house})
	var named: Variant = params.get("regiments", [])
	if not named is Array:
		return Msg.make("order.refused.not_serving", {"regiment": str(named), "house": family})
	var serving := HouseLevies.serving(data, state, family)
	if serving.is_empty():
		return Msg.make("order.refused.none_serving", {"house": family})
	for code: Variant in (named as Array if not (named as Array).is_empty() else serving):
		if not str(code) in serving:
			return Msg.make("order.refused.not_serving", {"regiment": str(code), "house": family})
		if HouseLevies.engaged(data, state, str(code)):
			return Msg.make("order.refused.regiment_engaged", {"regiment": str(code)})
	return Msg.ok()


func carry_out() -> void:
	var family := HouseContract.find(data, state, str(params["house"]))
	var named: Array = params.get("regiments", [])
	var sent := HouseLevies.send_home(data, state, family,
		named if not named.is_empty() else HouseLevies.serving(data, state, family), true)
	note("army", Msg.make("outcome.house.sent_home", {"house": family, "n": sent.size()}))
