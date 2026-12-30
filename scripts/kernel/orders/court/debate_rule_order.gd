class_name DebateRuleOrder
extends CrownOrder
## COUNCIL_DEBATE_RULE: the king settles the debate that stands (CouncilDebates): for one of the two, for
## neither, or for the one against a decree and with that decree taken back. params: side, one of the two or
## CouncilDebates.NEITHER; withdraw.


## Its rest is the council's: no debate stands in it, so that is what the king is told.
func rests_itself() -> bool:
	return true


func refusal(_fee: float) -> Dictionary:
	var debate := CouncilDebates.standing(state)
	if debate == null:
		return Msg.make("order.refused.no_debate")
	var side := str(params.get("side", ""))
	if side != CouncilDebates.NEITHER and not debate.has(side):
		return Msg.make("order.refused.debate_bad_side", {"character": debate.favours, "character_to": debate.opposes})
	if CouncilDebates.withdraws(params) and (side != debate.opposes or not CouncilDebates.withdrawable(state, debate)):
		return Msg.make("order.refused.debate_nothing_to_withdraw")
	return Msg.ok()


func carry_out() -> void:
	var debate := CouncilDebates.standing(state)
	var side := str(params["side"])
	CouncilDebates.close(state)
	if side == CouncilDebates.NEITHER:
		effects.append_array(CouncilDebates.undecided(data, state, debate, "opinion.reason.debate_neither"))
		return
	var beaten := debate.other(side)
	effects.append(CouncilDebates.move_opinion(data, state, debate, side, "debate_side_opinion", "opinion.reason.debate_upheld"))
	effects.append(CouncilDebates.move_opinion(data, state, debate, beaten, "debate_against_opinion", "opinion.reason.debate_overruled"))
	effects.append(CouncilDebates.move_tie(data, state, debate, beaten, "debate_against_tie", "opinion.reason.debate_beaten_by"))
	effects.append(CouncilDebates.move_tie(data, state, debate, side, "debate_side_tie", "opinion.reason.debate_argued"))
	if CouncilDebates.withdraws(params):
		__withdraw(debate)


## What stood before is decreed again, as an answer in council decrees (EventEffects, `decree:`):
## the order's price and couriers, and neither the law's cooldown nor a short treasury refuses it.
## It is what the one against asks for, so its price never lowers their regard. The council has just judged this law and does
## not judge it a second time, which is what sets it apart from the orders that send a decree (DecreeingOrder).
func __withdraw(debate: CouncilDebate) -> void:
	effects.append_array(OrderCosts.charge(data, state, CourierOrder.Decree.ACTION, "", debate.opposes))
	var sent := EventEffects.send_decree(data, state, effects, debate.law,
		LawRule.canonical(data, debate.law, debate.was), debate.opposes)
	effects.append(sent)
	note("law", sent.reason)
