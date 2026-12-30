@abstract
class_name PrisonerOrder
extends CrownOrder
## What the king's orders about an agreement on captives have in common (PrisonerProposal): the clerk's fee, the letters
## and what is agreed move in one transaction, and whether one may be given is found by trying it whole. The proposal keeps
## the receipt, so the same order again changes nothing. It names no target.


## Whether the king may give it: Msg.ok(), or why he is not the one to.
@abstract func not_his() -> Dictionary


## Does it to `work`, the state of the transaction.
@abstract func act(work: GameState) -> PrisonerDisposition.Done


## The proposal it is about; null where it names none.
func proposal_id() -> Variant:
	return params.get("proposal_id")


func whole(commit: bool) -> OrderOutcome:
	var code := request.action_code
	var id: Variant = proposal_id()
	if request.target != "" or not id is String or String(id).is_empty():
		return OrderOutcome.refused(code, Msg.make("order.refused.prisoner_needs_id"))
	var why := not_his()
	if not Msg.is_ok(why):
		return OrderOutcome.refused(code, why)
	var known := PrisonerProposal.find(state, id)
	if known != null and known.answered.has(__receipt()):
		var paid_before := known.answered[__receipt()]
		if not paid_before.is_for(request):
			return OrderOutcome.refused(code, Msg.make("order.refused.prisoner_request_reused"))
		return paid_before.outcome.clone()
	var fee := int(OrderCost.gold_of(data, code))
	if Purses.available_gold(state) < fee:
		return OrderOutcome.refused(code, Purses.too_dear(state, fee, Msg.make("order.refused.prisoner_no_fee")))
	var tx := StateTx.begin(state)
	var paid := WorldLedger.apply(data, tx.work, "metrics.treasury", -fee, data.order_costs[code].gold_reason(), code, true)
	if not paid.moved() or paid.delta != -fee:
		return OrderOutcome.refused(code, Msg.make("order.refused.prisoner_fee_failed"))
	var done := act(tx.work)
	if not done.is_ok():
		return OrderOutcome.refused(code, done.error if Msg.is_message(done.error) else Msg.legacy(String(done.error)))
	var outcome := OrderOutcome.new(code, data.actions[code].named(), request.target, params.duplicate(true))
	outcome.effects.append(paid.in_order())
	outcome.effects.append_array(done.effects)
	outcome = outcome.in_whole_numbers()
	PrisonerProposal.edit_of(tx.work, id).answered[__receipt()] = PrisonerProposal.Paid.of(request, outcome)
	if commit:
		__commit(tx, outcome)
	return outcome


func __commit(tx: StateTx, outcome: OrderOutcome) -> void:
	tx.commit(["prisoner_batches", "prisoner_events", "prisoner_proposals", "unit_prize_gold",
		"military_cohorts", "military_rosters", "military_events", "metrics", "purse_month", "world", "world_log", "relationships",
		"couriers", "next_courier_id"], ["characters"])   # below: whoever holds one of them goes on holding the same
	for person: String in state.characters:
		(state.characters[person] as Character).opinion = (tx.work.characters[person] as Character).opinion
		(state.characters[person] as Character).opinion_log = (tx.work.characters[person] as Character).opinion_log
	EventState.edit_of(state).note_action(request.action_code, state.tick)
	state.recent_outcomes.append(outcome)


## What the proposal keeps the receipt under (PrisonerProposal.answered): "propose", "respond" or "settle".
func __receipt() -> String:
	return request.action_code.trim_prefix("PRISONER_").to_lower()
