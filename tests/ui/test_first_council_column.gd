extends SessionTest
## Without a model: what was said at the reign's first council stands in the court's column on that
## day, and somebody called with no matter ends on a statement.


func after_each() -> void:
	session.run(&"restart")


## Presses the talk's own buttons until the court is back.
func __through_the_talk(root: GameRoot) -> void:
	for i in 80:
		var stage := root.current_screen as ConversationScene
		if stage == null:
			return
		if stage.continue_button().visible:
			stage.continue_button().pressed.emit()
		elif not stage.reply_buttons().is_empty():
			(stage.reply_buttons()[0] as Button).pressed.emit()
		await wait_process_frames(2)
	fail_test("the talk never ended")


func test_day_one_keeps_the_first_council_and_a_call_without_a_matter_states() -> void:
	var root: GameRoot = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(root)
	await wait_process_frames(2)
	session.run(&"start_campaign", [42])
	session.run(&"next_tick")   # the opening month, whose first council is the story's
	session.run(&"mark_card_seen", ["title"])
	root._switch_to(GameShell.State.COURT)
	await wait_until(func() -> bool: return root.current_screen is ConversationScene, 5.0)
	assert_true(root.current_screen is ConversationScene, "the first council opens by itself")
	await __through_the_talk(root)
	var court := root.current_screen as CourtScreen
	assert_not_null(court, "back at court")
	if court == null:
		return
	assert_false(session.first_council().is_empty(), "the talk is kept")
	assert_gte(court.log_box.get_child_count(), session.first_council().size(), "and stands in the column")

	var who := "char_queen"
	await root.audience_with(who)
	await wait_process_frames(2)
	var stage := root.current_screen as ConversationScene
	var c: Character = session.kernel.state.characters[who]
	var line := Words.text(session.kernel.data, session.kernel.state,
		TemplateVoicer.line(session.kernel.data, "audience_attend", c.traits, session.kernel.state.tick))
	assert_string_contains(stage.speech_text(), line)
	assert_false(line.ends_with("?"), "a statement: " + line)
