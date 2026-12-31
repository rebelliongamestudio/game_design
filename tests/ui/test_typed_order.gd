extends SessionTest
## Session.submit_free_text: what a screen gets for a typed order (Session.OrderReply).


## A model that answers at once with what it is told to.
class Model:
	extends Node

	signal completed(ok: bool, raw: String)

	var answers := true
	var raw := ""
	var asked: Array[String] = []


	func request_completion(system: String, _user: String, _model: String, _json: bool) -> void:
		asked.append(system)
		completed.emit(answers, raw)


var model: Model


func before_each() -> void:
	session.run(&"start_campaign", [42])
	model = Model.new()
	add_child_autofree(model)
	session.use_client_for_tests(model)


func _say(text: String) -> Session.OrderReply:
	var got: Array[Session.OrderReply] = []
	session.submit_free_text(text, func(reply: Session.OrderReply) -> void: got.append(reply))
	assert_eq(got.size(), 1, "one answer")
	return got[0]


func test_the_one_who_answers_is_named_and_a_refused_order_says_why() -> void:
	model.raw = JSON.stringify({"narrative": "It shall be so.",
		"impacts": {"actions": [{"action_code": "LAW_SET", "params": {"law": "nope", "value": "1"}}]}})
	var reply := _say("Hold the bridge.")
	assert_true(reply.is_ok(), str(reply.error))
	assert_eq(reply.said.text, "It shall be so.")
	assert_true(session.kernel.state.people.characters.has(reply.said.speaker), reply.said.speaker)
	assert_eq(reply.done.executed.size(), 0)
	assert_eq(reply.done.rejected.size(), 1)
	assert_eq(reply.done.rejected[0].error, Msg.make("order.refused.law_unknown", {"law_id": "nope"}))


func test_no_answer_from_the_model_is_a_refusal() -> void:
	model.answers = false
	var reply := _say("Hold the bridge.")
	assert_eq(reply.error, Msg.make("ui.court.no_answer"))
	assert_null(reply.done)
	assert_null(reply.said)


func test_the_council_hears_so_many_orders_a_month() -> void:
	model.raw = JSON.stringify({"narrative": "Aye.", "impacts": {}})
	for i in int(LookTables.number("prompt_calls_per_tick")):
		assert_true(_say("Hold the bridge.").is_ok())
	assert_eq(_say("Hold the bridge.").error, Msg.make("ui.court.prompt_cap"))


## Whatever is wrong with the reply, the player reads one sentence in his language and none of the code's.
func test_a_reply_that_cannot_be_read_says_so_in_the_players_words() -> void:
	for raw: String in ["Aye, my liege.", "[]", JSON.stringify({"impacts": 3}),
			JSON.stringify({"impacts": {"actions": [{"action_code": "NO_SUCH"}]}})]:
		model.raw = raw
		assert_eq(_say("Hold the bridge.").error, Msg.make("ui.court.unread"), raw)


func test_a_second_order_waits_for_the_answer_to_the_first() -> void:
	give_model()   # one who never answers
	session.submit_free_text("Hold the bridge.", func(_reply: Session.OrderReply) -> void: fail_test("nobody answered"))
	assert_eq(_say("And the gate.").error, Msg.make("ui.court.busy"))


## Without a key nobody reads what he types: there is no line to write on, and a card has no Ask.
func test_without_a_model_there_is_no_line_to_write_on() -> void:
	session.run(&"start_campaign", [42])   # the reign takes the fake away, and the suite has no key
	assert_false(session.has_model())
	for scene: String in ["court", "conversation"]:
		var screen: ReignScreen = load("res://scenes/screens/%s.tscn" % scene).instantiate()
		add_child_autofree(screen)
		if screen is ConversationScene:
			(screen as ConversationScene).start([ConversationBeats.OfMinister.of("char_chancellor", "My lord.")] as Array[ConversationBeats.Beat], TickReport.new())
		await wait_process_frames(2)
		var line: LineEdit = (screen as ConversationScene).text_box() if screen is ConversationScene else (screen as CourtScreen).free_text
		assert_false(line.visible and line.get_parent_control().visible, scene)
		assert_false(screen.is_occupied(), scene + ": a line that is not there is no order under way, and holds nothing back")
		screen.detail_panel().show_target(MapTarget.burg(session.kernel.data.capital_of(session.kernel.data.resolve_realm("player_realm")).code))
		assert_false(screen.detail_panel().ask_button().visible, scene)
		screen.queue_free()


# --- With the game's own timing ----------------------------------------------------

## Every write waits for the frame's pump, and a day of the clock may run between them.
func test_his_words_and_the_answer_reach_the_kernel_on_the_frames_that_follow() -> void:
	model.raw = JSON.stringify({"narrative": "It shall be so.", "impacts": {}})
	session.pump_on_send = false
	var order: Array[String] = []
	var heard := EventTally.new(session).watch(&"revision", false)
	var got: Array[Session.OrderReply] = []
	session.submit_free_text("Hold the bridge.", func(reply: Session.OrderReply) -> void:
		got.append(reply)
		order.append("told %d" % heard.count(&"revision")))
	assert_eq(model.asked.size(), 0, "the kernel has not heard him yet")
	session.pump()
	assert_eq(model.asked.size(), 1)
	var last := session.kernel.state.people.agent_memory
	assert_true(last.keys().any(func(id: String) -> bool: return session.kernel.people.memory_of(id).contains("Hold the bridge.")), "who listens remembers")
	assert_eq(got.size(), 0, "nor the answer")
	session.run(&"advance_day", [1])
	assert_eq(got.size(), 1, "the clock's own pump brings it")
	assert_eq(got[0].said.text, "It shall be so.")
	assert_not_null(got[0].done)
	assert_eq(order, ["told 1"], "told before the screens draw again")
	session.pump()
	assert_true(last.keys().any(func(id: String) -> bool: return session.kernel.people.memory_of(id).contains("It shall be so.")), "and what was answered is remembered")
	session.pump_on_send = true
