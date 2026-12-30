extends "res://tests/ui/story_table.gd"
## A letter that opens by itself and that an answer brings waits until the talk is put away
## (ShellReports.open_held; GAME_RULES.md, "Letters from a siege"). The end of a revolt is the one there is.

const PARTY := "half_brother"


## Each answer of the chapter that ends the revolt: [the event, the answer].
func __ending_answers() -> Array:
	var out: Array = []
	for choice in session.kernel.data.event_choices_all():
		if "revolt_end:" in choice.effects:
			out.append([choice.event_id, choice.choice_id])
	return out


## The court, the revolt open and `event_id` before the crown.
func __in_arms(event_id: String) -> void:
	session.run(&"start_campaign", [42])
	session.run(&"next_tick")
	session.fixture(func(s: GameState) -> void:
		FactionSystem.found(session.kernel.data, s, PARTY, "conspiracy", 70, ["char_lady_corina"])
		Revolts._open(session.kernel.data, s, PARTY)
		s.court.event_state_to_write().scheduled.assign([])
		session.kernel.engine.events._fire(event_id, s))
	await _open_game()
	root._switch_to(GameShell.State.COURT)
	(root.current_screen as CourtScreen).enter_court(null)


func test_the_end_of_the_revolt_is_read_after_the_talk_that_made_it() -> void:
	var answers := __ending_answers()
	assert_eq(answers.size(), 5, "Ashvale, and the two tables: %s" % [answers])
	for answer: Array in answers:
		await __in_arms(answer[0])
		assert_true(await wait_until(func() -> bool: return _on_sheet() == answer[0], 10.0), str(answer))
		var before := session.kernel.state.post.next_missive_id
		var offered := session.kernel.state.court.pending_event.choices.map(func(choice: Variant) -> String: return choice.choice_id)
		assert_has(offered, answer[1])
		await _answer(offered.find(answer[1]))
		assert_eq(session.kernel.state.realm.revolt.verdict != "", true, "%s ends it" % [answer])
		assert_gt(session.kernel.state.post.next_missive_id, before)
		await wait_process_frames(20)
		assert_not_null(_stage(), "the talk goes on")
		assert_false(root.report_popup().visible, "%s: and nothing covers it" % [answer])
		assert_eq(session.clock.speed, 0)
		for i in 40:
			if _stage() == null:
				break
			await wait_until(func() -> bool: return _stage() == null or _stage().continue_button().is_visible_in_tree(), 5.0)
			if _stage() != null:
				_stage().continue_button().pressed.emit()
				await wait_process_frames(2)
		assert_null(_stage(), "%s: the talk is over" % [answer])
		assert_true(await wait_until(func() -> bool:
			if root.cards.stands():   # the chapter's title, which comes first
				assert_false(root.report_popup().visible)
				_press(KEY_SPACE)
			return root.report_popup().visible, 5.0), "%s: then the letter opens" % [answer])
		root.report_popup().seal_button().pressed.emit()
		await wait_process_frames(5)
		assert_true(root.reports.none_opens(), "once")
		session.run(&"restart")
		root.free()
