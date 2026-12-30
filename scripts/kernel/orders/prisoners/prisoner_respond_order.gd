class_name PrisonerRespondOrder
extends PrisonerOrder
## PRISONER_RESPOND: the king's yes or no to an agreement about captives he is a party to
## (PrisonerCommunications.respond). params: proposal_id, accepted.


func not_his() -> Dictionary:
	if not PrisonerProposal.has_party(state, proposal_id(), data.resolve_realm("player_realm")):
		return Msg.make("order.refused.prisoner_not_party")
	return Msg.ok() if params.get("accepted") is bool else Msg.make("order.refused.prisoner_needs_acceptance")


func act(work: GameState) -> PrisonerDisposition.Done:
	var done := PrisonerDisposition.Done.new()
	done.error = PrisonerCommunications.respond(work, proposal_id(), data.resolve_realm("player_realm"), params.accepted).error
	return done
