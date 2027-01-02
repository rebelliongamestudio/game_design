extends GutTest
## A list may hold several classes, and a saved row tells its class only by its keys or by a word in it
## (OrderOutcome.effects_of, Missive.Fact.from_dict, CourierOrder._of_row). Every class such a list can hold
## is written, read back and written again, at rest and with every field set: it is the same class, and the
## same row to the last key. A new kind without a case of its own fails here (#2191). The kinds of the war's
## news have the same in their own tests (test_battle_news.gd and the three like it).

## Classes that no such list holds, and what reads them.
const READ_ELSEWHERE: Dictionary[String, String] = {
	"Change.Entry": "a line of a log: ChangeLog, by the log's type",
	"BattleEvent.Deed": "BattleEvent.Receipt, whose list names the class",
	"DevelopmentSystem.Step": "nothing: a month's step is filed as a change of the world",
	"CourierOrder.Warrant": "nothing: what the three warrants share",
}
## The order that is one of two, whose code its maker says.
const CODES: Dictionary[String, String] = {"CourierOrder.Supply": "SUPPLY_POINT_CLEAR"}


func test_every_effect_reads_back_as_itself() -> void:
	__each_reads_back(Effect, func(row: Dictionary) -> StateRecord: return OrderOutcome.effects_of([row])[0], 9)


func test_every_line_of_a_letter_reads_back_as_itself() -> void:
	__each_reads_back(Missive.Fact, Missive.Fact.from_dict, 4)


func test_every_order_a_courier_carries_reads_back_as_itself() -> void:
	__each_reads_back(CourierOrder, CourierOrder._of_row, 10)


## What an answer decreed, and the army order it gave, as a save has them from a game that read them back as
## deeds without a kind (#2191): they are themselves again, and the ledger says which law changed.
func test_a_law_that_an_older_game_misread_is_a_law_again() -> void:
	var law := Effect.LawSet.new("tax_rate", "5", "3", "a reason")
	law.decreed = true
	law.couriers = 2
	var ordered := Effect.Ordered.new(ActionRequest.make("ARMY_MARCH"))
	for effect: Effect in [law, ordered]:
		var deed := Effect.Deed.new()
		deed.read(effect.to_dict())
		var misread := deed.to_dict()
		assert_eq(misread["kind"], "", "as it was saved")
		var back := OrderOutcome.effects_of([__saved(misread)])[0]
		assert_eq(back.get_script(), effect.get_script())
		assert_eq(JSON.stringify(back.to_dict(), "", false), JSON.stringify(effect.to_dict(), "", false))
	law.decreed = false
	assert_eq(OrderOutcome.effects_of([law.to_dict()])[0].line(null), law.line(null))
	assert_false(Msg.is_blank(law.line(null)), "the ledger's line")


## Before the effects were classes (#1291) a law's row had a kind, and by it alone a decree was told apart.
func test_a_law_of_the_first_saves_is_a_decree_where_it_was_one() -> void:
	for kind: String in ["law", "decree"]:
		var law := OrderOutcome.effects_of([{"kind": kind, "law": "tax_rate", "was": "5", "value": "3", "reason": "why"}])[0] as Effect.LawSet
		assert_not_null(law, kind)
		assert_eq(law.decreed, kind == "decree")
		assert_eq(Msg.is_blank(law.line(null)), kind == "decree", "the scene tells a decree, not the ledger")


## A change by 0 with a reason is told as a note is: the row stays the same.
func test_a_change_by_nothing_keeps_its_row() -> void:
	for whole: bool in [false, true]:
		var row := Change.OfMetric.new("grain", 0.0, "why", whole).to_dict()
		assert_eq(__saved(OrderOutcome.effects_of([__saved(row)])[0].to_dict()), __saved(row))


func __each_reads_back(base: Script, read: Callable, at_least: int) -> void:
	var seen := 0
	var classes := __classes_of(base)
	for called in classes:
		if READ_ELSEWHERE.has(called):
			continue
		seen += 1
		for full: bool in [false, true]:
			var record: StateRecord = classes[called].new()
			if CODES.has(called):
				(record as CourierOrder).action_code = CODES[called]
			if full:
				__fill(record)
			var row: Dictionary = __saved(record.to_dict())
			var back: StateRecord = read.call(row)
			var said := "%s, %s" % [called, "every field set" if full else "at rest"]
			assert_eq(back.get_script(), classes[called], said + ": its class")
			assert_eq(JSON.stringify(__saved(back.to_dict()), "", false), JSON.stringify(row, "", false), said + ": its row, in its order")
	assert_gte(seen, at_least, "the kinds are found")


## A row as a file gives it back.
static func __saved(row: Dictionary) -> Dictionary:
	return SavedValues.decode_values(JSON.parse_string(JSON.stringify(SavedValues.encode_values(row), "", false)))


## Every field that says nothing yet says something. What a class writes by itself, its kind or the code of its
## order, stays.
static func __fill(record: StateRecord) -> void:
	for field in record._always() + record._sometimes() + record._by_hand():
		var now: Variant = record.get(field)
		match typeof(now):
			TYPE_STRING:
				record.set(field, "said" if now == "" else now)
			TYPE_INT, TYPE_FLOAT:
				record.set(field, 3)
			TYPE_BOOL:
				record.set(field, true)


## The classes of the kernel that extend `base`, itself too, but for the abstract: name -> script.
static func __classes_of(base: Script) -> Dictionary[String, Script]:
	var out: Dictionary[String, Script] = {}
	for c: Dictionary in ProjectSettings.get_global_class_list():
		if not String(c["path"]).begins_with("res://scripts/"):
			continue
		var script: Script = load(c["path"])
		var held := script.get_script_constant_map()
		held[""] = script
		for name: String in held:
			if held[name] is GDScript and not (held[name] as Script).is_abstract() and __extends(held[name], base):
				out[String(c["class"]) + ("." + name if name != "" else "")] = held[name]
	return out


static func __extends(script: Script, base: Script) -> bool:
	while script != null and script != base:
		script = script.get_base_script()
	return script != null
