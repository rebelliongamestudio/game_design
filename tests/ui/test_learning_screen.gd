extends SessionTest
## The page of what the realm learns: LEARNING in the bottom bar opens it over the map; a
## sheet lights up at the first choice's score, is taken in hand and sealed, and the page then says what is at
## work and what is shut. Driven through real input: mouse presses at the controls' centres, a real Escape key.

var __gut_layer: CanvasLayer


## GUT's own window is a CanvasLayer over the game: it steps aside while these tests click.
func before_each() -> void:
	__gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if __gut_layer != null:
		__gut_layer.visible = false


func after_each() -> void:
	if __gut_layer != null:
		__gut_layer.visible = true
	if session.kernel.state != null:
		session.clock.set_speed(0)


## The court on a fresh reign, with nothing waiting on the table, gold in the chest and the scores as given.
func __court(renaissance := 0, chivalry := 0) -> GameRoot:
	session.run(&"start_campaign", [44])
	session.run(&"next_tick")
	if session.kernel.state.court.pending_event != null:
		session.run(&"apply_event_choice", [session.kernel.state.court.pending_event.choices[0].choice_id])
	session.fixture(func(s: GameState) -> void: s.metrics["treasury"] = 9000.0)
	var r: GameRoot = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(r)
	await wait_process_frames(2)
	r._switch_to(GameShell.State.COURT)
	r.current_screen.enter_court(null)
	__score("renaissance", renaissance)
	__score("chivalry", chivalry)
	await wait_process_frames(2)
	return r


## The realm's score on `axis` comes to `to`; 0 leaves it.
func __score(axis: String, to: int) -> void:
	if to == 0:
		return
	var repo := session.kernel.data
	session.fixture(func(s: GameState) -> void:
		var realm := repo.resolve_realm("player_realm")
		DevelopmentSystem.move(repo, s, realm, axis, to - DevelopmentSystem.score(s, realm, axis), Msg.make("test")))


func __bound(axis: String) -> int:
	return DevelopmentTier.score_for(session.kernel.data, axis, LearningScreen.TIER)


func __click(r: GameRoot, on: Control) -> void:
	assert_true(on.is_visible_in_tree(), "%s is there to be clicked" % on.name)
	var at := on.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		r.get_viewport().push_input(e)
		await wait_process_frames(1)
	await wait_process_frames(2)


func __escape(r: GameRoot) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = pressed
		r.get_viewport().push_input(e)
		await wait_process_frames(1)


func __open(r: GameRoot) -> LearningScreen:
	await __click(r, r.bottom_bar().button("LEARNING"))
	return r.learning_screen()


func __stands(page: LearningScreen, axis: String) -> Array:
	return page.sheets(axis).map(func(sheet: LearningSheet) -> LearningAnswers.Stand: return sheet.stand())


func test_the_bookmark_opens_and_shuts_it() -> void:
	var r: GameRoot = await __court()
	session.clock.set_speed(1)
	var page := await __open(r)
	assert_true(page.visible)
	assert_eq(session.clock.speed, 0, "the open page stops the clock")
	await __click(r, r.bottom_bar().button("LAWS"))
	assert_false(page.visible, "the laws put it away")
	assert_true(r.laws_screen().visible)
	assert_eq(session.clock.speed, 0, "from one page to the next it stands")
	await __click(r, r.bottom_bar().button("LEARNING"))
	assert_false(r.laws_screen().visible, "and it puts the laws away")
	await __escape(r)
	assert_false(page.visible, "Escape shuts it")
	assert_eq(session.clock.speed, 1, "and time runs on")
	assert_false(r.pause_menu().visible, "and opens no menu")


## Every first choice has a sheet, and every thing its picture and its words.
func test_a_sheet_a_thing() -> void:
	var r: GameRoot = await __court()
	var page := await __open(r)
	var repo := session.kernel.data
	for axis: String in DevelopmentTier.AXES:
		var things := LearningRule.at_tier(repo, axis, LearningScreen.TIER)
		assert_eq(page.sheets(axis).size(), things.size(), axis)
		for at in things.size():
			var sheet := page.sheets(axis)[at]
			assert_eq((sheet.get_node("%Name") as Label).text, LearningWords.named(repo, things[at]))
			assert_not_null((sheet.get_node("%Picture") as TextureRect).texture, things[at].code + " has its picture")
			assert_false(LearningWords.says(repo, things[at]).begins_with("ui."), things[at].code + " says what it does")
			assert_false(LearningWords.says(repo, things[at]).contains("{"), things[at].code + " has its figures")


## The figures on the sheets are the rules' own.
func test_the_sheets_say_what_the_rules_do() -> void:
	var repo := session.kernel.data
	var says := func(code: String) -> String: return LearningWords.says(repo, repo.learnings[code])
	assert_string_contains(says.call("masons_school"), Msg.grouped(TownWalls.price_at(repo, 0)))
	assert_string_contains(says.call("knights_oath"), str(int(repo.bal("battle_break_morale"))))
	assert_string_contains(says.call("college_of_arms"), "+%d" % int(LearningRule.worth(repo, "college_of_arms", "house_regard")))
	assert_string_contains(LearningWords.harms(repo, repo.learnings["printing_house"]), "−")
	assert_eq(LearningWords.harms(repo, repo.learnings["bombard"]), "")


func test_before_the_score_nothing_can_be_taken() -> void:
	var r: GameRoot = await __court()
	var page := await __open(r)
	assert_eq(__stands(page, "renaissance"), [LearningAnswers.Stand.SHUT, LearningAnswers.Stand.SHUT, LearningAnswers.Stand.SHUT])
	await __click(r, page.sheets("renaissance")[0])
	assert_false(page.seal_button().visible, "a shut sheet stays where it hangs")
	assert_eq(r.bottom_bar().badge("LEARNING"), 0)


## What the page says would move a score does move it.
func test_the_laws_it_names_move_the_score() -> void:
	var repo := session.kernel.data
	var named := {"renaissance": [["patronage", "scholars"], ["guild_charter", "granted"], ["tolerance", "edict"]],
		"chivalry": [["tournaments", "on"], ["knightly_orders", "on"], ["heavy_levy", "on"]]}
	for axis: String in named:
		for law: Array in named[axis]:
			assert_gt(LawRule.decree_points(repo, law[0], law[1], axis), 0, "%s moves %s" % [law[0], axis])
			assert_string_contains(Words.say(NameAnswers.of_the_tables(repo), "ui.learning.lawless." + axis).to_lower(),
				Words.law_label(session.kernel.names, law[0]).to_lower().trim_suffix("s"), law[0])


func test_a_decree_shows_what_it_brings_and_when_the_choice_comes() -> void:
	var r: GameRoot = await __court()
	session.run(&"try_execute", [ActionRequest.make("LAW_SET", {"law": "patronage", "value": "scholars"})])
	session.run(&"try_execute", [ActionRequest.make("LAW_SET", {"law": "guild_charter", "value": "granted"})])
	var page := await __open(r)
	var repo := session.kernel.data
	var month: String = (page.get_node("%RenaissanceMonth") as Label).text
	assert_string_contains(month, "scholars +%d" % LawRule.decree_points(repo, "patronage", "scholars", "renaissance"),
		"a law with more than one value that moves the score goes by its value")
	assert_string_contains(month, "guild charter +", "any other by its name")
	var months := DevelopmentSystem.months_to(repo, session.kernel.state, "renaissance", __bound("renaissance"))
	assert_gt(months, 0)
	assert_string_contains((page.get_node("%RenaissanceScore") as Label).text, "in %d months" % months)
	assert_string_contains((page.get_node("%ChivalryMonth") as Label).text, "No law of yours")


func test_the_choice_is_taken_in_hand_and_sealed() -> void:
	var r: GameRoot = await __court(__bound("renaissance"))
	assert_eq(r.bottom_bar().badge("LEARNING"), 1, "the bookmark says that a choice waits")
	var page := await __open(r)
	assert_eq(__stands(page, "renaissance"), [LearningAnswers.Stand.OPEN, LearningAnswers.Stand.OPEN, LearningAnswers.Stand.OPEN])
	assert_eq(__stands(page, "chivalry").count(LearningAnswers.Stand.SHUT), 3)
	assert_false(page.seal_button().visible, "nothing is in his hand")
	await __click(r, page.sheets("renaissance")[1])
	assert_true(page.seal_button().visible)
	assert_string_contains(page.foot_text(), "It closes the Bombard and the Printing House to you for good, and takes 20 from chivalry.")
	await __escape(r)
	assert_true(page.visible, "Escape lays the sheet back first")
	assert_false(page.seal_button().visible)
	await __click(r, page.sheets("renaissance")[1])
	watch_signals(session)
	await __click(r, page.seal_button())
	await wait_process_frames(3)
	assert_eq(Words.text(session.kernel.names, get_signal_parameters(session, "news_published")[0]),
		"The realm begins to learn the Masons' School: 3,000 gold paid, mastered in 4 months.")
	assert_eq(Learnings.chosen(session.kernel.state, "renaissance", 1).code, "masons_school")
	assert_eq(__stands(page, "renaissance"), [LearningAnswers.Stand.CLOSED, LearningAnswers.Stand.AT_WORK, LearningAnswers.Stand.CLOSED])
	assert_false(page.seal_button().visible)
	assert_string_contains(page.foot_text(), "The Masons' School is at work until")
	assert_eq(r.bottom_bar().badge("LEARNING"), 0, "no choice waits any more")


## The letters of a choice that opens and of a thing mastered: a line of news each, and the page by their button.
func test_its_letters_are_news_and_open_it() -> void:
	var r: GameRoot = await __court(__bound("renaissance"))
	var repo := session.kernel.data
	var ids: Array = session.fixture(func(s: GameState) -> Variant: return [
		MissiveLog.add(repo, s, MonthLetters.learning_open(repo, s, repo.learnings["bombard"])),
		MissiveLog.add(repo, s, MonthLetters.mastered(repo, s, repo.learnings["bombard"]))])
	watch_signals(session)
	r.reports.on_new_missives(ids)
	assert_eq([0, 1].map(func(i: int) -> String:
		return Words.text(session.kernel.names, get_signal_parameters(session, "news_published", i)[0])),
		["A choice for the realm to learn: the Renaissance", "Mastered: The Bombard"])
	for id: int in ids:
		r.tools.toggle_missives()
		var board := r.missive_screen()
		board.select(id)
		await wait_process_frames(2)
		assert_eq(board.show_on_map_button().text, "Open LEARNING")
		await __click(r, board.show_on_map_button())
		assert_false(board.visible)
		assert_true(r.learning_screen().visible)
		r.learning_screen().close()


func test_without_the_gold_it_says_so_and_takes_no_seal() -> void:
	var r: GameRoot = await __court(__bound("renaissance"))
	session.fixture(func(s: GameState) -> void: s.metrics["treasury"] = 10.0)
	var page := await __open(r)
	await __click(r, page.sheets("renaissance")[0])
	assert_true(page.seal_button().disabled)
	assert_true((page.get_node("%Refused") as Label).visible)
	assert_ne((page.get_node("%Refused") as Label).text, "")


func test_what_is_mastered_says_so() -> void:
	var r: GameRoot = await __court(0, __bound("chivalry"))
	session.run(&"try_execute", [ActionRequest.make(Learnings.ORDER, {"learning": "knights_oath"})])
	session.fixture(func(s: GameState) -> void:
		var rule := session.kernel.data.learnings["knights_oath"]
		s.country.learning.clear()
		s.country.learn(Learning.of(rule, s.absolute_day() - rule.days)))
	var page := await __open(r)
	assert_eq(__stands(page, "chivalry")[2], LearningAnswers.Stand.MASTERED)
	assert_string_contains(page.foot_text(), "Your realm has mastered the Knights' Oath.")


## A press anywhere on a sheet that can be taken takes it. The name of one in hand, or of one that cannot be
## taken, opens its entry in THE BOOKS, and so do the heads of the two sides.
func test_a_name_opens_its_entry_and_never_stands_in_the_way_of_a_choice() -> void:
	var r: GameRoot = await __court(__bound("renaissance"))
	var page := await __open(r)
	var sheet := page.sheets("renaissance")[1]
	await __click(r, sheet.name_label())
	assert_false(r.books_screen().visible)
	assert_true(page.seal_button().visible, "a press on its name takes it too")
	await __click(r, sheet.name_label())
	assert_true(r.books_screen().visible)
	assert_eq(r.books_screen().open_entry(), "masons_school")
	assert_true(page.visible, "THE BOOKS lie over the page")
	await __escape(r)
	assert_false(r.books_screen().visible)
	assert_true(page.seal_button().visible, "what the king had in hand is in it still")
	await __click(r, page.sheets("chivalry")[0].name_label())
	assert_eq(r.books_screen().open_entry(), "couched_lance", "a shut sheet's name leads there at once")
	await __escape(r)
	await __click(r, page.get_node("%Chivalry"))
	assert_eq(r.books_screen().open_entry(), "chivalry")
	await __escape(r)
	await __escape(r)
	assert_false(page.seal_button().visible, "laid back")
	await __click(r, sheet.name_label())
	assert_true(page.seal_button().visible, "its name is free to be pressed again")


func test_the_page_keeps_its_scenes_look() -> void:
	var r: GameRoot = await __court()
	var page := await __open(r)
	var size: Vector2 = (page.get_node("%Page") as Control).size
	assert_eq(size, Vector2(1160, 588), "the tree is drawn for a page of this size")
	assert_true(r.get_viewport_rect().encloses((page.get_node("%Page") as Control).get_global_rect()), "and it stands within the window")
