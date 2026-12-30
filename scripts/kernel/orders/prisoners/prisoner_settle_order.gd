class_name PrisonerSettleOrder
extends PrisonerOrder
## PRISONER_SETTLE: an agreement about captives that every party accepted is carried out, by letter where a holder is
## far from the king (PrisonerCommunications.fulfill). params: proposal_id.


func not_his() -> Dictionary:
	return Msg.ok() if PrisonerProposal.has_party(state, proposal_id(), data.resolve_realm("player_realm")) \
		else Msg.make("order.refused.prisoner_not_party")


func act(work: GameState) -> PrisonerDisposition.Done:
	return PrisonerCommunications.fulfill(data, work, proposal_id())
