extends GutTest
## The interface's sounds (InterfaceSounds, interface_sounds.csv): every take is there, one press
## of a real button is one sound, and what it asks for at once is heard as the highest of it.

var __heard: Array[String] = []
var __takes: Array[String] = []
var __sounds: InterfaceSounds
var __button: Button


func before_each() -> void:
	__heard.clear()
	__takes.clear()
	__sounds = InterfaceSounds.new({"ui_sound_hold_s": 0.0, "ui_sound_quiet_s": 0.2})
	__sounds.heard.connect(func(kind: String, take: String) -> void:
		__heard.append(kind)
		__takes.append(take))
	add_child_autofree(__sounds)
	__button = Button.new()
	__button.size = Vector2(100, 40)
	__button.position = Vector2(20, 20)
	add_child_autofree(__button)
	await wait_process_frames(1)


func __click() -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = __button.get_global_rect().get_center()
		event.global_position = event.position
		get_viewport().push_input(event, true)


## Past the hold and the quiet after it.
func __settle() -> void:
	await wait_process_frames(3)
	__sounds._process(1.0)


func test_every_kind_has_its_takes() -> void:
	var table := LookTables.all().interface_sounds
	for kind: String in ["button", "switch", "refused", "unit", "order", "person", "card",
			"open", "close", "letter", "page", "seal", "coin"]:
		assert_true(table.has(kind), kind)
		if not table.has(kind):
			continue
		assert_gt(table[kind].takes.size(), 1, "%s has takes to turn" % kind)
		for take: String in table[kind].takes:
			assert_true(FileAccess.file_exists(take), take)


func test_one_press_is_one_sound_and_no_take_twice_running() -> void:
	for i in 6:
		__click()
		await __settle()
	assert_eq(__heard.count("button"), 6, "one for each press")
	for i in range(1, __takes.size()):
		assert_ne(__takes[i], __takes[i - 1])


func test_hovering_is_silent() -> void:
	var event := InputEventMouseMotion.new()
	event.position = __button.get_global_rect().get_center()
	get_viewport().push_input(event, true)
	await __settle()
	assert_eq(__heard.size(), 0)


func test_of_what_a_press_asks_for_the_highest_is_heard() -> void:
	__button.pressed.connect(func() -> void:
		InterfaceSounds.play(__button, "seal")
		InterfaceSounds.play(__button, "coin"))
	__click()
	await __settle()
	assert_eq(__heard, ["seal"] as Array[String])


func test_a_dead_button_refuses() -> void:
	__button.disabled = true
	__click()
	await __settle()
	assert_eq(__heard, ["refused"] as Array[String])


func test_a_sheet_is_heard_to_open_and_to_close() -> void:
	var sheet := Panel.new()
	sheet.visible = false
	add_child_autofree(sheet)
	InterfaceSounds.watch(sheet)
	sheet.visible = true
	await __settle()
	sheet.visible = false
	await __settle()
	assert_eq(__heard, ["open", "close"] as Array[String])


func test_a_button_may_be_silent() -> void:
	InterfaceSounds.set_kind(__button, "")
	__click()
	await __settle()
	assert_eq(__heard.size(), 0)


func test_two_sheets_put_away_at_once_are_heard_once() -> void:
	__sounds.ask("close")
	await wait_process_frames(3)
	__sounds.ask("close")
	await __settle()
	assert_eq(__heard, ["close"] as Array[String])


func test_an_orders_answer_is_heard() -> void:
	var paid := OrderOutcome.new("ARMY_RECRUIT")
	paid.effects.append(Change.OfMetric.new("treasury", -40.0))
	assert_eq(Session.heard_as(paid), "coin")
	assert_eq(Session.heard_as(OrderOutcome.new("ARMY_DRILL")), "order")
	assert_eq(Session.heard_as(OrderOutcome.refused("ARMY_DRILL", Msg.make("x"))), "refused")
	assert_eq(Session.heard_as(OrderOutcome.new("DECREE_LAW")), "")
	for code: String in ["ARMY_MARCH", "SUPPLY_POINT_SET", "SUPPLY_CARRY_SET", "ARMY_GARRISON"]:
		var sent := OrderOutcome.new(code)
		sent.effects.append(Change.OfMetric.new("treasury", -3.0))
		assert_eq(Session.heard_as(sent), "order", "%s goes to the men: its courier's gold is not heard" % code)
	var drilled := OrderOutcome.new("ARMY_DRILL")
	drilled.effects.append(Change.OfMetric.new("treasury", -40.0))
	assert_eq(Session.heard_as(drilled), "coin", "a drill is bought")


## GameRoot makes the player, and its title's buttons are heard.
func test_the_game_has_one() -> void:
	__sounds.free()
	var root: GameRoot = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(root)
	await wait_process_frames(2)
	assert_not_null(get_tree().get_first_node_in_group(InterfaceSounds.GROUP))
