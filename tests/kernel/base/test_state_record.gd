extends GutTest
## StateRecord: what a class in the state gets from its base, shown on a small record with
## parts, and what holds for every class that extends it.

const SourceCode := preload("res://tests/source_code.gd")
const Corpus := preload("res://tests/state_corpus.gd")
## The variables of a record that are not fields of its save.
const OF_THE_BASE: Array[String] = ["revision", "extra", "__held", "__shared", "__plan_kept", "__read", "__is_read"]


class Tent:
	extends StateRecord
	var men := 0

	func _always() -> Array[String]:
		return ["men"]


class Camp:
	extends StateRecord
	var name := ""
	var share := 0.0
	var open := false
	var stores := {}
	var breach := 0
	var limit := -1
	var note: Variant = ""
	var first := Tent.new()
	var spare: Tent = null
	var row: Array[Tent] = []
	var by_town: Dictionary[String, Tent] = {}

	func _always() -> Array[String]:
		return ["name", "share", "open", "stores", "first", "row"]

	func _sometimes() -> Array[String]:
		return ["breach", "limit", "note", "spare", "by_town"]

	func _new_part(_field: String) -> StateRecord:
		return Tent.new()

	func set_breach(to: int) -> void:
		touch()
		breach = to
		_hold("breach")

	func pitch(town: String, men: int) -> void:
		touch()
		var tent := Tent.new()
		tent.men = men
		row.append(tent)
		by_town[town] = tent


## A class that says its fields once, and one that extends it.
class Post:
	extends StateRecord
	var name := ""
	var men := 0
	@export_group(UNLESS_AT_REST)
	var breach := 0
	@export_group(FLAT_PARTS)
	var tent := Tent2.new()

	func _new_part(_field: String) -> StateRecord:
		return Tent2.new()


class Tent2:
	extends StateRecord
	var beds := 0
	@export_group(UNLESS_AT_REST)
	var torn := false


class Fort:
	extends Post
	var walls := 1
	@export_group(UNLESS_AT_REST)
	var note: Variant = ""


class Breached:
	extends StateRecord
	var breach := 0


## Three that are wrong: what extends a class with lists and names none, a heading there is not, and a variable of
## its own that would be saved.
class Forgetful:
	extends Tent
	var fires := 0


class Unheard:
	extends StateRecord
	@export_group("now and then")
	var fires := 0


class Secretive:
	extends StateRecord
	var fires := 0
	var __counted := 0


func _saved() -> Dictionary:
	return {"name": "a", "share": 0.5, "open": true, "stores": {"grain": [1]}, "first": {"men": 1},
		"row": [{"men": 2}, {"men": 3}], "limit": 4, "note": {"key": "k", "params": {}},
		"spare": {"men": 5}, "by_town": {"b_1": {"men": 6}}}


func _camp(d := _saved()) -> Camp:
	var c := Camp.new()
	c.read(d)
	return c


func test_a_record_reads_back_as_saved_parts_and_all() -> void:
	var c := _camp()
	assert_eq(c.to_dict(), _saved())
	assert_eq(c.row[1].men, 3)
	assert_eq(c.by_town["b_1"].men, 6)
	assert_eq(c.spare.men, 5)


## An old save may have nothing where a class now has a part, a list or a number.
func test_a_field_saved_as_nothing_stays_as_a_new_record_has_it() -> void:
	var saved := _saved()
	saved["first"] = null
	saved["row"] = null
	saved["stores"] = null
	var c := _camp(saved)
	assert_not_null(c.first)
	assert_eq([c.first.men, c.row.size(), c.stores], [Tent.new().men, 0, {}])


## In the order they are written, the extended class's first; what lies flat comes last.
func test_the_fields_of_a_class_are_what_it_declares() -> void:
	var fort := Fort.new()
	assert_eq(fort._always(), ["name", "men", "walls"] as Array[String])
	assert_eq(fort._sometimes(), ["breach", "note"] as Array[String])
	assert_eq(fort._flat(), ["tent"] as Array[String])
	assert_eq(fort.to_dict().keys(), ["name", "men", "walls", "beds"], "at rest")
	var row := {"name": "a", "men": 2, "walls": 3, "breach": 4, "note": "n", "beds": 5, "torn": true, "old": 6}
	fort.read(row)
	assert_eq(fort.to_dict(), row)
	assert_eq(fort.to_dict().keys(), row.keys())
	assert_eq(fort.extra, {"old": 6})
	assert_eq((fort.clone() as Fort).to_dict(), row)
	assert_eq(Post.new()._always(), ["name", "men"] as Array[String], "the class it extends has its own alone")


func test_a_field_no_save_would_carry_is_told_by_name() -> void:
	assert_eq(Fort.new().misnamed(), [] as Array[String])
	assert_eq(_camp().misnamed(), [] as Array[String], "one with lists")
	assert_eq(Forgetful.new().misnamed(), ["the field fires is saved nowhere"] as Array[String])
	assert_eq(Unheard.new().misnamed(), ["no such heading: now and then", "the field fires is saved nowhere"] as Array[String])
	assert_eq(Secretive.new().misnamed(),
		["__counted would be saved: what a record keeps for itself alone goes into state.cache"] as Array[String])


func test_a_field_at_rest_is_saved_only_when_it_is_held() -> void:
	var plain := {"name": "", "share": 0.0, "open": false, "stores": {}, "first": {"men": 0}, "row": []}
	assert_eq(Camp.new().to_dict(), plain, "no key for what is not there")
	var held := plain.duplicate()
	held["breach"] = 0
	held["note"] = ""
	assert_eq(_camp(held).to_dict(), held, "a saved key at rest is kept")
	var c := Camp.new()
	c.set_breach(0)
	assert_true(c.holds("breach"))
	assert_false(c.holds("limit"))


func test_a_key_the_class_does_not_know_is_kept() -> void:
	var d := _saved()
	d["from_long_ago"] = {"kept": [1]}
	assert_eq(_camp(d).to_dict(), d)


func test_numbers_take_the_type_of_their_field() -> void:
	var c := _camp({"name": "a", "share": 1, "limit": 7.0})
	assert_typeof(c.share, TYPE_FLOAT)
	assert_typeof(c.limit, TYPE_INT)


func test_an_old_save_s_spelling_reads_as_the_field_and_saves_as_what_it_is() -> void:
	for saved: Variant in [1, "1", true]:
		var c := _camp({"name": "a", "open": saved, "share": "0.5", "limit": "7"})
		assert_true(c.open, "%s reads as true" % [saved])
		assert_eq([c.share, c.limit], [0.5, 7])
		assert_typeof(c.to_dict()["open"], TYPE_BOOL)
	for saved: Variant in [0, "0", false]:
		assert_false(_camp({"name": "a", "open": saved}).open, "%s reads as false" % [saved])


func test_a_clone_shares_nothing() -> void:
	var c := _camp()
	var twin := c.clone() as Camp
	assert_eq(twin.fingerprint(), c.fingerprint())
	twin.stores["grain"].append(2)
	twin.note["key"] = "other"
	twin.first.men = 9
	twin.row[0].men = 9
	twin.by_town["b_1"].men = 9
	assert_eq(c.to_dict(), _saved())
	assert_ne(twin.fingerprint(), c.fingerprint(), "a part's change is the record's")


func test_every_write_moves_the_change_key() -> void:
	var table := {"c": _camp()}
	var key := StateRecord.revision_of(table)
	(StateRecord.edit(table, "c") as Camp).pitch("b_2", 4)
	assert_ne(StateRecord.revision_of(table), key)


## A field that one class saves always has nothing to hold there, though the other held it at rest: the record
## read back from its own save is the same one.
func test_a_field_taken_into_a_class_that_always_saves_it_is_not_held() -> void:
	var from := Post.new()
	from.read({"name": "a", "men": 1, "breach": 0, "beds": 0})
	assert_true(from.holds("breach"), "saved at rest")
	var to := Breached.new()
	to.take(from, ["breach"] as Array[String])
	var back := Breached.new()
	back.read(to.to_dict())
	assert_eq(back.fingerprint(), to.fingerprint())


func test_fields_taken_from_another_record_are_saved_as_it_saves_them() -> void:
	var fields: Array[String] = ["name", "stores", "breach", "limit", "spare", "by_town"]
	var rest := {"name": "b", "share": 0.25, "open": false, "stores": {}, "first": {"men": 9}, "row": []}
	var held := rest.duplicate(true)
	held["breach"] = 0
	for pair: Array in [[_saved(), rest], [rest, _saved()], [held, _saved()], [_saved(), held]]:
		var from := _camp(pair[0])
		var to := _camp(pair[1])
		var was := to.revision
		to.take(from, fields)
		var want: Dictionary = (pair[1] as Dictionary).duplicate(true)
		for field in fields:
			want.erase(field)
			if (pair[0] as Dictionary).has(field):
				want[field] = pair[0][field]
		assert_eq(to.to_dict(), want)
		assert_gt(to.revision, was, "a write")
		from.stores["grain"] = [2]
		if from.spare != null:
			from.spare.men = 7
		assert_eq(to.to_dict(), want, "nothing is shared")


func test_a_shared_record_is_cloned_once_for_the_writer() -> void:
	var c := _camp()
	var mine := {"c": c}
	assert_true(is_same(StateRecord.edit(mine, "c"), c), "nobody else holds it")
	var handed_out: Dictionary = StateRecord.hand_out(mine)
	var twin := StateRecord.edit(mine, "c") as Camp
	assert_false(is_same(twin, c))
	twin.pitch("b_2", 4)
	assert_true(is_same(StateRecord.edit(mine, "c"), twin), "his own from then on")
	assert_eq((handed_out["c"] as Camp).to_dict(), _saved(), "what was handed out never changes")
	assert_true(c.is_shared())
	assert_false(twin.is_shared())


func test_a_list_s_record_is_cloned_the_same_way() -> void:
	var mine: Array[Camp] = [_camp()]
	var handed_out: Array = StateRecord.hand_out(mine)
	(StateRecord.edit_at(mine, 0) as Camp).set_breach(3)
	assert_eq((handed_out[0] as Camp).to_dict(), _saved())
	assert_eq(mine[0].breach, 3)


func test_a_written_record_that_is_shared_is_found() -> void:
	var roster := UnitRoster.new()
	var began := {roster: roster.fingerprint()}
	assert_eq(StateTx.changed(began), [] as Array[String])
	roster.commander_id = "nobody"
	assert_eq(StateTx.changed(began), ["UnitRoster"] as Array[String])


## The suite listens for a write to a shared record and fails the test (tests/pre_run.gd); here the
## test listens itself.
func test_a_write_to_a_shared_record_is_heard() -> void:
	var suite := StateRecord.on_shared_write
	assert_true(suite.is_valid(), "in the whole suite")
	var heard: Array[String] = []
	StateRecord.on_shared_write = func(what: String) -> void: heard.append(what)
	var state := GameState.new()
	state.event_state.schedule("c0_01", 1)
	assert_eq(heard, [] as Array[String], "one state alone holds it")
	var tx := StateTx.begin(state)
	state.event_state.schedule("c0_02", 2)
	assert_eq(heard.size(), 1, "written on the shared record")
	tx.rollback()
	assert_eq(heard.size(), 2, "and found again as the transaction ends")
	EventState.edit_of(state).schedule("c0_03", 3)
	StateRecord.on_shared_write = suite
	assert_eq(heard.size(), 2, "his own to write")


# --- Every class that extends it -------------------------------------------------

## Every record class of the kernel that can be made, the classes inside another one's file too.
func _classes() -> Array[Script]:
	var out: Array[Script] = []
	for c: Dictionary in ProjectSettings.get_global_class_list():
		if not String(c["path"]).begins_with("res://scripts/kernel/"):
			continue
		var script: Script = load(c["path"])
		for held: Variant in [script] + script.get_script_constant_map().values():
			if held is Script and _is_record(held) and not (held as Script).is_abstract() and not held in out:
				out.append(held)
	return out


func _is_record(script: Script) -> bool:
	while script != null and script.get_global_name() != &"StateRecord":
		script = script.get_base_script()
	return script != null


## A field no list names would be lost by a save, a copy and a rollback.
func test_every_field_of_a_record_is_in_its_lists() -> void:
	assert_gt(_classes().size(), 1)
	for script in _classes():
		var record: StateRecord = script.new()
		var named := record._always() + record._sometimes() + record._flat() + record._by_hand()
		var fields: Array[String] = []
		for p: Dictionary in record.get_property_list():
			if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not p["name"] in OF_THE_BASE:
				fields.append(p["name"])
		fields.sort()
		named.sort()
		assert_eq(named, fields, "%s %s" % [script.resource_path, script.get_global_name()])


## A field is written once, as the class declares it (StateRecord). KEEP_LISTS name theirs a second time, for the
## order in a save: a field of their own stands before one of the class they extend. LISTS_YET are being changed by
## others, and leave this test with their lists.
const KEEP_LISTS: Array[String] = ["Change.Entry", "Change.OfAttribute", "Change.OfCommitment", "Change.OfMetric",
	"Change.OfOpinion", "Change.OfRelationship", "Change.OfWorld", "DevelopmentSystem.Step", "Effect.Deed", "Effect.LawSet",
	"Effect.Note", "Effect.OfMen", "Effect.Ordered", "MenMove.OfCohort", "MenMove.OfUnit", "TownTake.Loss"]
const LISTS_YET: Array[String] = ["EnemyFoodNews", "ManorWork", "Occupation", "ScoutedOn", "Sighting", "TownStock", "TownWall"]


func test_a_class_writes_its_fields_once() -> void:
	var with_lists: Array[String] = []
	for path: String in SourceCode.scripts():
		if path.begins_with("res://scripts/kernel/") and SourceCode.shown(path) != "StateRecord":
			for found in _with_lists(SourceCode.shown(path), SourceCode.of(path)):
				if not found in with_lists:
					with_lists.append(found)
	with_lists.sort()
	var known := KEEP_LISTS + LISTS_YET
	known.sort()
	assert_eq(with_lists, known, "the classes with _always, _sometimes, _flat or _by_hand of their own. A new class writes "
		+ "each field once, under a heading where it needs one; one that no longer has lists leaves LISTS_YET")


## The classes of a script's `code` that override one of the four lists.
func _with_lists(top: String, code: String) -> Array[String]:
	var out: Array[String] = []
	var inner := ""
	for line in code.split("\n"):
		if line.begins_with("class ") or line.begins_with("@abstract class "):
			inner = "." + line.trim_prefix("@abstract ").trim_prefix("class ").get_slice(" ", 0).trim_suffix(":")
		elif line != "" and not line.begins_with("\t"):
			inner = ""
		var said := line.strip_edges()
		for list: String in ["_always", "_sometimes", "_flat", "_by_hand"]:
			if said.begins_with("func %s(" % list) and not top + inner in out:
				out.append(top + inner)
	return out


func test_what_the_scan_for_lists_finds() -> void:
	var code := "func a():\n\tpass\nclass B:\n\tvar x := 0\n\n\tfunc _always():\n\t\treturn []\n\tfunc _flat():\n\t\treturn []\n" \
		+ "class C extends B:\n\tvar y := 0\nfunc _sometimes():\n\treturn []\n"
	assert_eq(_with_lists("A", code), ["A.B", "A"] as Array[String])


## The write seal and the transactions' check see a write by the fingerprint alone: a field missing
## from it could be written by anybody.
func test_a_write_to_any_field_of_any_record_shows_in_its_fingerprint() -> void:
	for script in _classes():
		var record := _made(script)
		for field: String in record._always() + record._sometimes() + record._flat():
			var before := record.fingerprint()
			record.set(field, _other(record, field))
			assert_ne(record.fingerprint(), before, "%s: %s" % [script.get_global_name(), field])


## A record that a container typed `of` takes: of a class that extends it, where it is abstract itself.
func _one_of(of: Script) -> StateRecord:
	if of.is_abstract():
		for script in _classes():
			var base := script.get_base_script()
			while base != null and base != of:
				base = base.get_base_script()
			if base == of:
				return _made(script)
	return _made(of)


func _made(script: Script) -> StateRecord:
	return _whole(script.new())


func _whole(record: StateRecord) -> StateRecord:
	if record is Missive:   # never without the place it is about
		(record as Missive).subject = MapTarget.new()
	return record


## A value for `field` that is not the one it has.
func _other(record: StateRecord, field: String) -> Variant:
	var now: Variant = record.get(field)
	if now is StateRecord:
		return null
	match typeof(now):
		TYPE_BOOL: return not now
		TYPE_INT, TYPE_FLOAT: return now + 1
		TYPE_STRING: return now + "x"
		TYPE_ARRAY:
			var list: Array = now.duplicate()
			list.append(_one_of(list.get_typed_script()) if StateRecord.holds_records(list) \
				else type_convert(1, list.get_typed_builtin()) if list.is_typed() else 1)
			return list
		TYPE_DICTIONARY:
			var table: Dictionary = now.duplicate()
			table[type_convert("x", table.get_typed_key_builtin()) if table.is_typed_key() else "x"] = \
				_one_of(table.get_typed_value_script()) if StateRecord.holds_records(table) \
				else type_convert(1, table.get_typed_value_builtin()) if table.is_typed_value() else 1
			return table
	var is_part: bool = record.get_property_list().any(func(p: Dictionary) -> bool:
		return p["name"] == field and p["type"] == TYPE_OBJECT)
	return _whole(record._new_part(field)) if is_part else 1   # what may be anything, a message, is null at rest


func test_every_record_of_the_corpus_reads_back_as_saved() -> void:
	for name: String in Corpus.NAMES:
		var s := Corpus.build(name)
		for field in GameState.RECORDS:
			for record: StateRecord in StateRecord.records_in(s.get(field)):
				var again: StateRecord = (record.get_script() as Script).new()
				again.read(record.to_dict())
				if again.to_dict() != record.to_dict():
					fail_test("%s: %s %s" % [name, field, record.to_dict()])
	pass_test("all read back")


## A save must not change by being loaded: what an order did is saved again as it stood, its keys in
## their order too, also where a number moved by 0 and reads back as something only said.
func test_an_outcome_is_saved_again_as_it_was_loaded() -> void:
	var outcome := OrderOutcome.new("TAX_SET")
	outcome.effects = [Change.OfMetric.new("treasury", -40, "paid", true), Change.OfMetric.new("unrest", 0.0, "nothing moved"),
		Effect.Note.new("army", "he rides"), Change.OfOpinion.new("char_a", 3, "pleased"),
		Change.OfRelationship.new("char_a", "char_b", -2.0, "a slight"), Change.OfCommitment.new("char_a", -5, "conceded"),
		Effect.Deed.new("departure", "", "char_a", "bought")]
	var saved := JSON.stringify(outcome.to_dict(), "", false)
	assert_eq(JSON.stringify(OrderOutcome.of_row(outcome.to_dict()).to_dict(), "", false), saved)


## GameState.RECORDS names every field that holds records, and only those.
func test_the_state_names_the_fields_that_hold_records() -> void:
	var s := Corpus.build("opening")
	s.pending_event = PendingEvent.of("c0_01")   # null while nothing waits
	s.day_resolution = DayResolution.begin(1, false)   # null between days
	s.debate = CouncilDebate.new()   # null while nobody argues
	s.inquiry = Inquiry.new()   # null while the Spymaster looks into nobody
	s.month_report = TickReport.new()   # null before a month closes
	s.revolt = Revolt.new()   # null before the first
	for p: Dictionary in s.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var value: Variant = s.get(p["name"])
			var of_records := false
			for held: Variant in StateRecord.records_in(value) if value is Dictionary or value is Array else [value]:
				of_records = of_records or held is StateRecord
			if of_records:
				assert_true(p["name"] in GameState.RECORDS or value is SubjectData, p["name"])
	for field in GameState.RECORDS:
		assert_true(StateRecord.holds_records(s.get(field)), field)


## A group of fields the save keeps flat in its owner's row (a flat part).
class Route:
	extends StateRecord
	var halt_day := 0
	var waypoints: Array = []

	func _always() -> Array[String]:
		return ["halt_day"]

	func _sometimes() -> Array[String]:
		return ["waypoints"]


class Column:
	extends StateRecord
	var order := ""
	var route: Route = null

	func _always() -> Array[String]:
		return ["order"]

	func _flat() -> Array[String]:
		return ["route"]

	func _new_part(_field: String) -> StateRecord:
		return Route.new()


## A flat part that holds a flat part of its own.
class Supply:
	extends StateRecord
	var forage := ""
	var route: Route = null

	func _always() -> Array[String]:
		return ["forage"]

	func _flat() -> Array[String]:
		return ["route"]

	func _new_part(_field: String) -> StateRecord:
		return Route.new()


class Train:
	extends StateRecord
	var order := ""
	var supply: Supply = null

	func _always() -> Array[String]:
		return ["order"]

	func _flat() -> Array[String]:
		return ["supply"]

	func _new_part(_field: String) -> StateRecord:
		return Supply.new()


## A flat part whose key is also its owner's own field.
class Clash:
	extends StateRecord
	var halt_day := 0
	var route: Route = null

	func _always() -> Array[String]:
		return ["halt_day"]

	func _flat() -> Array[String]:
		return ["route"]

	func _new_part(_field: String) -> StateRecord:
		return Route.new()


func test_a_flat_part_writes_its_keys_into_the_row() -> void:
	var saved := {"order": "march", "halt_day": 3, "waypoints": [[1, 2]], "kept": 7}
	var c := Column.new()
	c.read(saved)
	assert_not_null(c.route, "the row holds the part's keys: the part is there")
	assert_eq(c.route.halt_day, 3)
	assert_eq(c.extra, {"kept": 7}, "only what no field claims is extra")
	assert_eq(c.to_dict(), saved, "saved as it was read")
	var bare := Column.new()
	bare.read({"order": "hold"})
	assert_null(bare.route, "none of its keys: the part is not there")
	assert_eq(bare.to_dict(), {"order": "hold"})


func test_a_flat_part_is_cloned_and_fingerprinted_with_its_owner() -> void:
	var c := Column.new()
	c.read({"order": "march", "halt_day": 3})
	var copy: Column = c.clone()
	assert_ne(copy.route, c.route, "a part of its own")
	assert_eq(copy.fingerprint(), c.fingerprint())
	copy.route.halt_day = 4
	assert_ne(copy.fingerprint(), c.fingerprint(), "the part is in the fingerprint")
	assert_eq(c.route.halt_day, 3)


func test_two_claims_on_one_key_are_an_error() -> void:
	assert_eq(Clash.new().clashes(), ["the key halt_day is claimed by the flat part route and by its own field"] as Array[String])
	assert_eq(Column.new().clashes(), [] as Array[String])


func test_no_record_of_the_kernel_claims_a_key_twice() -> void:
	for script in _classes():
		assert_eq((script.new() as StateRecord).clashes(), [] as Array[String], script.get_global_name())


func test_a_flat_part_inside_a_flat_part_lies_in_the_same_row() -> void:
	var saved := {"order": "march", "forage": "hay", "halt_day": 2}
	var t := Train.new()
	t.read(saved)
	assert_eq(t.supply.route.halt_day, 2, "the inner part takes its keys from the outer row")
	assert_true(t.extra.is_empty())
	assert_eq(t.to_dict(), saved)
	assert_eq(t.row_keys(), ["order", "forage", "halt_day", "waypoints"] as Array[String])


func test_clear_puts_a_field_back_at_rest_and_out_of_the_save() -> void:
	var c := Column.new()
	c.read({"order": "march", "halt_day": 3, "waypoints": [[1, 2]]})
	c.route.unset("waypoints")
	assert_eq(c.to_dict(), {"order": "march", "halt_day": 3})
	var held := Camp.new()
	held.set_breach(0)
	assert_true(held.holds("breach"))
	held.unset("breach")
	assert_false(held.holds("breach"), "no longer held")
