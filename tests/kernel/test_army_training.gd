extends GutTest
## The drill and the realm's army quality (ArmyTraining; GAME_RULES.md, "Drill"): who drills, what it
## costs, that it decides a battle, how it wears off, and that the figure is read and written by nobody.

const SuiteData := preload("res://tests/suite_data.gd")
const Field := preload("res://tests/battle_field.gd")
const Drawn := preload("res://tests/fixtures/battle_drawn_up.gd")
const FIELD := "metrics.army_quality"

var data: DataRepository
var s: GameState
var orders: ActionSystem


func before_each() -> void:
	data = SuiteData.repo()
	s = SuiteData.campaign(data, 44)
	orders = ActionSystem.new(data)
	s.metrics["treasury"] = 100000.0
	s.metrics["strategic"] = 1000.0


func __drill() -> OrderOutcome:
	return orders.execute(ActionRequest.make(RealmOrders.DRILL), s)


func __training(code: String) -> int:
	return s.regiments[code].training


## A house's regiment that does not serve.
func __at_home() -> String:
	for code: String in s.regiments:
		if not Units.is_naval(data, code, s) and not HouseMen.is_kings(data, s, code):
			return code
	return ""


func test_every_regiment_under_the_kings_orders_drills_and_no_other() -> void:
	var house := __at_home()
	var serves := ArmyTraining.under_orders(data, s)
	assert_gt(serves.size(), 0)
	assert_false(house in serves, "a house's men at home take no order")
	var before := {}
	for code: String in s.regiments:
		before[code] = __training(code)
	assert_true(__drill().ok)
	for code: String in s.regiments:
		assert_eq(__training(code) - int(before[code]), int(data.bal("drill_training")) if code in serves else 0, code)


func test_a_summoned_house_drills_once_its_men_have_come() -> void:
	var code := __at_home()
	Regiment.edit_of(s, code).house_service.service = Regiment.Service.new(s.absolute_day() + 3)
	assert_false(code in ArmyTraining.pupils(data, s), "still on their way")
	Regiment.edit_of(s, code).house_service.service = Regiment.Service.new(s.absolute_day())
	assert_true(code in ArmyTraining.pupils(data, s))
	Regiment.edit_of(s, code).house_service.going_home = true
	assert_false(code in ArmyTraining.pupils(data, s), "marching home")


func test_men_in_a_battle_do_not_drill_and_still_count_in_the_figure() -> void:
	var code := ArmyTraining.under_orders(data, s)[0]
	s.battles.append(Battle.from_dict({"id": 7, "att": [code], "def": [], "rounds": 0, "start_day": s.absolute_day(), "town": ""}))
	assert_false(code in ArmyTraining.pupils(data, s))
	assert_true(code in ArmyTraining.under_orders(data, s))
	var before := __training(code)
	__drill()
	assert_eq(__training(code), before)


func test_a_captured_regiment_is_nobodys_pupil() -> void:
	var code := ArmyTraining.under_orders(data, s)[0]
	Regiment.edit_of(s, code).tie.captured = true
	assert_false(code in ArmyTraining.under_orders(data, s))


func test_the_figure_is_the_mean_by_men_and_a_drill_says_what_it_moved() -> void:
	var men := 0
	var sum := 0
	var serves := ArmyTraining.under_orders(data, s)
	Regiment.edit_of(s, serves[0]).training = 30
	for code in serves:
		men += ArmySystem.living_count(data, s, code)
		sum += ArmySystem.living_count(data, s, code) * __training(code)
	var before := ArmyTraining.quality(data, s)
	assert_almost_eq(before, float(sum) / float(men), 0.0001)
	assert_eq(RealmFigures.now(data, s, ArmyTraining.FIGURE), before)
	var told := __drill().under(ArmyTraining.FIGURE)
	assert_eq(told.size(), 1)
	assert_almost_eq((told[0] as Change.OfMetric).delta, ArmyTraining.quality(data, s) - before, 0.051)


func test_it_costs_by_the_men_who_drill() -> void:
	var men := 0
	for code in ArmyTraining.pupils(data, s):
		men += ArmySystem.living_count(data, s, code)
	var price := ArmyTraining.price(data, s)
	assert_eq(price % 10, 0)
	assert_between(float(price) - float(men) * data.bal("drill_gold_per_1000") / 1000.0, 0.0, 9.999)
	var gold := float(s.metrics["treasury"])
	__drill()
	assert_eq(float(s.metrics["treasury"]), gold - float(price))


func test_a_drill_ends_at_its_most_and_a_better_company_keeps_what_it_has() -> void:
	var most := int(data.bal("drill_training_most"))
	var serves := ArmyTraining.under_orders(data, s)
	for code in serves:
		Regiment.edit_of(s, code).training = most - 1
	Regiment.edit_of(s, serves[0]).training = most + 5
	__drill()
	assert_eq(__training(serves[0]), most + 5)
	assert_eq(__training(serves[1]), most)


func test_a_drill_nobody_would_gain_by_is_refused_before_it_is_paid() -> void:
	for code in ArmyTraining.under_orders(data, s):
		Regiment.edit_of(s, code).training = int(data.bal("drill_training_most"))
	assert_eq(Msg.key_of(orders.validate(ActionRequest.make(RealmOrders.DRILL), s)), "order.refused.nobody_to_drill")


func test_training_wears_off_to_what_a_regiment_began_with() -> void:
	data = SuiteData.loaded()
	data.balance["army_training_wear_months"] = 2.0
	var least := int(data.bal("army_start_training"))
	var serves := ArmyTraining.under_orders(data, s)
	Regiment.edit_of(s, serves[0]).training = least + 1
	s.tick = 3
	assert_eq(ArmyTraining.wear_month(data, s, "").delta, 0.0, "not this month")
	s.tick = 4
	ArmyTraining.wear_month(data, s, "")
	assert_eq(__training(serves[0]), least)
	s.tick = 6
	ArmyTraining.wear_month(data, s, "")
	assert_eq(__training(serves[0]), least, "and no lower")
	data.balance["army_training_wear_months"] = 0.0
	Regiment.edit_of(s, serves[0]).training = least + 1
	ArmyTraining.wear_month(data, s, "")
	assert_eq(__training(serves[0]), least + 1, "0: never")


func test_an_answer_trains_the_kings_men_or_lets_them_go_slack() -> void:
	var code := ArmyTraining.under_orders(data, s)[0]
	var began := __training(code)
	var told := EventEffects.apply("training:4:a winter under arms", s, data)
	assert_eq(__training(code), began + 4)
	assert_eq(StateRecord.save_list(told), [{"metric": "army_quality", "delta": 4.0, "reason": "a winter under arms", "kind": "metric"}])
	EventEffects.apply("training:-50", s, data)
	assert_eq(__training(code), int(data.bal("forage_training_floor")), "no answer makes deserters of them")


func test_nobody_writes_the_figure() -> void:
	assert_false(s.metrics.has(ArmyTraining.FIGURE))
	var before := ArmyTraining.quality(data, s)
	assert_eq(Msg.key_of(WorldLedger.apply(data, s, FIELD, 5.0, "a wish", "test").refused), "world.refused.no_value")
	assert_eq(ArmyTraining.quality(data, s), before)
	assert_false(WorldLedger.prompt_catalog(data, s).contains(FIELD), "nor is it offered to the model")
	var saved := s.to_dict()
	saved["metrics"][ArmyTraining.FIGURE] = GameState.encode_values({"x": 50.0})["x"]
	assert_false(GameState.from_dict(saved).metrics.has(ArmyTraining.FIGURE), "an older save's figure is dropped")


func test_a_trigger_and_the_marshal_read_the_regiments() -> void:
	for code in ArmyTraining.under_orders(data, s):
		Regiment.edit_of(s, code).training = 30
	assert_true(TriggerDsl.evaluate("army_quality>29", s, data))
	assert_false(TriggerDsl.evaluate("army_quality>30", s, data))
	s.tick = 14
	var worries := func() -> bool: return ConcernScanner.scan(s, data).any(func(c: Dictionary) -> bool: return c["metric"] == ArmyTraining.FIGURE)
	assert_false(worries.call())
	for code in ArmyTraining.under_orders(data, s):
		Regiment.edit_of(s, code).training = int(data.bal("army_start_training"))
	assert_true(worries.call(), "men who never drilled, once the muster in the west is known")


## The same two hosts on the same ground, the foe the more numerous: the crown's men lose undrilled and
## win once they have drilled. The drill's size is the test's own, so that no tuning decides it.
func test_a_drill_changes_who_wins_a_battle() -> void:
	assert_eq(__battle(false), "theirs")
	assert_eq(__battle(true), "ours")


func __battle(drilled: bool) -> String:
	data = SuiteData.loaded()
	data.balance["drill_training"] = 50.0
	data.balance["drill_training_most"] = 100.0
	var scene := Field.meet(data, 7, 3, 3)
	s = scene["state"]
	for code: String in scene["ours"]:
		Drawn.set_arm(data, s, code, "infantry", 600)
		Regiment.edit_of(s, code).supplies = 400000
	for code: String in scene["theirs"]:
		Drawn.set_arm(data, s, code, "infantry", 750)
		Regiment.edit_of(s, code).supplies = 400000
	s.metrics["treasury"] = 100000.0
	s.metrics["strategic"] = 1000.0
	if drilled:
		assert_true(ActionSystem.new(data).execute(ActionRequest.make(RealmOrders.DRILL), s).ok)
	return String(Field.play(data, scene)["winner"])
