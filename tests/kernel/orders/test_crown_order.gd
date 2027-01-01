extends GutTest
## What every order with a class of its own keeps to (CrownOrder): one that fails has changed nothing, and a price that
## ActionSystem takes before the order runs belongs to none that may fail.

const SuiteData := preload("res://tests/suite_data.gd")
const SourceCode := preload("res://tests/source_code.gd")

var data: DataRepository
var s: GameState


func before_each() -> void:
	data = SuiteData.repo()
	s = SuiteData.campaign(data, 44)
	s.realm.treasury = 100000.0


func test_an_order_that_may_fail_has_no_price_taken_before_it() -> void:
	var may_fail: Array[String] = []
	for code: String in data.actions:
		var order := CrownOrders.of(data, s, ActionRequest.make(code))
		if order != null and order._may_fail():
			may_fail.append(code)
			assert_eq(order.price(), 0.0, code)
	assert_has(may_fail, "ARMY_RECRUIT")
	assert_has(may_fail, Companies.DISMISS)


func test_every_order_that_is_carried_out_has_its_class() -> void:
	for code: String in data.actions:
		if ActionRule.executes(data, code):
			assert_not_null(CrownOrders.of(data, s, ActionRequest.make(code)), code)


## What an order tells the model to choose among is asked with no param, and each line names the order it is for or
## stands under one that does.
func test_an_order_says_which_choices_the_model_has() -> void:
	var told: Array[String] = []
	for code: String in data.actions:
		var order := CrownOrders.of(data, s, ActionRequest.make(code))
		if order != null and not order.choices().is_empty():
			told.append(code)
			assert_string_contains(order.choices()[0].text, code)
	for code: String in ["ARMY_TASK", "LAW_SET", Companies.HIRE, "BUILD_ECONOMIC", "GOODS_BUY"]:
		assert_has(told, code)


## An order that answers whole goes past every check the others share, so each is named here with its reason: the fee, the
## letters and the exchange of captives stand or fall in one transaction (PrisonerOrder).
func test_only_the_orders_about_captives_answer_whole() -> void:
	var whole: Array = data.actions.keys().filter(func(code: String) -> bool:
		var order := CrownOrders.of(data, s, ActionRequest.make(code))
		return order != null and order.whole(false) != null)
	whole.sort()
	assert_eq(whole, ["PRISONER_PROPOSE", "PRISONER_RESPOND", "PRISONER_SETTLE"])
	var written: Array = SourceCode.scripts().filter(func(path: String) -> bool:
		return path.begins_with("res://scripts/kernel/orders/") and "\nfunc whole(" in SourceCode.of(path)).map(SourceCode.shown)
	written.sort()
	assert_eq(written, ["CrownOrder", "PrisonerOrder"], "nor does one answer whole for some of its params alone")


## Asked for the place alone, no order looks at the purse: a pencil on the war map costs nothing.
func test_the_place_is_asked_whatever_the_purse_holds() -> void:
	var system := ActionSystem.new(data)
	var poor := s.copy()
	for purse: String in ["treasury", "lord_gold", "strategic", "grain", "lord_civil", "lord_strategic"]:
		poor.realm.set_figure(purse, 0.0)
	var mine: String = ArmyTraining.under_orders(data, s)[0]
	for code: String in data.actions:
		if CrownOrders.of(data, s, ActionRequest.make(code)) == null:
			continue
		for params: Dictionary in [{}, {"regiment": mine}, {"regiment": s.force.foes.keys()[0] if not s.force.foes.is_empty() else ""}]:
			var order := ActionRequest.make(code, params)
			assert_eq(system.validate_place(order, poor), system.validate_place(order, s), "%s %s" % [code, params])
	assert_eq(system.validate_place(ActionRequest.make("SUPPLY_POINT_CLEAR", {"regiment": mine}), poor), Msg.ok())


## The levy's price is gone between the question and the deed.
func test_a_levy_that_fails_leaves_the_state_as_it_was() -> void:
	var order := CrownOrders.of(data, s, __levy())
	assert_eq(order.refusal(0.0), Msg.ok())
	s.realm.treasury = 0.0
	var before := s.fingerprints()
	order.carry_out()
	assert_false(Msg.is_ok(order.failed))
	assert_eq(order.effects, [] as Array[Effect])
	assert_eq(s.changed_since(before), [] as Array[String])
	s.realm.treasury = 1.0
	assert_eq(s.changed_since(before), ["treasury"] as Array[String], "what a debug build stops at")


## ActionSystem looks at the state before a levy, in the middle of a step: a record written without a mark before that
## look still shows as the step is sealed.
func test_the_look_before_an_order_hides_nothing_from_the_seal() -> void:
	var place: MilitaryCohort = s.force.cohort_to_write(s.force.military_cohorts.keys()[0])
	var sealed := s.fingerprints()
	place.fit += 1
	assert_eq(s.changed_since(sealed, false), ["military_cohorts"] as Array[String], "a full look sees it")
	assert_eq(s.fingerprints(true), sealed, "and does not remember it")
	s.orders.file(OrderOutcome.new("TAX_SET"))
	sealed = s.fingerprints()
	s.orders.recent_outcomes[-1].target = "x"   # of what a subject keeps, the same
	assert_eq(s.changed_since(sealed, false), ["recent_outcomes"] as Array[String])
	assert_eq(s.fingerprints(true), sealed)


## The same of a record that a subject keeps (SubjectData).
func test_nor_does_it_hide_what_a_subject_keeps() -> void:
	s.sight.scouted("foe")._sighted(3)
	var sealed := s.fingerprints()
	s.sight.scout_log["foe"].contact = 4
	assert_eq(s.changed_since(sealed, false), ["scout_log"] as Array[String])
	assert_eq(s.fingerprints(true), sealed)


## The same order again is answered by its receipt, and the same id on another order is refused.
func test_a_repeated_levy_is_answered_by_its_receipt() -> void:
	var system := ActionSystem.new(data)
	var levy := __levy()
	var first := system.execute(levy, s)
	assert_true(first.ok, str(first.error))
	var before := SaveLoad._state_hash(s)
	assert_eq(system.validate(levy, s), Msg.ok())
	assert_eq(system.execute(levy, s).to_dict(), first.to_dict())
	var other := ActionRequest.make(levy.action_code, levy.params.merged({"total": 60}, true))
	assert_eq(Msg.key_of(system.validate(other, s)), "order.refused.recruit_request_reused")
	assert_eq(Msg.key_of(system.execute(other, s).error), "order.refused.recruit_request_reused")
	assert_eq(SaveLoad._state_hash(s), before)


## The first levy of fifty foot the crown can call up.
func __levy() -> ActionRequest:
	var realm := data.resolve_realm("player_realm")
	var officers := RecruitmentSystem.available_commanders(data, s, "infantry")
	for town: String in TownStores.realm_towns(data, s):
		if data.burgs[town].kingdom_code != realm:
			continue
		var order := ActionRequest.make("ARMY_RECRUIT", {"request_id": "one", "mode": "new", "arm": "infantry", "total": 50,
			"source_province": data.burgs[town].province_code, "source_population_field": "rural_population",
			"assembly_town": town, "noble_permille": 50, "commander_id": officers[0]})
		if Msg.is_ok(ActionSystem.new(data).validate(order, s)):
			return order
	fail_test("no town can raise fifty foot")
	return null
