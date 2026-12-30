extends "res://tests/ui/battle_window_test.gd"
## The choice of tactics in the stand-off, by the mouse: the panel opens on the commanders' picks,
## what is clicked is what each regiment fights by, one click on "To battle" is enough, and a
## tactic that cannot be taken says why.


## The parley passed over, up to the choice of tactics.
func _to_tactics() -> BattleTacticsPanel:
	var root: GameRoot = await _to_parley(1)
	var panel := root.get_node("BattleTacticsPanel") as BattleTacticsPanel
	var event: Node = root.battles.panel
	for i: int in 12:
		if panel.visible:
			break
		var waiting: Dictionary = session.kernel.query(&"pending_decision")
		if not waiting.is_empty() and String(waiting["kind"]) == "parley":
			session.run(&"resolve_battle_decision", [String(waiting["token"]), "pass" if "pass" in session.kernel.query(&"pending_decision")["choices"] else "refuse"])
			_parley(root).hide()
			session.clock.set_speed(1)
		root._process(8.0)
		await wait_process_frames(1)
	assert_true(panel.visible, "the choice of tactics opens once the parley is over")
	assert_false((event as Control).visible)
	await wait_process_frames(3)
	return panel


func _click(button: Control) -> void:
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = down
		press.position = button.get_global_transform_with_canvas() * (button.size / 2.0)
		press.global_position = press.position
		button.get_viewport().push_input(press, true)


func _button(panel: BattleTacticsPanel, unit: DecisionView.TacticUnit, tactic: String) -> Button:
	return panel.find_child("unit_" + unit.code.validate_node_name(), true, false).find_child(tactic, true, false)


func _asked() -> DecisionView.Tactics:
	return _pending() as DecisionView.Tactics


func _tactics() -> Dictionary:
	var chosen: Variant = session.kernel.state.battle.battles[0].conduct.tactics
	return chosen if chosen != null else {}


func test_to_battle_alone_takes_every_commanders_pick() -> void:
	var panel: BattleTacticsPanel = await _to_tactics()
	var units := _asked().units
	assert_false(units.is_empty())
	_click(panel.find_child("ToBattle", true, false))
	await wait_until(func() -> bool: return not panel.visible, 3.0)
	assert_false(panel.visible, "one click begins the battle")
	for unit in units:
		assert_eq(_tactics()[unit.code], unit.pick)


func test_the_tactic_clicked_is_the_one_fought_by() -> void:
	var panel: BattleTacticsPanel = await _to_tactics()
	var unit := _asked().units[0]
	var other := ""
	for option in unit.options:
		if option.tactic != unit.pick and Msg.is_ok(option.reason):
			other = option.tactic
	assert_ne(other, "", "the fixture's first regiment has a second tactic to take")
	_click(_button(panel, unit, other))
	_click(panel.find_child("ToBattle", true, false))
	await wait_until(func() -> bool: return not panel.visible, 3.0)
	assert_eq(_tactics()[unit.code], other)


func test_the_rest_is_left_to_the_commander_in_one_click() -> void:
	var panel: BattleTacticsPanel = await _to_tactics()
	var unit := _asked().units[0]
	_click(panel.find_child("Leave", true, false))
	await wait_until(func() -> bool: return not panel.visible, 3.0)
	assert_false(panel.visible, "it begins the battle too")
	assert_eq(_tactics()[unit.code], unit.pick)
	assert_true(session.kernel.state.battle.battles[0].conduct.left_to_commander)


func test_a_refused_tactic_cannot_be_clicked_and_says_why() -> void:
	var panel: BattleTacticsPanel = await _to_tactics()
	var view := _asked()
	var refused := view.units[0].options[0]
	refused.reason = Msg.make("battle.tactic.refused.no_open_side")
	view.units[0].pick = refused.tactic
	view.token = "tactics:another"
	panel.show_choice(view)
	var said: Label = panel.find_child("Refused", true, false)
	assert_true(said.visible)
	assert_eq(said.text, Words.text(session.kernel.names, refused.reason))
	assert_true(_button(panel, view.units[0], refused.tactic).disabled)


## Six regiments, the most a side has, stand in the window with nothing left to scroll to.
func test_six_regiments_are_all_in_sight() -> void:
	var panel: BattleTacticsPanel = await _to_tactics()
	var view := _asked()
	var first := view.units[0]
	while view.units.size() < 6:
		var more := DecisionView.TacticUnit.new()
		more.code = "more_%d" % view.units.size()
		more.label = "1st (Walborough) Heavy Foot"
		more.pick = first.pick
		more.options = first.options
		view.units.append(more)
	for locale: String in ["en", "zh"]:
		TranslationServer.set_locale(locale)
		view.token = "tactics:" + locale
		panel.show_choice(view)
		await wait_process_frames(4)
		var bar := (panel.find_child("Scroll", true, false) as ScrollContainer).get_v_scroll_bar()
		assert_lte(bar.max_value, bar.page + 0.5, locale)
		var window := (panel.find_child("Window", true, false) as Control).get_global_rect()
		for button: String in ["ToBattle", "Leave"]:
			assert_true(window.encloses((panel.find_child(button, true, false) as Control).get_global_rect()), "%s: %s" % [locale, button])


## The book lies over the window, and the window is there again with what was chosen.
func test_a_tactics_name_opens_its_entry_over_the_window() -> void:
	var panel: BattleTacticsPanel = await _to_tactics()
	var root := panel.get_parent() as GameRoot
	var books := root.books_screen()
	var chosen := panel.answer()
	var title: Label = panel.get_node("%Name")
	assert_ne(BookTerm.entry_of(title), "", "the tactic told of has an entry")
	_click(title)
	await wait_process_frames(2)
	assert_true(books.visible)
	assert_eq(books.open_entry(), BookTerm.entry_of(title))
	assert_gt(books.get_index(), panel.get_index(), "over the window")
	assert_lt(books.get_index(), root.pause_menu().get_index(), "and under the pause menu")
	books.close()
	assert_true(panel.visible)
	assert_eq(panel.answer(), chosen)


## A page opened during the choice lies over the window and says that the battle waits; shut, it leaves what was chosen.
func test_a_page_lies_over_the_window_and_leaves_the_choice() -> void:
	var panel: BattleTacticsPanel = await _to_tactics()
	var root := panel.get_parent() as GameRoot
	_click(_button(panel, _asked().units[0], _asked().units[0].options[-1].tactic))
	var chosen := panel.answer()
	root.info_screen().show_tab("CHRONICLE")
	root.battles.refresh_encounter()
	root._process(0.0)
	assert_gt(root.info_screen().get_index(), panel.get_index())
	assert_eq(root.battles.waits_behind().get("key"), "ui.shell.battle_waits_behind")
	root.info_screen().hide()
	assert_true(panel.visible)
	assert_eq(panel.answer(), chosen)
