extends SessionTest
## The chapter's cards in the game (ChapterCard, ShellCards): each comes at its place in a
## played reign, once, also after a save is loaded there. tests/kernel/council/test_chapter_cards.gd
## holds the rules of when a card is due.

const SavesList := preload("res://tests/ui/saves_list.gd")
const PICTURE := "events/illustrations/V-35.png"
const ENDING := "c0_15"

var root: GameRoot


func before_each() -> void:
	root = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(root)


func __pictures(file: String) -> void:
	for row in session.kernel.data.chapter_cards:
		row.picture = file


func __title() -> String:
	return (root.cards.card().get_node("%Title") as Label).text


func __line() -> String:
	return (root.cards.card().get_node("%Line") as Label).text


func __go_on() -> void:
	(root.cards.card().get_node("%Continue") as Button).pressed.emit()


func __key(code: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	return key


## Take the Throne, and every page of the opening narration.
func __through_the_opening() -> void:
	await root.begin_new_reign()
	assert_false(root.cards.stands(), "the narration comes first")
	(root.current_screen as ConversationScene).finished.emit()


## The first act's ending on the table, answered in the talk with whoever brings it.
func __answer_the_ending() -> void:
	session.fixture(func(s: GameState) -> void:
		s.tick = 12
		s.court.close_event()
		s.court.event_state_to_write().scheduled = [EventState.Beat.new(ENDING, 12)]
		EventSystem.new(session.kernel.data).roll(s))
	assert_eq(PendingEvent.id_of(session.kernel.state.court.pending_event), ENDING)
	var stage := __talk()
	assert_false(root.cards.stands(), "not before the answer")
	await session.ask(&"apply_event_choice", ["on"])
	assert_false(root.cards.stands(), "nor while the talk stands")
	stage.finished.emit()


func __talk() -> ConversationScene:
	root.audience_with(ConversationBeats.event_presenter(session.kernel))
	return root.current_screen as ConversationScene


func test_the_title_card_comes_after_the_narration_and_once() -> void:
	await __through_the_opening()
	assert_true(root.cards.stands())
	assert_eq([__title(), __line()], ["Prologue", "The Bond of the Louthton"])
	__go_on()
	assert_false(root.cards.stands())
	root._on_conversation_finished()
	assert_false(root.cards.stands(), "the next talk does not bring it back")


func test_act_one_closes_with_its_card_after_the_ending_is_answered() -> void:
	await __through_the_opening()
	__go_on()
	await __answer_the_ending()
	assert_true(root.cards.stands())
	assert_eq([__title(), __line()], ["Act I · The Bond of the Louthton", "The stores are full, and the valley is quiet."])
	__go_on()
	root._on_conversation_finished()
	assert_false(root.cards.stands())


func test_a_save_made_under_a_card_brings_it_back_and_one_made_after_does_not() -> void:
	await __through_the_opening()
	__go_on()
	await __answer_the_ending()
	assert_true(session.run(&"save_campaign", [save_path(), session.clock.resume_speed]))
	root.restart_reign()
	assert_false(root.cards.stands(), "not over the title")
	await root.load_saved_reign(save_path())
	assert_true(root.cards.stands())
	assert_eq(__title(), "Act I · The Bond of the Louthton")
	__go_on()
	assert_true(session.run(&"save_campaign", [save_path(), session.clock.resume_speed]))
	await root.load_saved_reign(save_path())
	assert_false(root.cards.stands())


func test_no_day_runs_behind_a_card_and_no_key_reaches_under_it() -> void:
	await __through_the_opening()
	session.clock.set_speed(1)
	assert_false(root.day.time_may_run())
	root.cards.card()._input(__key(KEY_R))
	assert_true(root.cards.stands(), "no key reaches under it")
	assert_true(get_viewport().is_input_handled())
	root.toggle_pause_menu()
	root.cards.card()._input(__key(KEY_SPACE))
	assert_true(root.cards.stands(), "the keys are the pause menu's while it is open")
	assert_gt(root.pause_menu().get_index(), root.cards.card().get_index(), "which opens over the card")
	root.toggle_pause_menu()
	root.cards.card()._input(__key(KEY_SPACE))
	assert_false(root.cards.stands(), "Space goes on")
	assert_true(root.day.time_may_run())


func test_a_card_stands_with_its_picture_and_without_one() -> void:
	await __through_the_opening()
	assert_true(root.cards.stands())
	var picture := root.cards.card().get_node("%Picture") as TextureRect
	assert_null(picture.texture, "none is painted: the dark ground")
	root.restart_reign()
	__pictures(PICTURE)
	await __through_the_opening()
	assert_not_null(picture.texture)
	__pictures("")


func test_a_card_that_stands_follows_the_language() -> void:
	await __through_the_opening()
	TranslationServer.set_locale("zh")
	var said := __title()
	TranslationServer.set_locale("en")
	assert_eq(said, "序章")
	assert_eq(__title(), "Prologue")


## The king answers the scene of his deposition.
func __lose_the_crown() -> void:
	await __through_the_opening()
	__go_on()  # the title card
	assert_true(session.run(&"save_campaign", [save_path(), session.clock.resume_speed]))
	session.fixture(func(s: GameState) -> void:
		s.tick = 34
		FactionSystem.found(session.kernel.data, s, "half_brother", "obstruction", 70, ["char_lady_corina"])
		Revolts._open(session.kernel.data, s, "half_brother")
		Revolts._end(session.kernel.data, s, Revolt.LOST, Msg.make("faction.reason.stronger"))
		s.court.event_state_to_write().scheduled = [EventState.Beat.new("c0_35", 34)]
		s.court.close_event()
		EventSystem.new(session.kernel.data).roll(s))
	session.clock.set_speed(4)
	var stage := __talk()
	root.day.bring_story()
	stage._on_event_choice("door")
	await get_tree().process_frame
	assert_true(FactionCourse.crown_is_lost(session.kernel.state))
	root.day.bring_story()
	assert_false(root.day.time_may_run(), "no day runs while the talk is still read")
	assert_false(stage.text_box().editable, "and nothing more is said")
	assert_false(__may_save(), "nor saved")
	stage.finished.emit()


## Whether the pause menu, opened now, offers to save.
func __may_save() -> bool:
	root.toggle_pause_menu()
	var offered := (root.pause_menu().get_node("Panel/Col/SaveGame") as Button).is_visible_in_tree()
	root.toggle_pause_menu()
	return offered


func __button(id: String) -> Button:
	return root.cards.card().get_node("%" + id) as Button


func test_a_lost_reign_stands_still_under_its_end() -> void:
	await __lose_the_crown()
	assert_true(root.cards.stands())
	assert_false(__may_save(), "there is nothing to go on with in it")
	assert_eq(__title(), "The Crown Is Lost")
	assert_eq([__button("Continue").visible, __button("Load").is_visible_in_tree(), __button("ToTitle").is_visible_in_tree()], [false, true, true])
	for code: Key in [KEY_SPACE, KEY_ENTER, KEY_R]:
		root.cards.card()._input(__key(code))
		assert_true(root.cards.stands(), "no key passes it: %s" % OS.get_keycode_string(code))
	__button("Continue").pressed.emit()
	assert_true(root.cards.stands())
	root.day.bring_story()
	session.clock.set_speed(4)
	assert_false(root.day.time_may_run())


func test_the_saved_reign_or_the_title_from_the_end() -> void:
	await __lose_the_crown()
	__button("Load").pressed.emit()
	assert_true(root.saves_page().visible, "the list, over the card")
	assert_gt(root.saves_page().get_index(), root.cards.card().get_index())
	assert_has(root.cards.card().above, root.saves_page(), "the keys are the list's: a name may be written there")
	SavesList.rows(root)[0].get_node("%Act").pressed.emit()
	await wait_process_frames(2)
	assert_false(root.cards.stands())
	assert_false(FactionCourse.crown_is_lost(session.kernel.state), "the reign as it was saved")
	root.day.bring_story()
	assert_eq(session.clock.speed, 0, "it does not run off by itself")
	assert_true(__may_save())
	await __lose_the_crown_again()
	__button("ToTitle").pressed.emit()
	assert_eq(root.state, GameShell.State.MENU)
	assert_false(root.cards.stands())


func __lose_the_crown_again() -> void:
	session.fixture(func(s: GameState) -> void:
		FactionSystem.found(session.kernel.data, s, "half_brother", "obstruction", 70, ["char_lady_corina"])
		Faction.edit_of(s, "half_brother").stage = FactionStage.DEPOSITION)
	root._on_conversation_finished()
	assert_true(root.cards.stands())


func test_no_way_back_where_nothing_was_saved() -> void:
	await __through_the_opening()
	__go_on()  # the title card
	DirAccess.remove_absolute(save_path())
	await __lose_the_crown_again()
	assert_eq([__button("Load").visible, __button("ToTitle").is_visible_in_tree()], [false, true])
