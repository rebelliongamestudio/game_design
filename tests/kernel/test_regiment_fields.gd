extends GutTest
## Every field of a regiment (Regiment, the same record on both sides of the war) has one owner, the folder of its
## subject: everybody reads it, the owner's files alone write it, and the others call his public functions
## (docs/architecture/KERNEL_INTERNALS.md §4). The record is one, for all of them, so nothing but this scan tells who writes.
##
## A write is told by the type of what it is written on: a variable, an argument or a call that is a Regiment, or a part of
## one, as the declarations in the same function say. Whoever makes a regiment fills it before it stands in a table: a
## variable that holds one just made (MAKES) is his. Not seen is a write through a value of no declared type.

const SourceCode := preload("res://tests/source_code.gd")
const Subjects := preload("res://tests/kernel/test_rule_subjects.gd")

const RECORD := "res://scripts/kernel/force/regiment.gd"

## Field -> its owner. A field of a part of the record goes by `<part>.<field>` where it has another owner than the part.
const OWNERS: Dictionary[String, String] = {
	"x_m": "march", "y_m": "march", "dest_x_m": "march", "dest_y_m": "march", "order": "march", "order_id": "march",
	"facing_deg": "march", "hold_after": "march", "march": "march", "gait": "march", "camp_town": "march", "camp_state": "march",
	"supplies": "march", "carry_days": "march", "carry_order_id": "march", "provisions": "march",
	"provisions.forage": "regiments", "provisions.forage_days": "regiments",
	"tie": "battle", "stance": "battle", "stance_next": "battle", "stance_order_id": "battle", "follow_foe": "battle",
	"event_march_after": "battle",
	"morale": "force", "desertion": "force", "wounded": "force", "dead": "force", "host": "force", "garrison_of": "force",
	"militia_town": "force",
	"training": "regiments", "house_service": "regiments", "burn_camp": "regiments",
	"received_laws": "land",
}
## How many writes from outside each field still has. It only falls: a write goes into a function of the owner's, and the
## last takes the line with it.
const STILL_WRITTEN: Dictionary[String, int] = {
	"burn_camp": 5, "by_a_name": 1, "carry_days": 1, "carry_order_id": 1, "dest_x_m": 3, "dest_y_m": 3, "facing_deg": 2,
	"follow_foe": 5, "garrison_of": 1, "hold_after": 3, "host": 3, "house_service": 2, "march": 18, "morale": 11,
	"order": 4, "order_id": 5, "received_laws": 1, "stance_next": 1, "stance_order_id": 2, "supplies": 12, "tie": 1,
	"x_m": 3, "y_m": 3,
}

## The classes of the record's parts -> the field the part stands under.
const PARTS: Dictionary[String, String] = {"March": "march", "Departure": "march", "ArrivalTold": "march", "HoldAfter": "hold_after",
	"Camp": "camp_state", "Site": "camp_state", "Gait": "gait", "BattleTie": "tie", "Charge": "tie", "Provisions": "provisions",
	"Month": "provisions", "Deserters": "desertion", "HouseService": "house_service", "Service": "house_service", "PayDays": "house_service"}
const MAKES := "Regiment\\.new\\(|Regiment\\.from_dict\\(|ArmySystem\\.starting_state\\(|clone\\("
const CHANGES := "append|append_array|assign|clear|erase|get_or_add|hold|insert|merge|pop_back|pop_front|push_back|remove_at|resize|set|sort|take|unset"

## What a write is entered under whose field is not written out (`entry.unset(name)`). It counts as from outside.
const NAMELESS := "by_a_name"

static var __found: Array[String] = []


## The writes of the kernel, "<class>.<function> <field>", but for the record's own file.
static func writes() -> Array[String]:
	if __found.is_empty():
		var gives := __giving()
		for path: String in SourceCode.scripts():
			if path.begins_with("res://scripts/kernel/") and path != RECORD:
				for write in writes_in(SourceCode.of(path), SourceCode.shown(path), gives):
					__found.append("%s %s" % [Subjects.subject_of(path), write])
	return __found


## The functions of the kernel that give back a regiment: "<class>.<function>".
static func __giving() -> Array[String]:
	var out: Array[String] = []
	var gives := RegEx.create_from_string("(?m)^(?:static )?func (\\w+)\\([^)]*\\) -> Regiment:")
	for path: String in SourceCode.scripts():
		if path.begins_with("res://scripts/kernel/"):
			for m in gives.search_all(SourceCode.of(path)):
				out.append("%s.%s" % [SourceCode.shown(path), m.get_string(1)])
	return out


## What `code`, of the class `own`, writes on regiments: "<own>.<function> <field>" each time.
static func writes_in(code: String, own: String, gives: Array[String]) -> Array[String]:
	var out: Array[String] = []
	var calls: Array[String] = []
	for one in gives:
		calls.append(one.replace(".", "\\."))
		if one.get_slice(".", 0) == own:
			calls.append("(?<![.\\w])" + one.get_slice(".", 1))
	var call := "(?:%s)\\(" % "|".join(calls)
	var starts := RegEx.create_from_string("(?m)^(?:static )?func (\\w+)\\(").search_all(code)
	for i in starts.size():
		var end := starts[i + 1].get_start() if i + 1 < starts.size() else code.length()
		for field in __written(code.substr(starts[i].get_start(), end - starts[i].get_start()), call):
			out.append("%s.%s %s" % [own, starts[i].get_string(1), field])
	return out


static func __written(body: String, call: String) -> Array[String]:
	var held := {}      # variable -> true: a regiment that stands in a table, or may
	var made := {}      # variable -> true: one just made here
	var parts := {}     # variable -> the field of the record whose part it is
	for m in RegEx.create_from_string("\\b(\\w+): (?:Regiment|DayColumn)\\b(?:\\.(\\w+))?").search_all(body):
		if m.get_string(2) == "":
			held[m.get_string(1)] = true
		else:
			parts[m.get_string(1)] = PARTS.get(m.get_string(2), "?")
	for m in RegEx.create_from_string("\\bvar (\\w+)(?:: Regiment)? :?= ([^\\n]*)").search_all(body):
		var name := m.get_string(1)
		var from := m.get_string(2)
		var part := RegEx.create_from_string("^(?:(\\w+)|%s.*\\)|\\(.* as Regiment\\)|(?:\\w+\\.)*(?:regiments|foes)\\[.*\\])\\.(\\w+)(?:\\.\\w+|\\(\\))?\\s*$" % call).search(from.replace(".camp_part()", ".camp_state"))
		if part != null and part.get_string(2) in PARTS.values():
			if part.get_string(1) == "" or held.has(part.get_string(1)):
				parts[name] = part.get_string(2)
		elif RegEx.create_from_string("^\\(?(?:\\w+\\.)*(?:%s)" % MAKES).search(from) != null:
			made[name] = true
		elif RegEx.create_from_string("^\\(?%s|as Regiment\\)?\\s*$|^(?:\\w+\\.)*(?:regiments|foes)(?:\\[[^\\n]*\\]|\\.get\\([^\\n]*\\))\\s*$" % call).search(from) != null \
				or held.has(from.strip_edges()):
			held[name] = true
	for name: String in made:
		held.erase(name)
	var out: Array[String] = []
	var written := "((?:\\.\\w+|\\[[^\\]\\n]*\\])*?)\\s*(?:[-+*/|%%]?=(?!=)|\\.(?:%s)\\()" % CHANGES
	var record := "(?:(?<![\\w.])(?:%s)|as Regiment\\)|%s(?:[^()\\n]|\\([^()\\n]*\\))*\\)|\\.(?:regiments|foes)\\[(?:[^\\[\\]\\n]|\\[[^\\]\\n]*\\])+\\])" % ["|".join(held.keys()) if not held.is_empty() else "(?!)", call]
	for m in RegEx.create_from_string(record + "\\.(?:set|unset|keep)\\((?:\"(\\w+)\"|[^\")])").search_all(body):
		out.append(m.get_string(1) if m.get_string(1) != "" else NAMELESS)
	for m in RegEx.create_from_string(record + "\\.(\\w+)" + written).search_all(body):
		var field := m.get_string(1)
		var under := field + "." + m.get_string(2).get_slice(".", 1)
		if OWNERS.has(field):
			out.append(under if OWNERS.has(under) else field)
	if not parts.is_empty():
		for m in RegEx.create_from_string("(?<![\\w.])(%s)\\.(\\w+)" % "|".join(parts.keys()) + written).search_all(body):
			var field: String = parts[m.get_string(1)]
			var under := field + "." + m.get_string(2)
			out.append(under if OWNERS.has(under) else field)
	return out


func test_every_field_has_one_owner() -> void:
	for field in Regiment.new().row_keys():
		var part: Variant = Regiment.new().get(field)
		assert_true(OWNERS.has(field) or part == null and not field in Regiment.new(), "%s: name its owner in OWNERS" % field)
	for field in OWNERS:
		assert_true(field.get_slice(".", 0) in Regiment.new(), "%s is no field of a regiment" % field)
		assert_true(OWNERS[field] in Subjects.GROUND + Subjects.PEERS, field)


func test_a_field_is_written_by_its_owner_alone() -> void:
	assert_gt(writes().size(), 200, "the scan reads the kernel")
	var outside: Dictionary[String, Array] = {}
	for write in writes():
		var words := write.split(" ")
		if OWNERS.get(words[2], "") != words[0]:
			(outside.get_or_add(words[2], []) as Array).append(words[1])
	for field: String in OWNERS.keys() + [NAMELESS]:
		var who: Array = outside.get(field, [])
		assert_eq(who.size(), STILL_WRITTEN.get(field, 0),
			"more: `%s` is %s's, call a public function of its; fewer: write the number down. Who writes it: %s" % [field, OWNERS.get(field, "nobody"), who])


func test_the_scan_sees_each_way_to_write() -> void:
	var gives: Array[String] = ["Regiment.edit_of", "Units.record_or_start", "Own.kept"]
	for line: String in ["Regiment.edit_of(state, code).training = 1", "var e := Regiment.edit_of(state, code)\n\te.training += 1",
			"var e: Regiment = state.force.foes[code]\n\te.training = 2", "(table[code] as Regiment).training -= 1", "state.force.regiments[code].training = 3",
			"var e := kept(code)\n\te.training = 1", "var e := Regiment.edit_of(state, at(code))\n\tvar f := e\n\tf.training = 1",
			"entry.training = 1"]:
		assert_eq(writes_in("static func f(entry: Regiment) -> void:\n\t%s\n" % line, "Own", gives), ["Own.f training"] as Array[String], line)
	for case: Array in [["var e := Regiment.edit_of(state, code)\n\te.march.route_m.clear()", "march"], ["var m := entry.march\n\tm.halted_by = x", "march"],
			["var m := Regiment.edit_of(state, code).march\n\tm.departure.waypoints_m = way", "march"], ["var s := (table[code] as Regiment).house_service\n\ts.owed = 1", "house_service"],
			["entry.provisions.forage = x", "provisions.forage"], ["entry.provisions.month.m_buy += 1", "provisions"], ["camp.phase = x", "camp_state"],
			["var d := entry.march.departure\n\td.dest_x_m = 1", "march"], ["var c := Regiment.edit_of(state, code).camp_part()\n\tc.phase = x", "camp_state"],
			["entry.unset(\"follow_foe\")", "follow_foe"], ["Regiment.edit_of(state, code).unset(\"burn_camp\")", "burn_camp"], ["entry.set(\"training\", 1)", "training"],
			["entry.unset(mark)", NAMELESS], ["state.force.regiments[codes[0]].training = 1", "training"], ["entry.camp_state.site = null", "camp_state"]]:
		assert_eq(writes_in("static func f(entry: Regiment, camp: Regiment.Camp) -> void:\n\t%s\n" % case[0], "Own", gives), ["Own.f " + String(case[1])] as Array[String], case[0])
	for line: String in ["if entry.training == 1:", "var t := entry.training", "var e := Regiment.new()\n\te.training = 1", "var e := entry.clone() as Regiment\n\te.training = 1",
			"var e := ArmySystem.starting_state(repo, row, state)\n\te.training = 1", "rule.training = 2"]:
		assert_eq(writes_in("static func f(entry: Regiment) -> void:\n\t%s\n" % line, "Own", gives), [] as Array[String], line)
