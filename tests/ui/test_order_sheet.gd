extends SessionTest
## The sheet of an order (OrderSheet): it opens from the card's button, says what the order asks and brings, sends it once
## for the one chosen, and sends nothing when it is left. The burning of an enemy camp (BurnCampOrder). Every press is the
## mouse's.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var __panel: MapDetailPanel
var __host := ""


func before_each() -> void:
	session.run(&"start_campaign", [42])
	var data := session.kernel.data
	__host = Play.host(data, RaidHost.ROLE_MAIN)
	session.fixture(func(s: GameState) -> void:
		SuiteData.summoned(data, s)
		s.metrics["treasury"] = 1000
		for row in data.raid_hosts:
			if row.host_code == __host:
				EnemyAi.spawn(data, s, row)
		EnemyMuster.ensure_depots(data, s)
		HostMind.edit_of(s, __host).enter(HostMind.MODE_ADVANCE, true)
		s.sight.enemy_food_news.append(EnemyFoodNews.make(__host, s.absolute_day(), Sighting.SEEN, EnemyFood.AMPLE, HostMind.home_m(data, s, __host), "")))
	session.clock.set_speed(0)
	__panel = MapDetailPanel.create()
	__panel.position = Vector2(10, 10)
	__panel.size = Vector2(260, 600)
	add_child_autofree(__panel)
	__panel.show_target(MapTarget.camp(__host))
	await wait_process_frames(2)


func __sheet() -> OrderSheet:
	return __panel.find_children("*", "OrderSheet", true, false)[0]


func __press(button: Control) -> void:
	var at := button.get_global_rect().get_center()
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = down
		press.position = at
		press.global_position = at
		get_viewport().push_input(press, true)
	await wait_process_frames(3)


func __open() -> OrderSheet:
	var button := __panel.actions_box().get_child(0) as Button
	assert_false(button.disabled, button.tooltip_text)
	await __press(button)
	return __sheet()


func __marches() -> Array:
	var out: Array = []
	for code: String in session.kernel.state.regiments:
		var order := CourierSystem.riding_march(session.kernel.state, code)
		if order != null and order.burn != "":
			out.append([code, order.burn])
	return out


func test_the_camp_s_card_opens_the_sheet_and_says_all_it_costs() -> void:
	var sheet := await __open()
	assert_true(sheet.visible)
	assert_eq(sheet.get_node("%Name").text, "Burn the camp")
	for fact in ["burn_ride", "burn_march", "burn_food", "burn_guard", "burn_town", "burn_host", "burn_depot"]:
		assert_not_null(sheet.get_node("%Facts").get_node_or_null("Fact_" + fact), fact)
	assert_eq(sheet.get_node("%Choices").get_children().filter(func(c: Control) -> bool: return c.visible).size(),
		int(LookTables.number("ui_sheet_choices")))
	assert_string_contains(sheet.get_node("%Give").text, "gold")
	assert_gt(sheet.global_position.x, __panel.get_global_rect().end.x, "beside the card, not over it")


func test_it_is_as_tall_as_its_words_and_starts_at_the_card_s_top() -> void:
	var sheet := await __open()
	await wait_process_frames(3)
	assert_eq(sheet.size.y, sheet.get_combined_minimum_size().y)
	assert_eq(sheet.global_position.y, maxf(__panel.global_position.y, OrderSheet.GAP))


func test_it_sends_the_one_chosen_and_the_price_is_what_it_said() -> void:
	var sheet := await __open()
	var second: Button = sheet.get_node("%Choices").get_children().filter(func(c: Control) -> bool: return c.visible)[1]
	var code: String = second.get_meta("code")
	await __press(second)
	assert_eq(sheet.get_node("%Choices").get_children().filter(func(c: Button) -> bool: return c.visible and c.button_pressed)
		.map(func(c: Button) -> String: return c.get_meta("code")), [code])
	var before := int(session.kernel.state.metrics["treasury"])
	var said: String = sheet.get_node("%Give").text
	await __press(sheet.get_node("%Give"))
	assert_eq(__marches(), [[code, __host]])
	assert_string_contains(said, "%d gold" % (before - int(session.kernel.state.metrics["treasury"])))
	assert_false(sheet.visible)


func test_cancel_and_escape_send_nothing() -> void:
	var sheet := await __open()
	await __press(sheet.get_node("%Cancel"))
	assert_false(sheet.visible)
	await __open()
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	get_viewport().push_input(escape)
	await wait_process_frames(2)
	assert_false(sheet.visible)
	assert_eq(__marches(), [])


func test_while_time_runs_it_says_why_it_waits() -> void:
	var sheet := await __open()
	session.clock.set_speed(1)
	await wait_process_frames(2)
	assert_true(sheet.get_node("%Give").disabled)
	assert_ne(sheet.get_node("%Why").text, "")
	session.clock.set_speed(0)
	await wait_process_frames(2)
	assert_false(sheet.get_node("%Give").disabled)


func test_a_burned_camp_offers_nothing_and_says_so() -> void:
	session.fixture(func(s: GameState) -> void: HostDepots.burn(s, __host))
	__panel.show_target(MapTarget.camp(__host))
	await wait_process_frames(2)
	var button := __panel.actions_box().get_child(0) as Button
	assert_true(button.disabled)
	assert_string_contains(button.tooltip_text, "burned already")


func test_another_card_closes_it() -> void:
	var sheet := await __open()
	__panel.show_target(MapTarget.burg(session.kernel.data.burgs.keys()[0]))
	await wait_process_frames(2)
	assert_false(sheet.visible)


func test_it_goes_with_the_card_and_does_not_come_back_by_itself() -> void:
	var sheet := await __open()
	__panel.show_target(null)
	await wait_process_frames(2)
	assert_false(sheet.is_visible_in_tree())
	__panel.show_target(MapTarget.camp(__host))
	await wait_process_frames(2)
	assert_false(sheet.is_visible_in_tree())


func test_the_land_is_laid_waste_from_its_own_sheet() -> void:
	var data := session.kernel.data
	var mine: String = MapOwnership.provinces_of(data, session.kernel.state, data.resolve_realm("player_realm"))[0]
	__panel.show_target(MapTarget.province(mine))
	await wait_process_frames(2)
	var button: Button = __panel.actions_box().get_children().filter(func(b: Control) -> bool: return b.name.begins_with(ScorchedLand.ORDER))[0]
	button.pressed.emit()
	await wait_process_frames(3)
	var sheet := __sheet()
	assert_eq(sheet.get_node("%Name").text, "Lay the land waste")
	assert_false(sheet.get_node("%Choice").visible, "nobody is to be chosen")
	for fact in ["waste_forage", "waste_back", "waste_ride", "waste_yield", "waste_people", "waste_council"]:
		assert_not_null(sheet.get_node("%Facts").get_node_or_null("Fact_" + fact), fact)
	var before := int(session.kernel.state.metrics["treasury"])
	var said: String = sheet.get_node("%Give").text
	await __press(sheet.get_node("%Give"))
	assert_eq(session.kernel.state.couriers.map(func(c: Courier) -> String: return c.wastes()), [mine])
	assert_string_contains(said, "%d gold" % (before - int(session.kernel.state.metrics["treasury"])))
	assert_false(sheet.visible)
