class_name GovernorOrder
extends CrownOrder
## GOVERNOR_SET: a councillor is given a flow of the realm's to govern (Governance), and the one who had it is
## passed over. The holder of the flow's own seat governs it by right, so naming him takes the name off the list.
## params: flow, character.


func refusal(_fee: float) -> Dictionary:
	var flow := String(params.get("flow", ""))
	if not data.ledger_governance.has(flow):
		return Msg.make("order.refused.no_flow", {"flow": flow})
	var who := String(params.get("character", ""))
	if not who in state.council.values() or not state.characters.has(who):
		return Msg.make("order.refused.governor_not_councillor", {"flow": flow})
	if who == Governance.governor_of(data, state, flow):
		return Msg.make("order.refused.already_governs", {"flow": flow})
	return Msg.ok()


func carry_out() -> void:
	var flow := String(params["flow"])
	var was := Governance.governor_of(data, state, flow)
	var who := String(params["character"])
	if who == String(state.council.get(data.ledger_governance[flow].seat, "")):
		state.governors.erase(flow)
	else:
		state.governors[flow] = who
	if was != "" and state.characters.has(was):
		(state.characters[was] as Character).change_opinion(int(data.bal("gov_passed_over_opinion")),
			Msg.make("opinion.reason.passed_over", {"flow_lower": flow}), state.tick)
	(state.characters[who] as Character).change_opinion(int(data.bal("gov_new_governor_opinion")),
		Msg.make("opinion.reason.given_to_govern", {"flow_lower": flow}), state.tick)
	note("council", Msg.make("outcome.council.now_governs", {"character": who, "flow_lower": flow}))
