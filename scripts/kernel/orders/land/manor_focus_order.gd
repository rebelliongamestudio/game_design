class_name ManorFocusOrder
extends ManorOrder
## MANOR_FOCUS: what a manor of the crown's works at, in a province the crown controls (ManorFocus). It costs the king's own
## gold and comes in over some months. params besides the manor: focus.


func unfit(at: int) -> Dictionary:
	var why := not_crowns(at)
	if not Msg.is_ok(why):
		return why
	if not MapManors.crown_controls(data, state, state.land.province_of(at)):
		return Msg.make("order.refused.manor_province_uncontrolled", {"manor": at})
	var focus := String(params.get("focus", ""))
	if not data.manor_focus.has(focus):
		return Msg.make("order.refused.no_focus", {"focus_id": focus})
	if not ManorFocus.focus_allowed(data, at, focus):
		return Msg.make("order.refused.focus_not_allowed", {"manor": at, "focus": focus})
	if ManorFocus.focus_of(data, state, at) == focus:
		return Msg.make("order.refused.focus_already", {"manor": at, "focus": focus})
	var gold := data.manor_focus[focus].switch_cost_gold
	if float(state.metrics.get("lord_gold", 0.0)) < gold:
		return Msg.make("order.refused.focus_purse_short", {"manor": at, "focus": focus, "gold": int(gold)})
	return Msg.ok()


func carry_out() -> void:
	var at := cell()
	var focus := String(params["focus"])
	var works := data.manor_focus[focus]
	pay("lord_gold", -float(works.switch_cost_gold), Msg.make("outcome.manor.focus_paid", {"manor": at, "focus": focus}))
	ManorFocus.set_focus(data, state, at, focus,
		Msg.make("manor.reason.focus_turned", {"focus_from": ManorFocus.focus_of(data, state, at), "focus": focus}))
	note("manor", Msg.make("outcome.manor.focus_turns", {"manor": at, "focus": focus, "ticks": works.transition_ticks}))
