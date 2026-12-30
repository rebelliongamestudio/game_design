extends "res://tests/kernel/prisoner_actions_fixture.gd"

const OddParams := preload("res://tests/odd_params.gd")


## Whatever stands where a sound proposal has something else, it is answered in words.
func test_a_proposal_with_one_odd_thing_in_it_answers_in_words() -> void:
	state.metrics.treasury = 10
	var system := ActionSystem.new(repo)
	for proposal: Dictionary in [_proposal(), _release()]:
		assert_eq(system.validate(ActionRequest.make("PRISONER_PROPOSE", proposal), state), Msg.ok())
		for params in OddParams.each_odd(proposal):
			if not Msg.is_message(system.validate(ActionRequest.make("PRISONER_PROPOSE", params), state)):
				fail_test(str(params))

func test_action_release_charges_once_and_replays_after_json() -> void:
	state.metrics.treasury = 10
	var proposal := _release()
	var request := ActionRequest.make("PRISONER_PROPOSE", proposal)
	var before := state.to_dict()
	assert_eq(ActionSystem.new(repo).validate(request, state), Msg.ok())
	assert_eq(state.to_dict(), before)
	var offered := _act("PRISONER_PROPOSE", proposal)
	assert_true(offered.ok, str(offered.to_dict()))
	assert_eq(int(state.metrics.treasury), 9)
	var settled := _act("PRISONER_SETTLE", {"proposal_id": proposal.id})
	assert_true(settled.ok, str(settled.to_dict()))
	assert_eq(int(state.metrics.treasury), 8)
	assert_eq(state.orders.recent_outcomes.size(), 2)
	state = SuiteData.reloaded(state)
	before = state.to_dict()
	assert_eq(_act("PRISONER_PROPOSE", proposal).to_dict(), offered.to_dict())
	assert_eq(_act("PRISONER_SETTLE", {"proposal_id": proposal.id}).to_dict(), settled.to_dict())
	assert_eq(state.to_dict(), before)
	proposal.reason = "Changed terms"
	assert_false(_act("PRISONER_PROPOSE", proposal).ok)
	assert_eq(state.to_dict(), before)

func test_action_errors_never_spend_or_mutate() -> void:
	state.metrics.treasury = 10
	var proposal := _proposal()
	var before := state.to_dict()
	proposal.parties.proposer = buyer
	assert_false(_act("PRISONER_PROPOSE", proposal).ok)
	assert_eq(state.to_dict(), before)
	proposal.parties.proposer = seller
	assert_true(_act("PRISONER_PROPOSE", proposal).ok)
	before = state.to_dict()
	assert_false(_act("PRISONER_SETTLE", {"proposal_id": proposal.id}).ok)
	assert_eq(state.to_dict(), before)
	# Supplied foreign authority cannot accept for the payer.
	assert_false(_act("PRISONER_RESPOND", {"proposal_id": proposal.id, "accepted": false, "party": buyer}).ok)
	assert_eq(state.to_dict(), before)
	state.metrics.treasury = 0
	before = state.to_dict()
	assert_false(_act("PRISONER_PROPOSE", _release()).ok)
	assert_eq(state.to_dict(), before)

func test_response_uses_player_authority_and_is_paid_once() -> void:
	state.metrics.treasury = 10
	# A foreign holder proposes a release requiring the recipient's promise.
	Unit.edit_of(state, "holder").kingdom_code = buyer
	state.military_cohorts.source.extra["origin_realm"] = seller
	PrisonerBatch.edit_of(state, batch_id).origin_realm = seller
	var proposal := _release()
	proposal.parties.proposer = buyer
	proposal.terms = {"no_fighting_until_day": state.absolute_day() + 30}
	var offered := PrisonerDisposition.propose(repo, state, proposal)
	assert_true(offered.is_ok(), str(offered.error))
	var params := {"proposal_id": proposal.id, "accepted": true, "party": "spoof"}
	var response := _act("PRISONER_RESPOND", params)
	assert_true(response.ok, str(response.to_dict()))
	assert_eq(int(state.metrics.treasury), 9)
	state = SuiteData.reloaded(state)
	var before := state.to_dict()
	assert_eq(_act("PRISONER_RESPOND", params).to_dict(), response.to_dict())
	params.accepted = false
	assert_false(_act("PRISONER_RESPOND", params).ok)
	assert_eq(state.to_dict(), before)

func test_settlement_requires_fee_before_ransom_income() -> void:
	state.metrics.treasury = 1 + CourierKind.fee_of(repo, CourierKind.ORDINARY)
	var proposal := _proposal()
	assert_true(_act("PRISONER_PROPOSE", proposal).ok)
	assert_true(PrisonerDisposition.respond(state, proposal.id, buyer, true).is_ok())
	var before := state.to_dict()
	assert_false(_act("PRISONER_SETTLE", {"proposal_id": proposal.id}).ok)
	assert_eq(state.to_dict(), before)
	state.metrics.treasury = 1
	assert_true(_act("PRISONER_SETTLE", {"proposal_id": proposal.id}).ok)
	assert_eq(int(state.metrics.treasury), 70)

func test_player_payer_needs_ransom_plus_fee_and_unreserved_gold() -> void:
	Unit.edit_of(state, "holder").kingdom_code = buyer
	PrisonerBatch.edit_of(state, batch_id).origin_realm = seller
	var proposal := _proposal()
	proposal.parties = {"proposer": buyer, "payer": seller}
	assert_true(PrisonerDisposition.propose(repo, state, proposal).is_ok())
	state.metrics.treasury = 102
	assert_true(_act("PRISONER_RESPOND", {"proposal_id": proposal.id, "accepted": true}).ok)
	state.metrics.treasury = 100
	var before := state.to_dict()
	assert_false(_act("PRISONER_SETTLE", {"proposal_id": proposal.id}).ok)
	assert_eq(state.to_dict(), before)
	state.metrics.treasury = 101
	state.battle_orders.append(BattleOrder.new(BattleOrder.Request.new("reserved")))
	BattleOrder.find(state, "reserved").reserved_gold = 1
	before = state.to_dict()
	assert_false(_act("PRISONER_SETTLE", {"proposal_id": proposal.id}).ok)
	assert_eq(state.to_dict(), before)
	state.battle_orders.clear()
	assert_true(_act("PRISONER_SETTLE", {"proposal_id": proposal.id}).ok)
	assert_eq(int(state.metrics.treasury), 0)

func test_invalid_typed_response_and_outsider_settlement_are_atomic() -> void:
	state.metrics.treasury = 10
	var proposal := _release()
	assert_true(_act("PRISONER_PROPOSE", proposal).ok)
	var before := state.to_dict()
	assert_false(_act("PRISONER_RESPOND", {"proposal_id": proposal.id, "accepted": 1}).ok)
	assert_eq(state.to_dict(), before)
	state.army.proposal_to_write(proposal.id).frozen.required_parties = [buyer]
	before = state.to_dict()
	assert_false(_act("PRISONER_SETTLE", {"proposal_id": proposal.id, "party": buyer}).ok)
	assert_eq(state.to_dict(), before)


## Settled at once, for the king can speak to their guards: what the captives' house thinks of him moves, and it is the
## same person as before, whom others may hold.
func test_a_house_thinks_of_the_terms_and_its_people_stay_the_same() -> void:
	state.metrics.treasury = 10
	(StateRecord.edit(state.military_cohorts, "source") as MilitaryCohort).family_name = "Ardmoor"
	var kin := Character.new()
	kin.id = "kin"
	kin.family_name = "Ardmoor"
	kin.kingdom = buyer
	state.characters["kin"] = kin
	var proposal := _release()
	assert_true(_act("PRISONER_PROPOSE", proposal).ok)
	var before := kin.opinion
	assert_true(_act("PRISONER_SETTLE", {"proposal_id": proposal.id}).ok)
	assert_eq(PrisonerProposal.find(state, proposal.id).status, "fulfilled")
	assert_eq(kin.opinion - before, repo.prisoner_terms["release"].family_opinion)
	assert_ne(kin.opinion, before)
	assert_same(state.characters["kin"], kin)
