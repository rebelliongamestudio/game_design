extends SessionTest
## THE BOOKS over the map: BOOKS in the bottom bar opens and shuts it, the list is sifted by what is
## typed, a "see also" goes to its entry, and Esc closes it. Driven through real input.

const SuiteData := preload("res://tests/suite_data.gd")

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
	assert_string_contains((books.get_node("%Lines") as Label).text, "Against cavalry: defence +10%\n")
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
	var last: String = LookTables.all().book_entries[-1].code
	assert_false(list.get_global_rect().encloses(books.row(last).get_global_rect()))
	books.show_entry(last)
	await wait_process_frames(3)
	assert_true(list.get_global_rect().encloses(books.row(last).get_global_rect()), "the open entry stands in the list")
	assert_false((books.get_node("ListFade") as Control).visible, "nothing lies below the last")
	books.show_entry(LookTables.all().book_entries[0].code)
	await wait_process_frames(3)
	assert_true(list.get_global_rect().encloses(books.row(LookTables.all().book_entries[0].code).get_global_rect()))


func test_a_laws_name_opens_its_entry_over_the_laws() -> void:
	var r := await __court()
	var books := r.books_screen()
	await __click(r, r.bottom_bar().button("LAWS"))
	r.laws_screen().row("tariff_rate").choice().select(1)
	r.laws_screen().row("tariff_rate").choice().item_selected.emit(1)
	await wait_process_frames(2)   # the sheet tells what the value does
	var name_label := r.laws_screen().sheet().title()
	assert_string_contains(name_label.tooltip_text, "The tariff", "its tooltip says where it leads")
	await __click(r, name_label)
	assert_true(books.visible)
	assert_eq(books.open_entry(), "tariff")
	await __key(r, KEY_ESCAPE)
	assert_false(books.visible)
	assert_true(r.laws_screen().visible, "the laws are there again")
	assert_eq(r.laws_screen().row("tariff_rate").choice().selected, 1, "with the value chosen")
	await __click(r, name_label)
	await __click(r, r.bottom_bar().button("LAWS"))
	assert_false(books.visible)
	assert_true(r.laws_screen().visible, "the tab under the book brings its page back")
	await __click(r, name_label)
	await __click(r, r.bottom_bar().button("BOOKS"))
	assert_false(books.visible, "their own tab shuts THE BOOKS alone")
	assert_true(r.laws_screen().visible)


func test_a_name_with_no_entry_leads_nowhere() -> void:
	var r := await __court()
	await __click(r, r.bottom_bar().button("LAWS"))
	await __click(r, r.laws_screen().page_button("politics"))
	await __click(r, r.laws_screen().row("tolerance").get_node("%Label"))
	assert_eq(r.laws_screen().held(), "tolerance")
	var name_label := r.laws_screen().sheet().title()
	assert_eq(BookTerm.entry_of(name_label), "")
	assert_eq(name_label.tooltip_text, "")
	await __click(r, name_label)
	assert_false(r.books_screen().visible)


func test_a_cards_names_open_their_entries() -> void:
	var r := await __court()
	var card: MapDetailPanel = r.reign_screen().detail_panel()
	var regiment: Unit = Units.regiments_of(session.kernel.data, session.kernel.data.resolve_realm("player_realm"),
		session.kernel.state).filter(func(u: Unit) -> bool: return not u.is_naval)[0]
	card.show_target(MapTarget.regiment(regiment.regiment_code))
	await wait_process_frames(2)
	var row: Control = card.find_child("Field_army_morale", true, false)
	await __click(r, row.get_meta("field_label"))
	assert_eq(r.books_screen().open_entry(), "breaking")
	assert_true(r.books_screen().visible)
	assert_true(card.visible, "the card stays")
	r.books_screen().close()
	var cell: int = MapManors.manors_of_house(session.kernel.data, session.kernel.state,
		MapManors.crown(session.kernel.state), session.kernel.data.resolve_realm("player_realm"))[0]
	session.fixture(func(s: GameState) -> void: SuiteData.stand(s, cell, ["mill"]))
	card.show_target(MapTarget.manor(cell))
	await wait_process_frames(2)
	var slot: Control = card.find_child("Slot_mill", true, false)
	(card.find_child("CardScroll", true, false) as ScrollContainer).ensure_control_visible(slot)   # below the card's fold
	await wait_process_frames(2)
	await __click(r, slot)
	assert_eq(r.books_screen().open_entry(), "mill", "a building in its slot")
	r.books_screen().close()
	(card.find_child("CardScroll", true, false) as ScrollContainer).scroll_vertical = 0
	await wait_process_frames(2)
	await __click(r, (card.find_child("Row_manor_focus", true, false) as Control).get_child(1))
	assert_eq(r.books_screen().open_entry(), "chief_good")


## The folio's label that reads `text`, on the docked page or the held-up book.
func __folio_label(folio: WarFolioPanel, under: String, text: String) -> Label:
	for l: Label in folio.get_node(under).find_children("*", "Label", true, false):
		if l.text == text:
			return l
	return null


func test_the_folios_names_open_their_entries_over_the_war_room() -> void:
	var r := await __court()
	var books := r.books_screen()
	await __click(r, r.bottom_bar().button("WAR ROOM"))
	var folio: WarFolioPanel = r.war_room_screen().get_node("%Folio")
	r.war_room_screen().view().select(String(WarRoom.pieces(session.kernel.data, session.kernel.state)[0]["code"]))
	await wait_process_frames(3)
	await __click(r, __folio_label(folio, "%DockRows", "Morale"))
	assert_eq(books.open_entry(), "breaking")
	assert_true(books.visible)
	assert_false(folio.is_full(), "the click on the name is not one on the page")
	await __key(r, KEY_ESCAPE)
	assert_false(books.visible)
	assert_true(folio.visible, "Esc closed the book alone")
	assert_eq(BookTerm.entry_of(__folio_label(folio, "%DockRows", "Order")), "", "a name with no entry")
	folio.set_full(true)
	await wait_process_frames(3)
	await __click(r, __folio_label(folio, "%Right", "ARMS AND ARMOUR"))
	assert_eq(books.open_entry(), "armour")
	await __key(r, KEY_ESCAPE)
	assert_true(folio.is_full())
	var arm: Dictionary = WarFolio.arms_of(session.kernel.data, session.kernel.state, folio.code())[0]
	var named := __folio_label(folio, "%Right", Words.icon_label(session.kernel.names, String(arm["arm"])))
	assert_eq(BookTerm.entry_of(named), String(arm["arm"]))


func test_the_prisoner_windows_names_open_their_entry_over_it() -> void:
	var r := await __court()
	r.battles.open_prisoners()
	await wait_process_frames(2)
	var window := r.battles.prisoner_panel
	for name: String in ["%Title", "%MoneyLabel"]:
		await __click(r, window.get_node(name))
		assert_eq(r.books_screen().open_entry(), "ransom", name)
		assert_true(r.books_screen().visible)
		await __key(r, KEY_ESCAPE)
		assert_false(r.books_screen().visible)
		assert_true(window.visible, "Esc closed the book alone")
