class_name HouseCounterOrder
extends CrownOrder
## HOUSE_COUNTER: the king offers a house more for its men after a short answer to his summons, and it answers at once,
## once for each short answer (HouseSummons.counter; docs/design/ECONOMY_SYSTEM.md §5). params: house, offer ("gold",
## "manor" or "forgive"), and gold or manor, what is offered.


func refusal(fee: float) -> Dictionary:
	var named := str(params.get("house", ""))
	var family := HouseContract.find(data, state, named)
	if family == "":
		return Msg.make("order.refused.no_such_house", {"house": named})
	var shut := HouseSummons.counter_refusal(data, state, family)
	if not Msg.is_ok(shut):
		return shut
	match str(params.get("offer", "")):
		"gold":
			var gold := __whole("gold", 0)
			return _short_of(fee + gold) if gold > 0 else __bad_offer(family)
		"manor":
			var cell := __whole("manor", -1)
			if not MapManors.is_manor(data, cell) or not MapManors.is_crowns(data, state, cell):
				return __bad_offer(family)
			return Msg.make("order.refused.security_pledged") if CrownLoans.pledged(state, CrownLoan.Security.of_manor(cell)) \
				else Msg.ok()
		"forgive":
			return Msg.ok() if HouseBook.of(state, family).unpaid > 0 else Msg.make("order.refused.nothing_owed", {"house": family})
	return __bad_offer(family)


func carry_out() -> void:
	var family := HouseContract.find(data, state, str(params["house"]))
	if str(params["offer"]) == "gold":
		var gold := int(params["gold"])
		pay("treasury", -float(gold), Msg.make("outcome.counter.gold", {"house": family, "gold": gold}))
	var again := HouseSummons.counter(data, state, family, params)
	var more := again.sent.size()
	effects.append(Change.OfMetric.new("regard", float(again.worth), Msg.make("outcome.counter.answered", {"house": family, "n": more})
		if more > 0 else Msg.make("outcome.counter.answered_none", {"house": family})))


## The number under `key`, `missing` where there is none.
func __whole(key: String, missing: int) -> int:
	var value: Variant = params.get(key)
	return int(value) if value is int or value is float else missing


func __bad_offer(family: String) -> Dictionary:
	return Msg.make("order.refused.counter_bad_offer", {"house": family})
