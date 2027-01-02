extends SessionTest
## The laws screen: LAWS in the bottom
## bar opens it over the map while the clock runs; three pages, a row a law;
## a value chosen shows the preview's cost, Decree sends LAW_SET, and the row's
## delivery follows the couriers; Esc closes it. Driven through real input:
## mouse presses at the controls' centres, the OptionButton's own popup, a real
## Escape key.


## The court on a fresh reign (as test_war_room_screen.gd begins it), the
## opening event answered so nothing waits on the table.
func _court() -> GameRoot:
	session.run(&"start_campaign", [44])
	session.run(&"next_tick")
	if session.kernel.state.court.pending_event != null:
		session.run(&"apply_event_choice", [session.kernel.state.court.pending_event.choices[0].choice_id])
	session.fixture(func(s: GameState) -> void: s.realm.treasury = 5000.0)
	var r: GameRoot = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(r)
	await wait_process_frames(2)
	r._switch_to(GameShell.State.COURT)
	r.current_screen.enter_court(null)
	await wait_process_frames(2)
	return r


## GUT's own window is a CanvasLayer over the game: it would take the clicks
## meant for the bottom bar, so it steps aside while these tests click.
var _gut_layer: CanvasLayer


func before_each() -> void:
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer != null:
		_gut_layer.visible = false


func after_each() -> void:
	if _gut_layer != null:
		_gut_layer.visible = true
	if session.kernel.state != null:
		session.clock.set_speed(0)
	LookTables.numbers["frame_share_ms"] = 0.0   # what a test of the sharing sets
	session.frame_share = null


## A real left click: press and release at `at`, a frame apart.
func _click(r: GameRoot, at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		r.get_viewport().push_input(e)
		await wait_process_frames(1)


func _click_on(r: GameRoot, c: Control) -> void:
	assert_true(c.is_visible_in_tree(), "%s is there to be clicked" % c.name)
	await _click(r, c.get_global_rect().get_center())
	await wait_process_frames(1)


func _key(r: GameRoot, code: Key) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		r.get_viewport().push_input(e)
		await wait_process_frames(1)


func _open(r: GameRoot) -> LawsScreen:
	await _click_on(r, r.bottom_bar().button("LAWS"))
	await wait_process_frames(2)
	return r.laws_screen()


## Choose `value` in a row's menu as a player does: click the menu open, then
## what a click on the item does (PopupMenu.activate_item: the popup hides,
## THEN reports the item's id and index).
func _choose(r: GameRoot, row: LawRow, value: String) -> void:
	var menu := row.choice()
	var idx := -1
	for i in menu.item_count:
		if String(menu.get_item_metadata(i)) == value:
			idx = i
	assert_gt(idx, -1, "%s offers %s" % [row.law(), value])
	await _click_on(r, menu)
	var popup := menu.get_popup()
	assert_true(popup.visible, "the menu opened on the click")
	popup.hide()
	popup.id_pressed.emit(popup.get_item_id(idx))
	popup.index_pressed.emit(idx)
	await wait_process_frames(2)


## A value of the tax law other than the decreed one.
func _other_tax() -> String:
	var now := int(LawSystem.decreed(session.kernel.data, session.kernel.state, "tax_rate"))
	return str(now + 1 if now < 10 else now - 1)


func _word(key: String) -> String:
	return Words.word("law", key)


func test_the_laws_tab_opens_the_screen_and_not_the_info_table() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	assert_not_null(screen)
	assert_true(screen.visible, "LAWS opens the laws screen")
	assert_false(r.info_screen().visible, "not the old info table")
	assert_ne(r.info_screen().current_tab(), "LAWS")
	assert_eq(screen.page(), "economy", "it opens on the first page")


func test_three_pages_show_their_laws() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	for page: String in ["economy", "politics", "military"]:
		await _click_on(r, screen.page_button(page))
		assert_eq(screen.page(), page)
		var shown: Array = screen.rows().filter(func(row: LawRow) -> bool: return row.is_visible_in_tree())
		var laws: Array = shown.map(func(row: LawRow) -> String: return row.law())
		assert_eq(laws, LawRule.codes_on(session.kernel.data, page), page + "'s laws, in file order")
	assert_eq(LawRule.codes_on(session.kernel.data, "economy").size(), 5)
	assert_eq(LawRule.codes_on(session.kernel.data, "politics").size(), 3)
	assert_eq(LawRule.codes_on(session.kernel.data, "military").size(), 23)
	# the military page: a title over the first row of each group, in order
	var titles: Array = []
	var last := ""
	for row: LawRow in screen.rows():
		if not row.is_visible_in_tree():
			continue
		var group := session.kernel.data.laws[row.law()].group
		assert_eq(row.group_title().visible, group != last, row.law() + ": a title only over its group's first row")
		assert_eq((row.get_node("%GroupGap") as Control).visible, group != last and last != "",
			row.law() + ": a gap above every title but the first")
		if group != last:
			titles.append(row.group_title().text)
			last = group
	assert_eq(titles, [_word("group_conduct"), _word("group_discipline"), _word("group_chivalry"), _word("group_arms")])
	# the rows and four titles overflow the frame: the page scrolls
	var scroll := screen.get_node("%Scroll") as ScrollContainer
	await wait_process_frames(2)
	assert_gt(scroll.get_v_scroll_bar().max_value, scroll.size.y + 1.0, "the military page scrolls")


func test_choosing_a_value_shows_the_cost_from_the_preview() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	var row := screen.row("tax_rate")
	assert_eq(screen.price_text(), _word("choose"), "the decreed value: nothing to pay")
	assert_eq(screen.decree_button().tooltip_text, _word("refusal_unchanged"), "the button says why it is greyed")
	assert_true(screen.decree_button().disabled)
	var v := _other_tax()
	await _choose(r, row, v)
	var p := LawDecrees.preview(session.kernel.data, session.kernel.state, "tax_rate", v)
	assert_true(p.is_ok())
	assert_eq(screen.price_text(), "%d couriers · %d gold · about %d days in this weather" % [p.couriers, p.fee + p.gold, p.max_days])
	assert_false(screen.decree_button().disabled, "Decree may be pressed")
	# a chest that cannot pay: Decree greys and the row says why
	session.fixture(func(s: GameState) -> void: s.realm.treasury = 0.0)
	session.fixture()
	await wait_process_frames(2)
	var refused := LawDecrees.preview(session.kernel.data, session.kernel.state, "tax_rate", v)
	assert_false(refused.is_ok())
	assert_true(screen.decree_button().disabled, "a refused choice greys Decree")
	assert_eq(refused.key, "gold")
	assert_eq(screen.price_text(), _word("refusal_gold"), "the foot says why in the screen's words")


func test_decree_sends_the_order_and_the_delivery_text_follows_the_days() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	var row := screen.row("tax_rate")
	var v := _other_tax()
	await _choose(r, row, v)
	var p := LawDecrees.preview(session.kernel.data, session.kernel.state, "tax_rate", v)
	var n := p.couriers
	assert_gt(n, 0)
	var before := session.kernel.state.post.couriers.size()
	watch_signals(screen)
	await _click_on(r, screen.decree_button())
	assert_signal_emit_count(screen, "decreed", 1, "one order given")
	var outcome: OrderOutcome = get_signal_parameters(screen, "decreed")[0]
	assert_true(outcome.ok)
	assert_eq(outcome.action_code, "LAW_SET")
	assert_eq(session.kernel.state.post.couriers.size(), before + n, "a courier a province")
	assert_eq(LawSystem.decreed(session.kernel.data, session.kernel.state, "tax_rate"), v)
	await wait_process_frames(2)
	assert_string_contains(row.delivery_text(), "0 / %d %s" % [n, _word("provinces")])
	assert_string_contains(row.decreed_text(), Words.value_word(v))
	for i in p.max_days + 2:
		session.run(&"advance_day")
		await wait_process_frames(1)
		if LawDecrees.delivery(session.kernel.data, session.kernel.state, "tax_rate").reached == n:
			break
	await wait_process_frames(2)
	assert_string_contains(row.delivery_text(), "%d / %d %s" % [n, n, _word("provinces")],
		"the row follows the couriers home")


## A decree is said ONCE in the news as it is sent: the couriers' one line
## as the clock runs their first day (CourierNews.news), never the order's
## own ledger line beside it on the press.
func test_a_decree_is_one_news_line_at_send() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	var said: Array = []
	var hear := func(m: Dictionary) -> void: said.append(Words.text(session.kernel.names, m))
	session.news_published.connect(hear)
	var row := screen.row("tax_rate")
	var v := _other_tax()
	await _choose(r, row, v)
	var n := LawDecrees.preview(session.kernel.data, session.kernel.state, "tax_rate", v).couriers
	assert_gt(n, 0)
	await _click_on(r, screen.decree_button())
	assert_eq(said, [], "nothing said on the press of a paused clock")
	screen.close()
	session.clock.set_speed(1)
	await wait_process_frames(2)
	session.clock.set_speed(0)
	session.news_published.disconnect(hear)
	var label := session.kernel.data.laws["tax_rate"].label
	var about := said.filter(func(t: String) -> bool: return t.to_lower().contains(label.to_lower()))
	assert_eq(about, ["The decree on %s is sent: %d couriers." % [label, n]], "one line: %s" % [said])


func test_a_decree_is_given_while_the_open_page_holds_the_clock() -> void:
	var r: GameRoot = await _court()
	session.clock.set_speed(1)
	var screen := await _open(r)
	assert_eq(session.clock.speed, 0, "the open page stops the clock")
	var row := screen.row("tax_rate")
	await _choose(r, row, _other_tax())
	watch_signals(screen)
	await _click_on(r, screen.decree_button())
	assert_signal_emit_count(screen, "decreed", 1)
	assert_eq(session.clock.speed, 0, "an order starts nothing")
	screen.close()
	assert_eq(session.clock.speed, 1, "closing puts it back as it was")


func test_esc_closes_it_before_the_pause_menu() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	assert_true(screen.visible)
	await _key(r, KEY_ESCAPE)
	assert_false(screen.visible, "Escape closes the laws")
	assert_false(r.pause_menu().visible, "and does not open the pause menu")
	await _key(r, KEY_ESCAPE)
	assert_true(r.pause_menu().visible, "closed, Escape is the pause menu's again")


func test_the_missing_places_list_names_each_with_days_left() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	var row := screen.row("tax_rate")
	await _choose(r, row, _other_tax())
	await _click_on(r, screen.decree_button())
	# one courier is lost on the road
	var gone_key := ""
	for i in session.kernel.state.post.couriers.size():
		var o := session.kernel.state.post.couriers[i].first() as CourierOrder.Decree
		if o != null and o.law == "tax_rate":
			gone_key = o.scope_key
			session.fixture(func(s: GameState) -> void: s.post.couriers.remove_at(i))
			break
	session.fixture()
	await wait_process_frames(2)
	await _click_on(r, row.places_button())
	assert_true(screen.detail().visible, "the list of places not yet told opens")
	var text := screen.detail_text()
	var untold := LawDecrees.untold(session.kernel.data, session.kernel.state, "tax_rate")
	assert_gt(untold.size(), 1)
	for u in untold:
		assert_string_contains(text, u.label)
		if u.lost:
			assert_eq(u.scope_key, gone_key)
			assert_string_contains(text, "%s — %s" % [u.label, _word("lost")])
		else:
			var d := u.days
			assert_string_contains(text, "%s — %d %s" % [u.label, d, _word("day") if d == 1 else _word("days")])
	# the lost place may be decreed again: one courier, to it alone
	var send := screen.send_again_button()
	assert_false(send.disabled, "a lost place is offered again")
	var before := session.kernel.state.post.couriers.size()
	watch_signals(screen)
	await _click_on(r, send)
	assert_signal_emit_count(screen, "decreed", 1)
	assert_eq(session.kernel.state.post.couriers.size(), before + 1)
	var again: Courier = session.kernel.state.post.couriers[session.kernel.state.post.couriers.size() - 1]
	assert_eq((again.first() as CourierOrder.Decree).scope_key, gone_key)


func test_a_second_press_of_laws_closes_it() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	assert_true(screen.visible)
	await _click_on(r, r.bottom_bar().button("LAWS"))
	await wait_process_frames(2)
	assert_false(screen.visible, "LAWS is a toggle, like MISSIVE")


func test_another_screen_puts_the_laws_away() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	await _click_on(r, r.bottom_bar().button("MISSIVE"))
	assert_false(screen.visible, "the Missive board takes its place")
	assert_true(r.missive_screen().visible)


## A law just changed waits out its cooldown: the row says so in the screen's
## words, the wait in days, never the kernel's ticks.
func test_a_cooldown_refusal_names_days_not_ticks() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	var row := screen.row("tax_rate")
	var v := _other_tax()
	await _choose(r, row, v)
	await _click_on(r, screen.decree_button())
	var back := str(int(v) - 1) if int(v) > 1 else str(int(v) + 1)
	await _choose(r, row, back)
	var p := LawDecrees.preview(session.kernel.data, session.kernel.state, "tax_rate", back)
	assert_eq(p.key, "cooldown")
	var n := p.days
	assert_gt(n, 0)
	assert_eq(screen.price_text(), Words.text(session.kernel.names, Msg.make("law.refusal_cooldown", {"n": n})))
	assert_string_contains(screen.price_text(), "%d %s" % [n, _word("days")])
	assert_false(screen.price_text().contains("tick"), "no engine unit in the player's words")
	assert_true(screen.decree_button().disabled)


## Esc under the pause menu is the menu's: it closes the menu, and the laws
## stay open beneath.
func test_esc_over_the_laws_closes_the_pause_menu_first() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	r.toggle_pause_menu()
	await wait_process_frames(1)
	assert_true(r.pause_menu().visible)
	await _key(r, KEY_ESCAPE)
	assert_false(r.pause_menu().visible, "Escape closed the pause menu")
	assert_true(screen.visible, "and left the laws open")
	await _key(r, KEY_ESCAPE)
	assert_false(screen.visible, "the next Escape is the laws'")


## A province lost on a paused clock (no day passes, no courier moves): the
## row reads its recipients again on the next state change.
func test_a_same_day_change_of_owner_redraws_the_row() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	var row := screen.row("tax_rate")
	var v := _other_tax()
	await _choose(r, row, v)
	await _click_on(r, screen.decree_button())
	var realm := session.kernel.data.resolve_realm("player_realm")
	var held := session.kernel.state.land.provinces_of(realm)
	var n := held.size()
	assert_string_contains(row.delivery_text(), "0 / %d %s" % [n, _word("provinces")])
	var other := ""
	var codes: Array = session.kernel.data.kingdoms.keys()
	codes.sort()
	for k: String in codes:
		if k != realm:
			other = k
			break
	var home := MapManors.home_province(session.kernel.data, session.kernel.state)
	var lose := ""
	for code: String in held:
		if code != home:
			lose = code
			break
	assert_true(session.fixture(func(st: GameState) -> Variant: return MapOwnership.set_owner(session.kernel.data, st, lose, other, "test: the province falls")))
	session.fixture()
	await wait_process_frames(2)
	assert_string_contains(row.delivery_text(), "0 / %d %s" % [n - 1, _word("provinces")],
		"the lost province is no longer counted")


## A value chosen is forgotten when the screen closes, and when a new reign
## begins under it: the row opens on the decree again.
func test_the_chosen_value_is_forgotten_on_close_and_on_a_new_reign() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	var row := screen.row("tax_rate")
	var decreed := LawSystem.decreed(session.kernel.data, session.kernel.state, "tax_rate")
	await _choose(r, row, _other_tax())
	assert_ne(String(row.choice().get_item_metadata(row.choice().selected)), decreed)
	await _click_on(r, screen.get_node("%Close"))
	assert_false(screen.visible)
	screen = await _open(r)
	assert_eq(String(row.choice().get_item_metadata(row.choice().selected)), decreed, "reopened on the decree")
	assert_eq(screen.price_text(), _word("choose"))
	assert_eq(screen.decree_button().tooltip_text, _word("refusal_unchanged"))
	await _choose(r, row, _other_tax())
	session.run(&"start_campaign", [45])
	session.fixture()
	await wait_process_frames(2)
	assert_eq(String(row.choice().get_item_metadata(row.choice().selected)),
		LawSystem.decreed(session.kernel.data, session.kernel.state, "tax_rate"), "a new reign: the new decree")
	assert_eq(screen.price_text(), _word("choose"))
	assert_eq(screen.decree_button().tooltip_text, _word("refusal_unchanged"))


## A province gained since the decree has had no courier: it is listed as
## "not sent", apart from a place whose courier was lost.
func test_a_place_gained_since_is_listed_as_not_sent() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	var row := screen.row("tax_rate")
	await _choose(r, row, _other_tax())
	await _click_on(r, screen.decree_button())
	var realm := session.kernel.data.resolve_realm("player_realm")
	var gained := ""
	var codes: Array = session.kernel.data.provinces.keys()
	codes.sort()
	for code: String in codes:
		if session.kernel.state.land.realm_of(code) != realm:
			gained = code
			break
	assert_true(session.fixture(func(st: GameState) -> Variant: return MapOwnership.set_owner(session.kernel.data, st, gained, realm, "test: the province comes over")))
	session.fixture()
	await wait_process_frames(2)
	assert_string_contains(row.delivery_text(), "1 %s" % _word("not_sent"))
	await _click_on(r, row.places_button())
	var label := LawDecrees.place_label(session.kernel.data, session.kernel.state, "province:" + gained)
	assert_string_contains(screen.detail_text(), "%s — %s" % [label, _word("not_sent")])
	assert_false(screen.detail_text().contains("%s — %s" % [label, _word("lost")]))


## The page opens with its first law in hand, and one law is in hand at a time: taking another forgets the
## value chosen for the last.
func test_one_law_is_in_the_kings_hand() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	for page: String in ["politics", "military", "economy"]:
		await _click_on(r, screen.page_button(page))
		assert_eq(screen.held(), String(LawRule.codes_on(session.kernel.data, page)[0]), page)
		assert_eq(screen.price_text(), _word("choose"))
		assert_true(screen.decree_button().disabled)
	await _choose(r, screen.row("tax_rate"), _other_tax())
	assert_false(screen.decree_button().disabled)
	var tariff := screen.row("tariff_rate")
	await _click(r, tariff.get_global_rect().position + Vector2(40, tariff.size.y / 2.0))
	await wait_process_frames(2)
	assert_eq(screen.held(), "tariff_rate", "a press on the row takes it in hand")
	assert_eq(screen.row("tax_rate").chosen(), LawSystem.decreed(session.kernel.data, session.kernel.state, "tax_rate"))
	assert_true(screen.decree_button().disabled)


## The sheet writes the kernel's figures side by side, what the law leaves alone, and a face for each whom it
## would move.
func test_the_sheet_says_what_the_value_would_bring() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	await _choose(r, screen.row("tax_rate"), "7")
	var said := LawAhead._of(session.kernel.data, session.kernel.state, "tax_rate", "7")
	var month := screen.sheet().month_text()
	for figure in said.monthly:
		assert_string_contains(month, "%s %s %s" % [LawWords.named(figure.what), LawWords.amount(session.kernel.names, figure.what, figure.now), LawWords.amount(session.kernel.names, figure.what, figure.then)])
	assert_string_contains(month, "Dues to the treasury")
	assert_eq(screen.sheet().untouched_text(), "Legitimacy stays as it is.")
	assert_string_contains(screen.sheet().once_text(), "Contentment  −4", "what the higher tax costs, once")
	assert_eq(screen.sheet().faces().size(), LawJudgement.in_order(said.judged).size())
	assert_gt(screen.sheet().faces().size(), 0)
	await _click_on(r, screen.page_button("politics"))
	await _choose(r, screen.row("justice_severity"), "5")
	assert_string_contains(screen.sheet().once_text(), "Unrest  −4")
	assert_string_contains(screen.sheet().once_text(), "Contentment  −4")


## The price of bread on the sheet of a law of the markets takes longer than a frame has: the sheet stands at once
## with a mark where it goes, and the frames that follow fill it in (FrameShare). A shut page asks no more.
func test_the_price_of_bread_is_filled_in_over_the_next_frames() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	await _click_on(r, screen.page_button("economy"))
	LookTables.numbers["frame_share_ms"] = 6.0
	var share: FrameShare = autofree(FrameShare.new())
	share.steps_a_frame = 1
	session.frame_share = share
	await _choose(r, screen.row("grain_ration"), "ration")
	var bread := LawWords.named(LawAhead.BREAD)
	var pending := _word("pending")
	assert_string_contains(screen.sheet().month_text(), "%s %s %s" % [bread, pending, pending])
	var shares := 0
	while screen.sheet().month_text().contains(pending) and shares < 1000:
		share.share_out()
		shares += 1
	assert_gt(shares, session.kernel.land.provinces_of(session.kernel.data.resolve_realm("player_realm")).size())
	var said := LawAhead._of(session.kernel.data, session.kernel.state, "grain_ration", "ration")
	while not said.step():
		pass
	for figure in said.monthly:
		assert_string_contains(screen.sheet().month_text(), "%s %s %s" % [LawWords.named(figure.what),
			LawWords.amount(session.kernel.names, figure.what, figure.now), LawWords.amount(session.kernel.names, figure.what, figure.then)])
	# another value of the tariff, and the page shut before it is told
	await _choose(r, screen.row("tariff_rate"), "4")
	assert_string_contains(screen.sheet().month_text(), "%s %s %s" % [bread, pending, pending])
	share.share_out()
	await _key(r, KEY_ESCAPE)
	share.share_out()
	share.share_out()
	assert_string_contains(screen.sheet().month_text(), pending, "nothing fills a page that is shut")


## A house turns against the crown within the month: the tax law's sheet, opened again, reckons with the dues it holds
## back now.
func test_the_sheet_follows_a_house_that_turned_from_the_crown() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	await _choose(r, screen.row("tax_rate"), "7")
	var before := screen.sheet().month_text()
	session.fixture(func(st: GameState) -> void:
		for family: String in HouseContract.houses(session.kernel.data, st):
			HouseContract.remember(session.kernel.data, st, family, -100, Msg.make("test")))
	await wait_process_frames(2)
	var said := LawAhead._of(session.kernel.data, session.kernel.state, "tax_rate", "7")
	assert_ne(screen.sheet().month_text(), before, "they hold their dues back")
	for figure in said.monthly:
		assert_string_contains(screen.sheet().month_text(), "%s %s %s" % [LawWords.named(figure.what),
			LawWords.amount(session.kernel.names, figure.what, figure.now), LawWords.amount(session.kernel.names, figure.what, figure.then)])


## The councillor whom the decree cost most speaks once it is given, and no more once the king turns to another matter.
func test_the_councillor_who_minds_most_speaks_once() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	await _choose(r, screen.row("tax_rate"), "9")
	assert_eq(screen.sheet().said_text(), "", "nobody has been asked yet")
	watch_signals(screen)
	await _click_on(r, screen.decree_button())
	await wait_process_frames(2)
	var against := LawJudgement._objection(session.kernel.state, get_signal_parameters(screen, "decreed")[0])
	assert_not_null(against)
	assert_ne(screen.sheet().said_text(), "")
	assert_false(screen.sheet().said_text().contains("missing template"))
	await _click_on(r, screen.page_button("politics"))
	await _click_on(r, screen.page_button("economy"))
	assert_eq(screen.sheet().said_text(), "")


## Whatever a councillor can mind has its line, in both languages.
func test_every_reason_to_mind_has_its_line() -> void:
	var r: GameRoot = await _court()
	var whys: Array[String] = ["trouble"]
	for axis in AuthoredPerson.AXES:
		whys.append_array([axis + "_more", axis + "_less"])
	for axis: String in DevelopmentTier.AXES:
		whys.append(LawEffect.DEV_PREFIX + axis)
	for why in whys:
		assert_true(TemplateVoicer.line(r.session.kernel.data, "law_minds_" + why, [], 0) is Dictionary, why)


## Places shows only while something is outstanding: hidden at 20 / 20,
## shown while a courier rides, hidden again once every place is told.
func test_places_shows_only_while_a_place_is_untold() -> void:
	var r: GameRoot = await _court()
	var screen := await _open(r)
	var row := screen.row("tax_rate")
	assert_false(row.places_button().visible, "every place told: nothing to list")
	var v := _other_tax()
	await _choose(r, row, v)
	var n := LawDecrees.preview(session.kernel.data, session.kernel.state, "tax_rate", v).couriers
	await _click_on(r, screen.decree_button())
	await wait_process_frames(2)
	assert_true(row.places_button().visible, "couriers riding: the list has places")
	for i in 60:
		session.run(&"advance_day")
		await wait_process_frames(1)
		var dl := LawDecrees.delivery(session.kernel.data, session.kernel.state, "tax_rate")
		if dl.riding.size() == 0:
			break
	await wait_process_frames(2)
	var d := LawDecrees.delivery(session.kernel.data, session.kernel.state, "tax_rate")
	assert_eq(d.reached, n)
	assert_false(row.places_button().visible, "all told again: Places hides")
