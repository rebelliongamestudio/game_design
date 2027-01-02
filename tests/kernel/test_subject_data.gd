extends GutTest
## What a subject keeps of a reign (SubjectData, docs/architecture/KERNEL_INTERNALS.md §3.4): one object on
## GameState, written by its own methods alone, and saved, copied, committed and fingerprinted by the base.

const SourceCode := preload("res://tests/source_code.gd")
const Subjects := preload("res://tests/kernel/test_rule_subjects.gd")
const Layers := preload("res://tests/kernel/test_kernel_layers.gd")
const SuiteData := preload("res://tests/suite_data.gd")
const ModuleApi := preload("res://tests/kernel/module_api.gd")

## How many files still read the data of a peer (test_rule_subjects.gd) from outside its folder, by the state's field that
## holds it. It only falls: a reader goes as he asks the subject's public functions, and the last takes the line with him.
const STILL_READ: Dictionary[String, int] = {}
## What to write instead, where the class alone does not say it.
const INSTEAD: Dictionary[String, String] = {"realm": " (a figure such as the treasury: Purses.move with its reason, or WorldLedger.apply)"}

var state: GameState


func before_each() -> void:
	state = SuiteData.campaign(SuiteData.repo(), 44)


## GameState's field -> the object it holds, for each subject that keeps its own data.
static func __subjects() -> Dictionary[String, SubjectData]:
	var out: Dictionary[String, SubjectData] = {}
	var blank := GameState.new()
	for p: Dictionary in blank.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and blank.get(p["name"]) is SubjectData:
			out[p["name"]] = blank.get(p["name"])
	return out


## Where it stands in the order of the subjects, by the folder of its class.
static func __place_of(subject: SubjectData) -> int:
	return Subjects.place_of((subject.get_script() as Script).resource_path)


func test_the_state_lists_every_subject_it_holds() -> void:
	var there := __subjects()
	assert_gt(there.size(), 0)
	assert_eq(GameState.new().subjects().size(), there.size(), "GameState.subjects() names each")
	for name in there:
		assert_gte(__place_of(there[name]), 0, "%s stands in its subject's folder" % name)


## Two subjects with a key of the same name, or one with a key of the state's own, would save over each other.
func test_no_two_keys_of_the_save_are_the_same() -> void:
	var there := __subjects()
	var keys: Array[String] = []
	for p: Dictionary in state.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			keys.append(p["name"])
	var to_dict := SourceCode.of("res://scripts/kernel/base/game_state.gd").get_slice("func to_dict()", 1).get_slice("\nfunc ", 0)
	for m in RegEx.create_from_string("\"(\\w+)\"(\\]\\s*=|:)(?!\\s*null\\b)").search_all(to_dict):
		if not m.get_string(1) in keys:
			keys.append(m.get_string(1))
	for name in there:
		for key in there[name].row_keys():
			assert_false(key in keys, "%s of %s" % [key, name])
			keys.append(key)


## Written from outside, `table` being a pattern: assigned to, filled, emptied, or a record of it taken with
## an edit of any kind.
static func __writes_to(code: String, table: String) -> Array[String]:
	var out: Array[String] = []
	for pattern: String in [table + "(\\[[^\\n]*?\\])?(\\.\\w+)*\\s*([-+*/|]?=)(?!=)",
			table + "\\.(append|append_array|push_back|push_front|insert|erase|remove_at|clear|assign|merge|sort|sort_custom|pop_\\w+|resize|get_or_add|fill|reverse|shuffle|set)\\(",
			"\\b_?edit(_held)?(_at|_where)?\\([\\w.()]*" + table]:
		for m in RegEx.create_from_string(pattern).search_all(code):
			out.append(m.get_string().strip_edges())
	return out


## What `code` writes of the fields of `subject`: by their name (`state.sight.sightings[key] = …`), or through a variable
## of the same function that holds the table or the subject.
static func writes_in(code: String, subject: String, fields: Array[String]) -> Array[String]:
	var field := "\\.(?:%s)\\b" % "|".join(fields)
	var out := __writes_to(code, "\\.%s%s" % [subject, field])
	for body in code.replace("\nstatic func ", "\nfunc ").split("\nfunc "):
		for held: Array in [["\\.%s" % subject, field], ["\\.%s%s" % [subject, field], ""]]:
			for m in RegEx.create_from_string("\\bvar (\\w+)[^=\\n]*=[ \\t]*[\\w.()]*%s[ \\t]*(?=\\n|$)" % held[0]).search_all(body):
				for write in __writes_to(body.substr(m.get_end()), "(?<![\\w.])%s%s" % [m.get_string(1), held[1]]):
					if write.trim_suffix("=").strip_edges() != m.get_string(1):   # the variable itself is given something else
						out.append(write)
	return out


## By the source, wherever it stands. A way this cannot follow, a table handed on, or a record of it written by its own
## method, is found as it runs, where the subject was written in no other way in that step: `Kernel.__check_subjects`.
func test_only_its_own_methods_write_what_a_subject_keeps() -> void:
	var there := __subjects()
	for path: String in SourceCode.scripts():
		for name in there:
			var fields: Array[String] = there[name].row_keys() + there[name]._by_hand()
			assert_eq(writes_in(SourceCode.of(path), name, fields), [] as Array[String],
				"%s writes the data of %s, and a commit would lose it: call a method of its class%s" % [path, name, INSTEAD.get(name, "")])


func test_the_scan_sees_each_way_to_write() -> void:
	var fields: Array[String] = ["seen", "log"]
	for line: String in ["s.sight.seen[k] = g", "state.sight.log = []", "s.sight.seen[k].day += 1", "f.state.sight.seen.erase(k)",
			"StateRecord._edit_held(state.sight.seen, k)", "_state().sight.log.append(x)",
			"func f() -> void:\n\tvar t := s.sight.seen\n\tt.erase(k)\n", "func f() -> void:\n\tvar d := s.sight\n\td.seen[k] = g\n"]:
		assert_eq(writes_in(line, "sight", fields).size(), 1, line)
	for line: String in ["state.realm.treasury -= 5.0", "tx.work.realm.treasury = 0.0", "func f() -> void:\n\tvar r := tx.work.realm\n\tr.treasury += 1.0\n"]:
		assert_eq(writes_in(line, "realm", RealmData.FIGURES).size(), 1, line)
	for line: String in ["if s.sight.seen[k] == g:", "s.sight.seen.get(k)", "for k in s.sight.seen.keys():", "s.sight.forget(k)",
			"func f() -> void:\n\tvar t := s.sight.seen\n\tprint(t.get(k), t.size())\n", "func f() -> void:\n\tvar t := s.sight.seen.keys()\n\tt.sort()\n",
			"func f() -> void:\n\tvar t := s.sight.seen\n\tt = other\n",
			"\nfunc f() -> void:\n\tvar t := s.sight.seen\n\nfunc g(t: Array) -> void:\n\tt.clear()\n"]:
		assert_eq(writes_in(line, "sight", fields).size(), 0, line)


## What only this subject has, its fields and methods: `march` alone is a part of a regiment too.
static func __told_apart_by(subject: SubjectData) -> Array[String]:
	var out: Array[String] = subject.row_keys()
	var of_all := (SubjectData as Script).get_script_method_list().map(func(m: Dictionary) -> String: return m["name"])
	for m: Dictionary in (subject.get_script() as Script).get_script_method_list():
		if not m["name"] in of_all:
			out.append(m["name"])
	return out


## What a peer keeps is its own, and what the markets do: any other subject, the top too, asks its functions. What the
## rest of the ground keeps anyone may read. The state itself and what holds and saves it may name it.
func test_only_its_own_subject_names_what_a_peer_keeps() -> void:
	var there := __subjects()
	for name in there:
		var home := Subjects.subject_of((there[name].get_script() as Script).resource_path)
		if not home in Subjects.PEERS + (["market"] as Array[String]):
			continue
		var readers: Array[String] = []
		for path: String in SourceCode.scripts():
			if Subjects.subject_of(path) != home and not SourceCode.shown(path) in Layers.STATE_TOO \
					and names_the_data(SourceCode.of(path), name, __told_apart_by(there[name])):
				readers.append(SourceCode.shown(path))
		assert_eq(readers.size(), STILL_READ.get(name, 0), "more: the data of %s is its own, ask a public function; fewer: write the number down. Its readers: %s" % [name, readers])


## Whether `code` reads or writes `state.<subject>`: the object itself, or one of its `members` off anything that has it.
## `kernel.<subject>` is what the kernel answers about it, and no data.
## Not seen is the object taken off a state by another name than these, or handed on and read there.
static func names_the_data(code: String, subject: String, members: Array[String]) -> bool:
	var bare := RegEx.create_from_string("\"(?:[^\\\\\"\\n]|\\\\.)*\"").sub(code, "\"\"", true)
	return RegEx.create_from_string("(?:(?<![\\w.])(?:state|s|live)|\\bwork|\\b_state\\(\\))\\.%s\\b|(?<=[\\w)])(?<!\\bkernel)\\.%s\\.(%s)\\b" % [subject, subject, "|".join(members)]).search(bare) != null


func test_the_scan_sees_the_data_named() -> void:
	for line: String in ["state.siege.sieges[id]", "s.siege.sieges.size()", "_state().siege.siege_to_write(id)", "var d := state.siege\n", "var d := s.siege\n", "keep(tx.work.siege)"]:
		assert_true(names_the_data(line, "siege", ["sieges", "siege_to_write"]), line)
	for line: String in ["Siege.at_town(state, town)", "kernel.sieges.page_of(town)", "offer.siege.town", "kernel.siege.sieges()", "Words.say(names, \"ui.siege.put\")"]:
		assert_false(names_the_data(line, "siege", ["sieges", "siege_to_write"]), line)


## The layers hold for what the subjects keep as for their rules (test_rule_subjects.gd): a rule or a record of the ground reads
## the ground's data and no peer's, one of `base` nobody's; what a later one knows its caller hands in. Asked for through a
## function of a later record it is read all the same (`HostMind.of(state, host)`), however many calls lie between.
## The state and what holds and saves it (Layers.STATE_TOO) are of no subject, and the bus wakes whoever listens.
func test_nothing_reads_what_a_later_subject_keeps() -> void:
	var there := __subjects()
	var code := {}
	for path: String in Layers.kernel_scripts():
		if not SourceCode.shown(path) in Layers.STATE_TOO + (["NewsBus"] as Array[String]):
			code[path] = SourceCode.of(path)
	assert_gt(code.size(), 300, "the scan reads the kernel")
	var found: Array[String] = []
	for name in there:
		found.append_array(reads_of_a_later(code, name, __told_apart_by(there[name]), __place_of(there[name])))
	assert_eq(found, [] as Array[String], "a later subject's data is read: let the caller hand the value in")


## What the scripts of `code` (path -> source) that stand before `place` read of the `fields` of `state.<subject>`:
## "<class>" by itself, "<class> -> <class>.<function>" through a function of one that may read it. Followed are a call of
## the script's own, of a class (`new` is its `_init`), and of an object's method that is handed `state` itself, which
## may be the method of that name of any class. A class inside another goes by the outer one's name, and what a class
## inherits counts as its own. So functions of one name are one: it may tell too much.
## Not followed is a function handed on as a value (`HostMind.of.bind(state)`), or a method that is handed the state by another name.
static func reads_of_a_later(code: Dictionary, subject: String, fields: Array[String], place: int) -> Array[String]:
	var direct := RegEx.create_from_string("[\\w)]\\.%s\\.(%s)\\b" % [subject, "|".join(fields)])
	var place_of_class: Dictionary[String, int] = {}
	var heirs: Dictionary[String, Array] = {}   # class -> the classes that extend it, each the outer one's name
	for path: String in code:
		var own := SourceCode.shown(path)
		place_of_class[own] = Subjects.place_of(path)
		for m in RegEx.create_from_string("\\bextends\\s+(\\w+)").search_all(code[path]):
			heirs.get_or_add(m.get_string(1), []).append(own)
	var out := {}
	var callers := {}   # "<class>.<function>", or "*.<method>" -> {function that calls it: true}
	var reached: Array[String] = []   # the functions still to go back from
	var methods := {}   # the functions that are no static ones
	for path: String in code:
		var own := SourceCode.shown(path)
		for part: Array in __functions_of(code[path]):
			var me := "%s.%s" % [own, part[0]]
			if part[2]:
				methods[me] = true
			if direct.search(part[1]) != null:
				reached.append(me)
				if place_of_class[own] < place:
					out[own] = true
			for called in __calls_in(part[1], own, place_of_class):
				callers.get_or_add(called, {})[me] = true
	var seen := {}
	while not reached.is_empty():
		var one: String = reached.pop_back()
		if seen.has(one):
			continue
		seen[one] = true
		var function := one.get_slice(".", one.get_slice_count(".") - 1)
		var names := __with_heirs(one.trim_suffix("." + function), heirs)
		var late := names.any(func(of: String) -> bool: return place_of_class[of] >= place)
		var asked: Array[String] = []
		asked.assign(names.map(func(of: String) -> String: return "%s.%s" % [of, function]))
		if methods.has(one):
			asked.append("*." + function)
		for name in asked:
			for caller: String in callers.get(name, {}):
				reached.append(caller)
				var own := caller.trim_suffix("." + caller.get_slice(".", caller.get_slice_count(".") - 1))
				if late and place_of_class[own] < place:
					out["%s -> %s" % [own, one if name.begins_with("*") else name]] = true
	var found: Array[String] = []
	found.assign(out.keys())
	found.sort()
	return found


## [name, code, whether it is a method] of each function, those of the classes inside too; what stands before a function
## of the code's first level or of a class inside goes with the one before it, and what stands before them all is one named "".
static func __functions_of(code: String) -> Array[Array]:
	var out: Array[Array] = []
	var at := 0
	var name := ""
	var method := false
	for m in RegEx.create_from_string("(?m)^\\t*(static )?func (\\w+)\\(").search_all(code):
		out.append([name, code.substr(at, m.get_start() - at), method])
		at = m.get_end()
		name = m.get_string(2)
		method = m.get_string(1) == ""
	out.append([name, code.substr(at), method])
	return out


## What `body`, of class `own`, calls, as reads_of_a_later keeps it.
static func __calls_in(body: String, own: String, classes: Dictionary[String, int]) -> Array[String]:
	var out: Array[String] = []
	for m in RegEx.create_from_string("(?:(?<![.\\w])([A-Z]\\w*)(?:\\.[A-Z]\\w*)*\\.|(?<![.\\w]))([a-z_]\\w*)\\(").search_all(body):
		out.append("%s.%s" % [m.get_string(1) if classes.has(m.get_string(1)) else own,
			"_init" if m.get_string(2) == "new" else m.get_string(2)])
	for m in RegEx.create_from_string("(?:(?<!\\w)[a-z_]\\w*|[)\\]])\\.([a-z_]\\w*)\\((?=(?:[^()\\n]|(\\((?:[^()\\n]|(?2))*\\)))*?\\bstate[,)])").search_all(body):
		out.append("*." + m.get_string(1))
	return out


## `name` and every class that extends it, or one that does.
static func __with_heirs(name: String, heirs: Dictionary[String, Array]) -> Array[String]:
	var out: Array[String] = [name]
	for one in out:   # it grows as it is walked
		for heir: String in heirs.get(one, []):
			if not heir in out:
				out.append(heir)
	return out


func test_the_scan_follows_a_function() -> void:
	var early := "res://scripts/kernel/force/host_depots.gd"
	var late := "res://scripts/kernel/enemy/host_mind.gd"
	var base := "res://scripts/kernel/enemy/raid_host.gd"
	var later := {base: "static func handed_down(state: GameState) -> int:\n\treturn state.mind.seen\n",
		late: "extends RaidHost\n\nclass In:\n\tstatic func of_in(state: GameState) -> int:\n\t\treturn state.mind.seen\n\n"
			+ "func _init(state: GameState) -> void:\n\tday = state.mind.seen\n\n"
			+ "func day_of(state: GameState) -> int:\n\treturn state.mind.seen\n\n"
			+ "func at() -> int:\n\treturn 1\n\n"
			+ "static func of(state: GameState) -> int:\n\treturn state.mind.seen\n\n"
			+ "static func twice(state: GameState) -> int:\n\treturn 2 * of(state)\n"}
	for read: Array in [["state.mind.seen", ["HostDepots"]], ["HostMind.of(state)", ["HostDepots -> HostMind.of"]],
			["HostMind.twice(state)", ["HostDepots -> HostMind.twice"]], ["HostMind.In.of_in(state)", ["HostDepots -> HostMind.of_in"]],
			["HostMind.new(state)", ["HostDepots -> %s._init" % "HostMind"]],
			["HostMind.handed_down(state)", ["HostDepots -> HostMind.handed_down"]],
			["mind.day_of(state)", ["HostDepots -> HostMind.day_of"]],
			["HostMind.at()", []], ["mind.at()", []], ["at(state)", []], ["mind.day_of(state.day)", []], ["mind.day_of(at(state))", []],
			["mind.day_of(at(at(1)), state)", ["HostDepots -> HostMind.day_of"]]]:
		var found := Array(read[1], TYPE_STRING, "", null)
		for body: String in ["static func f(state: GameState) -> int:\n\treturn %s\n",
				"class First:\n\tstatic func f(state: GameState) -> int:\n\t\treturn %s\n\nfunc g() -> void:\n\tpass\n",
				"var held := %s\n\nfunc g() -> void:\n\tpass\n"]:
			var code := later.merged({early: body % read[0]})
			assert_eq(reads_of_a_later(code, "mind", ["seen"], Subjects.place_of(late)), found, body % read[0])
			assert_eq(reads_of_a_later(code, "mind", ["seen"], Subjects.place_of(early)), [] as Array[String], "of its own or an earlier one")


func test_a_copy_has_its_own_tables_of_the_same_records() -> void:
	state.sight.see("a", Sighting._make(Sighting.KIND_UNIT, "a", Vector2i.ZERO, 1, Sighting.SPY, 100))
	var c := state.copy()
	assert_ne(c.sight, state.sight)
	assert_same(c.sight.sightings["a"], state.sight.sightings["a"])
	c.sight.forget_sighting("a")
	c.sight.scouted("b")._sighted(3)
	assert_true(state.sight.sightings.has("a"))
	assert_false(state.sight.scout_log.has("b"))


## A copy marks what was written since the last one; everything it hands on must be marked.
func test_a_copy_marks_every_record_it_shares() -> void:
	for i in 3:
		state.sight.scouted("foe %d" % i)._sighted(i)
		state.sight.hear_of_food(EnemyFoodNews._make("host", i, Sighting.SPY, EnemyFood._AMPLE, Vector2i.ZERO, ""))
		var c := state.copy()
		assert_eq(c.sight._held_records(), state.sight._held_records())
		assert_true(c.sight._held_records().all(func(r: StateRecord) -> bool: return r._is_shared()), "copy %d" % i)
	var tx := StateTx.begin(state)
	tx.work.sight.scouted("foe 0")._sighted(9)
	tx.commit([])
	assert_eq(state.sight.written.size(), 1, "the one the work wrote")
	assert_true(state.copy().sight._held_records().all(func(r: StateRecord) -> bool: return r._is_shared()), "after a commit")


func test_a_commit_takes_a_subject_whole_into_the_same_object() -> void:
	var held := state.sight
	var tx := StateTx.begin(state)
	tx.work.sight.scouted("b")._sighted(3)
	assert_false(held.scout_log.has("b"))
	tx.commit([])   # a subject needs no naming
	assert_same(state.sight, held, "who holds it holds the state as it is now")
	assert_eq(held.scout_log["b"].scout, 3)


func test_a_commit_leaves_a_subject_it_did_not_write() -> void:
	var tx := StateTx.begin(state)
	state.sight.scouted("b")._sighted(3)
	tx.commit([])
	assert_eq(state.sight.scout_log["b"].scout, 3, "written in the live state meanwhile")


## Where news was posted a commit looks for itself what changed; a subject is another object in every work.
func test_a_subject_is_no_changed_field_of_the_state() -> void:
	var tx := StateTx.begin(state)
	tx.work.sight.scouted("b")._sighted(3)
	assert_eq(tx._changed_fields(), [] as Array[String])


## A number that a dropped copy had must not come again for another content.
func test_the_change_key_moves_with_every_write_and_is_never_used_twice() -> void:
	var seen := {state.sight.revision: true}
	assert_true(seen.has(state.copy().sight.revision), "a copy nobody has written is the same")
	for i in 50:
		var c := state.copy()
		c.sight.scouted("b")._sighted(i)
		assert_false(seen.has(c.sight.revision), "write %d" % i)
		seen[c.sight.revision] = true


func test_the_fingerprints_name_the_field_that_was_written() -> void:
	var was := state.fingerprints()
	state.sight.scouted("b")._sighted(3)
	var now := state.fingerprints()
	assert_eq(now.keys().filter(func(f: String) -> bool: return now[f] != was[f]), ["scout_log"])


## What is reported while `run` runs, instead of failing the test.
static func __reported(run: Callable) -> Array[String]:
	var told := StateRecord.on_shared_write
	var heard: Array[String] = []
	StateRecord.on_shared_write = func(what: String) -> void: heard.append(what)
	run.call()
	StateRecord.on_shared_write = told
	return heard


## A day that writes the subject past its methods.
class Sly extends TickEngine:
	var how: Callable
	func resolve_day(s: GameState, close_month := false, parts := 0) -> Day:
		var day := super(s, close_month, parts)
		how.call(s)
		return day


## By a record's own method, or through a variable that the scan does not follow.
func test_the_seal_tells_of_a_write_past_the_methods() -> void:
	var k := Kernel.new(SuiteData.repo())
	k.post(&"start_campaign", [44])
	k.step()
	assert_gt(k.state.force.foes.size(), 0, "a host stands at its camp")
	var foe: String = Sight._living_foes(k.data, k.state)[0]
	k.post(&"fixture", [func(s: GameState) -> void: s.sight.scouted(foe)._sighted(1)])
	k.step()
	var engine := Sly.new(k.data)
	k.engine = engine
	var table := func(s: GameState) -> Dictionary: return s.sight.sightings
	for write: Array in [["nothing", func(_s: GameState) -> void: pass, 0],
			["a record's method", func(s: GameState) -> void: s.sight.scout_log[foe]._sighted(77), 1],
			["a table handed on", func(s: GameState) -> void: (table.call(s) as Dictionary)["x"] = Sighting.new(), 1]]:
		engine.how = write[1]
		var was := k.state.sight.revision
		var heard := __reported(func() -> void:
			k.post(&"advance_day")
			k.step())
		assert_eq(k.state.sight.revision, was, "the day itself leaves the subject alone")
		assert_eq(heard.size(), write[2], "%s: %s" % [write[0], heard])


# --- The shapes ------------------------------------------------------------------

class Tent:
	extends StateRecord
	var men := 0

	func fill(to: int) -> void:
		touch()
		men = to


## One field of each shape, and each again as one that is saved only when it is not at rest.
class Field:
	extends SubjectData
	var day := 0
	var share := 0.0
	var open := false
	var ways: Array[String] = []
	var heights: Dictionary[String, int] = {}
	var by_town: Dictionary[String, Tent] = {}
	var row: Array[Tent] = []
	var first := Tent.new()
	@export_group(_UNLESS_AT_REST)
	var spare: Tent = null
	var name := ""

	func _new_part(_field: String) -> StateRecord:
		return Tent.new()

	## A write to every field, `n` in each.
	func write(n: int) -> void:
		touch()
		day = n
		share = n / 7.0
		open = not open
		ways.append(str(n))
		heights["a"] = n
		name = str(n)
		if by_town.is_empty():
			_put(by_town, "a", Tent.new())
			_add(row, Tent.new())
			spare = _noted(Tent.new()) as Tent
		(_edit(by_town, "a") as Tent).fill(n)
		(_edit_at(row, 0) as Tent).fill(n)
		first = _to_edit(first) as Tent
		first.fill(n)
		spare = _to_edit(spare) as Tent
		spare.fill(n)

	## New records in place of the old ones.
	func replace(n: int) -> void:
		for i in 4:
			var tent := Tent.new()
			tent.men = n
			match i:
				0: _put(by_town, "a", tent)
				1: _put_at(row, 0, tent)
				2: first = _noted(tent) as Tent
				3: spare = _noted(tent) as Tent


static func __saved(of: SubjectData) -> Dictionary:
	var out := {}
	of.save_into(out)
	return out


func test_every_shape_is_copied_written_apart_committed_and_saved() -> void:
	var live := Field.new()
	assert_eq(live.misnamed(), [] as Array[String])
	for round in 3:   # the second copy and the third share what the ones before them left
		live.write(10 * round + 1)
		if round == 1:
			live.replace(19)
		var was := __saved(live)
		var one := live.copy() as Field
		var other := live.copy() as Field
		assert_eq(__saved(one), was, "a copy")
		assert_eq(one.fingerprints(), live.fingerprints())
		assert_true(live._held_records().all(func(r: StateRecord) -> bool: return r._is_shared()), "all marked")
		one.write(10 * round + 2)
		other.write(10 * round + 3)
		assert_eq(__saved(live), was, "neither copy reaches it")
		assert_ne(__saved(one), __saved(other))
		for field: String in one.fingerprints():
			assert_ne(one.fingerprints()[field], live.fingerprints()[field], field)
		var done := __saved(one)
		live.take_over(one)
		assert_eq(__saved(live), done, "a commit")
		assert_true(live.copy()._held_records().all(func(r: StateRecord) -> bool: return r._is_shared()), "all marked after it")
		var back := Field.new()
		back.load_from(JSON.parse_string(JSON.stringify(done, "", false, true)))
		assert_eq(__saved(back), done, "read back from the file")
		assert_eq(back.fingerprints(), live.fingerprints())


func test_what_is_held_at_rest_goes_with_a_copy_and_a_commit() -> void:
	var live := Field.new()
	assert_false(__saved(live).has("name"))
	var before := live.fingerprints()["name"]
	live.keep("name")
	assert_ne(live.fingerprints()["name"], before, "the seal sees it")
	var work := live.copy() as Field
	assert_true(__saved(work).has("name"))
	work.unset("name")
	live.take_over(work)
	assert_false(__saved(live).has("name"))


func test_what_was_written_is_kept_in_mind_only_from_the_first_copy_on() -> void:
	var live := Field.new()
	live.write(1)
	for i in 100:
		live.replace(i)
	assert_eq(live.written.size(), 0, "the first copy goes through them all")
	live.copy()
	live.replace(1)
	assert_eq(live.written.size(), 4)


## Whoever takes a record to write may assign its fields as they are: a cache that goes by the record's own key sees it.
func test_a_record_taken_to_be_written_has_moved_its_own_key() -> void:
	var live := Field.new()
	live.write(1)
	for shared: bool in [false, true]:
		if shared:
			live.copy()
		var takes: Array[Callable] = [func() -> StateRecord: return live._edit(live.by_town, "a"),
			func() -> StateRecord: return live._edit_at(live.row, 0),
			func() -> StateRecord: return live._edit_where(live.row, func(_t: Tent) -> bool: return true),
			func() -> StateRecord:
				live.first = live._to_edit(live.first) as Tent
				return live.first]
		var was: Array[int] = [live.by_town["a"].revision, live.row[0].revision, live.row[0].revision, live.first.revision]
		for i in takes.size():
			assert_gt((takes[i].call() as StateRecord).revision, was[i], "%d, shared: %s" % [i, shared])


func test_what_is_not_there_is_null_and_no_write() -> void:
	var live := Field.new()
	live.write(1)
	var was := live.revision
	assert_null(live._edit(live.by_town, "nobody"))
	assert_null(live._edit_where(live.row, func(_t: Tent) -> bool: return false))
	assert_false(live._drop(live.by_town, "nobody"))
	assert_eq([live.revision, live.by_town.keys()], [was, ["a"]])
	assert_true(live._drop(live.by_town, "a"))
	assert_ne(live.revision, was)
	assert_true(live.by_town.is_empty())


## The same of what the game's subjects hand out.
func test_every_subject_hands_out_null_for_a_record_it_does_not_have() -> void:
	var asked := 0
	var there := __subjects()
	for name in there:
		for method: Dictionary in (there[name].get_script() as Script).get_script_method_list():
			if not (method["name"] as String).ends_with("_to_write") or method["args"].size() != 1 or method["args"][0]["type"] != TYPE_STRING:
				continue
			asked += 1
			var was := there[name].revision
			assert_null(there[name].call(method["name"], "nobody"), "%s.%s" % [name, method["name"]])
			assert_eq(there[name].revision, was, "%s.%s writes nothing" % [name, method["name"]])
	assert_gt(asked, 3)


class Nested:
	extends SubjectData
	var tents: Dictionary[String, Array] = {}


class Untyped:
	extends SubjectData
	var tents: Array = []


class Placed:
	extends SubjectData
	var at := Vector2i.ZERO


class Counted:
	extends SubjectData
	var by_day: Dictionary[int, int] = {}


class Foreign:
	extends SubjectData
	var things: Array[RefCounted] = []


## A record in such a field would be shared by two states and marked in neither.
func test_a_field_of_no_known_shape_is_told_of() -> void:
	assert_string_contains(Nested.new().misnamed()[0], "tents is a container of containers")
	assert_string_contains(Untyped.new().misnamed()[0], "tents is a container that does not say")
	assert_string_contains(Placed.new().misnamed()[0], "at is a Vector2i, which no save gives back")
	assert_string_contains(Counted.new().misnamed()[0], "by_day is a table by another key")
	assert_string_contains(Foreign.new().misnamed()[0], "things is a container of objects that are no records")
	var there := __subjects()
	for name in there:
		assert_eq(there[name].misnamed(), [] as Array[String], name)


## A record put past the functions that note it.
func test_a_copy_tells_of_a_record_nobody_noted() -> void:
	var live := Field.new()
	live.write(1)
	live.copy()
	live.by_town["b"] = Tent.new()
	assert_eq(__reported(func() -> void: live.copy()).size(), 1)
