class_name PrisonerProposeOrder
extends PrisonerOrder
## PRISONER_PROPOSE: the king puts an agreement about captives to those who hold them or want them back
## (PrisonerCommunications.propose; docs/design/GAME_RULES.md, "Prisoners and ransom"). params: the proposal as it is written
## (PrisonerProposal.Terms), its id among them.


func proposal_id() -> Variant:
	return params.get("id")


func not_his() -> Dictionary:
	if params.get("parties") is Dictionary and str(params.parties.get("proposer", "")) == data.resolve_realm("player_realm"):
		return Msg.ok()
	return Msg.make("order.refused.prisoner_not_proposer")


func act(work: GameState) -> PrisonerDisposition.Done:
	return PrisonerCommunications.propose(data, work, params)
