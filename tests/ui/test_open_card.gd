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
	__order("TOWN_WALL").pressed.emit()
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


# --- Much gold at once --------------------------------------------------------------

## The realm's page with 20,000 gold in the treasury, and what the news bar was told since.
func __realms_page() -> Array:
	session.fixture(func(s: GameState) -> void: s.metrics["treasury"] = 20000.0)
	panel.show_realm(session.kernel.data.resolve_realm("player_realm"))
	var news: Array = []
	session.news_published.connect(func(said: Dictionary) -> void: news.append(Words.text(session.kernel.data, __state(), said)))
	return news


func test_much_gold_goes_by_a_second_press_with_its_price_said() -> void:
	var news := __realms_page()
	__order("ROYAL_RELIEF").pressed.emit()
	await wait_process_frames(2)
	assert_eq(float(__state().metrics["treasury"]), 20000.0, "nothing is paid yet")
	assert_string_starts_with(__order("ROYAL_RELIEF").text, "Press again: ")
	assert_eq((panel.actions_box().get_node("PriceNote") as Label).text, "It takes 3,000 gold from the treasury and leaves 17,000.")
	session.fixture(func(s: GameState) -> void: s.characters.values()[0].flags.append("elsewhere"))
	await wait_process_frames(2)
	assert_string_starts_with(__order("ROYAL_RELIEF").text, "Press again: ", "a day does not make him start again")
	__order("ROYAL_RELIEF").pressed.emit()
	await wait_process_frames(2)
	assert_eq(float(__state().metrics["treasury"]), 17000.0)
	assert_true(__order("ROYAL_RELIEF").disabled)
	assert_null(panel.actions_box().get_node_or_null("PriceNote"))
	assert_eq(news, ["The almoners go out with the treasury's gold, and in the villages they say your name."])


## A manor whose work is settled is not turned by one click: what is lost is said first.
func test_settled_work_is_thrown_away_only_by_a_second_press() -> void:
	session.fixture(func(s: GameState) -> void: s.metrics["lord_gold"] = 900.0)   # less than what asks by itself
	var cell := ManorBuildings.first_site(session.kernel.data, __state(), "mill")
	var working := ManorFocus.focus_of(session.kernel.data, __state(), cell)
	panel.show_manor(cell)
	var says := __order("MANOR_FOCUS_stone").text
	assert_string_contains(says, "Goods a month: ")
	__order("MANOR_FOCUS_stone").pressed.emit()
	await wait_process_frames(2)
	assert_eq(ManorFocus.focus_of(session.kernel.data, __state(), cell), working, "nothing is turned yet")
	assert_eq(float(__state().metrics["lord_gold"]), 900.0)
	assert_string_starts_with(__order("MANOR_FOCUS_stone").text, "Press again: ")
	assert_string_starts_with((panel.actions_box().get_node("PriceNote") as Label).text, "This throws away the settled work")
	__order("MANOR_FOCUS_stone").pressed.emit()
	await wait_process_frames(2)
	assert_eq(ManorFocus.focus_of(session.kernel.data, __state(), cell), "stone")
	__order("MANOR_FOCUS_" + working).pressed.emit()
	await wait_process_frames(2)
	assert_eq(ManorFocus.focus_of(session.kernel.data, __state(), cell), working, "a quarry that yields nothing yet is given up at once")


## What it may build stands above the facts, where the card opens.
func test_the_buildings_stand_at_the_head_of_a_manors_card() -> void:
	panel.show_manor(ManorBuildings.first_site(session.kernel.data, __state(), "mill"))
	await wait_process_frames(2)
	assert_lt(panel.card_slots.button.global_position.y, panel.card_stats.cells["manor_people"].global_position.y)


func test_another_order_or_another_card_forgets_the_first_press() -> void:
	session.fixture(func(s: GameState) -> void: s.metrics["lord_gold"] = 8000.0)
	__realms_page()
	__order("ROYAL_RELIEF").pressed.emit()
	await wait_process_frames(2)
	__order("TREASURY_GIFT").pressed.emit()
	await wait_process_frames(2)
	assert_false(__order("ROYAL_RELIEF").text.begins_with("Press again"))
	panel.show_target(MapTarget.king())
	__realms_page()
	assert_false(panel.actions_box().get_children().any(func(b: Node) -> bool: return String(b.get("text")).begins_with("Press again")))


func test_an_order_that_takes_little_goes_at_once() -> void:
	panel.show_province(MapManors.home_province(session.kernel.data, __state()))
	var goods := float(__state().metrics["lord_civil"])
	__order("MANOR_BUILD_granary").pressed.emit()
	await wait_process_frames(2)
	assert_eq(float(__state().metrics["lord_civil"]), goods - 100.0)


func __mouse(down: bool) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = down
	press.position = Vector2(-50, -50)
	Input.parse_input_event(press)
	Input.flush_buffered_events()


## Another card opens at its head, however far down the last one was read; the card that stands stays
## where the player had it.
func test_another_card_opens_at_its_head() -> void:
	var data := session.kernel.data
	var town := data.capital_of(data.resolve_realm("player_realm")).code
	var scroll := panel.find_child("CardScroll", true, false) as ScrollContainer
	panel.size = Vector2(280, 300)
	for next: Callable in [func() -> void: panel.show_target(MapTarget.burg(town)),
			func() -> void: panel.show_card(MapCards.burg_card(data, __state(), town)),
			func() -> void: panel.show_realm(data.resolve_realm("player_realm"))]:
		panel.show_province(MapManors.home_province(data, __state()))
		await wait_process_frames(2)
		scroll.scroll_vertical = 60
		panel.show_province(MapManors.home_province(data, __state()))
		await wait_process_frames(2)
		assert_eq(scroll.scroll_vertical, 60, "the same card again")
		next.call()
		await wait_process_frames(2)
		assert_eq(scroll.scroll_vertical, 0, panel.title_label().text)


# --- An order the treasury cannot pay ------------------------------------------------

## A treasury under nothing and a king with gold of his own: the card says so and leads to the page where he gives it.
func test_a_card_leads_to_his_own_gold_when_it_would_pay() -> void:
	var town := __open_town()
	session.fixture(func(s: GameState) -> void:
		s.metrics["treasury"] = -51.0
		s.metrics["lord_gold"] = 12145.0)
	var asked: Array[int] = [0]
	session.own_page_requested.connect(func() -> void: asked[0] += 1)
	panel.show_target(MapTarget.burg(town))
	assert_true(__order("TOWN_WALL").disabled)
	assert_string_contains(__order("TOWN_WALL").tooltip_text, "Your own purse holds 12,145 gold")
	__order("GiveOwnGold").pressed.emit()
	assert_eq(asked[0], 1)
	session.fixture(func(s: GameState) -> void: s.metrics["lord_gold"] = 10.0)
	panel.show_target(MapTarget.burg(town))
	assert_null(__order("GiveOwnGold"), "ten gold would not do")
	assert_false(__order("TOWN_WALL").tooltip_text.contains("Your own purse"))
	session.fixture(func(s: GameState) -> void: s.metrics["lord_gold"] = 12145.0)
	panel.show_realm(session.kernel.data.resolve_realm("player_realm"))
	assert_not_null(__order("TREASURY_GIFT"))
	assert_null(__order("GiveOwnGold"), "the page itself needs no way to it")
