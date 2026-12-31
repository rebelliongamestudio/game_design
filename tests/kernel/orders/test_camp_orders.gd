extends GutTest
## The king's orders on a regiment's camp (CampOrders; GAME_RULES.md, "Camps" and "Drill"): who may be
## told to make one or to take it down, what the courier's arrival does, and the drill of one regiment.

const SuiteData := preload("res://tests/suite_data.gd")

var data: DataRepository
var s: GameState
var orders: ActionSystem
var code := ""
var other := ""
var field := Vector2i.ZERO


func before_each() -> void:
	data = SuiteData.repo()
	s = SuiteData.campaign(data, 44)
	s.force.foes.clear()
	SuiteData.clear_hosts(s)
	s.realm.treasury = 100000.0
	orders = ActionSystem.new(data)
	var serving := ArmyTraining.under_orders(data, s)
	code = serving[0]
	other = serving[1]
	field = __ground(false)
	__put(code, field)
	__put(other, field + Vector2i(0, 3000))


## Open ground far from every town, which takes a camp or, `steep`, does not.
func __ground(steep: bool) -> Vector2i:
	var centre := Units.at_m(data, s, code)
	for ring in range(2, 60):
		for step in 24:
			var at := centre + Vector2i((Vector2.from_angle(TAU * step / 24.0) * ring * 5000.0).round())
			var px := MapCoords.metres_to_pack(data, at)
			if MapEconomy.contains_land(data, px) and CampSystem._too_steep(data, at) == steep \
					and not data.burgs.values().any(func(b: Burg) -> bool: return b.at.distance_to(px) < 6.0):
				return at
	fail_test("no such place")
	return centre


func __put(unit: String, at: Vector2i) -> void:
	var e := Regiment.edit_of(s, unit)
	e.x_m = at.x
	e.y_m = at.y
	e.dest_x_m = at.x
	e.dest_y_m = at.y
	e.order = ArmySystem.ORDER_GARRISON
	e.camp_town = ""
	e.camp_state = null
	for town: String in s.land.seated.keys():
		if s.land.town(town).seat == unit:
			s.land.seat_unit(town, "")


func __encamp(unit: String) -> void:
	var camp := Regiment.edit_of(s, unit).camp_part()
	camp.phase = CampSystem.CAMPED
	camp.build_progress = CampSystem.WHOLE
	camp.site = Regiment.Site.new(s.force.regiments[unit].at())


func __order(action: String, unit: String) -> ActionRequest:
	return ActionRequest.make(action, {"regiment": unit})


func __why(action: String, unit: String) -> String:
	return Msg.key_of(orders.validate(__order(action, unit), s))


func __ride() -> void:
	for i in 60:
		if s.post.couriers.is_empty():
			return
		CourierArrivals.ride_day(data, s)


# --- Make camp, take it down ---------------------------------------------------------------

func test_the_order_rides_and_the_work_begins_when_it_arrives() -> void:
	var out := orders.execute(__order(CampOrders.PITCH, code), s)
	assert_true(out.ok)
	assert_eq(s.post.couriers.size(), 1)
	assert_true(s.force.regiments[code].camp_state == null, "nothing moves until he arrives")
	__ride()
	assert_true(CampSystem.is_building(s.force.regiments[code]))
	assert_eq(s.force.regiments[code].camp_state.last_updated_day, s.absolute_day(), "it begins tomorrow")


func test_the_kings_own_order_is_done_from_that_hour() -> void:
	CourierArrivals.deliver_local(data, s, code, CourierOrder.new(CampOrders.PITCH))
	CampSystem.work_substep(data, s, 10)
	assert_gt(CampSystem.standing(s.force.regiments[code]), 0)


func test_a_column_told_to_camp_halts_for_it() -> void:
	ArmyRoute.set_march_m(data, s, code, field + Vector2i(40000, 0))
	assert_eq(s.force.regiments[code].order, ArmySystem.ORDER_MARCH)
	assert_eq(__why(CampOrders.PITCH, code), "")
	CourierArrivals.deliver_local(data, s, code, CourierOrder.new(CampOrders.PITCH))
	assert_eq(s.force.regiments[code].order, ArmySystem.ORDER_GARRISON)
	assert_true(CampSystem.is_building(s.force.regiments[code]))


func test_one_that_finds_steep_ground_writes_that_it_has_no_camp() -> void:
	__put(code, __ground(true))
	assert_eq(__why(CampOrders.PITCH, code), "order.refused.camp_too_steep")
	Regiment.edit_of(s, code).order = ArmySystem.ORDER_MARCH
	assert_eq(__why(CampOrders.PITCH, code), "", "where it will halt nobody knows yet")
	Regiment.edit_of(s, code).order = ArmySystem.ORDER_GARRISON
	CampSystem.pitch(s, code, false)
	assert_eq(TickEngine.new(data).resolve_day(s).status, "complete")
	assert_false(CampSystem.is_building(s.force.regiments[code]))
	assert_true(s.post.missives.any(func(m: Missive) -> bool: return Msg.key_of(m.title) == "letter.title.no_camp"))


func test_who_is_refused_a_camp() -> void:
	__encamp(code)
	assert_eq(__why(CampOrders.PITCH, code), "order.refused.camp_stands")
	s.battle.add_battle(Battle.from_dict({"id": 1, "att": {"units": ["foe"]}, "def": {"units": [other]}}))
	assert_eq(__why(CampOrders.PITCH, other), "order.refused.camp_in_battle")
	Battle.take_off(s, Battle.ids(s))
	Regiment.edit_of(s, other).militia_town = String(data.burgs.keys()[0])
	assert_eq(__why(CampOrders.PITCH, other), "order.refused.militia_stays")
	Regiment.edit_of(s, other).militia_town = ""
	s.realm.treasury = 0.0
	assert_ne(__why(CampOrders.PITCH, other), "", "the courier and the stakes cost gold")
	s.realm.treasury = 1000.0
	var fleet := ""
	for r: Unit in Units.regiments_of(data, data.resolve_realm("player_realm"), s):
		if r.is_naval:
			fleet = r.regiment_code
	if fleet != "":
		assert_eq(__why(CampOrders.PITCH, fleet), "order.refused.fleet_no_camp")


func test_the_order_to_take_it_down() -> void:
	assert_eq(__why(CampOrders.STRIKE, code), "order.refused.no_camp")
	__encamp(code)
	assert_eq(__why(CampOrders.STRIKE, code), "")
	CourierArrivals.deliver_local(data, s, code, CourierOrder.new(CampOrders.STRIKE))
	assert_true(CampSystem.is_packing(s.force.regiments[code]))
	assert_eq(__why(CampOrders.STRIKE, code), "order.refused.camp_coming_down")
	for i in 5:
		CampSystem.work_substep(data, s, 10)
	assert_eq(CampSystem.standing(s.force.regiments[code]), 0)
	var late := CourierArrivals.deliver_local(data, s, code, CourierOrder.new(CampOrders.STRIKE))
	assert_eq(late.obeyed.type, Delivery.LAPSED, "a camp that is gone when he comes")


# --- The drill of one regiment -----------------------------------------------------------------

func test_one_regiment_drills_at_its_own_price_and_no_unrest_comes_of_it() -> void:
	__encamp(code)
	var before: int = s.force.regiments[code].training
	var others: int = s.force.regiments[other].training
	var unrest := s.realm.unrest
	var price := CampDrillOrder.price_of(data, s, code)
	var men := ArmySystem.fit_count(data, s, code)
	assert_almost_eq(float(price), men * data.bal("drill_gold_per_1000") / 1000.0, 10.0)
	var gold := s.realm.treasury
	assert_true(orders.execute(__order(CampOrders.DRILL, code), s).ok)
	assert_eq(s.force.regiments[code].training, before + int(data.bal("drill_training")))
	assert_eq(s.force.regiments[other].training, others)
	assert_eq(roundi(gold - s.realm.treasury), price)
	assert_eq(s.realm.unrest, unrest)
	assert_eq(s.post.couriers.size(), 0, "no courier carries it")


func test_each_regiment_waits_for_itself_and_the_army_apart() -> void:
	__encamp(code)
	__encamp(other)
	assert_eq(data.actions[CampOrders.DRILL].cooldown_ticks, data.actions[RealmOrders.DRILL].cooldown_ticks)
	orders.execute(__order(CampOrders.DRILL, code), s)
	assert_eq(__why(CampOrders.DRILL, code), "order.refused.cooldown")
	assert_eq(__why(CampOrders.DRILL, other), "")
	assert_ne(Msg.key_of(orders.validate(ActionRequest.make(RealmOrders.DRILL), s)), "order.refused.cooldown")
	s = SuiteData.reloaded(s)
	assert_eq(__why(CampOrders.DRILL, code), "order.refused.cooldown", "a save keeps it")
	s.tick += data.actions[CampOrders.DRILL].cooldown_ticks
	assert_eq(__why(CampOrders.DRILL, code), "")


func test_who_cannot_drill_alone() -> void:
	assert_eq(__why(CampOrders.DRILL, code), "order.refused.drill_no_camp")
	__encamp(code)
	Regiment.edit_of(s, code).camp_state.phase = CampSystem.BUILDING
	assert_eq(__why(CampOrders.DRILL, code), "order.refused.drill_no_camp", "not before it is finished")
	__encamp(code)
	Regiment.edit_of(s, code).training = int(data.bal("drill_training_most"))
	assert_eq(__why(CampOrders.DRILL, code), "order.refused.drill_known")
	Regiment.edit_of(s, code).training = int(data.bal("drill_training_most")) - 2
	orders.execute(__order(CampOrders.DRILL, code), s)
	assert_eq(s.force.regiments[code].training, int(data.bal("drill_training_most")))
	__encamp(other)
	s.battle.add_battle(Battle.from_dict({"id": 1, "att": {"units": ["foe"]}, "def": {"units": [other]}}))
	assert_eq(__why(CampOrders.DRILL, other), "order.refused.camp_in_battle")
	assert_eq(__why(CampOrders.DRILL, "nobody"), "order.refused.no_regiment")


func test_it_may_drill_and_march_off_the_same_day() -> void:
	__encamp(code)
	assert_true(orders.execute(__order(CampOrders.DRILL, code), s).ok)
	var trained: int = s.force.regiments[code].training
	ArmyRoute.set_march_m(data, s, code, field + Vector2i(40000, 0))
	assert_true(CampSystem.can_march(s, code, s.absolute_day()))
	assert_eq(s.force.regiments[code].training, trained)
