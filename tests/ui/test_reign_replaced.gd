extends "res://tests/ui/battle_window_test.gd"
## Another reign takes the place of the one that is played (GameShell.put_reign_away): no window of the
## old one stands over it, whichever were open, and none holds its clock.


func before_each() -> void:
	super()
	LookTables.numbers["map3d_default"] = 0.0   # one test alone needs the map open


## What lies beside the map on every screen of a reign: all that may stand once a save is loaded.
func __beside(root: GameRoot) -> Array[Node]:
	return [root.bottom_bar(), root.news_ticker(), root.battles.strip]


func __standing(root: GameRoot) -> Array:
	return root._overlays_in_order().filter(func(o: Node) -> bool:
		return o != null and not o in __beside(root) and (o as CanvasItem).visible).map(func(o: Node) -> String: return String(o.name))


## A root on the court, the reign saved while nothing is open.
func __saved_court() -> GameRoot:
	var root: GameRoot = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(root)
	await wait_process_frames(2)
	root.set_process(false)
	root._switch_to(GameShell.State.COURT)
	await wait_process_frames(2)
	__save()
	return root


## Saves a reign that is under way: its title card is behind it, so a load brings none.
func __save() -> void:
	session.run(&"mark_card_seen", ["title"])
	assert_true(session.run(&"save_campaign", [session.save_path, 1]))


func __load(root: GameRoot) -> void:
	session.menu_requested.emit()
	var row := root.pause_menu().get_node("Panel/Col/LoadGame") as Button
	if session.kernel.unsaved:
		row.pressed.emit()   # an unsaved reign: the first press only asks
	row.pressed.emit()
	await wait_process_frames(3)


## LAWS and THE BOOKS, which are made when they are first asked for.
func __make_pages(root: GameRoot) -> void:
	assert_false(root.laws_screen().visible or root.books_screen().visible, "made, not opened")


## Every overlay the shell knows, those made on first use too, so a window added later is asked as well.
func test_no_overlay_of_the_old_reign_stands_over_a_loaded_one() -> void:
	var root := await __saved_court()
	root.tools.toggle_war_room()
	__make_pages(root)
	root.ledger_screen().open()
	root.battles.open_prisoners()
	root.battles.open_result_of_the_day(-1)
	root.battles.open_character_record(session.kernel.state.characters.keys()[0])
	root.open_recruitment()
	root.open_graphics_page()
	session.clock.hold("parley_result")
	for o: Node in root._overlays_in_order():
		if o != null:
			(o as CanvasItem).visible = true
	await __load(root)
	assert_eq(__standing(root), [], "nothing of the old reign is left")
	assert_false(session.clock.held, "and nothing holds the new one's clock")
	assert_true(session.clock.set_speed(1), "time runs")


## Every window that the shell holds is one of its overlays in order: one that is not is asked by no load.
func test_every_window_of_the_shell_is_an_overlay_in_order() -> void:
	var root := await __saved_court()
	root.war_room_screen()
	__make_pages(root)
	root.battles.open_prisoners()
	root.battles.open_reports()
	root.battles.open_character_record(session.kernel.state.characters.keys()[0])
	root.open_recruitment()
	root.open_graphics_page()
	var known: Array[Node] = [root.current_screen, root.fps_counter()]
	known.append_array(root._overlays_in_order())
	var others := root.get_children().filter(func(o: Node) -> bool: return o is CanvasItem and not o in known)
	assert_eq(others.map(func(o: Node) -> String: return String(o.name)), [], "give it its place in the order of the overlays")


## With the map open, as a player loads: the old reign's goes with it.
func test_a_parleys_result_goes_with_its_reign() -> void:
	LookTables.numbers["map3d_default"] = 1.0
	__save()
	var root: GameRoot = await _to_parley(1)
	var parley := _parley(root)
	for button: Button in parley.find_child("Options", true, false).find_children("*", "Button", true, false):
		button.pressed.emit()
		break
	await wait_until(func() -> bool: return (parley.find_child("GoOn", true, false) as Button).visible, 3.0)
	assert_true(parley.visible and session.clock.is_holding("parley_result"), "the result stands and holds the clock")
	await __load(root)
	assert_eq(__standing(root), [])
	assert_false(session.clock.held)


## A decision that waits in the loaded reign opens its own window again.
func test_a_loaded_reigns_own_parley_opens() -> void:
	var root: GameRoot = await _to_parley(1)
	assert_true(_parley(root).visible)
	__save()
	await __load(root)
	assert_eq(__standing(root), ["BattleParleyPanel"], "the loaded reign's question, and nothing else")
	assert_true(session.clock.is_holding("battle_decision"))


## The desk standing open sees the letters of its own reign only.
func test_a_load_under_the_open_desk_leaves_the_loaded_letters_uncounted_by_it() -> void:
	session.fixture(func(s: GameState) -> void:
		for i: int in 3:
			MissiveLog.add(session.kernel.data, s, Missive.new("scout", "credible", 3, MapTarget.point(Vector2(500, 300)), "A letter")))
	var unseen := MissiveLog.unseen(session.kernel.state)
	assert_gt(unseen, 0)
	var root := await __saved_court()
	root.tools.toggle_missives()
	assert_eq(root.bottom_bar().badge("MISSIVE"), 0, "the desk shown sees them all")
	await __load(root)
	assert_eq(MissiveLog.unseen(session.kernel.state), unseen, "the loaded reign's are unseen still")
	assert_eq(root.bottom_bar().badge("MISSIVE"), unseen, "and the bookmark counts them at once")


## The strip is empty in a loaded reign, so who waits is named again though the old one had named them.
func test_the_waiting_matter_is_named_after_each_load() -> void:
	session.fixture(func(s: GameState) -> Variant: return session.kernel.engine.events._fire("ev_01", s))
	var root := await __saved_court()
	for time: String in ["the first", "the second"]:
		await __load(root)
		assert_eq(root.news_ticker().history().size(), 1, "%s load names who waits" % time)
