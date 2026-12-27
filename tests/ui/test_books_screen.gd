extends SessionTest
## THE BOOKS over the map: BOOKS in the bottom bar opens and shuts it, the list is sifted by what is
## typed, a "see also" goes to its entry, and Esc closes it. Driven through real input.

var _gut_layer: CanvasLayer


## GUT's own window would take the clicks meant for the game, so it steps aside.
func before_each() -> void:
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer != null:
		_gut_layer.visible = false


func after_each() -> void:
	if _gut_layer != null:
		_gut_layer.visible = true


func __court() -> GameRoot:
	session.run(&"start_campaign", [44])
	session.run(&"next_tick")
	clear_event()
	var r: GameRoot = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(r)
	await wait_process_frames(2)
	r._switch_to(GameShell.State.COURT)
	r.current_screen.enter_court(null)
	await wait_process_frames(2)
	return r


func __click(r: GameRoot, c: Control) -> void:
	assert_true(c.is_visible_in_tree(), "%s is there to be clicked" % c.name)
	var at := c.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		r.get_viewport().push_input(e)
		await wait_process_frames(1)
	await wait_process_frames(1)


func __key(r: GameRoot, code: Key, letter := 0) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.unicode = letter if pressed else 0
		e.pressed = pressed
		r.get_viewport().push_input(e)
		await wait_process_frames(1)


func test_the_tab_opens_and_shuts_it() -> void:
	var r := await __court()
	var tab := r.bottom_bar().button("BOOKS")
	await __click(r, tab)
	assert_true(r.books_screen().visible)
	await __click(r, r.bottom_bar().button("LAWS"))
	assert_false(r.books_screen().visible, "one tool over the map at a time")
	assert_true(r.laws_screen().visible)
	await __click(r, tab)
	assert_true(r.books_screen().visible)
	assert_false(r.laws_screen().visible)
	await __click(r, tab)
	assert_false(r.books_screen().visible)


func test_an_entry_and_what_it_points_at() -> void:
	var r := await __court()
	var books := r.books_screen()
	await __click(r, r.bottom_bar().button("BOOKS"))
	await __click(r, books.row("infantry"))
	assert_eq(books.open_entry(), "infantry")
	assert_eq((books.get_node("%Title") as Label).text, "Infantry")
	assert_string_contains((books.get_node("%Lines") as Label).text, "Against cavalry: attack +20%, defence +30%\n")
	assert_true((books.get_node("%Picture") as TextureRect).visible, "it wears the arm's painting")
	assert_false((books.get_node("%History") as Control).visible)
	await __click(r, books.get_node("%Links").get_child(0))
	assert_eq(books.open_entry(), "cavalry")
	assert_true(books.row("cavalry").button_pressed, "the list shows where the reader is")
	assert_false(books.row("infantry").button_pressed, "and nowhere else")
	assert_false((books.get_node("%Quotation") as Control).visible, "nobody wrote of it")
	await __key(r, KEY_ESCAPE)
	assert_false(books.visible)
	assert_false(r.pause_menu() != null and r.pause_menu().visible, "Esc closed the book alone")


func test_typing_sifts_the_list() -> void:
	var r := await __court()
	var books := r.books_screen()
	await __click(r, r.bottom_bar().button("BOOKS"))
	await __click(r, books.get_node("%Find"))
	for letter in "mill":
		await __key(r, OS.find_keycode_from_string(letter.to_upper()), letter.unicode_at(0))
	assert_eq((books.get_node("%Find") as LineEdit).text, "mill")
	assert_true(books.row("mill").visible)
	assert_false(books.row("infantry").visible)
	await __key(r, KEY_ENTER)
	assert_eq(books.open_entry(), "mill")
	(books.get_node("%Find") as LineEdit).text = "zzz"
	(books.get_node("%Find") as LineEdit).text_changed.emit("zzz")
	assert_true((books.get_node("%Nothing") as Control).visible)


## The list is longer than the window: it says that it goes on, and it follows a link to a far entry.
func test_the_list_goes_to_the_open_entry() -> void:
	var r := await __court()
	var books := r.books_screen()
	await __click(r, r.bottom_bar().button("BOOKS"))
	assert_true((books.get_node("ListFade") as Control).visible, "more of the list lies below")
	var list: ScrollContainer = books.get_node("%ListScroll")
	assert_eq(list.scroll_vertical, 0, "opened at its head")
	var last: String = session.kernel.data.book_entries[-1].code
	assert_false(list.get_global_rect().encloses(books.row(last).get_global_rect()))
	books.show_entry(last)
	await wait_process_frames(3)
	assert_true(list.get_global_rect().encloses(books.row(last).get_global_rect()), "the open entry stands in the list")
	assert_false((books.get_node("ListFade") as Control).visible, "nothing lies below the last")
	books.show_entry(session.kernel.data.book_entries[0].code)
	await wait_process_frames(3)
	assert_true(list.get_global_rect().encloses(books.row(session.kernel.data.book_entries[0].code).get_global_rect()))
