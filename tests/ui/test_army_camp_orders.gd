extends SessionTest
## The rows on a regiment's camp in the map's menu (ArmyCampOrders): make one, train in it, take it down,
## each at the price it names, or greyed with the reason.
const SuiteData := preload("res://tests/suite_data.gd")
const FakeMap := preload("res://tests/ui/fake_order_map.gd")

var _menu: ArmyOrderMenu
var _map: FakeMap
var _code := ""


func before_each() -> void:
	session.run(&"start_campaign", [42])
	var data := session.kernel.data
	session.fixture(func(s: GameState) -> void:
		s.metrics["treasury"] = 5000
		s.foes.clear())
	_code = ArmyTraining.under_orders(data, session.kernel.state)[0]
	__put(false)
	_menu = ArmyOrderMenu.new()
	add_child_autofree(_menu)
	_map = FakeMap.new()
	add_child_autofree(_map)
	_menu.follow(_map)
	session.clock.set_speed(1)   # the camp's orders need no paused clock


func after_each() -> void:
	session.clock.set_speed(0)


## The regiment stands in the open, on ground that takes a camp or, `steep`, does not.
func __put(steep: bool) -> void:
	var data := session.kernel.data
	var centre := Units.at_m(data, session.kernel.state, _code)
	for ring in range(2, 60):
		for step in 24:
			var at := centre + Vector2i((Vector2.from_angle(TAU * step / 24.0) * ring * 5000.0).round())
			var px := MapCoords.metres_to_pack(data, at)
			if MapEconomy.contains_land(data, px) and CampSystem.too_steep(data, at) == steep \
					and not data.burgs.values().any(func(b: Burg) -> bool: return b.at.distance_to(px) < 6.0):
				session.fixture(func(s: GameState) -> void:
					var e := Regiment.edit_of(s, _code)
					e.x_m = at.x
					e.y_m = at.y
					e.order = ArmySystem.ORDER_GARRISON
					e.camp_town = ""
					e.camp_state = null
					for town: String in s.town_seat.keys():
						if s.town_seat[town] == _code:
							s.town_seat.erase(town))
				return
	fail_test("no such place")


func __encamp() -> void:
	session.fixture(func(s: GameState) -> void:
		var camp := Regiment.edit_of(s, _code).camp_part()
		camp.phase = CampSystem.CAMPED
		camp.build_progress = CampSystem.WHOLE
		camp.site = Regiment.Site.new(s.regiments[_code].at()))


func __open() -> void:
	_map.army_menu_requested.emit(_code, Vector2(10, 10))


func __said(key: String, gold: int) -> String:
	return Words.text(session.kernel.data, session.kernel.state,
		Msg.make("order.foe.with_cost", {"order": Msg.make(key), "gold": gold}))


## Presses the open menu's camp row `n`, `key` its words: the price it names is what the treasury loses.
func __press(n: int, key: String) -> void:
	var at := _menu.get_item_index(ArmyOrderMenu.ROW_BASE + n)
	assert_false(_menu.is_item_disabled(at), _menu.get_item_tooltip(at))
	var said := _menu.get_item_text(at)
	var before := float(session.kernel.state.metrics["treasury"])
	_menu.id_pressed.emit(ArmyOrderMenu.ROW_BASE + n)
	await wait_process_frames(2)
	assert_eq(said, __said(key, roundi(before - float(session.kernel.state.metrics["treasury"]))))


func test_a_regiment_in_the_field_is_offered_a_camp() -> void:
	__open()
	assert_eq(_menu.get_item_index(ArmyOrderMenu.ROW_BASE + 1), -1, "nothing to train in or to take down")
	await __press(0, "order.army.camp.label")
	assert_true(session.kernel.state.couriers.any(func(c: Courier) -> bool:
		return c.target == _code and c.first().action_code == CampOrders.PITCH))


func test_a_regiment_in_camp_trains_and_takes_it_down() -> void:
	__encamp()
	__open()
	var before: int = session.kernel.state.regiments[_code].training
	await __press(0, "order.army.train.label")
	assert_eq(session.kernel.state.regiments[_code].training, before + int(session.kernel.data.bal("drill_training")))
	__open()
	assert_true(_menu.is_item_disabled(_menu.get_item_index(ArmyOrderMenu.ROW_BASE)), "it waits before it drills again")
	await __press(1, "order.army.camp_strike.label")


func test_steep_ground_greys_the_row_with_the_reason() -> void:
	__put(true)
	__open()
	var at := _menu.get_item_index(ArmyOrderMenu.ROW_BASE)
	assert_true(_menu.is_item_disabled(at))
	assert_eq(_menu.get_item_tooltip(at), Words.text(session.kernel.data, session.kernel.state,
		Msg.make("order.refused.camp_too_steep", {"regiment": _code})))


func test_the_march_of_one_in_camp_says_the_camp_stays() -> void:
	__open()
	assert_eq(_menu.get_item_text(0), Words.text(session.kernel.data, session.kernel.state, session.kernel.data.army_orders[0].named()))
	__encamp()
	__open()
	assert_eq(_menu.get_item_text(0), Words.text(session.kernel.data, session.kernel.state, Msg.make("order.army.march_out.label")))
