extends SessionTest
## A council debate on the talk sheet (TalkDebate): both ministers are heard, with a model and
## without, and the king answers by a button or in his own words.

const MARSHAL := "char_marshal"
const STEWARD := "char_steward"


## A model that keeps what it was asked and answers when told to, in the order it was asked.
class Model:
	extends Node

	signal completed(ok: bool, raw: String)

	var asked: Array[String] = []


	func request_completion(system: String, _user: String, _model: String, _json: bool) -> void:
		asked.append(system)


	func answer(reply: Dictionary) -> void:
		completed.emit(true, JSON.stringify(reply))


var _finished := false


func before_each() -> void:
	session.run(&"start_campaign", [42])
	session.run(&"next_tick")
	session.fixture(func(s: GameState) -> void:
		s.court.close_event()
		s.court.close_debate()
		s.orders.cooldowns.clear()
		s.metrics["treasury"] = 10000.0
		s.metrics["strategic"] = 10000.0)
	_finished = false


func _model() -> Model:
	var model := Model.new()
	add_child_autofree(model)
	session.use_client_for_tests(model)
	return model


func _talk(beats: Array[ConversationBeats.Beat]) -> ConversationScene:
	var stage: ConversationScene = load("res://scenes/screens/conversation.tscn").instantiate()
	add_child_autofree(stage)
	stage.finished.connect(func() -> void: _finished = true)
	stage.start(beats, TickReport.new())
	return stage


## The Marshal and the Steward fall out over a levy, and the talk opens on them.
func _debate() -> ConversationScene:
	session.run(&"try_execute", [ActionRequest.make("LEVY_RAISE")])
	return _talk(ConversationBeats.of_debate(session.kernel.state.court.debate))


func _options(stage: ConversationScene) -> Array:
	return stage.reply_buttons().filter(func(b: Button) -> bool: return not b.get_parent().is_queued_for_deletion())


func _opinion(who: String) -> int:
	return session.kernel.state.people.characters[who].opinion


func test_an_order_given_in_the_talk_brings_the_two_to_the_sheet_and_the_king_rules() -> void:
	var levy := {"seat": "marshal", "request": ActionRequest.make("LEVY_RAISE"), "pitch_key": "raise_levies", "tradeoff": ""}
	var stage := _talk([ConversationBeats.OfMinister.of(MARSHAL, "Levies?", [levy]), ConversationBeats.OfSummary.new()])
	_options(stage)[0].pressed.emit()
	await wait_until(func() -> bool: return session.kernel.state.court.debate != null, 1.0)
	stage.continue_button().pressed.emit()
	await wait_until(func() -> bool: return _options(stage).size() == 1, 2.0)
	assert_eq(stage.figure_id(), MARSHAL, "the one who approves speaks first")
	assert_false(stage.speech_text().contains("missing template"), stage.speech_text())
	_options(stage)[0].pressed.emit()
	await wait_until(func() -> bool: return _options(stage).size() == 3, 2.0)
	assert_eq(stage.figure_id(), STEWARD, "then the other answers")
	for option: Button in _options(stage):
		assert_ne(stage.option_cost(option), "", "each ruling says what it does")
	var was := [_opinion(MARSHAL), _opinion(STEWARD)]
	_options(stage)[1].pressed.emit()
	assert_null(session.kernel.state.court.debate)
	assert_lt(_opinion(MARSHAL), was[0])
	assert_gt(_opinion(STEWARD), was[1], "the second button is for the second of the two")
	await wait_seconds(0.4)
	assert_false(stage.said_text().contains("over without your word"), "the king has ruled")
	stage.continue_button().pressed.emit()
	assert_true(stage.current_beat() is ConversationBeats.OfSummary, "the council goes on")


func test_the_decree_quarrelled_over_can_be_taken_back_on_the_sheet() -> void:
	var stood := LawSystem.decreed(session.kernel.data, session.kernel.state, "church_policy")
	session.run(&"try_execute", [ActionRequest.make("LAW_SET", {"law": "church_policy", "value": "tithe"})])
	var stage := _talk(ConversationBeats.of_debate(session.kernel.state.court.debate))
	_options(stage)[0].pressed.emit()
	await wait_until(func() -> bool: return _options(stage).size() == 4, 2.0)
	var stands := Words.text(session.kernel.names,
		Msg.make("ui.talk.debate_decree_stands", {"label": session.kernel.state.court.debate.label}))
	var withdraw: String = stage.option_cost(_options(stage)[2])
	assert_false(withdraw.contains(stands), withdraw)
	assert_string_contains(withdraw, "gold", "it names the price of the new decree")
	for at: int in [0, 1, 3]:
		assert_string_contains(stage.option_cost(_options(stage)[at]), stands)
	_options(stage)[2].pressed.emit()
	assert_null(session.kernel.state.court.debate)
	assert_eq(LawSystem.decreed(session.kernel.data, session.kernel.state, "church_policy"), stood)
	await wait_seconds(0.4)
	assert_string_contains(stage.said_text(), "couriers", "the clerk says the new decree rides")


func test_a_law_decreed_anew_is_neither_offered_back_nor_said_to_stand() -> void:
	session.run(&"try_execute", [ActionRequest.make("LAW_SET", {"law": "church_policy", "value": "tithe"})])
	var label: Variant = session.kernel.state.court.debate.label
	session.fixture(func(s: GameState) -> void:
		s.orders.cooldowns.clear()
		s.country.law_cooldown.clear())
	session.run(&"try_execute", [ActionRequest.make("LAW_SET", {"law": "church_policy", "value": "endow"})])
	var stage := _talk(ConversationBeats.of_debate(session.kernel.state.court.debate))
	_options(stage)[0].pressed.emit()
	await wait_until(func() -> bool: return _options(stage).size() == 3, 2.0)
	var stands := Words.text(session.kernel.names,
		Msg.make("ui.talk.debate_decree_stands", {"label": label}))
	for option: Button in _options(stage):
		assert_false(stage.option_cost(option).contains(stands), stage.option_cost(option))


func test_the_model_gives_both_their_words_in_one_call_and_they_are_remembered() -> void:
	var model := _model()
	var stage := _debate()
	assert_eq(model.asked.size(), 1)
	assert_false(_options(stage).any(ConversationScene.surfaced), "nothing to answer before the words are there")
	model.answer({"favours": "Spears, Majesty.", "opposes": "And who feeds them?"})
	assert_string_contains(stage.speech_text(), "Spears, Majesty.")
	_options(stage)[0].pressed.emit()
	assert_string_contains(stage.speech_text(), "And who feeds them?")
	assert_string_contains(AgentMemory.describe_for(session.kernel.state, MARSHAL), "And who feeds them?")
	_talk(ConversationBeats.of_debate(session.kernel.state.court.debate))
	assert_eq(model.asked.size(), 1, "opened again, it asks nothing")


func test_a_reply_without_both_voices_leaves_the_template_lines() -> void:
	var model := _model()
	var stage := _debate()
	model.answer({"favours": "Spears, Majesty."})
	assert_false(stage.speech_text().contains("Spears, Majesty."))
	assert_eq(_options(stage).size(), 1, "he is heard all the same")
	_options(stage)[0].pressed.emit()
	assert_eq(_options(stage).size(), 3)


func test_the_kings_own_words_rule_and_wait_their_turn_with_the_model() -> void:
	var model := _model()
	var stage := _debate()
	stage.text_box().text_submitted.emit("The Steward has the right of it.")
	assert_eq(model.asked.size(), 1, "the debate's call is still out")
	model.answer({"favours": "Spears, Majesty.", "opposes": "And who feeds them?"})
	assert_eq(model.asked.size(), 2)
	assert_string_contains(model.asked[1], CouncilDebates.RULE)
	assert_string_contains(stage.speech_text(), "Spears, Majesty.", "each call has its own reply")
	var was := _opinion(STEWARD)
	model.answer({"narrative": "Then I am overruled.",
		"impacts": {"actions": [{"action_code": CouncilDebates.RULE, "params": {"side": STEWARD}}]}})
	assert_null(session.kernel.state.court.debate)
	assert_gt(_opinion(STEWARD), was)
	await wait_until(func() -> bool: return stage.speech_text().contains("Then I am overruled."), 1.0)
	assert_string_contains(stage.speech_text(), "Then I am overruled.")
	stage.continue_button().pressed.emit()
	assert_true(_finished, "the other's page is not opened on a settled matter")


## The ruling is told as his before the sheet looks whether its quarrel still stands, a frame's pump apart as in the game.
func test_his_own_words_rule_with_the_games_timing() -> void:
	var model := _model()
	var stage := _debate()
	model.answer({"favours": "Spears, Majesty.", "opposes": "And who feeds them?"})
	session.pump_on_send = false
	stage.text_box().text_submitted.emit("The Steward has the right of it.")
	await wait_until(func() -> bool: return model.asked.size() == 2, 2.0)
	model.answer({"narrative": "Then I am overruled.",
		"impacts": {"actions": [{"action_code": CouncilDebates.RULE, "params": {"side": STEWARD}}]}})
	await wait_until(func() -> bool: return stage.speech_text().contains("Then I am overruled."), 2.0)
	assert_null(session.kernel.state.court.debate)
	assert_string_contains(stage.speech_text(), "Then I am overruled.")
	assert_false(stage.said_text().contains("over without your word"), "the king has ruled")
	session.pump_on_send = true


func test_a_quarrel_waits_by_the_seal_until_he_rules() -> void:
	session.run(&"try_execute", [ActionRequest.make("LEVY_RAISE")])
	var root: GameRoot = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(root)
	await wait_process_frames(2)
	root._switch_to(GameShell.State.COURT)
	root.current_screen.enter_court(null)
	await wait_process_frames(2)
	var seal := (root.current_screen as CourtScreen).council_handle() as WaxSeal
	session.run(&"mark_matters_heard", [[], true])
	seal.refresh()
	assert_eq(seal.waiting_ids(), [MARSHAL, STEWARD] as Array[String])
	root.audience_with(STEWARD)
	await wait_process_frames(2)
	var stage := root.current_screen as ConversationScene
	assert_eq(stage.figure_id(), MARSHAL)
	stage.continue_button().pressed.emit()
	assert_not_null(session.kernel.state.court.debate, "left for now")
	assert_false(stage.current_beat() is ConversationBeats.OfDebate, "left whole")


func test_a_click_on_one_of_the_two_brings_an_open_talk_to_the_quarrel_once() -> void:
	var root: GameRoot = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(root)
	await wait_process_frames(2)
	root._switch_to(GameShell.State.COURT)
	root.current_screen.enter_court(null)
	root.audience_with(STEWARD)
	await wait_until(func() -> bool: return root.current_screen is ConversationScene \
		and (root.current_screen as ConversationScene).figure_id() == STEWARD, 1.0)
	var stage := root.current_screen as ConversationScene
	session.run(&"try_execute", [ActionRequest.make("LEVY_RAISE")])
	root.audience_with(STEWARD)
	await wait_until(func() -> bool: return stage.current_beat() is ConversationBeats.OfDebate, 1.0)
	assert_eq(stage.figure_id(), MARSHAL)
	assert_string_contains(stage.speech_text(), "have fallen out", "the talk is no longer with her alone")
	var ahead := stage._beats.slice(stage._index).filter(func(b: ConversationBeats.Beat) -> bool: return b is ConversationBeats.OfDebate)
	assert_eq(ahead.size(), 2, "the two pages, not twice")


func test_a_quarrel_that_ends_under_the_open_sheet_closes_its_page() -> void:
	var stage := _debate()
	await wait_until(func() -> bool: return _options(stage).size() == 1, 2.0)
	session.fixture(func(s: GameState) -> void: s.court.close_debate())
	await wait_process_frames(2)
	assert_eq(_options(stage).size(), 0)
	assert_string_contains(stage.speech_text(), "over without your word")
	stage.continue_button().pressed.emit()
	assert_true(_finished)


func test_every_axis_and_side_has_its_line() -> void:
	for axis: String in AuthoredPerson.AXES:
		for leans: String in ["more", "less"]:
			for stance: String in ["for", "against"]:
				var said := TemplateVoicer.line_for(session.kernel.data, "debate_%s_%s_%s" % [axis, leans, stance], [], 1)
				assert_false(said.contains("missing template"), said)


func test_the_letter_says_in_words_what_divides_them() -> void:
	for axis: String in AuthoredPerson.AXES:
		var debate := CouncilDebate.new()
		debate.axis = axis
		var letter := CouncilLetters._council_debate(debate)
		var told: Array = letter.facts.map(func(fact: Missive.Fact) -> String: return Words.fact_line(session.kernel.names, fact))
		assert_true(told.has("What divides them: %s" % Words.word("ideology.quarrel", axis)), str(told))
		assert_ne(Words.word("ideology.quarrel", axis), "ideology.quarrel." + axis)
