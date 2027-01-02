extends SessionTest
## The WAR ROOM, LAWS, ECONOMY and THE BOOKS are made at launch only behind the loading wheel (GameShell.overlay_steps).
## A game whose overlays are made at once, as here, makes one when it is first opened: nothing that goes on
## around them makes one or misses it, and every way in finds the page as if it had always been there.

const SavesList := preload("res://tests/ui/saves_list.gd")
func _court() -> GameRoot:
	session.run(&"start_campaign", [42])
	clear_event()
	var root: GameRoot = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(root)
	await wait_process_frames(2)
	root._switch_to(GameShell.State.COURT)
	(root.current_screen as CourtScreen).enter_court(null)
	await wait_process_frames(2)
	return root


func __made(root: GameRoot) -> Array:
	return [root._war_room_screen, root._laws_screen, root._economy_screen, root._books_screen].filter(func(o: Node) -> bool: return o != null)


func __tab(root: GameRoot, tab: String) -> void:
	root.bottom_bar().button(tab).pressed.emit()


## The tools that step aside for each other, the letters, the days, a screen switch: none of them makes a page.
func test_a_game_that_opens_none_makes_none() -> void:
	var root := await _court()
	for tab: String in ["HEIGHTS", "HEIGHTS", "MANORS", "MANORS", "LEDGER", "LEDGER", "MISSIVE", "MISSIVE", "LEARNING", "LEARNING", "FAMILIES"]:
		__tab(root, tab)
	root.open_recruitment()
	root.tools.show_own_page()
	session.run(&"advance_day")
	await wait_process_frames(2)
	root.tools.leave_war_room(Callable())
	assert_false(root.tools.missive_board_shown() or root.tools.room_must_ask())
	root._switch_to(GameShell.State.CONVERSATION)
	root._switch_to(GameShell.State.COURT)
	await wait_process_frames(2)
	assert_eq(__made(root), [])
	assert_false(root.war_room_is_open() or root.books_are_open())


## Another reign, begun or loaded, over a game that never opened one; and each opens in the new reign.
func test_another_reign_begins_and_loads_with_none_made() -> void:
	var root := await _court()
	session.run(&"mark_card_seen", ["title"])
	assert_true(session.run(&"save_campaign", [save_path(), 1]))
	session.run(&"start_campaign", [7])
	root.put_reign_away()
	assert_eq(__made(root), [])
	session.menu_requested.emit()
	await SavesList.go_on_with(root)
	await wait_process_frames(3)
	assert_eq(__made(root), [], "a load makes none either")
	clear_event()
	__tab(root, "LAWS")
	assert_true(root.laws_screen().visible)
	assert_eq(root.laws_screen().row("tax_rate").chosen(), session.kernel.laws.decreed("tax_rate"), "it reads the reign that was loaded")
	__tab(root, "BOOKS")
	assert_true(root.books_screen().visible and not root.laws_screen().visible, "one steps aside for the other")
	__tab(root, "WAR ROOM")
	assert_true(root.war_room_is_open() and not root.books_are_open())
	root.put_reign_away()
	assert_false(root.war_room_is_open(), "its reign's end shuts it, made late or not")


## A name on a screen, a letter and a law's own link lead straight into a page nobody has opened.
func test_a_link_leads_straight_into_a_page_never_opened() -> void:
	var root := await _court()
	root.tools.open_law("tax_rate")
	assert_true(root.laws_screen().visible)
	assert_true(root.laws_screen().row("tax_rate").visible, "on the law's own page")
	session.book_requested.emit("law:tax_rate")
	assert_true(root.books_are_open() and root.laws_screen().visible, "THE BOOKS lie over what is open")
	assert_gt(root.books_screen().get_index(), root.laws_screen().get_index())
	root.books_screen().close()
	assert_true(root.laws_screen().visible, "which is there again")
	root.tools.open_siege("no_such_town")
	assert_true(root.war_room_is_open(), "a siege's letter opens the room")


## Made late, a page lies where it would have lain: under a report and the pause menu, which take Esc first.
func test_a_page_made_late_lies_in_its_place() -> void:
	var root := await _court()
	root.open_recruitment()
	root.recruitment_panel().close()
	for page: MapPage in [root.laws_screen(), root.economy_screen(), root.books_screen()]:
		assert_eq(page.above, [root.report_popup(), root.pause_menu(), root.recruitment_panel()] as Array[Control], page.name)
	root.war_room_screen()
	var stood := root._overlays_in_order().filter(func(o: Node) -> bool: return o != null)
	for i in range(1, stood.size()):
		assert_lt(stood[i - 1].get_index(), stood[i].get_index(), "%s under %s" % [stood[i - 1].name, stood[i].name])
