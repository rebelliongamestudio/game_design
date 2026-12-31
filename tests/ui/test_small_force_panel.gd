extends "res://tests/ui/battle_window_test.gd"
## The choice of a small force of the crown's in the tactics window, by the mouse: its four choices by
## name over the closed tactics of its regiments, the chance in words, and one click that is one answer
## for every man.

const Drawn := preload("res://tests/fixtures/battle_drawn_up.gd")


## `ours` men of the crown's against `theirs`, up to the choice of tactics.
func _to_choice(ours: int, theirs: int) -> BattleTacticsPanel:
	var data := session.kernel.data
	var state := Scenario.contact(data, 10)
	Drawn.set_arm(data, state, String(Play.land_regiments(data, 400)[0]), "infantry", ours)
	Drawn.set_arm(data, state, String(state.force.foes.keys()[0]), "infantry", theirs)
	session.run(&"adopt_state", [state])
	var root: GameRoot = await _to_parley(1)
	var panel := root.get_node("BattleTacticsPanel") as BattleTacticsPanel
	for i: int in 12:
		if panel.visible:
			break
		var waiting: Dictionary = session.kernel.query(&"pending_decision")
		if not waiting.is_empty() and String(waiting["kind"]) == "parley":
			session.run(&"resolve_battle_decision", [String(waiting["token"]), String(waiting["choices"][-1])])
			_parley(root).hide()
			session.clock.set_speed(1)
		root._process(8.0)
		await wait_process_frames(1)
	assert_true(panel.visible, "the choice of tactics opens")
	await wait_process_frames(3)
	return panel


func _choice(panel: BattleTacticsPanel, choice: String) -> Button:
	return panel.find_child("unit_" + BattleTacticsPanel.FORCE, true, false).find_child(choice, true, false)


func _send(button: Control, event: InputEventMouse) -> void:
	event.position = button.get_global_transform_with_canvas() * (button.size / 2.0)
	event.global_position = event.position
	button.get_viewport().push_input(event, true)


func _click(button: Control) -> void:
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = down
		_send(button, press)


func _said(panel: BattleTacticsPanel, label: String) -> String:
	var node: Label = panel.find_child(label, true, false)
	return node.text if node.visible else ""


func test_the_four_stand_by_name_and_one_click_chooses_for_all() -> void:
	var panel: BattleTacticsPanel = await _to_choice(150, 200)
	assert_true(_said(panel, "Small") != "")
	for choice: String in SmallForce._CHOICES:
		assert_eq(_choice(panel, choice).disabled, choice in SmallForce._DESPERATE, choice)
	for unit in (_pending() as DecisionView.Tactics).units:
		var row := panel.find_child("unit_" + unit.code.validate_node_name(), true, false)
		assert_true(unit.options.all(func(option: DecisionView.TacticOption) -> bool:
			return (row.find_child(option.tactic, true, false) as Button).disabled), "none of the eight")
	_click(_choice(panel, SmallForce._HARRY))
	assert_eq(panel.answer(), SmallForce._HARRY)
	_click(panel.find_child("ToBattle", true, false))
	await wait_until(func() -> bool: return not panel.visible, 3.0)
	assert_false(panel.visible)
	assert_true(session.kernel.state.battle.battles[0].conduct.tactics.values().has(SmallForce._HARRY))


func test_a_choice_tells_its_chance_and_a_closed_one_its_reason() -> void:
	var panel: BattleTacticsPanel = await _to_choice(150, 400)
	assert_true(panel.answer() in SmallForce._DESPERATE, "the commander's own pick is set")
	_click(_choice(panel, SmallForce._BREAK_OUT))
	assert_true("50" not in _said(panel, "Figures") and _said(panel, "Figures") != "", "the chance in words")
	assert_eq(_said(panel, "Refused"), "")
	_choice(panel, SmallForce._HARRY).mouse_entered.emit()
	assert_eq(_said(panel, "Refused"), Words.text(session.kernel.names, Msg.make("battle.tactic.refused.force_outnumbered")))
	_choice(panel, SmallForce._HARRY).mouse_exited.emit()
	assert_eq(_said(panel, "Refused"), "")
	assert_eq(panel.answer(), SmallForce._BREAK_OUT)


func test_a_large_force_sees_the_four_closed() -> void:
	var panel: BattleTacticsPanel = await _to_choice(400, 400)
	assert_eq(_said(panel, "Small"), "")
	for choice: String in SmallForce._CHOICES:
		assert_true(_choice(panel, choice).disabled, choice)
	assert_false(BattleTacticsPanel.FORCE + "=" in panel.answer())
	_choice(panel, SmallForce._HARRY).mouse_entered.emit()
	assert_ne(_said(panel, "Refused"), "")
	_choice(panel, SmallForce._HARRY).mouse_exited.emit()
	assert_eq(_said(panel, "Refused"), "")


func test_a_small_forces_choice_goes_with_leaving_the_rest_to_the_commander() -> void:
	var panel: BattleTacticsPanel = await _to_choice(150, 200)
	for locale: String in ["zh", "en"]:
		TranslationServer.set_locale(locale)
		await wait_process_frames(4)
		var bar := (panel.find_child("Scroll", true, false) as ScrollContainer).get_v_scroll_bar()
		assert_lte(bar.max_value, bar.page + 0.5, locale)
		var window := (panel.find_child("Window", true, false) as Control).get_global_rect()
		for button: String in ["ToBattle", "Leave"]:
			assert_true(window.encloses((panel.find_child(button, true, false) as Control).get_global_rect()), "%s: %s" % [locale, button])
	_click(_choice(panel, SmallForce._HARRY))
	_click(panel.find_child("Leave", true, false))
	await wait_until(func() -> bool: return not panel.visible, 3.0)
	assert_false(panel.visible)
	var conduct := session.kernel.state.battle.battles[0].conduct
	assert_true(conduct.tactics.values().has(SmallForce._HARRY))
	assert_true(conduct.left_to_commander)
