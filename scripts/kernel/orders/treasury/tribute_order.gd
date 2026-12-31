class_name TributeOrder
extends CrownOrder
## TRIBUTE_SET: gold a month to a foreign realm for a number of months, or, with gold 0, no more of it
## (docs/design/ECONOMY_SYSTEM.md §7). It is paid at each month's end (ForeignCourts.settle_month). params: kingdom,
## gold, months.


## Gold 0 ends a tribute, so it needs one to end.
func refusal(_fee: float) -> Dictionary:
	var kingdom := str(params.get("kingdom", ""))
	var gold: Variant = params.get("gold")
	var months: Variant = params.get("months")
	if not state.realm.realms.has(kingdom):
		return Msg.make("order.refused.no_such_realm", {"kingdom": kingdom})
	if not SavedValues.is_whole_count(gold):
		return Msg.make("order.refused.bad_tribute", {"kingdom": kingdom})
	if int(gold) == 0:
		return Msg.ok() if ForeignRealm.of(state, kingdom).tribute != null \
			else Msg.make("order.refused.no_tribute", {"kingdom": kingdom})
	if not SavedValues.is_whole_count(months) or int(months) < 1:
		return Msg.make("order.refused.bad_tribute", {"kingdom": kingdom})
	return Msg.ok()


func carry_out() -> void:
	var kingdom := str(params["kingdom"])
	var gold := int(params["gold"])
	if gold <= 0:
		ForeignCourts.set_tribute(data, state, kingdom, 0, 0)
		note("standing", Msg.make("outcome.realm.tribute_ended", {"kingdom": kingdom}))
		return
	var months := int(params.get("months", 0))
	ForeignCourts.set_tribute(data, state, kingdom, gold, months)
	note("standing", Msg.make("outcome.realm.tribute", {"kingdom": kingdom, "gold": gold, "n": months}))
	var buys := ForeignCourts.tribute_buys(data, state, kingdom)
	if not Msg.is_ok(buys):
		note("standing", buys)
