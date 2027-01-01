extends SessionTest
## DEV MODE on the screens (#1696): what is open is drawn again as the switch turns, the truth stands
## beside what the king was told, and with the switch off there is no trace of it. What it says: test_dev_truth.gd.

const PARTY := "half_brother"
const EDGAR := "char_lord_edgar"
const QUEEN := "char_queen"
const STORY := preload("res://scenes/panels/chronicle_story.tscn")


func before_each() -> void:
	super()
	DevMode.on = false
	session.run(&"start_campaign", [44])
	session.fixture(func(s: GameState) -> void:
		FactionSystem.found(session.kernel.data, s, PARTY, "obstruction", 75, [EDGAR, "?" + QUEEN])
		Faction.edit_of(s, PARTY).told = "petition")


func after_each() -> void:
	DevMode.on = false
	super()


func __switch(on: bool) -> void:
	DevMode.on = on
	session.redraw()
	await wait_process_frames(1)


func __words_in(node: Node) -> String:
	return "\n".join(node.find_children("*", "", true, false).filter(func(c: Node) -> bool:
		return (c is Label or c is Button) and (c as Control).is_visible_in_tree()).map(func(c: Node) -> String: return String(c.get("text"))))


func test_an_open_page_follows_the_switch() -> void:
	var p := MapDetailPanel.create()
	add_child_autofree(p)
	await wait_process_frames(1)
	p.show_faction(PARTY)
	await wait_process_frames(1)
	var before := __words_in(p)
	await __switch(true)
	var lifted := __words_in(p)
	assert_string_contains(lifted, "Open Obstruction")
	assert_string_contains(lifted, "[unknown to you]")
	assert_true(lifted.to_lower().contains("in truth (dev mode)"), "under a heading of its own")
	await __switch(false)
	assert_eq(__words_in(p), before)


func test_the_dossier_says_what_a_person_keeps_to_himself() -> void:
	var c: ConversationScene = load("res://scenes/screens/conversation.tscn").instantiate()
	add_child_autofree(c)
	c.start([ConversationBeats.OfSummary.new()], TickReport.new())
	await wait_process_frames(2)
	c.dossier.show_speaker(QUEEN, "x")
	assert_eq(c.get_node("%TiesFactions").get_child_count(), 0)
	DevMode.on = true
	c.dossier.show_speaker(QUEEN, "x")
	var box := c.get_node("%TiesFactions")
	assert_string_contains((box.get_child(0) as Label).text, "loyalty")
	assert_string_contains((box.get_child(1) as Button).text, "The Duke's party")


func test_a_storys_column_has_the_truth_in_it_only_then() -> void:
	var column := STORY.instantiate() as ChronicleStory
	add_child_autofree(column)
	var data := session.kernel.data
	var s := session.kernel.state
	assert_eq(Chronicle._stories(data, s).filter(func(one: Chronicle.Story) -> bool: return one.arc == PARTY).size(), 0)
	DevMode.on = true
	var story: Chronicle.Story = Chronicle._stories(data, s).filter(func(one: Chronicle.Story) -> bool: return one.arc == PARTY)[0]
	column.fill(session.kernel.names, story)
	assert_string_contains(__words_in(column), "Not opened yet")
	assert_string_contains(__words_in(column), "Open Obstruction")
	assert_false((column.get_node("%Since") as Label).visible)
	story.truth.clear()
	column.fill(session.kernel.names, story)
	assert_false((column.get_node("%Truth") as Label).visible)


func __game() -> GameRoot:
	var game: GameRoot = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(game)
	await wait_process_frames(2)
	game._switch_to(GameShell.State.COURT)
	(game.current_screen as CourtScreen).enter_court(null)
	await wait_process_frames(2)
	return game


func test_the_panel_stands_beside_the_pause_menu_only_then() -> void:
	var game := await __game()
	var was := game.settings().dev_mode()
	game.settings().set_dev_mode(false)
	game.toggle_pause_menu()
	assert_false(game.dev_tools().is_visible_in_tree())
	game.settings().set_dev_mode(true)
	assert_true(game.dev_tools().is_visible_in_tree(), "as the switch turns")
	game.open_graphics_page()
	assert_false(game.dev_tools().is_visible_in_tree(), "not over the graphics page")
	game.settings().set_dev_mode(was)


func test_its_buttons_give_gold_run_on_and_open_an_event() -> void:
	session.run(&"next_tick")
	var game := await __game()
	var was := game.settings().dev_mode()
	game.settings().set_dev_mode(true)
	game.toggle_pause_menu()
	var tools := game.dev_tools()
	var held := session.kernel.state.realm.treasury
	(tools.get_node("%Give") as Button).pressed.emit()
	await wait_process_frames(3)
	assert_eq(session.kernel.state.realm.treasury, held + (tools.get_node("%Gold") as SpinBox).value)
	assert_string_contains((tools.get_node("%Said") as Label).text, "The treasury now holds")
	var month := session.kernel.state.tick
	session.pump_on_send = false   # a month a frame, as in the game
	(tools.get_node("%Month") as OptionButton).select(1)
	(tools.get_node("%Run") as Button).pressed.emit()
	assert_true((tools.get_node("%Give") as Button).disabled, "one thing at a time")
	await wait_until(func() -> bool: return not tools.is_running(), 60)
	session.pump_on_send = true
	assert_eq(session.kernel.state.tick, month + 2)
	assert_eq((tools.get_node("%Month") as OptionButton).get_item_id(0), month + 3, "the months ahead")
	var events := tools.get_node("%Event") as OptionButton
	assert_eq(events.item_count, session.kernel.data.events_by_id.size())
	(tools.get_node("%Open") as Button).pressed.emit()
	await wait_process_frames(6)
	assert_eq(PendingEvent.id_of(session.kernel.state.court.pending_event), events.get_item_metadata(0))
	assert_false(game.pause_menu().visible)
	assert_true(game.current_screen is ConversationScene, "it is heard at once")
	game.settings().set_dev_mode(was)


## The panel of numbers (#2352): the search narrows the list, a number written and set is the reign's, one that is refused
## is said, and with the switch off neither panel stands.
func test_a_number_is_found_written_and_set() -> void:
	session.run(&"next_tick")
	var r := await __game()
	var was := r.settings().dev_mode()
	r.settings().set_dev_mode(true)
	r.toggle_pause_menu()
	await wait_process_frames(1)
	var panel := r.dev_numbers()
	assert_true(panel.is_visible_in_tree())
	assert_eq(panel.get_node("%Rows").get_child_count(), 12, "the player's realm stands first")
	var row: DevNumberRow = panel.get_node("%Rows").get_child(0)
	(row.get_node("%Value") as SpinBox).get_line_edit().text = "4321"
	(row.get_node("%Set") as Button).pressed.emit()
	await wait_process_frames(2)
	assert_eq(int(session.kernel.state.realm.treasury), 4321, "what is still being typed counts")

	var kind: OptionButton = panel.get_node("%Kind")
	var subject: OptionButton = panel.get_node("%Subject")
	kind.select(DevNumbers.KINDS.find(DevNumbers.PERSON))
	kind.item_selected.emit(kind.selected)
	var all := subject.item_count
	var find: LineEdit = panel.get_node("%Find")
	find.text = QUEEN
	find.text_changed.emit(QUEEN)
	assert_between(subject.item_count, 1, all - 1)
	for i in subject.item_count:
		assert_string_contains(String(subject.get_item_metadata(i)), QUEEN)
	find.text = "nobody at all"
	find.text_changed.emit(find.text)
	assert_eq([subject.item_count, panel.get_node("%Rows").get_child_count()], [0, 0])

	kind.select(DevNumbers.KINDS.find(DevNumbers.LAW))
	kind.item_selected.emit(kind.selected)
	assert_eq(subject.item_count, session.kernel.data.laws.size(), "the search begins anew")
	row = panel.get_node("%Rows").get_child(0)
	var choice: OptionButton = row.get_node("%Choice")
	choice.select(7)
	(row.get_node("%Set") as Button).pressed.emit()
	await wait_process_frames(2)
	assert_eq(LawSystem.decreed(session.kernel.data, session.kernel.state, "tax_rate"), "8")

	row.asked.emit("metrics.unrest", 500.0)
	await wait_process_frames(2)
	assert_string_contains((panel.get_node("%Said") as Label).text, "Between 0 and 100")
	r.settings().set_dev_mode(false)
	assert_false(panel.is_visible_in_tree(), "as the switch turns")
	r.settings().set_dev_mode(was)


## Every word of a row is drawn: nothing trimmed, and the lines it shows have room for all of it.
func __reads_whole(label: Label) -> bool:
	var needed := label.get_theme_font(&"font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		label.get_theme_font_size(&"font_size")).x
	return label.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING \
		and label.get_visible_line_count() == label.get_line_count() \
		and needed <= label.size.x * label.get_visible_line_count()


## A province's market in DEV MODE's panel, in either language: every row reads whole at the panel's width, each of the
## market's four begins with its pool and the stocks name their unit, and the mouse reaches a label's tooltip.
func test_a_market_s_rows_read_whole_in_both_languages() -> void:
	session.run(&"next_tick")
	var game := await __game()
	var was := game.settings().dev_mode()
	var language := TranslationServer.get_locale()
	game.settings().set_dev_mode(true)
	game.toggle_pause_menu()
	var panel := game.dev_numbers()
	var width := panel.size.x
	var kind: OptionButton = panel.get_node("%Kind")
	var subject: OptionButton = panel.get_node("%Subject")
	var code: String = session.kernel.state.market.provinces.keys()[0]
	for locale: String in ["en", "zh"]:
		TranslationServer.set_locale(locale)
		panel.refresh()
		kind.select(DevNumbers.KINDS.find(DevNumbers.PROVINCE))
		kind.item_selected.emit(kind.selected)
		for i in subject.item_count:
			if subject.get_item_metadata(i) == code:
				subject.select(i)
		subject.item_selected.emit(subject.selected)
		await wait_process_frames(3)
		var rows := panel.get_node("%Rows").get_children()
		assert_eq(rows.size(), 7, "the province's people and its market")
		assert_eq(panel.size.x, width, "the panel is no wider for them")
		for row: DevNumberRow in rows:
			var label: Label = row.get_node("%Label")
			var said := "%s: %s" % [locale, label.text]
			assert_true(__reads_whole(label), said)
			assert_eq(label.mouse_filter, Control.MOUSE_FILTER_PASS, said)
			assert_eq(label.tooltip_text, label.text, said)
			if label.get_line_count() == 1:   # as high as its tallest part asks, no more
				var box := (row.get_node("%Value") as Control).get_combined_minimum_size().y
				var button := (row.get_node("%Set") as Control).get_combined_minimum_size().y
				assert_eq(row.size.y, maxf(maxf(box, button), label.get_line_height()), said)
		for i in 4:
			var pool: String = GoodWorth.POOLS[i % 2]
			var label := (rows[2 + i] as DevNumberRow).get_node("%Label") as Label
			var text := label.text
			assert_true(label.get_line_count() <= 2, "%s: %s" % [locale, text])
			assert_true(text.to_lower().begins_with(Words.word("goods.pool", pool)), text)
			if i < 2:
				assert_string_contains(text, str(GoodsFigure.units_a_cart(pool, session.kernel.data)))
	TranslationServer.set_locale(language)
	game.settings().set_dev_mode(was)
