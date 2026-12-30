extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## CouncilDebates: which decisions set two ministers against each other, what the king's ruling
## leaves on both, and how a debate nobody rules on ends.

const MARSHAL := "char_marshal"
const STEWARD := "char_steward"
const CHAPLAIN := "char_chaplain"
const QUILL := "char_spymaster"

var data: DataRepository
var state: GameState
var actions: ActionSystem


func before_each() -> void:
	data = SuiteData.repo()
	state = SuiteData.campaign(data, 42)
	state.metrics["treasury"] = 10000.0
	state.metrics["strategic"] = 10000.0
	actions = ActionSystem.new(data)


## An order whose own cooldown stands in nobody's way here.
func _order(code: String, params := {}) -> OrderOutcome:
	if code != CouncilDebates.RULE:
		state.orders.cooldowns.erase(code)
	return actions.execute(ActionRequest.make(code, params), state)


func _why_not(side: Variant) -> String:
	return Msg.key_of(actions.validate(ActionRequest.make(CouncilDebates.RULE, {"side": side}), state))


func _opinion(who: String) -> int:
	return state.people.characters[who].opinion


func _said(who: String) -> String:
	return Msg.key_of(state.people.characters[who].opinion_log[-1].reason)


## A month's turn, as the debate sees it (TickEngine).
func _month_passes() -> Array[Change.OfRelationship]:
	state.tick += 1
	if CouncilDebates.is_unheard(state):
		state.orders.rest(CouncilDebates.RULE, state.tick + data.actions[CouncilDebates.RULE].cooldown_ticks)
	return CouncilDebates.settle_month(data, state)


func test_a_levy_sets_the_marshal_against_the_steward() -> void:
	_order("LEVY_RAISE")
	var debate := CouncilDebates.standing(state)
	assert_not_null(debate)
	assert_eq([debate.favours, debate.opposes, debate.axis, debate.order], [MARSHAL, STEWARD, "militarism", "LEVY_RAISE"])
	assert_eq(debate.since_day, state.absolute_day())


func test_one_debate_stands_at_a_time() -> void:
	_order("LEVY_RAISE")
	_order("LAW_SET", {"law": "church_policy", "value": "tithe"})
	assert_eq(state.court.debate.order, "LEVY_RAISE")


func test_a_law_is_argued_over_by_its_own_name() -> void:
	_order("LAW_SET", {"law": "church_policy", "value": "tithe"})
	assert_eq([state.court.debate.favours, state.court.debate.opposes, state.court.debate.axis], [QUILL, CHAPLAIN, "orthodoxy"])
	assert_eq(state.court.debate.label, LawRule.phrase("church_policy", "tithe"))


func test_an_answer_in_council_is_argued_over_too() -> void:
	for row in data.event_choices_all():
		if row.leaning["militarism"] >= data.bal("debate_weight") and absf(row.leaning["centralism"]) + absf(row.leaning["orthodoxy"]) \
				+ absf(row.leaning["tax_incidence"]) == 0.0 and row.requires == "":
			state.court.open_event(PendingEvent._of(row.event_id))
			state.court.pending_event.offer(row.choice_id)
			var resting := state.copy()
			resting.orders.rest(CouncilDebates.RULE, resting.tick + 1)
			assert_not_null(AnswerOrders.answer(EventSystem.new(data), actions, state, row.choice_id))
			assert_eq([state.court.debate.favours, state.court.debate.opposes, state.court.debate.order], [MARSHAL, STEWARD, "EVENT_CHOICE"])
			assert_not_null(AnswerOrders.answer(EventSystem.new(data), actions, resting, row.choice_id))
			assert_null(resting.court.debate, "but not while the council rests")
			return
	fail_test("no choice of the chapter speaks for the army alone")


func test_a_trifle_or_a_calm_council_brings_no_debate() -> void:
	var drift: Array[Change.OfOpinion] = [Change.OfOpinion.new(MARSHAL, 6, "x"), Change.OfOpinion.new(STEWARD, -2, "x")]
	assert_not_null(CouncilDebates._clash(data, state, {"militarism": data.bal("debate_weight")}, drift))
	assert_null(CouncilDebates._clash(data, state, {"militarism": data.bal("debate_weight") - 1.0}, drift))
	Character.edit_of(state, STEWARD).attributes["temper"] = int(data.bal("debate_temper")) - 1
	assert_null(CouncilDebates._clash(data, state, {"militarism": data.bal("debate_weight")}, drift))


func test_a_ruling_leaves_its_reason_on_both_and_between_them() -> void:
	_order("LEVY_RAISE")
	var before := [_opinion(MARSHAL), _opinion(STEWARD)]
	var outcome := _order(CouncilDebates.RULE, {"side": STEWARD})
	assert_eq(_opinion(STEWARD) - before[1], int(data.bal("debate_side_opinion")))
	assert_eq(_opinion(MARSHAL) - before[0], int(data.bal("debate_against_opinion")))
	assert_eq([_said(STEWARD), _said(MARSHAL)], ["opinion.reason.debate_upheld", "opinion.reason.debate_overruled"])
	assert_lt(Tie.feeling(state, MARSHAL, STEWARD), Tie.feeling(state, STEWARD, MARSHAL),
		"the one ruled against takes it harder")
	assert_eq(Msg.key_of(Tie.edge(state, MARSHAL, STEWARD).why()), "opinion.reason.debate_beaten_by")
	assert_eq(outcome.effects.size(), 4, "the ledger prints both opinions and both ties")
	assert_eq(OrderOutcome.of_row(outcome.to_dict()).to_dict(), outcome.to_dict())
	assert_null(state.court.debate)


func test_after_a_ruling_the_council_rests() -> void:
	_order("LEVY_RAISE")
	_order(CouncilDebates.RULE, {"side": CouncilDebates.NEITHER})
	_order("LEVY_RAISE")
	assert_null(state.court.debate)
	state.tick = int(state.orders.cooldowns[CouncilDebates.RULE])
	_order("LEVY_RAISE")
	assert_not_null(state.court.debate)


func test_neither_costs_a_little_with_both() -> void:
	_order("LEVY_RAISE")
	var before := [_opinion(MARSHAL), _opinion(STEWARD)]
	_order(CouncilDebates.RULE, {"side": CouncilDebates.NEITHER})
	var lost := int(data.bal("debate_neither_opinion"))
	assert_eq([_opinion(MARSHAL) - before[0], _opinion(STEWARD) - before[1]], [lost, lost])


func test_a_debate_left_alone_for_a_month_settles_itself() -> void:
	state.tick = 1
	state.day = 20
	_order("LEVY_RAISE")
	var before := [_opinion(MARSHAL), _opinion(STEWARD)]
	state.day = 1
	assert_eq(_month_passes(), [], "ten days are not a month")
	assert_not_null(state.court.debate)
	assert_eq(_month_passes().size(), 2, "the two ties, for the month's report")
	assert_null(state.court.debate)
	var lost := int(data.bal("debate_neither_opinion"))
	assert_eq([_opinion(MARSHAL) - before[0], _opinion(STEWARD) - before[1]], [lost, lost])
	assert_eq([_said(MARSHAL), _said(STEWARD)], ["opinion.reason.debate_unheard", "opinion.reason.debate_unheard"])
	_order("LEVY_RAISE")
	assert_null(state.court.debate, "it rests after this too")


func test_the_months_turn_has_the_council_rest_after_a_debate_it_settled() -> void:
	_order("LEVY_RAISE")
	var engine := TickEngine.new(data)
	engine.advance(state)
	assert_eq(state.orders.cooldowns.has(CouncilDebates.RULE), state.court.debate == null)
	while state.court.debate != null:
		state.court.close_event()
		engine.advance(state)
	assert_true(state.orders.is_resting(CouncilDebates.RULE, state.tick))


func test_a_ruling_is_refused_without_a_debate_or_for_a_third() -> void:
	assert_eq(_why_not(MARSHAL), "order.refused.no_debate")
	_order("LEVY_RAISE")
	assert_eq(_why_not(CHAPLAIN), "order.refused.debate_bad_side")
	assert_eq(_why_not(null), "order.refused.debate_bad_side")
	for side: String in [MARSHAL, STEWARD, CouncilDebates.NEITHER]:
		assert_eq(_why_not(side), "", side)


func test_the_letter_offers_the_three_answers_while_the_debate_stands() -> void:
	_order("LEVY_RAISE")
	var letter := state.post.missives[-1]
	assert_eq(letter.kind, "debate")
	var offers := MissiveBoard.orders_of(data, state, letter)
	assert_eq(offers.map(func(o: OrderOffer) -> String: return o.request.params["side"]), [MARSHAL, STEWARD, CouncilDebates.NEITHER])
	assert_true(offers.all(func(o: OrderOffer) -> bool: return o.allowed()))
	actions.execute(offers[0].request, state)
	assert_eq(MissiveBoard.orders_of(data, state, letter), [])


func test_a_minister_who_leaves_takes_the_debate_with_him() -> void:
	_order("LEVY_RAISE")
	EventEffects.apply("leave_court:%s:he rode home" % STEWARD, state, data, "x")
	assert_null(CouncilDebates.standing(state))
	assert_eq(_why_not(MARSHAL), "order.refused.no_debate")
	var before := _opinion(MARSHAL)
	_month_passes()
	assert_null(state.court.debate)
	assert_eq(_opinion(MARSHAL), before, "nobody is left to argue with")


func test_the_same_save_with_the_same_orders_has_the_same_debate() -> void:
	var twin := SuiteData.reloaded(state)
	_order("LEVY_RAISE")
	actions.execute(ActionRequest.make("LEVY_RAISE", {}), twin)
	assert_eq(twin.court.debate.to_dict(), state.court.debate.to_dict())
	var loaded := SuiteData.reloaded(state)
	assert_eq(loaded.court.debate.to_dict(), state.court.debate.to_dict(), "it is in the save")
	assert_eq(SaveLoad.state_hash(loaded), SaveLoad.state_hash(state))


## Decree the church's tithe, which sets the Spymaster against the Chaplain.
func _quarrel_over_a_decree() -> CouncilDebate:
	_order("LAW_SET", {"law": "church_policy", "value": "tithe"})
	return CouncilDebates.standing(state)


func _withdraw() -> ActionRequest:
	return ActionRequest.make(CouncilDebates.RULE, {"side": CHAPLAIN, "withdraw": true})


func test_a_quarrel_over_a_decree_holds_the_law_and_what_stood_before() -> void:
	var before := LawSystem.decreed(data, state, "church_policy")
	var debate := _quarrel_over_a_decree()
	assert_eq([debate.law, debate.was], ["church_policy", before])


func test_what_stood_before_a_range_law_is_held_as_a_number_through_a_save() -> void:
	_order("LAW_SET", {"law": "tax_rate", "value": "10"})
	assert_not_null(state.court.debate, "a doubled tax sets two of the council against each other")
	assert_eq(typeof(state.court.debate.was), TYPE_INT)
	assert_eq(state.court.debate.was, 5)
	var back := SuiteData.reloaded(state)
	assert_eq(back.court.debate.law, "tax_rate")
	assert_eq(typeof(back.court.debate.was), TYPE_INT)
	assert_eq(back.court.debate.was, 5)


func test_a_quarrel_over_no_law_holds_none() -> void:
	_order("LEVY_RAISE")
	assert_eq(state.court.debate.law, "")
	assert_false(state.court.debate.to_dict().has("law"))
	assert_false(state.court.debate.to_dict().has("was"))
	assert_eq(CouncilDebates.offers(state, state.court.debate.since_day).size(), 3)
	assert_eq(_why_not_withdraw(MARSHAL), "order.refused.debate_nothing_to_withdraw")


func _why_not_withdraw(side: String) -> String:
	return Msg.key_of(actions.validate(ActionRequest.make(CouncilDebates.RULE,
		{"side": side, "withdraw": true}), state))


func test_the_one_against_can_be_answered_by_taking_the_decree_back() -> void:
	var debate := _quarrel_over_a_decree()
	var offers := CouncilDebates.offers(state, debate.since_day)
	assert_eq(offers.map(func(o: OrderOffer) -> Array: return [o.request.params["side"], o.request.params.has("withdraw")]),
		[[QUILL, false], [CHAPLAIN, false], [CHAPLAIN, true], [CouncilDebates.NEITHER, false]])
	assert_eq(_why_not_withdraw(QUILL), "order.refused.debate_nothing_to_withdraw")


func test_taking_the_decree_back_rules_the_quarrel_and_sends_a_new_decree_at_its_price() -> void:
	var before := LawSystem.decreed(data, state, "church_policy")
	_quarrel_over_a_decree()
	var chaplain := _opinion(CHAPLAIN)
	var gold := float(state.metrics["treasury"])
	var decree := LawDecree.id_of(state, "church_policy")
	var outcome := actions.execute(_withdraw(), state)
	assert_true(outcome.ok, str(outcome.error))
	assert_null(state.court.debate)
	assert_eq(LawSystem.decreed(data, state, "church_policy"), before)
	assert_eq(LawDecree.id_of(state, "church_policy"), decree + 1, "a new decree, not the old one unsaid")
	assert_lt(float(state.metrics["treasury"]), gold, "the chancery and the couriers are paid")
	# the church dislikes being managed, but not by the decree its own chaplain asked for
	assert_eq(_opinion(CHAPLAIN), chaplain + int(data.bal("debate_side_opinion")))


func test_a_law_decreed_anew_is_no_longer_the_quarrels_to_take_back() -> void:
	var debate := _quarrel_over_a_decree()
	state.orders.cooldowns.clear()
	state.country.law_cooldown.clear()
	_order("LAW_SET", {"law": "church_policy", "value": "endow"})
	assert_eq(CouncilDebates.standing(state), debate)
	assert_eq(CouncilDebates.offers(state, debate.since_day).size(), 3)
	assert_eq(_why_not_withdraw(CHAPLAIN), "order.refused.debate_nothing_to_withdraw")
