extends "res://tests/ui/battle_window_test.gd"
## Escape, pressed as the player presses it, gives up what he is doing on the map one thing at a time and
## opens the pause menu only once there is nothing left. The order menus are shut all the while: a menu
## that hears its own keys only would never hear this one.


func __court() -> GameRoot:
	var root: GameRoot = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(root)
	await wait_process_frames(2)
	root.set_process(false)
	root.force_map3d_scene(true)
	root._switch_to(GameShell.State.COURT)
	await wait_process_frames(2)
	assert_true(root.reign_screen().map3d_view().is_loaded(), "the fixture world loads")
	return root


func __escape() -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.physical_keycode = KEY_ESCAPE
		key.pressed = down
		get_viewport().push_input(key)
	await wait_process_frames(1)


func test_several_chosen_regiments_are_let_go_before_the_menu_opens() -> void:
	var root := await __court()
	var view := root.reign_screen().map3d_view()
	view.select_armies(Play.land_regiments(session.kernel.data, 400).slice(0, 2))
	assert_eq(view.selected_armies().size(), 2)
	await __escape()
	assert_eq(view.selected_armies(), [], "the choice is let go")
	assert_false(root.pause_menu().visible, "and the menu stays shut")
	await __escape()
	assert_true(root.pause_menu().visible, "nothing is left to give up")


func test_a_window_over_the_map_keeps_escape_from_it() -> void:
	var root := await __court()
	var view := root.reign_screen().map3d_view()
	view.select_armies(Play.land_regiments(session.kernel.data, 400).slice(0, 2))
	root.toggle_pause_menu()
	await __escape()
	assert_false(root.pause_menu().visible, "Escape shuts the menu")
	assert_eq(view.selected_armies().size(), 2, "and leaves the map alone")


func test_an_aimed_order_goes_before_the_choice() -> void:
	var root := await __court()
	var view := root.reign_screen().map3d_view()
	var orders := root.reign_screen().army_orders()
	var code := String(Play.land_regiments(session.kernel.data, 400)[0])
	view.select_armies([code])
	orders._set_aim(code)
	await __escape()
	assert_eq(orders.aiming(), "", "the march is given up")
	assert_eq(view.selected_armies(), [code], "its regiment is still chosen")
	assert_false(root.pause_menu().visible)


func test_the_kings_aimed_order_is_given_up() -> void:
	var root := await __court()
	root.day.refresh_king_map()
	var king := root.reign_screen().king_orders
	assert_not_null(king)
	king._mode = "move"
	await __escape()
	assert_eq(king._mode, "")
	assert_false(root.pause_menu().visible)


## Every page that a bookmark opens goes on Escape, and only then does the menu open.
func test_a_bookmarks_page_goes_before_the_menu() -> void:
	var root := await __court()
	for tab: String in ["CHRONICLE", "FAMILIES", "RELIGION", "LAWS", "LEARNING", "BOOKS", "MISSIVE"]:
		root._on_bottom_tab(tab)
		assert_true(root.is_under_window(), tab + " opens")
		await __escape()
		assert_false(root.is_under_window(), tab + " is shut")
		assert_false(root.pause_menu().visible, "and the menu stays shut after " + tab)


## A letter that opened by itself is sealed, one over the board before the board.
func test_a_letter_that_opened_by_itself_is_sealed_first() -> void:
	var root := await __court()
	root._on_bottom_tab("MISSIVE")
	var letter := Missive.new("spy", "truth", session.kernel.state.absolute_day(), null, Msg.legacy("A report"), [] as Array[Missive.Fact])
	root.report_popup().open(letter)
	root.raise_overlays()
	await __escape()
	assert_false(root.report_popup().visible)
	assert_true(root.missive_screen().visible, "the board under it stands")
	await __escape()
	assert_false(root.missive_screen().visible)
	assert_false(root.pause_menu().visible)


func test_a_persons_page_goes_before_the_menu() -> void:
	var root := await __court()
	root.battles.open_character_record(String(session.kernel.state.council["marshal"]))
	await __escape()
	assert_false(root.battles.dossier.visible)
	root.battles.open_prisoners()
	await __escape()
	assert_false(root.battles.prisoner_panel.visible)
	assert_false(root.pause_menu().visible)
