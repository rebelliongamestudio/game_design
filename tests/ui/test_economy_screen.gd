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


func __said(row: EconomyProvince) -> Array:
	return [row.code(), row.bread_text(), row.arms_text()]


func __text(page: EconomyScreen, node: String) -> String:
	return (page.get_node("%" + node) as Label).text


## A press and its release within one frame: nothing is drawn between them.
func __press_now(r: GameRoot, on: Control) -> void:
	assert_true(on.is_visible_in_tree(), "%s is there to be clicked" % on.name)
	var at := on.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		r.get_viewport().push_input(e)


## A share that gives one step a turn, and only when a test asks: what waits stands till then.
func __share() -> FrameShare:
	LookTables.numbers["frame_share_ms"] = 6.0
	var share: FrameShare = autofree(FrameShare.new())
	share.steps_a_frame = 1
	session.frame_share = share
	return share


## Answers come as in the game, on the next frame, and not within the press (SessionTest pumps at every send).
func __answer_next_frame() -> void:
	session.pump_on_send = false


## The turns of `share` until the look ahead is told.
func __turns(page: EconomyScreen, share: FrameShare) -> int:
	var turns := 0
	while page.ahead_text() == page.ahead_pending() and turns < 5000:
		share.share_out()
		turns += 1
	assert_ne(page.ahead_text(), page.ahead_pending(), "premise: the look ahead is told in the end")
	return turns


func __line_of(code: String, pool: String) -> int:
	return MarketAhead._of(session.kernel.data, session.kernel.state, code, pool).gold()


## Sets every market's shelf of `pool` to `price` per mille of the base, `before` what it was a month ago.
func __price_at(pool: String, price: int, before: int) -> void:
	session.fixture(func(s: GameState) -> void:
		for code: String in s.market.provinces.keys():
			var shelf := s.market.market_to_write(code).shelf(pool)
			shelf.price = price
			shelf.before = before)


## A reign in which a road and the ration would each bring bread down in the province returned: nothing on its
## market at the base price, the others full of cheap grain, and gold in the king's own purse.
func __cheap_grain_next_door() -> String:
	var site: String = ProvinceRoads.sites(session.kernel.data, session.kernel.state)[0]
	var repo := session.kernel.data
	session.fixture(func(s: GameState) -> void:
		s.realm.set_figure("lord_gold", 100000)
		for code: String in s.market.provinces.keys():
			var shelf := s.market.market_to_write(code).shelf("civil")
			var need := ProvinceMarkets.need_of(repo, s, code, "civil")
			shelf.stock = 0 if code == site else need * 6
			shelf.price = 1000 if code == site else 500
			shelf.before = shelf.price)
	return site


## What the row of a line of `cause` should say, by the table and the key the line's sign and place ask for.
func __why_words(code: String, pool: String, cause: String, gold: int) -> String:
	var table := "economy.why_realm" if code == "" and cause in ["trade", "land", "king", "army"] else "economy.why"
	var way := "dearer" if gold > 0 else "cheaper"
	return Words.say(session.kernel.names, "%s.%s.%s.%s" % [table, cause, pool, way])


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
	assert_eq(page.told_text(), Words.text(session.kernel.names,
		OrderPipeline.describe_effects(outcome.effects, session.kernel.data)), "what was applied is written under them")
	assert_ne(page.told_text(), "")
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


func test_what_stands_keeps_standing_till_the_next_look_ahead_takes_its_place() -> void:
	var r: GameRoot = await __court(6)
	var share := __share()
	var page := await __open(r)
	var code := __first_province()
	page.show_place(code)
	await wait_process_frames(2)
	assert_eq(page.ahead_text(), page.ahead_pending(), "not told yet")
	__turns(page, share)
	var told := page.ahead_text()
	session.fixture(func(s: GameState) -> void:
		var shelf := s.market.market_to_write(code).shelf("civil")
		shelf.stock = 0
		shelf.price = 2500)
	await wait_process_frames(3)
	assert_eq(page.ahead_text(), told, "what stood stands while the next is worked out")
	var turns := 0
	while page.ahead_text() == told and turns < 5000:
		share.share_out()
		turns += 1
	assert_eq(page.ahead_text(), page.ahead_line(__line_of(code, "civil")), "and then gives way to the new one")


func test_an_order_drops_the_figures_and_holds_the_levers_till_the_new_ones_are_told() -> void:
	var r: GameRoot = await __court()
	var share := __share()
	var page := await __open(r)
	var code := __first_province()
	page.show_place(code)
	await wait_process_frames(2)
	__turns(page, share)
	await wait_process_frames(2)   # the levers that came with the figures take their places
	var sale := page.lever_rows()[0]
	assert_false(sale.button().disabled, "premise: the sale can be pressed")
	watch_signals(page)
	__answer_next_frame()
	__press_now(r, sale.button())
	assert_signal_emit_count(page, "ordered", 0, "premise: not answered yet")
	for row in page.lever_rows():
		assert_true(row.button().disabled, "held from the press: " + row.button().text)
	__press_now(r, sale.button())
	await wait_process_frames(3)
	assert_signal_emit_count(page, "ordered", 1, "the second press of a double click gives no order")
	assert_eq(page.ahead_text(), page.ahead_pending(), "what stood is of a market that is no more")
	for row in page.lever_rows():
		assert_true(row.button().disabled, "still held: " + row.button().text)
	await __click(r, sale.button())
	assert_signal_emit_count(page, "ordered", 1)
	__turns(page, share)
	assert_eq(page.ahead_text(), page.ahead_line(__line_of(code, "civil")))
	assert_false(page.lever_rows()[0].button().disabled, "and free again")


func test_a_refusal_that_comes_back_from_a_press_is_written_and_holds_nothing() -> void:
	var r: GameRoot = await __court()
	var share := __share()
	var page := await __open(r)
	__turns(page, share)
	await wait_process_frames(2)
	var sale := page.lever_rows()[0]
	watch_signals(page)
	session.fixture(func(s: GameState) -> void: s.realm.grain = 0.0)
	__answer_next_frame()
	__press_now(r, sale.button())   # before the page has drawn the store as empty
	await wait_process_frames(3)
	assert_signal_emit_count(page, "ordered", 1)
	var outcome: OrderOutcome = get_signal_parameters(page, "ordered")[0]
	assert_false(outcome.ok, "premise: refused")
	assert_eq(page.told_text(), Words.text(session.kernel.names, outcome.error))
	assert_ne(page.told_text(), "")
	session.fixture(func(s: GameState) -> void: s.realm.set_figure("grain", 60000))
	await wait_process_frames(3)
	assert_false(page.lever_rows()[0].button().disabled, "nothing was done: nothing waits to be looked at")


func test_an_answer_that_comes_when_the_page_is_shut_is_not_kept() -> void:
	var r: GameRoot = await __court()
	var page := await __open(r)
	watch_signals(page)
	__answer_next_frame()
	__press_now(r, page.lever_rows()[0].button())
	page.close()
	assert_signal_emit_count(page, "ordered", 0, "premise: not answered yet")
	await wait_process_frames(3)
	assert_signal_emit_count(page, "ordered", 1, "premise: the order was given")
	await __open(r)
	assert_eq(page.told_text(), "")


func test_a_change_of_place_drops_the_look_ahead_and_its_figures() -> void:
	var r: GameRoot = await __court()
	var share := __share()
	var page := await __open(r)
	var code := __first_province()
	__turns(page, share)
	page.show_place(code)
	var whole := __turns(page, share)
	page.show_place("")
	assert_eq(page.ahead_text(), page.ahead_pending(), "the realm's figure went when it was left")
	share.share_out()
	page.show_place(code)
	assert_eq(page.ahead_text(), page.ahead_pending())
	assert_eq(__turns(page, share), whole, "no turn is spent on what was left half read")
	assert_eq(page.ahead_text(), page.ahead_line(__line_of(code, "civil")))


func test_closing_drops_the_look_ahead_and_its_figures() -> void:
	var r: GameRoot = await __court()
	var share := __share()
	var page := await __open(r)
	var whole := __turns(page, share)
	page.close()
	page.open()
	assert_eq(page.ahead_text(), page.ahead_pending(), "a page opened again keeps no figure")
	share.share_out()
	page.close()
	page.open()
	assert_eq(__turns(page, share), whole, "nor a reading half done")
	assert_eq(page.ahead_text(), page.ahead_line(__line_of("", "civil")))


func test_the_page_says_what_the_kernel_says() -> void:
	var r: GameRoot = await __court()
	var codes := session.kernel.market.provinces()
	session.fixture(func(s: GameState) -> void:
		var price := 600
		for code: String in codes:
			var market := s.market.market_to_write(code)
			market.civil.price = price
			market.strategic.price = price + 730
			market.civil.stock = price * 3
			market.strategic.stock = price
			price += 90
		s.realm.grain = 4321.0
		s.realm.strategic = 12345.0)
	var page := await __open(r)
	var names := session.kernel.names
	var market := session.kernel.market
	for pool: String in GoodWorth.POOLS:
		var at := "Bread" if pool == "civil" else "Arms"
		var metric := GoodsTrade.crowns_metric(pool)
		assert_eq(__text(page, at + "Price"), Words.say(names, "economy.cart_price",
			{"gold": Msg.grouped(market.gold_a_cart("", pool))}))
		assert_eq(__text(page, at + "Stock"), Words.say(names, "economy.stock",
			{"months": GoodsFigure.months_of_cover(market.cover("", pool))}))
		assert_eq(__text(page, at + "Store"), Words.text(names,
			GoodsFigure.stored(metric, int(session.kernel.realm.figure(metric)))))
	assert_eq(__text(page, "LawsLine"), Words.say(names, "economy.laws", {"value": session.kernel.laws.decreed("tariff_rate"),
		"policy": Words.value_word(session.kernel.laws.decreed("grain_ration"))}))
	var rows := page.province_rows()
	var listed: Array = rows.map(func(row: EconomyProvince) -> String: return row.code())
	listed.sort()
	assert_eq(listed, Array(codes))
	assert_eq(page.realm_row().code(), "", "the first row is the realm's")
	rows.append(page.realm_row())
	for row in rows:
		assert_eq(__said(row), [row.code(), Msg.grouped(market.gold_a_cart(row.code(), "civil")),
			Msg.grouped(market.gold_a_cart(row.code(), "strategic"))])


func test_the_laws_line_words_every_value_of_the_grain_law() -> void:
	var r: GameRoot = await __court()
	var page := await __open(r)
	for value: String in ["market", "ration", "release"]:
		session.fixture(func(s: GameState) -> void:
			var decree := LawDecree.new()
			decree.value = value
			s.country.decree("grain_ration", decree))
		await wait_process_frames(3)
		assert_eq(session.kernel.laws.decreed("grain_ration"), value, "premise")
		assert_string_ends_with(__text(page, "LawsLine"), Words.value_word(value))


## A province's market with goods come and gone by every cause of the two tables, each way.
func test_a_reason_is_worded_by_its_sign_and_its_place() -> void:
	var r: GameRoot = await __court()
	var code := __first_province()
	var repo := session.kernel.data
	session.fixture(func(s: GameState) -> void:
		for province: String in s.market.provinces.keys():
			for pool: String in GoodWorth.POOLS:
				var shelf := s.market.market_to_write(province).shelf(pool)
				var month := ProvinceMarkets.need_of(repo, s, province, pool) * 1000
				shelf.price = 1500
				shelf.causes.clear()
				for brought: Array in [["fields", -1], ["trade", 1], ["king", -1], ["army", 1]]:
					var cause := MarketCause.new()
					cause.code = brought[0]
					cause.thousandths = month * int(brought[1]) * (1 if pool == "civil" else -1)
					shelf.causes.append(cause))
	var page := await __open(r)
	var seen: Dictionary[String, bool] = {}
	for place: String in ["", code]:
		for pool: String in GoodWorth.POOLS:
			page.show_place(place)
			page.show_pool(pool)
			await wait_process_frames(2)
			var lines := session.kernel.market.why(place, pool)
			var rows := page.reason_rows()
			assert_eq(rows.size(), lines.size())
			for i in mini(rows.size(), lines.size()):
				var line := lines[i]
				assert_eq(rows[i].words_text(), __why_words(place, pool, line.cause, line.gold), "%s %s" % [place, line.cause])
				assert_eq(rows[i].figure_text(), LawWords.points(line.gold))
				var label := rows[i].figure_label()
				assert_true(label.is_visible_in_tree())
				var ink := label.get_theme_color("font_color")
				if line.gold > 0:
					assert_gt(ink.r, ink.g, "dearer in red")
				else:
					assert_gt(ink.g, ink.r, "cheaper in green")
				seen["%s %s %s" % ["realm" if place == "" else "province", line.cause, line.gold > 0]] = true
	for place: String in ["realm", "province"]:
		for cause: String in ["trade", "king", "army"]:
			for dearer: bool in [true, false]:
				assert_true(seen.has("%s %s %s" % [place, cause, dearer]), "premise: %s %s %s" % [place, cause, dearer])


func test_the_opening_page_words_a_price_that_is_not_the_base() -> void:
	var r: GameRoot = await __court()
	__price_at("civil", 1450, 1450)
	var page := await __open(r)
	var names := session.kernel.names
	assert_eq(page.price_text(), Words.say(names, "economy.price", {"gold": "29", "base": "20"}))
	assert_eq(page.why_heading(), Words.say(names, "economy.head.civil.dear"))
	__price_at("civil", 600, 600)
	await wait_process_frames(3)
	assert_eq(page.price_text(), Words.say(names, "economy.price", {"gold": "12", "base": "20"}))
	assert_eq(page.why_heading(), Words.say(names, "economy.head.civil.cheap"))


func test_the_arrows_go_the_way_the_prices_went() -> void:
	var r: GameRoot = await __court()
	var page := await __open(r)
	for way: Array in [[1500, 700, true, false], [700, 1500, false, true], [1000, 1000, false, false]]:
		__price_at("civil", way[0], 1000)
		__price_at("strategic", way[1], 1000)
		await wait_process_frames(3)
		var bread := [way[2], way[3]]
		var arms := [way[3], way[2]]
		var cells: Array = [[page.get_node("%BreadTrend"), bread], [page.get_node("%ArmsTrend"), arms]]
		for row in page.province_rows():
			cells.append([row.bread_trend(), bread])
			cells.append([row.arms_trend(), arms])
		cells.append([page.realm_row().bread_trend(), bread])
		cells.append([page.realm_row().arms_trend(), arms])
		for cell: Array in cells:
			var shown := [(cell[0].get_node("Up") as Label).visible, (cell[0].get_node("Down") as Label).visible]
			assert_eq(shown, cell[1], "%s %s" % [cell[0].name, way])


func test_a_road_and_a_law_that_would_bring_the_price_down_stand_and_the_road_is_ordered() -> void:
	var r: GameRoot = await __court()
	var code := __cheap_grain_next_door()
	var page := await __open(r)
	page.show_place(code)
	await wait_process_frames(2)
	var road: EconomyLever = null
	var law: EconomyLever = null
	for row in page.lever_rows():
		if row.lever().kind == MarketLever.ROAD:
			road = row
		elif row.lever().law != "":
			law = row
	assert_not_null(road, "a road stands")
	assert_not_null(law, "a law stands")
	if road == null:
		return
	var price := ProvinceRoads.price_of(session.kernel.data, session.kernel.state, code)
	assert_string_contains(road.note_text(), Words.say(session.kernel.names, "economy.costs", {"gold": Msg.grouped(price)}))
	var own := session.kernel.state.realm.lord_gold
	var crown := session.kernel.state.realm.treasury
	watch_signals(page)
	await __click(r, road.button())
	assert_signal_emit_count(page, "ordered", 1)
	var outcome: OrderOutcome = get_signal_parameters(page, "ordered")[0]
	assert_true(outcome.ok, str(outcome.error))
	assert_eq(outcome.action_code, RealmOrders.WORKS)
	assert_eq(outcome.params, {"project": ProvinceRoads.PROJECT, "province": code})
	assert_true(ProvinceRoads.stands(session.kernel.state, code), "the road stands")
	assert_eq(session.kernel.state.realm.lord_gold, own - price, "out of the king's own purse")
	assert_eq(session.kernel.state.realm.treasury, crown)
	assert_eq(page.told_text(), Words.text(session.kernel.names,
		OrderPipeline.describe_effects(outcome.effects, session.kernel.data)))


func test_a_law_that_cannot_be_decreed_yet_is_greyed_with_its_price_and_the_reason() -> void:
	var r: GameRoot = await __court()
	session.fixture(func(s: GameState) -> void: s.country.rest_law("grain_ration", s.tick + 3))
	var page := await __open(r)
	var ration: EconomyLever = null
	for row in page.lever_rows():
		if row.lever().law == "grain_ration":
			ration = row
	assert_not_null(ration, "it stands, as it would bring the price down")
	if ration == null:
		return
	assert_true(ration.button().disabled)
	var levers := session.kernel.market.levers("", "civil")
	var at := levers.find_custom(func(lever: MarketLever) -> bool: return lever.law == "grain_ration")
	var said := MarketAhead._of(session.kernel.data, session.kernel.state, "", "civil", levers)
	assert_lt(said.gold(at), said.gold())
	assert_string_contains(ration.note_text(), Words.say(session.kernel.names, "economy.about", {"gold": Msg.grouped(said.gold(at))}))
	assert_string_contains(ration.note_text(), Words.text(session.kernel.names, levers[at].refused))


func test_the_table_opens_dearest_bread_first_again() -> void:
	var r: GameRoot = await __court(6)
	var page := await __open(r)
	var codes := func() -> Array: return page.province_rows().map(
		func(row: EconomyProvince) -> String: return row.code())
	var first: Array = codes.call()
	await __click(r, page.sort_button("name"))
	assert_ne(codes.call(), first, "premise: by name is another order")
	await __escape(r)
	await __open(r)
	assert_eq(codes.call(), first)
	assert_true(page.sort_button("civil").button_pressed)
	await __click(r, page.sort_button("civil"))
	var rising: Array = codes.call()
	await __escape(r)
	await __open(r)
	assert_eq(codes.call(), first, "dearest first, though it was left cheapest first")
	assert_ne(rising, first, "premise")


func test_the_middle_goes_back_to_its_top_with_another_place_or_goods() -> void:
	var r: GameRoot = await __court()
	var page := await __open(r)
	var middle: ScrollContainer = page.get_node("%Middle")
	(page.get_node("%Levers") as Control).custom_minimum_size.y = 2000.0   # more than the middle can show
	for turn: Callable in [page.show_place.bind(__first_province()), page.show_pool.bind("strategic")]:
		await wait_process_frames(2)
		middle.scroll_vertical = 300
		assert_gt(middle.scroll_vertical, 0, "premise: it was read down")
		turn.call()
		await wait_process_frames(2)
		assert_eq(middle.scroll_vertical, 0)


func test_a_realm_with_no_market_has_one_line_and_no_levers() -> void:
	var r: GameRoot = await __court()
	var page := await __open(r)
	session.fixture(func(s: GameState) -> void:
		for code: String in s.market.provinces.keys():
			s.market.close(code))
	await wait_process_frames(3)
	var none: Label = page.get_node("%NoMarket")
	assert_true(none.is_visible_in_tree())
	assert_eq(page.lever_rows().size(), 0)
	for node: String in ["Why", "Place", "Price", "Reasons", "Nothing", "Ahead", "Levers"]:
		assert_false((page.get_node("%" + node) as Control).is_visible_in_tree(), node)


func test_open_economy_brings_a_province_far_down_into_sight() -> void:
	var r: GameRoot = await __court()
	var page := await __open(r)
	var code: String = page.province_rows()[-1].code()
	var list: ScrollContainer = page.get_node("%List")
	var last := page.province_rows()[-1]
	assert_false(list.get_global_rect().encloses(last.get_global_rect()), "premise: it starts out of sight")
	await __escape(r)
	r.tools.open_economy(code)
	await wait_process_frames(3)
	var chosen: EconomyProvince = page.province_rows().filter(
		func(row: EconomyProvince) -> bool: return row.code() == code)[0]
	assert_true(list.get_global_rect().grow(1.0).encloses(chosen.get_global_rect()),
		"%s in %s" % [chosen.get_global_rect(), list.get_global_rect()])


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
	var button := card.prices_button()
	var stood := [Vector2.INF]
	await wait_until(func() -> bool:   # the left column slides in: its button is pressed once it has come to rest
		var at := button.global_position
		var rests: bool = at.x >= 0.0 and at == stood[0]
		stood[0] = at
		return rests, 5.0)
	await __click(r, button)
	assert_true(r.economy_screen().visible)
	assert_eq(r.economy_screen().place(), code)
