extends SessionTest
## The words on the talk sheet (TalkPage): whole lines only, a mark while more lie below, and the way on.

## The longest scene of the chapter: more than the sheet holds in either language.
const LONGEST := "c0_39c"


func before_each() -> void:
	session.run(&"start_campaign", [42])


func after_each() -> void:
	TranslationServer.set_locale("en")


## The stage on the scene of `event`, as long as its words are.
func __stage(event: String) -> ConversationScene:
	session.fixture(func(s: GameState) -> void:
		s.court.event_state_to_write().scheduled.clear()
		s.court.close_event()
		session.kernel.engine.events._fire(event, s))
	return __talk([ConversationBeats.OfEvent.of(session.kernel.state.court.pending_event)])


func __talk(beats: Array[ConversationBeats.Beat]) -> ConversationScene:
	var c: ConversationScene = load("res://scenes/screens/conversation.tscn").instantiate()
	add_child_autofree(c)
	c.start(beats, TickReport.new())
	return c


## Whether a line of the words begins `at` this far down them.
func __begins_a_line(c: ConversationScene, at: float) -> bool:
	var words := c.get_node("%SpeechLabel") as RichTextLabel
	return range(words.get_line_count()).any(func(line: int) -> bool: return absf(words.get_line_offset(line) - at) < 1.0)


func test_a_scene_longer_than_the_sheet_shows_whole_lines_and_says_that_it_goes_on() -> void:
	for lang: String in ["en", "zh"]:
		TranslationServer.set_locale(lang)
		var c := __stage(LONGEST)
		await wait_process_frames(6)
		var scroll := c.speech_scroll()
		var more := c.get_node("%ReadOn") as Button
		assert_almost_eq(c.audience_window().size.y, c.event_sheet_height, 1.0, "the sheet is as tall as it may be: " + lang)
		assert_eq(scroll.scroll_vertical, 0)
		assert_true(__begins_a_line(c, scroll.size.y), "the last line in sight is whole: " + lang)
		assert_true(more.is_visible_in_tree(), "the mark stands under it: " + lang)
		assert_gte(more.get_global_rect().position.y, scroll.get_global_rect().end.y - 0.5, "and covers no word")
		for answer: Button in c.reply_buttons():
			assert_false(answer.disabled, "the answers wait for nobody")
		while more.visible:
			var was := scroll.scroll_vertical
			more.pressed.emit()
			await wait_seconds(TalkPage.TURN_TIME + 0.1)
			assert_gt(scroll.scroll_vertical, was, "a press reads on")
			assert_true(__begins_a_line(c, scroll.scroll_vertical), "from a whole line: " + lang)
			if scroll.scroll_vertical <= was:
				break
		assert_gte(scroll.scroll_vertical + scroll.size.y, float((c.get_node("%SpeechLabel") as RichTextLabel).get_content_height()) - 1.0,
			"to the last word: " + lang)
		c.queue_free()
		await wait_process_frames(1)


func test_a_scroll_that_stops_between_two_lines_settles_on_one() -> void:
	var c := __stage(LONGEST)
	await wait_process_frames(6)
	c.speech_scroll().scroll_vertical = 33
	await wait_seconds(0.5)
	assert_true(__begins_a_line(c, c.speech_scroll().scroll_vertical))


func test_a_scene_the_sheet_can_hold_stands_whole_on_it() -> void:
	var c := __stage("c0_06")
	await wait_process_frames(6)
	var bar := c.speech_scroll().get_v_scroll_bar()
	assert_lte(bar.max_value, bar.page + 1.0, "nothing to scroll")
	assert_false((c.get_node("%ReadOn") as Button).visible, "and no mark")
	assert_gt(c.audience_window().size.y, c.sheet_height)


## The painting of an event keeps its size over a sheet as tall as it may be.
func test_a_painting_is_as_large_over_a_tall_sheet() -> void:
	var c := __stage("c0_22e")
	await wait_process_frames(6)
	var painting := c.get_node("%EventPainting") as AspectRatioContainer
	assert_almost_eq(c.audience_window().size.y, c.event_sheet_height, 1.0)
	assert_almost_eq((c.get_node("%EventArt").get_parent() as Control).size.x, painting.size.x, 1.0, "as wide as its place")


## The speaker behind a tall sheet stands lower; the same person is never drawn smaller for it.
func test_the_speaker_is_as_large_behind_a_tall_sheet() -> void:
	var short := __talk([ConversationBeats.OfMinister.of("char_marshal", "Aye.")])
	var tall := __stage(LONGEST)
	await wait_process_frames(6)
	var figure := tall.get_node("%Figure") as Control
	assert_almost_eq((tall.get_node("%FigureArt") as Control).size.y, (short.get_node("%FigureArt") as Control).size.y, 1.0)
	assert_gt(tall.audience_window().global_position.y - figure.global_position.y, 100.0, "head and shoulders in sight")
