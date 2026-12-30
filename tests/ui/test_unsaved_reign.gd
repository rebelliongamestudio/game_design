extends SessionTest
## No single press loses an unsaved reign (GameRoot): the pause menu's Restart and Quit to
## Desktop, and the window's own close, ask for a second press while the reign holds what its save
## does not, and a load asks in the list; R ends no reign.


const SavesList := preload("res://tests/ui/saves_list.gd")
var __quits := 0


## The court of a reign under way, with the pause menu open. Quitting is counted, not done.
func _menu() -> GameRoot:
	session.run(&"start_campaign", [44])
	session.run(&"next_tick")
	session.run(&"mark_card_seen", ["title"])
	if session.kernel.state.court.pending_event != null:
		session.run(&"apply_event_choice", [session.kernel.state.court.pending_event.choices[0].choice_id])
	var r: GameRoot = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(r)
	__quits = 0
	r.quit_now = func() -> void: __quits += 1
	await wait_process_frames(2)
	r._switch_to(GameShell.State.COURT)
	(r.current_screen as CourtScreen).enter_court(null)
	await wait_process_frames(2)
	r.toggle_pause_menu()
	return r


func _press(r: GameRoot, node_name: String) -> void:
	(r.pause_menu().find_child(node_name, true, false) as Button).pressed.emit()


func _label(r: GameRoot, node_name: String) -> String:
	return (r.pause_menu().find_child(node_name, true, false) as Button).text


func _status(r: GameRoot) -> String:
	return (r.pause_menu().get_node("Panel/Col/Status") as Label).text


func _close_window(r: GameRoot) -> void:
	r.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)


func _unsaved_line() -> String:
	return Words.say(null, "ui.menu.unsaved")


func test_restart_asks_once_and_the_second_press_restarts() -> void:
	var r: GameRoot = await _menu()
	_press(r, "Restart")
	assert_eq(r.state, GameShell.State.COURT, "the first press only asks")
	assert_not_null(session.kernel.state)
	assert_eq(_status(r), _unsaved_line())
	assert_ne(_label(r, "Restart"), "Restart", "the button says it waits for a second press")
	_press(r, "Restart")
	assert_eq(r.state, GameShell.State.MENU)
	assert_null(session.kernel.state)


func test_quit_asks_once_and_the_second_press_quits() -> void:
	var r: GameRoot = await _menu()
	_press(r, "Quit")
	assert_eq(__quits, 0, "the first press only asks")
	assert_eq(_status(r), _unsaved_line())
	_press(r, "Quit")
	assert_eq(__quits, 1)


func test_a_saved_reign_is_not_asked_about() -> void:
	var r: GameRoot = await _menu()
	await SavesList.save(r)
	_press(r, "Quit")
	assert_eq(__quits, 1, "nothing to lose")
	_press(r, "Restart")
	assert_eq(r.state, GameShell.State.MENU)


func test_a_day_after_the_save_it_asks_again() -> void:
	var r: GameRoot = await _menu()
	await SavesList.save(r)
	session.run(&"advance_day")
	_press(r, "Restart")
	assert_eq(r.state, GameShell.State.COURT)


func test_another_press_takes_the_asking_back() -> void:
	var r: GameRoot = await _menu()
	var plain := _label(r, "Restart")
	_press(r, "Restart")
	_press(r, "Quit")
	assert_eq(_label(r, "Restart"), plain, "only one button waits at a time")
	assert_eq(__quits, 0)
	r.toggle_pause_menu()
	r.toggle_pause_menu()
	_press(r, "Quit")
	assert_eq(__quits, 0, "a menu opened again asks again")
	await SavesList.save(r)
	assert_eq(_status(r), Words.say(null, "ui.menu.saved"))


func test_the_windows_close_asks_as_quit_does() -> void:
	var r: GameRoot = await _menu()
	r.toggle_pause_menu()
	_close_window(r)
	assert_true(r.pause_menu().visible, "the question must be seen")
	assert_eq(__quits, 0)
	assert_eq(_status(r), _unsaved_line())
	_close_window(r)
	assert_eq(__quits, 1)


func test_the_windows_close_on_the_title_quits() -> void:
	var r: GameRoot = await _menu()
	_press(r, "Restart")
	_press(r, "Restart")
	_close_window(r)
	assert_eq(__quits, 1)


## Saves, plays a day on, and answers with the day the save holds.
func _save_and_play_on(r: GameRoot) -> int:
	await SavesList.save(r)
	var saved := session.kernel.state.day
	session.run(&"advance_day")
	assert_ne(session.kernel.state.day, saved)
	return saved


func test_a_load_asks_in_the_list_and_a_yes_loads() -> void:
	var r: GameRoot = await _menu()
	var saved := await _save_and_play_on(r)
	var played := session.kernel.state.day
	SavesList.choose(r)
	await wait_process_frames(2)
	var row := SavesList.rows(r)[0]
	assert_eq(session.kernel.state.day, played, "the press only asks")
	assert_true(row.get_node("%Asking").visible)
	assert_eq(row.get_node("%Question").text, Words.say(null, "ui.menu.unsaved_load"))
	row.get_node("%Yes").pressed.emit()
	await wait_process_frames(2)
	assert_eq(session.kernel.state.day, saved)
	assert_false(r.pause_menu().visible or r.saves_page().visible)


func test_load_with_nothing_unsaved_loads_at_once() -> void:
	var r: GameRoot = await _menu()
	await SavesList.save(r)
	var before := session.kernel.state
	SavesList.choose(r)
	await wait_process_frames(2)
	assert_ne(session.kernel.state, before)


func test_opening_the_list_takes_another_rows_asking_back() -> void:
	var r: GameRoot = await _menu()
	var plain := _label(r, "Restart")
	_press(r, "Restart")
	_press(r, "LoadGame")
	assert_eq(_label(r, "Restart"), plain)
	assert_eq(_status(r), "")


func test_a_load_that_fails_says_why_and_keeps_the_reign() -> void:
	var r: GameRoot = await _menu()
	await _save_and_play_on(r)
	var played := session.kernel.state.day
	SavesList.choose(r)
	FileAccess.open(session.saves.heads()[0].path, FileAccess.WRITE).store_string("not a save")   # after the list was drawn
	SavesList.rows(r)[0].get_node("%Yes").pressed.emit()
	await wait_process_frames(2)
	assert_eq(session.kernel.state.day, played)
	assert_true(r.pause_menu().visible)
	assert_eq(_status(r), Words.text(session.kernel.names, CampaignMessages.message(Kernel.Result.DAMAGED_SAVE, "")))


func test_the_windows_close_shuts_the_list_and_asks() -> void:
	var r: GameRoot = await _menu()
	_press(r, "LoadGame")
	_close_window(r)
	assert_false(r.saves_page().visible)
	assert_true((r.pause_menu().get_node("Panel") as Control).is_visible_in_tree(), "the question must be seen")
	assert_eq(__quits, 0)


func test_r_ends_no_reign() -> void:
	var r: GameRoot = await _menu()
	r.toggle_pause_menu()
	var key := InputEventKey.new()
	key.keycode = KEY_R
	key.physical_keycode = KEY_R
	key.unicode = 114
	key.pressed = true
	get_viewport().push_input(key)
	await wait_process_frames(2)
	assert_eq(r.state, GameShell.State.COURT)
	assert_not_null(session.kernel.state)
