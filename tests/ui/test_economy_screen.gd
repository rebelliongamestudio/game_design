extends SessionTest
## The ECONOMY page: its bookmark opens it over the map; it says what a cart fetches in the realm and in a province,
## why, what the king can do about it, and lists the provinces. Driven through real input: mouse presses at the
## controls' centres, a real Escape key.

var __gut_layer: CanvasLayer


## GUT's own window is a CanvasLayer over the game: it steps aside while these tests click.
func before_each() -> void:
	__gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if __gut_layer != null:
		__gut_layer.visible = false


func after_each() -> void:
	if __gut_layer != null:
		__gut_layer.visible = true
	if session.kernel.state != null:
		session.clock.set_speed(0)
	session.frame_share = null


## The court on a reign some months old, with nothing waiting on the table and goods in the crown's stores.
func __court(months := 0) -> GameRoot:
	session.run(&"start_campaign", [44])
	for month in months + 1:
		__answer()
		session.run(&"next_tick")
	__answer()
	session.fixture(func(s: GameState) -> void:
		s.realm.treasury = 9000.0
		s.realm.grain = 60000.0
		s.realm.strategic = 60000.0)
	var r: GameRoot = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(r)
	await wait_process_frames(2)
	r._switch_to(GameShell.State.COURT)
	r.current_screen.enter_court(null)
	await wait_process_frames(2)
	return r


func __answer() -> void:
	if session.kernel.state.court.pending_event != null:
		session.run(&"apply_event_choice", [session.kernel.state.court.pending_event.choices[0].choice_id])


func __click(r: GameRoot, on: Control) -> void:
	assert_true(on.is_visible_in_tree(), "%s is there to be clicked" % on.name)
	var at := on.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		r.get_viewport().push_input(e)
		await wait_process_frames(1)
	await wait_process_frames(2)


func __escape(r: GameRoot) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = pressed
		r.get_viewport().push_input(e)
		await wait_process_frames(1)


func __open(r: GameRoot) -> EconomyScreen:
	await __click(r, r.bottom_bar().button("ECONOMY"))
	return r.economy_screen()


func __mine() -> String:
	return session.kernel.data.resolve_realm("player_realm")


func __other() -> String:
	for kingdom: String in session.kernel.data.kingdoms:
		if kingdom != __mine():
			return kingdom
	return ""


func __base(pool: String) -> int:
	return GoodsFigure.units_a_cart(pool, session.kernel.data)


func __first_province() -> String:
	var codes := session.kernel.land.provinces_of(__mine())
	codes.sort()
	return codes[0]


## A signed figure of a reason's row as a number.
func __signed(text: String) -> int:
	return int(text.replace("−", "-"))


func __said(page: EconomyScreen, row: EconomyProvince) -> Array:
	return [row.code(), row.bread_text(), row.arms_text()]


func test_the_bookmark_opens_and_shuts_it() -> void:
	var r: GameRoot = await __court()
	session.clock.set_speed(1)
	var page := await __open(r)
	assert_true(page.visible)
	assert_eq(session.clock.speed, 0, "the open page stops the clock")
	await __click(r, r.bottom_bar().button("LAWS"))
	assert_false(page.visible, "the laws put it away")
	await __click(r, r.bottom_bar().button("ECONOMY"))
	assert_false(r.laws_screen().visible, "and it puts the laws away")
	assert_true(page.visible)
	await __click(r, r.bottom_bar().button("ECONOMY"))
	assert_false(page.visible, "its own bookmark shuts it")
	await __open(r)
	await __escape(r)
	assert_false(page.visible, "Escape shuts it")
	assert_eq(session.clock.speed, 1, "and time runs on")
	assert_false(r.pause_menu().visible, "and opens no menu")


func test_it_opens_on_the_realm_and_bread() -> void:
	var r: GameRoot = await __court()
	var page := await __open(r)
	assert_eq(page.place(), "")
	assert_eq(page.pool(), "civil")
	assert_string_contains(page.price_text(), str(session.kernel.market.gold_a_cart("", "civil")))
	assert_string_contains(page.price_text(), str(__base("civil")))
	var codes := page.province_rows().map(func(row: EconomyProvince) -> String: return row.code())
	codes.sort()
	var mine := session.kernel.land.provinces_of(__mine())
	mine.sort()
	assert_eq(codes, Array(mine), "the realm's provinces and no other")


func test_the_reasons_add_up_to_the_price_less_the_base() -> void:
	var r: GameRoot = await __court(8)
	var page := await __open(r)
	var told := 0
	var places: Array[String] = [""]
	places.append_array(session.kernel.land.provinces_of(__mine()))
	for code: String in places:
		for pool: String in GoodWorth.POOLS:
			page.show_place(code)
			page.show_pool(pool)
			await wait_process_frames(2)
			var sum := 0
			for row in page.reason_rows():
				sum += __signed(row.figure_text())
				assert_false(row.words_text().begins_with("economy."), "worded: " + row.words_text())
				assert_ne(row.words_text(), "")
			assert_eq(sum, session.kernel.market.gold_a_cart(code, pool) - __base(pool), "%s %s" % [code, pool])
			told += page.reason_rows().size()
	assert_gt(told, 0, "premise: something pulls at a price somewhere")


func test_the_arms_toggle_turns_the_page() -> void:
	var r: GameRoot = await __court(3)
	var page := await __open(r)
	var bread := page.price_text()
	var heading := page.why_heading()
	await __click(r, page.pool_button("strategic"))
	assert_eq(page.pool(), "strategic")
	assert_ne(page.price_text(), bread)
	assert_ne(page.why_heading(), heading)
	assert_string_contains(page.price_text(), str(__base("strategic")))


func test_a_province_row_opens_the_province_and_the_whole_realm_leads_back() -> void:
	var r: GameRoot = await __court(2)
	var page := await __open(r)
	var row := page.province_rows()[0]
	await __click(r, row)
	assert_eq(page.place(), row.code())
	assert_true(row.button_pressed, "marked as the one in hand")
	assert_string_contains(page.price_text(), str(session.kernel.market.gold_a_cart(row.code(), "civil")))
	await __click(r, page.realm_row())
	assert_eq(page.place(), "")
	assert_false(row.button_pressed)


func test_the_table_sorts_by_its_heads() -> void:
	var r: GameRoot = await __court(6)
	var page := await __open(r)
	var bread := func() -> Array: return page.province_rows().map(func(row: EconomyProvince) -> int:
		return session.kernel.market.gold_a_cart(row.code(), "civil"))
	var falling: Array = bread.call()
	var sorted := falling.duplicate()
	sorted.sort()
	sorted.reverse()
	assert_eq(falling, sorted, "dearest bread first")
	await __click(r, page.sort_button("civil"))
	sorted.reverse()
	assert_eq(bread.call(), sorted, "and the other way at a second click")
	await __click(r, page.sort_button("name"))
	var names := page.province_rows().map(func(row: EconomyProvince) -> String: return row.name_text())
	var by_name := names.duplicate()
	by_name.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	assert_eq(names, by_name)


func test_the_sale_button_gives_the_order_at_that_province() -> void:
	var r: GameRoot = await __court()
	var page := await __open(r)
	var code := __first_province()
	page.show_place(code)
	await wait_process_frames(2)
	var sale := page.lever_rows()[0]
	assert_eq(sale.lever().kind, MarketLever.GOODS)
	assert_false(sale.button().disabled)
	var stock := session.kernel.state.market.provinces[code].civil.stock
	var grain := session.kernel.state.realm.grain
	watch_signals(page)
	await __click(r, sale.button())
	assert_signal_emit_count(page, "ordered", 1)
	var outcome: OrderOutcome = get_signal_parameters(page, "ordered")[0]
	assert_eq(outcome.action_code, "GOODS_SELL")
	assert_eq(outcome.params["market"], code)
	assert_gt(session.kernel.state.market.provinces[code].civil.stock, stock, "the carts lie on the market")
	assert_lt(session.kernel.state.realm.grain, grain)
	assert_ne(page.told_text(), "", "what was applied is written under the levers")
	assert_string_contains(page.price_text(), str(session.kernel.market.gold_a_cart(code, "civil")))
	assert_eq(page.ahead_text(), page.ahead_line(MarketAhead._of(session.kernel.data, session.kernel.state, code,
		"civil").gold()), "the look ahead is begun anew")
	page.show_place("")
	await wait_process_frames(2)
	assert_eq(page.told_text(), "", "another place, and the lines are gone")


func test_a_refused_sale_is_greyed_and_says_why() -> void:
	var r: GameRoot = await __court()
	session.fixture(func(s: GameState) -> void: s.realm.grain = 0.0)
	var page := await __open(r)
	var sale := page.lever_rows()[0]
	assert_true(sale.button().disabled)
	assert_eq(sale.note_text(), Words.text(session.kernel.names, sale.lever().refused))


func test_a_road_or_law_stands_only_where_it_would_bring_the_price_down() -> void:
	var r: GameRoot = await __court(8)
	var page := await __open(r)
	var repo := session.kernel.data
	var places: Array[String] = [""]
	places.append_array(session.kernel.land.provinces_of(__mine()))
	var shown_some := 0
	for code: String in places:
		for pool: String in GoodWorth.POOLS:
			page.show_place(code)
			page.show_pool(pool)
			await wait_process_frames(2)
			var levers := session.kernel.market.levers(code, pool)
			var said := MarketAhead._of(repo, session.kernel.state, code, pool, levers)
			var want: Array[String] = []
			var tariff := -1
			for i in levers.size():
				var lever := levers[i]
				if lever.kind == MarketLever.GOODS or lever.kind == MarketLever.HANDS:
					want.append(lever.kind)
				elif said.is_told(i) and said.gold(i) < said.gold():
					if lever.law == "tariff_rate":
						if tariff < 0 or said.gold(i) < said.gold(tariff):
							tariff = i
						elif said.gold(i) == said.gold(tariff):
							tariff = -2
					else:
						want.append(lever.kind if lever.law == "" else lever.law)
			if tariff >= 0:
				want.append("tariff_rate")
			var got: Array[String] = []
			for row in page.lever_rows():
				got.append(row.lever().kind if row.lever().law == "" else row.lever().law)
				if row.lever().kind != MarketLever.HANDS:
					assert_false(row.note_text().begins_with("economy."), row.note_text())
			got.sort()
			want.sort()
			assert_eq(got, want, "%s %s" % [code, pool])
			shown_some += got.size()
	assert_gt(shown_some, 0)


func test_a_law_lever_opens_the_laws_with_that_law_in_hand() -> void:
	var r: GameRoot = await __court(8)
	var page := await __open(r)
	var places: Array[String] = [""]
	places.append_array(session.kernel.land.provinces_of(__mine()))
	var found: EconomyLever = null
	for code: String in places:
		page.show_place(code)
		await wait_process_frames(2)
		for row in page.lever_rows():
			if row.lever().law != "":
				found = row
				break
		if found != null:
			break
	assert_not_null(found, "premise: a law would bring bread down somewhere")
	if found == null:
		return
	var law := found.lever().law
	await __click(r, found.button())
	assert_false(page.visible)
	assert_true(r.laws_screen().visible)
	assert_eq(r.laws_screen().held(), law)


func test_the_mill_opens_the_manors_of_the_province() -> void:
	var r: GameRoot = await __court()
	var page := await __open(r)
	var mill: EconomyLever = null
	for code: String in session.kernel.land.provinces_of(__mine()):
		page.show_place(code)
		await wait_process_frames(2)
		for row in page.lever_rows():
			if row.lever().kind == MarketLever.HANDS:
				mill = row
		if mill != null:
			break
	assert_not_null(mill, "premise: a manor somewhere can take a mill")
	if mill == null:
		return
	await __click(r, mill.button())
	assert_false(page.visible)
	assert_true(r.manor_view(), "the manor list is out")


func test_a_province_the_realm_loses_while_open_leaves_the_page_on_the_realm() -> void:
	var r: GameRoot = await __court()
	var page := await __open(r)
	var code := __first_province()
	page.show_place(code)
	await wait_process_frames(2)
	var other := __other()
	var repo := session.kernel.data
	session.fixture(func(s: GameState) -> void: MapOwnership.set_owner(repo, s, code, other, "a test conquest"))
	await wait_process_frames(3)
	assert_eq(page.place(), "", "the realm stands in its place")
	for row in page.lever_rows():
		if row.lever().request != null:
			assert_ne(row.lever().request.params.get("market", ""), code, "no order names the lost market")
	assert_false(page.province_rows().any(func(row: EconomyProvince) -> bool: return row.code() == code))


func test_what_stands_keeps_standing_while_the_next_look_ahead_is_under_way() -> void:
	var r: GameRoot = await __court(6)
	LookTables.numbers["frame_share_ms"] = 6.0
	var share: FrameShare = autofree(FrameShare.new())
	share.steps_a_frame = 1
	session.frame_share = share
	var page := await __open(r)
	var code := __first_province()
	page.show_place(code)
	await wait_process_frames(2)
	assert_eq(page.ahead_text(), page.ahead_pending(), "not told yet")
	var turns := 0
	while page.ahead_text() == page.ahead_pending() and turns < 2000:
		share.share_out()
		turns += 1
	var told := page.ahead_text()
	assert_ne(told, page.ahead_pending())
	session.fixture(func(s: GameState) -> void: s.realm.treasury = 100.0)
	await wait_process_frames(3)
	assert_eq(page.ahead_text(), told, "what stood stands while the next is worked out")
	LookTables.numbers["frame_share_ms"] = 0.0


func test_open_economy_opens_on_the_province() -> void:
	var r: GameRoot = await __court()
	var code := __first_province()
	r.tools.open_economy(code)
	await wait_process_frames(2)
	assert_true(r.economy_screen().visible)
	assert_eq(r.economy_screen().place(), code)
	r.tools.open_economy("")
	await wait_process_frames(2)
	assert_true(r.economy_screen().visible, "and stays open for another")
	assert_eq(r.economy_screen().place(), "")


func test_the_page_stands_in_chinese() -> void:
	var was := TranslationServer.get_locale()
	var r: GameRoot = await __court(3)
	var page := await __open(r)
	var english := page.why_heading()
	TranslationServer.set_locale("zh")
	await wait_process_frames(3)
	assert_ne(page.why_heading(), english)
	for row in page.reason_rows():
		assert_false(row.words_text().begins_with("economy."), row.words_text())
	TranslationServer.set_locale(was)
	await wait_process_frames(2)


func test_the_price_of_bread_in_the_top_bar_opens_the_realms_page() -> void:
	var r: GameRoot = await __court()
	await __click(r, r.reign_screen().top_bar().bread_price())
	assert_true(r.economy_screen().visible)
	assert_eq(r.economy_screen().place(), "")


func test_a_province_cards_button_opens_the_page_on_that_province() -> void:
	var r: GameRoot = await __court()
	var code := __first_province()
	var card: MapDetailPanel = r.reign_screen().detail_panel()
	card.show_province(code)
	await wait_process_frames(3)
	await __click(r, card.prices_button())
	assert_true(r.economy_screen().visible)
	assert_eq(r.economy_screen().place(), code)
