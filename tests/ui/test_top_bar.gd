extends SessionTest
## TopBar: the date and the purses with this tick's deltas.

func _bar() -> TopBar:
	var t: TopBar = load("res://scenes/hud/top_bar.tscn").instantiate()
	add_child_autofree(t)
	return t

## The crown's generated arms mark the lord's purse.
func test_the_crowns_arms_mark_the_lords_purse() -> void:
	session.run(&"start_campaign", [42])
	var bar := _bar()
	await wait_process_frames(2)
	var arms := HouseArms.texture_of_house(session.kernel.data, session.kernel.land, MapManors.crown(session.kernel.state))
	assert_not_null(arms, "the crown has arms")
	assert_same(bar.lord_crest().texture, arms)

func test_shows_tick_deltas_from_current_report() -> void:
	session.run(&"start_campaign", [42])
	session.run(&"next_tick")
	var t := _bar()
	await wait_process_frames(1)
	assert_ne(t.delta_text("treasury"), "",
		"income always moves treasury, so its delta column is filled")
	assert_true(t.delta_text("treasury").begins_with("+")
		or t.delta_text("treasury").begins_with("-"))

## The figure beside a purse is what the month did to it, the wages and the men's food with it; the
## king's own gift is listed in the tooltip and stands apart from the figure.
func test_the_monthly_figure_is_what_the_month_did_to_the_purse() -> void:
	session.run(&"start_campaign", [42])
	session.run(&"next_tick")
	var before := session.kernel.state.realm.treasury
	session.fixture(func(st: GameState) -> void: Purses.move(st, "treasury", -80.0, "a gift", true))
	session.run(&"next_tick")
	var t := _bar()
	await wait_process_frames(2)
	var month := session.kernel.state.realm.treasury - before + 80.0
	assert_string_contains(t.delta_text("treasury"), UiPalette.format_delta(roundi(month)))
	var tip := t.value_label("treasury").tooltip_text
	assert_string_contains(tip, Words.say(NameAnswers.of_the_tables(session.kernel.data), "world.month.salaries"))
	assert_string_contains(tip, "a gift")
	assert_gt(tip.find("a gift"), tip.find(Words.say(NameAnswers.of_the_tables(session.kernel.data), "ui.top.purse_ordered")))

## A treasury under nothing has no gold to spend as last month's had: the figure is what this month will bring it,
## and the tooltip says how much pay it will still owe.
func test_a_treasury_under_nothing_shows_what_this_month_settles() -> void:
	session.run(&"start_campaign", [42])
	session.run(&"next_tick")
	session.run(&"next_tick")   # a month lived
	var last := roundi(session.kernel.current_report.purses["treasury"].gained())
	session.fixture(func(s: GameState) -> void:
		for code: String in s.force.regiments:
			Regiment.edit_of(s, code).house_service.owed = 2000
		s.realm.treasury = -51.0)
	var t := _bar()
	await wait_process_frames(2)
	var shown := t.delta_text("treasury")
	var tip := t.value_label("treasury").tooltip_text
	assert_string_contains(tip, "last month %+d" % last)
	var tick := session.kernel.state.tick
	for day in Calendar.DAYS_PER_TICK:
		clear_event()
		session.run(&"advance_day")
	assert_eq(session.kernel.state.tick, tick + 1, "the month has closed")
	var month := roundi(session.kernel.current_report.purses["treasury"].gained())
	assert_ne(month, last)
	assert_string_contains(shown, UiPalette.format_delta(month), "what the month settled")
	var owed := 0
	for code: String in session.kernel.state.force.regiments:
		owed += session.kernel.state.force.regiments[code].house_service.owed
	assert_gt(owed, 0)
	assert_string_contains(tip, "%s gold of the men's pay will still be owed" % Msg.grouped(owed))
	session.fixture(func(s: GameState) -> void:
		for code: String in s.force.regiments:
			Regiment.edit_of(s, code).house_service.owed = 0
		s.realm.treasury = 800.0)
	await wait_process_frames(2)
	assert_string_contains(t.delta_text("treasury"), UiPalette.format_delta(month), "one with gold shows the month that closed")
	assert_string_contains(t.value_label("treasury").tooltip_text, "last month %+d" % month)


## A reading takes several frames and the days may come faster: the one under way is told, then the next begins.
func test_a_reading_under_way_is_told_though_days_go_on() -> void:
	session.run(&"start_campaign", [42])
	session.run(&"next_tick")
	session.run(&"next_tick")   # a month lived
	clear_event()
	var t := _bar()
	await wait_process_frames(2)
	LookTables.numbers["frame_share_ms"] = 6.0
	session.frame_share = autofree(FrameShare.new())
	session.frame_share.steps_a_frame = 1
	session.fixture(func(s: GameState) -> void: s.realm.treasury = -51.0)
	var before := t.value_label("treasury").tooltip_text
	var told := false
	for i in 400:
		if i % 5 == 0:
			session.fixture(func(s: GameState) -> void: s.realm.lord_gold += 1.0)   # the state moves
		session.frame_share.share_out()
		told = told or t.value_label("treasury").tooltip_text != before
	LookTables.numbers["frame_share_ms"] = 0.0
	session.frame_share = null
	assert_true(told, "it is told while the state goes on moving")


## Icons instead of words, each with a floating
## tooltip; the values keep their seams.
func test_metrics_show_as_icons_with_tooltips() -> void:
	session.run(&"start_campaign", [42])
	var t := _bar()
	await wait_process_frames(1)
	for m in TopBar.ORDER + TopBar.LORD:
		var icon := t.icon_for(m)
		assert_not_null(icon, "%s has an icon" % m)
		assert_ne(icon.tooltip_text, "", "%s explains itself on hover" % m)
	assert_eq(t.icon_for("treasury").glyph(), "coin")

## The clock: pause, play, 2x and 4x beside the date; the
## lit one is the session's clock speed, and the date reads to the day.
func test_the_clock_buttons_set_the_speed_and_the_date_reads_the_day() -> void:
	session.run(&"start_campaign", [42])
	session.clock.set_speed(0)
	var t := _bar()
	await wait_process_frames(1)
	assert_string_contains(t.find_child("DateLabel", true, false).text, "Year 1")
	# the day of the season on the brass dial, the season and year written beside it: the date
	# as a letter of the day writes it, a season's second month too
	session.fixture(func(s: GameState) -> void:
		s.tick = 2
		s.day = 2)
	t.refresh()
	var dial: BrassDial = t.find_child("DateDial", true, false)
	assert_not_null(dial, "the date is a brass dial")
	assert_eq(dial.day, 32)
	assert_string_starts_with(dial.tooltip_text, Words.text(null, Calendar.date_of_day(session.kernel.state.absolute_day())))
	assert_string_contains(dial.tooltip_text, "Spring 60, Year 1", "and the day the month closes")
	assert_string_contains(t.find_child("DateLabel", true, false).text,
		Calendar.season_name(session.kernel.state.tick))
	assert_not_null(t.clock_button(0))
	assert_not_null(t.clock_button(1))
	assert_not_null(t.clock_button(2))
	assert_not_null(t.clock_button(4))
	assert_true(t.clock_button(0).button_pressed, "paused at the start")
	t.clock_button(2).pressed.emit()
	assert_eq(session.clock.speed, 2)
	await wait_process_frames(1)
	assert_true(t.clock_button(2).button_pressed)
	assert_false(t.clock_button(0).button_pressed)
	# Another bar (another screen's) follows the same clock.
	var other := _bar()
	await wait_process_frames(1)
	assert_true(other.clock_button(2).button_pressed)
	session.clock.set_speed(0)
	await wait_process_frames(1)
	assert_true(other.clock_button(0).button_pressed)
	assert_true(t.clock_button(0).button_pressed)

## Right after a month's settlement every province is stale and the first
## realm read recomputes them all; the bar shows the settled month's report
## at once and leaves that read to what is left of a frame (FrameShare), off the tick's own.
func test_the_months_figures_wait_for_a_share_of_a_frame_after_the_settlement() -> void:
	LookTables.numbers["frame_share_ms"] = 6.0
	session.frame_share = autofree(FrameShare.new())
	session.run(&"start_campaign", [42])
	var bar := _bar()
	await wait_process_frames(2)
	# A month's days compute every province in buckets (RealmEconomy.step_day);
	# next_tick jumps straight to the settlement, so warm them here as the days
	# would have, or the settlement's own reads (Intel's wealth tiers, every
	# province) count against the bar.
	var st := session.kernel.state
	for code: String in RealmEconomy._layout(session.kernel.data, st).province_codes:
		RealmEconomy.province(session.kernel.data, st, code)
	var before := RealmEconomy.compute_count
	session.run(&"next_tick")
	assert_eq(RealmEconomy.compute_count, before, "the tick's frame recomputes no province for the bar")
	for m in ["treasury", "lord_gold"]:
		assert_eq(bar.metric_text(m), UiPalette.format_int(int(session.kernel.state.realm.figure(m))), "%s shows at once" % m)
	session.frame_share.steps_a_frame = 1
	for i in 3:
		before = RealmEconomy.compute_count
		session.frame_share.share_out()
		assert_eq(RealmEconomy.compute_count, before + 1, "one province a step")
	session.frame_share.steps_a_frame = 1000
	session.frame_share.share_out()
	LookTables.numbers["frame_share_ms"] = 0.0
	session.frame_share = null
	var ahead := MonthAhead._of(session.kernel.data, session.kernel.state)
	assert_eq(bar.monthly_text("treasury"), "%+d" % ahead.brings["treasury"], "and the month's figures follow")
	assert_eq(bar.monthly_text("lord_gold"), "%+d" % ahead.brings["lord_gold"])


## Until a month has been lived there is no last month to speak of: the figure beside a purse is what this
## one will bring.
func test_before_a_month_has_been_lived_the_bar_speaks_of_this_one_alone() -> void:
	session.run(&"start_campaign", [42])
	session.run(&"next_tick")
	var bar := _bar()
	await wait_process_frames(2)
	var ahead := MonthAhead._of(session.kernel.data, session.kernel.state)
	for m in Purses.ALL:
		assert_eq(bar.delta_text(m), Words.say(NameAnswers.of_the_tables(session.kernel.data), "card.per_month",
			{"count": _change(m, ahead.brings[m], UiPalette.format_delta(ahead.brings[m]))}), m)
		assert_does_not_have(bar.value_label(m).tooltip_text.split(" "), "last", m)
	assert_lt(ahead.brings["grain"], int(RealmEconomy.purses(session.kernel.data, session.kernel.state).crown.civil),
		"the court's ration comes off what comes in")

## What the bar writes for a purse's stock: goods in carts.
func _stored(purse: String, units: int) -> String:
	var pool := GoodsFigure.pool_of(purse)
	return UiPalette.format_int(units) if pool == "" else Carts.stored(units, pool, session.kernel.data)


## A purse's change as the bar writes it: goods in carts with their sign, gold as `gold` says.
func _change(purse: String, units: int, gold: String) -> String:
	var pool := GoodsFigure.pool_of(purse)
	return gold if pool == "" else Carts.signed(units, pool, session.kernel.data)


## Two purses: the crown's row — treasury, strategic and
## civil goods under a crown — and the lord's own purse under the house's
## arms, each with what the month brings (MonthAhead). Nothing
## else is in the bar: the realm's temper is on the country card.
func test_the_bar_shows_the_crowns_pools_and_the_lords_purse() -> void:
	session.run(&"start_campaign", [42])
	var bar := _bar()
	await wait_process_frames(2)
	var ahead := MonthAhead._of(session.kernel.data, session.kernel.state)
	for m in Purses.ALL:
		assert_eq(bar.metric_text(m), _stored(m, int(session.kernel.state.realm.figure(m))), m)
		assert_eq(bar.monthly_text(m), _change(m, ahead.brings[m], "%+d" % ahead.brings[m]), m)
	assert_gt(int(session.kernel.state.realm.lord_gold), 0, "the lord starts with what his towns hold")
	assert_not_null(bar.crown_mark(), "a crown marks the realm's pools")
	assert_not_null(bar.lord_crest(), "the house's arms mark the lord's purse")
	assert_ne(bar.crown_mark().tooltip_text, bar.lord_crest().tooltip_text, "and each says whose it is")
	for gone in ["unrest", "legitimacy", "army_quality", "church_opinion"]:
		assert_null(bar.icon_for(gone), "%s moved to the country card" % gone)
	# ONE change a pool, the two purses
	# in one grid so their columns line up, and the strip's content clear of
	# the frame's ornament.
	for m in TopBar.ORDER + TopBar.LORD:
		var labels := bar.cell_of(m).get_children().filter(func(c: Node) -> bool: return c is Label)
		assert_eq(labels.size(), 2, "%s: its stock and ONE change, not two" % m)
	bar.size = Vector2(1280, bar.bar_height())
	await wait_process_frames(3)
	var crown_cell := bar.cell_of("treasury").get_global_rect()
	var lord_cell := bar.cell_of("lord_gold").get_global_rect()
	assert_almost_eq(lord_cell.position.x, crown_cell.position.x, 0.5, "the lord's gold stands in the crown's column")
	assert_gt(lord_cell.position.y, crown_cell.position.y, "under it")
	var frame: Control = bar.get_node("%Bar")
	var style := frame.get_theme_stylebox("panel")
	var inner := frame.get_global_rect()
	var menu := (bar.get_node("%MenuButton") as Control).get_global_rect()
	assert_lte(menu.end.x, inner.end.x - style.content_margin_right + 0.5, "MENU stands inside the frame")
	assert_gte(menu.position.y, inner.position.y + style.content_margin_top - 0.5, "below its top rule")


## Sets every market's bread to `price` per mille of the base, `before` what it was a month ago.
func __bread_at(price: int, before: int) -> void:
	session.fixture(func(s: GameState) -> void:
		for code: String in ProvinceMarkets.codes(s):
			var shelf := s.market.market_to_write(code).civil
			shelf.price = price
			shelf.before = before)


func test_the_bar_says_what_bread_fetches_over_the_realm() -> void:
	session.run(&"start_campaign", [42])
	var t := _bar()
	await wait_process_frames(2)
	var bread := t.bread_price()
	assert_eq(bread.get_parent(), t.cell_of("grain"), "beside the crown's civil goods")
	assert_gt(session.kernel.market.gold_a_cart("", "civil"), 0, "premise: the realm has markets")
	assert_true(bread.visible)
	assert_eq(bread.text, "Bread %d" % session.kernel.market.gold_a_cart("", "civil"))
	__bread_at(1700, 1700)
	await wait_process_frames(2)
	var dear := bread.text
	clear_event()
	session.run(&"next_tick")
	await wait_process_frames(2)
	assert_eq(bread.text, "Bread %d" % session.kernel.market.gold_a_cart("", "civil"), "and follows it after a month")
	assert_ne(bread.text, dear, "premise: the month moved the price")


func test_the_bread_arrow_goes_the_way_the_price_went() -> void:
	session.run(&"start_campaign", [42])
	var t := _bar()
	await wait_process_frames(2)
	var up: Label = t.bread_price().get_node("Up")
	var down: Label = t.bread_price().get_node("Down")
	__bread_at(1500, 1000)
	await wait_process_frames(2)
	assert_true(up.visible and not down.visible, "dearer")
	assert_eq(up.get_theme_color("font_color"), UiPalette.bad_color())
	__bread_at(700, 1000)
	await wait_process_frames(2)
	assert_true(down.visible and not up.visible, "cheaper")
	assert_eq(down.get_theme_color("font_color"), UiPalette.good_color())
	__bread_at(1200, 1200)
	await wait_process_frames(2)
	assert_false(up.visible or down.visible, "where it has not moved there is no arrow")


func test_a_realm_without_a_market_has_no_price_of_bread_in_the_bar() -> void:
	session.run(&"start_campaign", [42])
	var t := _bar()
	await wait_process_frames(2)
	session.fixture(func(s: GameState) -> void:
		for code: String in ProvinceMarkets.codes(s):
			s.market.close(code))
	await wait_process_frames(2)
	assert_false(t.bread_price().visible)


## The hint is worked out when it is asked for: the price, then the causes of the most gold either way.
func test_the_bread_hint_says_the_price_and_its_three_chief_causes() -> void:
	session.run(&"start_campaign", [44])
	for month in 8:
		clear_event()
		session.run(&"next_tick")
	var t := _bar()
	await wait_process_frames(2)
	var gold := session.kernel.market.gold_a_cart("", "civil")
	var lines := t.bread_price().get_tooltip().split("\n")
	assert_string_contains(lines[0], "%d gold a cart" % gold)
	assert_string_contains(lines[0], "a month ago")
	assert_string_contains(lines[0], "it is %d." % GoodsFigure.units_a_cart("civil", session.kernel.data))
	var why := session.kernel.market.why("", "civil")
	assert_gt(why.size(), 3, "premise: more pulls at the price than the hint says")
	var sizes := why.map(func(line: MarketCauses.Line) -> int: return absi(line.gold))
	sizes.sort()
	sizes.reverse()
	var told: Array[int] = []
	for at in range(1, lines.size() - 1):
		var figure := int(lines[at].get_slice(":", 0).replace("−", "-"))
		told.append(figure)
		var words := lines[at].substr(lines[at].find(":") + 2)
		assert_true(why.any(func(line: MarketCauses.Line) -> bool:
			return line.gold == figure and Words.text(session.kernel.names, line.told("", "civil")) == words),
			"a cause of the kernel's: " + lines[at])
	var ordered := told.duplicate()
	ordered.sort()
	ordered.reverse()
	assert_eq(told, ordered, "the dearest first")
	var most := told.map(func(figure: int) -> int: return absi(figure))
	most.sort()
	most.reverse()
	assert_eq(most, sizes.slice(0, 3), "the three of the most gold either way")
	assert_eq(lines[lines.size() - 1], "Click for the prices.")


func test_a_press_on_the_price_of_bread_asks_for_the_realms_prices() -> void:
	session.run(&"start_campaign", [42])
	var t := _bar()
	await wait_process_frames(2)
	watch_signals(session)
	t.bread_price().pressed.emit()
	assert_signal_emitted_with_parameters(session, "economy_requested", [""])


## The price takes no height and the strip still fits the narrowest window, in either language.
func test_the_price_of_bread_leaves_the_bar_as_high_and_as_wide_as_the_window() -> void:
	var was := TranslationServer.get_locale()
	session.run(&"start_campaign", [42])
	var t := _bar()
	for lang: String in ["en", "zh"]:
		TranslationServer.set_locale(lang)
		__bread_at(1500, 1000)
		await wait_process_frames(3)
		var with_it: Vector2 = (t.get_node("Bar") as Control).get_combined_minimum_size()
		assert_lte(with_it.x, 1280.0, lang + ": the strip fits the window")
		t.bread_price().visible = false
		await wait_process_frames(1)
		assert_eq((t.get_node("Bar") as Control).get_combined_minimum_size().y, with_it.y, lang + ": as high as without it")
		t.bread_price().visible = true
	TranslationServer.set_locale(was)
	await wait_process_frames(2)


## Reading the price weighs every market of the realm: it waits for a share of a frame, and what stood stands.
func test_the_price_of_bread_waits_for_a_share_of_a_frame() -> void:
	session.run(&"start_campaign", [42])
	var t := _bar()
	await wait_process_frames(2)
	var stood := t.bread_price().text
	LookTables.numbers["frame_share_ms"] = 6.0
	session.frame_share = autofree(FrameShare.new())
	__bread_at(1700, 1700)
	await wait_process_frames(2)
	assert_eq(t.bread_price().text, stood, "what stood stands")
	session.frame_share.steps_a_frame = 1000
	session.frame_share.share_out()
	LookTables.numbers["frame_share_ms"] = 0.0
	session.frame_share = null
	assert_eq(t.bread_price().text, "Bread %d" % session.kernel.market.gold_a_cart("", "civil"))
	assert_ne(t.bread_price().text, stood)


## A bar just laid has nothing to stand by: its first reading is made at once.
func test_the_first_reading_of_the_price_of_bread_does_not_wait() -> void:
	LookTables.numbers["frame_share_ms"] = 6.0
	session.frame_share = autofree(FrameShare.new())
	session.run(&"start_campaign", [42])
	var t := _bar()
	await wait_process_frames(2)
	LookTables.numbers["frame_share_ms"] = 0.0
	session.frame_share = null
	assert_true(t.bread_price().visible)
	assert_eq(t.bread_price().text, "Bread %d" % session.kernel.market.gold_a_cart("", "civil"))
