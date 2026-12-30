extends GutTest
## What an order is given (the column `params` of the action tables, ActionRule.understands). A model writes orders, and its
## reply is checked for a code and an object of params, no more: whatever stands in them, an order is carried out, or
## refused in words, and never stops on a script error (tests/post_run.gd fails the run at one).

const SuiteData := preload("res://tests/suite_data.gd")
const SourceCode := preload("res://tests/source_code.gd")

## A value of every kind, and what a model writes for nothing.
const ODD: Array = [3, 2.5, true, null, [], [3], {}, {"a": 1}, "", "x"]

var data: DataRepository
var s: GameState
var system: ActionSystem


func before_all() -> void:
	data = SuiteData.repo()
	s = SuiteData.summoned(data, SuiteData.campaign(data, 42))
	for purse: String in ["treasury", "lord_gold"]:
		s.metrics[purse] = 90000.0
	system = ActionSystem.new(data)


func test_every_order_answers_in_words_whatever_it_is_given() -> void:
	var asked := 0
	for code: String in data.actions:
		var rule := data.actions[code]
		if not ActionRule.executes(data, code):
			continue
		for target: String in ["", String(s.council.values()[0])]:
			for param in rule.params:
				for odd: Variant in ODD:
					var request := ActionRequest.make(code, __sound(rule).merged({param: odd}, true), target)
					var why: Variant = system.validate(request, s)
					var place: Variant = system.validate_place(request, s)
					asked += 1
					if not Msg.is_message(why) or not Msg.is_message(place) or not rule.understands(request.params) and Msg.is_ok(why):
						fail_test("%s %s=%s: %s, %s" % [code, param, odd, why, place])
	assert_gt(asked, 2000)


## An order that is refused so is refused by execute too, and changes nothing.
func test_an_order_nobody_understands_changes_nothing() -> void:
	var before := SaveLoad.state_hash(s)
	for code: String in data.actions:
		var rule := data.actions[code]
		for param in rule.params:
			if rule.params[param] != ActionRule.OWN and ActionRule.executes(data, code):
				var told := system.execute(ActionRequest.make(code, {param: null}), s)
				assert_eq([told.ok, Msg.key_of(told.error)], [false, "order.refused.unreadable"], "%s %s" % [code, param])
	assert_eq(SaveLoad.state_hash(s), before)


func test_a_kind_takes_what_can_be_read_as_it() -> void:
	var takes: Dictionary[String, Array] = {
		ActionRule.TEXT: ["", "x"], ActionRule.NAME: [3, "", "x"], ActionRule.WHOLE: [3, "12", 4.0, -1],
		ActionRule.NUMBER: [3, 2.5, "2.5"], ActionRule.FLAG: [true, false, 1], ActionRule.LIST: [[], [3]],
		ActionRule.RECORD: [{}, {"a": 1}], ActionRule.OWN: ODD}
	var rule := ActionRule.new()
	for kind in takes:
		rule.params = {"it": kind}
		for value: Variant in takes[kind]:
			assert_true(rule.understands({"it": value}), "%s takes %s" % [kind, value])
		for value: Variant in ODD:
			if kind != ActionRule.OWN and not value in takes[kind] and not (kind in [ActionRule.FLAG, ActionRule.NUMBER] and (value is int or value is float)):
				assert_false(rule.understands({"it": value}), "%s takes no %s" % [kind, value])
	assert_true(rule.understands({}), "one left out is the order's own affair")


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
	var of_kind := {ActionRule.TEXT: "x", ActionRule.NAME: 1, ActionRule.WHOLE: 5, ActionRule.NUMBER: 100.0, ActionRule.FLAG: true,
		ActionRule.LIST: [], ActionRule.RECORD: {}}
	var known := {"regiment": mine, "town": TownStores.realm_towns(data, s)[0], "house": HouseContract.houses(data, s)[0],
		"kingdom": s.realms.keys()[0], "pool": "civil", "manor": data.manors.keys()[0], "province": data.provinces.keys()[0], "lender": "guilds"}
	var out := {}
	for param in rule.params:
		if rule.params[param] != ActionRule.OWN:
			out[param] = known.get(param, of_kind[rule.params[param]])
	return out
