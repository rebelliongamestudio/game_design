extends SessionTest
## An open card (MapDetailPanel) says what is so now: what the king has just ordered from it, and what
## a day has changed. It is read again as the state moves, and drawn only when it says anything new.

var panel: MapDetailPanel


func before_each() -> void:
	session.run(&"start_campaign", [42])
	clear_event()
	panel = MapDetailPanel.create()
	add_child_autofree(panel)
	await wait_process_frames(1)


func __state() -> GameState:
	return session.kernel.state


## The value of the card's row `code`, "" without one.
func __value(code: String) -> String:
	var row := panel.fields().get_node_or_null("Field_" + code)
	return String(row.get_child(1).get("text")) if row != null else ""


func __order(code: String) -> Button:
	for b: Node in panel.actions_box().get_children():
		if b.name.begins_with(code):
			return b
	return null


## A town of the crown's that has no wall and could have one, with the gold for it.
func __open_town() -> String:
	session.fixture(func(s: GameState) -> void: s.metrics["treasury"] = 20000.0)
	return TownStores.realm_towns(session.kernel.data, __state()).filter(func(town: String) -> bool:
		return TownWalls.works_of(session.kernel.data, __state(), town) == "town")[0]


func test_a_wall_paid_for_is_on_the_card_at_once() -> void:
	var town := __open_town()
	panel.show_target(MapTarget.burg(town))
	var wall := __order("TOWN_WALL")
	assert_not_null(wall)
	var gold := float(__state().metrics["treasury"])
	wall.pressed.emit()
	await wait_process_frames(2)
	assert_lt(float(__state().metrics["treasury"]), gold)
	assert_null(__order("TOWN_WALL"), "it is not offered a second time")
	assert_string_contains(__value("wall"), "90")
	session.run(&"advance_day")
	await wait_process_frames(2)
	assert_string_contains(__value("wall"), "89", "and the days go down on the open card")


func test_the_kings_card_follows_him() -> void:
	panel.show_target(MapTarget.king())
	var says := func() -> Array: return panel.rows().get_children().map(func(l: Label) -> String: return l.text)
	var stood: Array = says.call()
	session.fixture(func(s: GameState) -> void: s.king_state.travel_state = King.TRAVELLING)
	await wait_process_frames(2)
	assert_ne(says.call(), stood)
	assert_eq(says.call()[0], Words.say(session.kernel.data, __state(), "card.king.travel." + King.TRAVELLING))


func test_a_card_that_says_nothing_new_is_not_drawn_again() -> void:
	panel.show_target(MapTarget.landmark(int(session.kernel.data.cells.keys()[0])))
	var line := panel.rows().get_child(0)
	session.fixture(func(s: GameState) -> void: s.metrics["prestige"] = 1.0)
	await wait_process_frames(2)
	assert_eq(panel.rows().get_child(0), line)


func test_what_is_there_no_more_closes_its_card() -> void:
	var data := session.kernel.data
	var town := data.burgs[data.kingdoms[data.resolve_realm("neighbor_realm")].capital_burg]
	var spy: int = session.fixture(func(s: GameState) -> int: return CourierSystem.dispatch_spy(data, s, town.at).id)
	panel.show_target(MapTarget.courier(spy))
	assert_true(panel.has_content())
	watch_signals(panel)
	session.fixture(func(s: GameState) -> void: s.couriers.clear())
	await wait_process_frames(2)
	assert_false(panel.has_content())
	assert_signal_emitted(panel, "closed", "the map lets go of him")


## A new card would take the button from under the pointer, and the press with it.
func test_a_card_stands_while_a_button_is_held_down() -> void:
	panel.show_target(MapTarget.king())
	var line := panel.rows().get_child(0)
	__mouse(true)
	session.fixture(func(s: GameState) -> void: s.king_state.travel_state = King.TRAVELLING)
	await wait_process_frames(3)
	assert_eq(panel.rows().get_child(0), line)
	__mouse(false)
	await wait_process_frames(3)
	assert_ne((panel.rows().get_child(0) as Label), line, "read again as it is let go")


func test_the_place_in_the_card_and_the_building_chosen_stay() -> void:
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.size = Vector2(ScreenLayout.LEFT_WIDTH, 300)
	var cell := int(MapManors.manors_of_house(session.kernel.data, __state(), MapManors.crown(__state()),
		session.kernel.data.resolve_realm("player_realm"))[0])
	panel.show_manor(cell)
	await wait_process_frames(3)
	var ready := range(panel.card_slots.menu.item_count).filter(func(i: int) -> bool: return not panel.card_slots.menu.is_item_disabled(i))
	var building := String(panel.card_slots.menu_codes()[ready.back()])
	assert_true(panel.card_slots.select(building))
	var scroll: ScrollContainer = panel.find_child("CardScroll", true, false)
	scroll.scroll_vertical = 60
	var first := panel.actions_box().get_child(0)
	session.fixture(func(s: GameState) -> void: s.characters.values()[0].flags.append("elsewhere"))
	await wait_process_frames(4)
	assert_ne(panel.actions_box().get_child(0), first, "drawn again")
	assert_eq(scroll.scroll_vertical, 60)
	assert_eq(panel.card_slots.chosen(), building)


func test_a_refusal_outlives_a_day() -> void:
	var town := __open_town()
	panel.show_target(MapTarget.burg(town))
	var wall := __order("TOWN_WALL")
	__mouse(true)   # the card stands, so its button is still there when the gold is gone
	session.fixture(func(s: GameState) -> void: s.metrics["treasury"] = 0.0)
	wall.pressed.emit()
	__mouse(false)
	await wait_process_frames(3)
	var said := panel.hint_label().text
	assert_ne(said, "")
	session.fixture(func(s: GameState) -> void: s.metrics["treasury"] = 1.0)
	session.run(&"advance_day")
	await wait_process_frames(3)
	assert_eq(panel.hint_label().text, said)
	assert_true(panel.hint_label().visible)


func __mouse(down: bool) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = down
	press.position = Vector2(-50, -50)
	Input.parse_input_event(press)
	Input.flush_buffered_events()
