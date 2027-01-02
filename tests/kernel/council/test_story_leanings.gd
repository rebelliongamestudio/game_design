extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## An answer in the story and an order or a law that do the same thing lie on the same side of every
## axis (COUNCIL_SYSTEM.md, "Ideology"): the council judges the deed, whichever way the king does it.
## A 0 on either side takes no stand and agrees with everything.

const CHAPLAIN := "char_chaplain"
const MARSHAL := "char_marshal"

## Deeds the effects alone do not tell: the answer, and the order it stands beside.
const SAME_DEED := [
	["c0_24/officers", "AID_ASK", {}],
	["war_04tk/home", "CROWN_SEND_HOME", {}],
	["war_04t/home", "CROWN_SEND_HOME", {}],
	["c0_25/open_stores", "ROYAL_RELIEF", {}],
	["ev_24/grain", "ROYAL_RELIEF", {}],
	["c0_08/grant", "LAW_SET", {"law": "guild_charter", "value": "granted"}],
	["ev_23/grant", "LAW_SET", {"law": "guild_charter", "value": "granted"}],
	["ev_22/patron", "LAW_SET", {"law": "patronage", "value": "scholars"}],
]

var data: DataRepository


func before_each() -> void:
	data = SuiteData.repo()


func _named(row: EventChoice) -> String:
	return "%s/%s" % [row.event_id, row.choice_id]


func _answer(named: String) -> EventChoice:
	for row in data.event_choices_all():
		if _named(row) == named:
			return row
	fail_test("no answer %s" % named)
	return null


## The ops of an answer, each split at its colons.
func _ops(row: EventChoice) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	for raw: String in row.effects.split(";", false):
		out.append(raw.strip_edges().split(":"))
	return out


## How much an answer moves a metric of the realm, whichever op does it.
func _moves(row: EventChoice, metric: String) -> float:
	var sum := 0.0
	for op in _ops(row):
		if op.size() > 2 and op[1] in [metric, "metrics." + metric]:
			sum += float(op[2])
	return sum


func _agrees(row: EventChoice, code: String, params: Dictionary) -> void:
	var deed := OpinionDrift.signature_for(data, code, params)
	assert_false(deed.is_empty(), "%s %s has a signature" % [code, params])
	for axis: String in AuthoredPerson.AXES:
		assert_true(row.leaning[axis] * float(deed[axis]) >= 0.0,
			"%s is %d on %s, the same deed as %s %s is %d" % [_named(row), row.leaning[axis], axis, code, params, deed[axis]])


## The decree's params as LAW_SET judges them: a range law by the way it moves from where the reign starts.
func _decree(law: String, value: String) -> Dictionary:
	var rule: LawRule = data.laws[law]
	if rule.kind != LawRule._RANGE:
		return {"law": law, "value": value}
	var relative := value.begins_with("+") or value.begins_with("-")
	return {"law": law, "delta": int(value) if relative else int(value) - int(rule.default_value)}


func test_an_answer_that_decrees_a_law_is_judged_as_the_law_is() -> void:
	var seen := 0
	for row in data.event_choices_all():
		for op in _ops(row):
			if op[0] in ["decree", "law"]:
				seen += 1
				_agrees(row, "LAW_SET", _decree(op[1], op[2]))
	assert_gt(seen, 20)


func test_grain_from_the_stores_is_judged_as_the_orders_that_give_it() -> void:
	var fed := 0
	var shut := 0
	for row in data.event_choices_all():
		var grain := _moves(row, "grain")
		var people := _moves(row, "peasant_contentment")
		if grain < 0.0 and people > 0.0:
			fed += 1
			assert_gt(row.leaning["tax_incidence"], 0.0, "%s feeds the people from the crown's stores" % _named(row))
			_agrees(row, "GOODS_GIVE", {"to": "people"})
		elif grain > 0.0 and people < 0.0:
			shut += 1
			assert_true(row.leaning["tax_incidence"] <= 0.0, "%s takes the people's grain" % _named(row))
	assert_gt(fed, 10)
	assert_gt(shut, 1)


func test_an_answer_that_frees_a_prisoner_is_judged_as_the_order_is() -> void:
	var seen := 0
	for row in data.event_choices_all():
		if _ops(row).any(func(op: PackedStringArray) -> bool: return op[0] == "free"):
			seen += 1
			_agrees(row, "CHARACTER_FREE", {})
	assert_gt(seen, 2)


func test_the_same_deed_by_another_way_is_on_the_same_side() -> void:
	for pair: Array in SAME_DEED:
		_agrees(_answer(pair[0]), pair[1], pair[2])


func test_the_chaplain_speaks_for_feeding_the_hungry() -> void:
	var state := SuiteData.campaign(data, 42)
	state.court.open_event(PendingEvent._of("c0_07"))
	state.court.pending_event.offer("lend")
	EventSystem.new(data).apply_choice("lend", state)
	assert_eq([state.court.debate.favours, state.court.debate.opposes, state.court.debate.axis], [CHAPLAIN, MARSHAL, "tax_incidence"])
