extends GutTest
## What an order is given (the column `params` of the action tables, ActionRule._understands). A model writes orders, and its
## reply is checked for a code and an object of params, no more: whatever stands in them, an order is carried out, or
## refused in words, and never stops on a script error (tests/post_run.gd fails the run at one).

const SuiteData := preload("res://tests/suite_data.gd")
const SourceCode := preload("res://tests/source_code.gd")

const OddParams := preload("res://tests/odd_params.gd")
const Play := preload("res://tests/invasion_play.gd")
const ODD := OddParams.ODD

var data: DataRepository
var s: GameState
var system: ActionSystem


func before_all() -> void:
	data = SuiteData.repo()
	s = SuiteData.summoned(data, SuiteData.campaign(data, 42))
	for purse: String in ["treasury", "lord_gold"]:
		s.realm.set_figure(purse, 90000.0)
	system = ActionSystem.new(data)


func test_every_order_answers_in_words_whatever_it_is_given() -> void:
	var asked := 0
	for code: String in data.actions:
		var rule := data.actions[code]
		if not ActionRule.executes(data, code):
			continue
		for target: String in ["", String(s.people.council.values()[0])]:
			for param in rule.params:
				for odd: Variant in ODD:
					var request := ActionRequest.make(code, __sound(rule).merged({param: odd}, true), target)
					var why: Variant = system.validate(request, s)
					var place: Variant = system.validate_place(request, s)
					asked += 1
					if not Msg.is_message(why) or not Msg.is_message(place) or not rule._understands(request.params) and Msg.is_ok(why):
						fail_test("%s %s=%s: %s, %s" % [code, param, odd, why, place])
	assert_gt(asked, 2000)


## An order the crown may give, with one thing in it made odd at a time, however deep it lies: so the odd value is what the
## order meets, not what it lacks. (PRISONER_PROPOSE: test_prisoner_actions.gd. SIEGE_TERMS: test_siege_terms.gd.)
func test_a_sound_order_with_one_odd_thing_in_it_answers_in_words() -> void:
	var at := s.copy()
	var mine := Play.land_regiments(data)
	Play.in_battle(at, [mine[0]])
	var stands := Regiment.of(at, mine[1])
	var task := {"request_id": "odd", "kind": "search", "unit_codes": [mine[1]], "center_x_m": stands.x_m, "center_y_m": stands.y_m,
		"radius_m": 3000, "known_target_id": "", "encounter_policy": ""}
	var px := Units.position_of(data, at, Units.row(data, mine[1], at))
	var by := [px.x + 3.0, px.y]
	var sound: Array[ActionRequest] = [ActionRequest.make("ARMY_TASK", task), __levy(at),
		ActionRequest.make("ARMY_MARCH", {"regiment": mine[1], "x": px.x, "y": px.y, "foe": "", "burn": "", "waypoints": [by]}),
		ActionRequest.make("BATTLE_TASK", {"request_id": "odd", "regiment": mine[0], "battle_id": Battle.of(at, mine[0]).id, "task": "defend"}),
		ActionRequest.make("LOAN_BORROW", {"lender": "guilds", "gold": 50, "security": CrownLoans.default_security(data, at, "guilds", 50)})]
	for order in sound:
		assert_eq(system.validate(order, at), Msg.ok(), order.action_code)
		for params in OddParams.each_odd(order.params):
			var odd := ActionRequest.make(order.action_code, params)
			if not Msg.is_message(system.validate(odd, at)) or not Msg.is_message(system.validate_place(odd, at)):
				fail_test("%s %s" % [order.action_code, params])


## An order that is refused so is refused by execute too, and changes nothing.
func test_an_order_nobody_understands_changes_nothing() -> void:
	var before := SaveLoad._state_hash(s)
	for code: String in data.actions:
		var rule := data.actions[code]
		for param in rule.params:
			if rule.params[param] != ActionRule._OWN and ActionRule.executes(data, code):
				var told := system.execute(ActionRequest.make(code, {param: null}), s)
				assert_eq([told.ok, Msg.key_of(told.error)], [false, "order.refused.unreadable"], "%s %s" % [code, param])
	assert_eq(SaveLoad._state_hash(s), before)


func test_a_kind_takes_what_can_be_read_as_it() -> void:
	var takes: Dictionary[String, Array] = {
		ActionRule._TEXT: ["", "x"], ActionRule._NAME: [3, "", "x"], ActionRule._WHOLE: [3, "12", 4.0, -1],
		ActionRule._NUMBER: [3, 2.5, "2.5"], ActionRule._FLAG: [true, false, 1], ActionRule._LIST: [[], [3], [null], [[null, null]]],
		ActionRule._POINTS: [[], [[3, 2.5]], [Vector2.ONE, ["1", 2]]],
		ActionRule._RECORD: [{}, {"a": 1}, {"a": null}], ActionRule._OWN: ODD}
	var rule := ActionRule.new()
	for kind in takes:
		rule.params = {"it": kind}
		for value: Variant in takes[kind]:
			assert_true(rule._understands({"it": value}), "%s takes %s" % [kind, value])
		for value: Variant in ODD:
			if kind != ActionRule._OWN and not value in takes[kind] and not (kind in [ActionRule._FLAG, ActionRule._NUMBER] and (value is int or value is float)):
				assert_false(rule._understands({"it": value}), "%s takes no %s" % [kind, value])
	assert_true(rule._understands({}), "one left out is the order's own affair")


## The orders the game itself makes name no param that their row does not. A model's may: it goes unread.
func test_the_rows_name_every_param_the_game_gives() -> void:
	var made := RegEx.create_from_string("(?:ActionRequest|OrderOffer)\\.make\\(\\s*\"([A-Z_]+)\",\\s*\\{([^{}]*)\\}")
	var key := RegEx.create_from_string("\"(\\w+)\"\\s*:")
	var unnamed: Array[String] = []
	var seen := 0
	for path: String in SourceCode.scripts():
		for order in made.search_all(SourceCode.of(path)):
			if not data.actions.has(order.get_string(1)):
				continue
			seen += 1
			for param in key.search_all(order.get_string(2)):
				if not data.actions[order.get_string(1)].params.has(param.get_string(1)):
					unnamed.append("%s: %s %s" % [path.get_file(), order.get_string(1), param.get_string(1)])
	assert_gt(seen, 20)
	assert_eq(unnamed, [] as Array[String])


## Params of the right kinds, so that one odd value at a time is what the order meets.
func __sound(rule: ActionRule) -> Dictionary:
	var mine: String = ArmyTraining.under_orders(data, s)[0]
	var of_kind := {ActionRule._TEXT: "x", ActionRule._NAME: 1, ActionRule._WHOLE: 5, ActionRule._NUMBER: 100.0, ActionRule._FLAG: true,
		ActionRule._LIST: [], ActionRule._POINTS: [], ActionRule._RECORD: {}}
	var known := {"regiment": mine, "town": TownStores.realm_towns(data, s)[0], "house": HouseContract.houses(data, s)[0],
		"kingdom": s.realm.realms.keys()[0], "pool": "civil", "manor": data.manors.keys()[0], "province": data.provinces.keys()[0], "lender": "guilds"}
	var out := {}
	for param in rule.params:
		if rule.params[param] != ActionRule._OWN:
			out[param] = known.get(param, of_kind[rule.params[param]])
	return out


## A levy the crown can call up.
func __levy(at: GameState) -> ActionRequest:
	var officers := RecruitmentSystem.available_commanders(data, at, "infantry")
	for town: String in TownStores.realm_towns(data, at):
		var order := ActionRequest.make("ARMY_RECRUIT", {"request_id": "one", "mode": "new", "arm": "infantry", "total": 50,
			"source_province": data.burgs[town].province_code, "source_population_field": "rural_population",
			"assembly_town": town, "noble_permille": 50, "commander_id": officers[0]})
		if Msg.is_ok(system.validate(order, at)):
			return order
	return ActionRequest.make("ARMY_RECRUIT")
