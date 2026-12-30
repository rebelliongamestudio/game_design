extends GutTest
## The kernel's own access rules (KERNEL_INTERFACE.md §1–§3), as source scans:
## nothing outside scripts/kernel/ writes its state or steps it, and the war's
## classes are RefCounted. What the kernel may name is the layer guard's
## (tests/test_layers.gd), who may start a thread tests/test_threads.gd's.

const SourceCode := preload("res://tests/source_code.gd")

const ENGINE_DIR := "res://scripts/kernel"

## Every.gd directly in `dir`, sorted.
static func _scripts_in(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	out.sort()
	return out

## The war's classes by name:
## each is a script under scripts/kernel and RefCounted.
const WAR_CLASSES := ["BattleSystem", "EnemyAi", "SiegeSystem", "RaidSystem", "DefeatSystem"]

func test_the_war_classes_are_refcounted() -> void:
	var decl := RegEx.create_from_string("(?m)^class_name\\s+([A-Za-z_][A-Za-z0-9_]*)")
	var found := {}
	for path in _scripts_under(ENGINE_DIR):
		var text := SourceCode.of(path)
		var m := decl.search(text)
		if m == null or not m.get_string(1) in WAR_CLASSES:
			continue
		found[m.get_string(1)] = path
		assert_true(text.contains("extends RefCounted"), path + " is RefCounted")
	var missing: Array = WAR_CLASSES.filter(func(c: String) -> bool: return not found.has(c))
	assert_eq(missing, [], "every war class is a script under scripts/kernel")


# --- The kernel's own rules (KERNEL_INTERFACE.md §1–§3) --------------------------

## Every.gd under `dir`, recursively.
static func _scripts_under(dir: String) -> PackedStringArray:
	var out := _scripts_in(dir)
	var d := DirAccess.open(dir)
	if d != null:
		for sub in d.get_directories():
			out.append_array(_scripts_under(dir + "/" + sub))
	return out

## The lines of every script under `dirs` matching `pattern` (comments cut),
## but those in `except` (file names).
static func _offences(dirs: Array, pattern: String, except: Array = []) -> Array:
	var re := RegEx.create_from_string(pattern)
	var out: Array = []
	for dir: String in dirs:
		for path in _scripts_under(dir):
			if path.get_file() in except:
				continue
			var n := 0
			for code in SourceCode.of(path).split("\n"):
				n += 1
				if code != "" and re.search(code) != null:
					out.append("%s:%d  %s" % [path.trim_prefix("res://"), n, code.strip_edges()])
	return out

const OUTSIDE := ["res://scripts/ui", "res://scripts/llm", "res://scripts/common",
	"res://scripts/map3d", "res://scripts/war_room", "res://scripts/ledger3d"]
const TESTS_AND_TOOLS := ["res://tests", "res://tools"]

## Nothing outside the kernel writes what the kernel holds: no assignment to,
## and no mutating call on, anything reached through session.kernel.state / session.kernel.data or
## a kernel's state / data. (A write through a local variable is what the
## write seal catches at runtime; this scan catches the direct forms.) Tests and
## tools may tune a kernel's data, but write its state only with `fixture`; a
## GameState that no kernel holds is a test's own, and the scan does not name it.
func test_nothing_outside_the_kernel_writes_its_state() -> void:
	_no_direct_write(OUTSIDE, "\\b(session|kernel)\\.(state|data)\\b")
	_no_direct_write(TESTS_AND_TOOLS, "\\bkernel\\.state\\b")


func _no_direct_write(dirs: Array, reach: String) -> void:
	# the target of the assignment starts with the reach (not `local[session.kernel.state.x] = …`),
	# behind any owner (`session.kernel.state`, `view.session.kernel.state`)
	var target := "^\\s*(\\w+\\.)*" + reach
	var assign := target + "[^=!<>\\n]*[^=!<>+\\-*/]=(?!=)|" + target + "[^\\n=]*(\\+=|-=|\\*=|/=)"
	var mutate := reach + "[\\w\\[\\]\"'.()]*\\.(append|append_array|erase|clear|merge|push_back|push_front|pop_back|pop_front|remove_at|insert|sort|sort_custom|resize|fill|assign)\\("
	assert_eq(_offences(dirs, assign), [], "a direct write to kernel state outside scripts/kernel/")
	assert_eq(_offences(dirs, mutate), [], "a mutating call on kernel state outside scripts/kernel/")

## Two places step the kernel: Session.pump and Session.run; in scripts/, only the
## play clock calls session.run, and the session itself for nothing but the fixture command, which is for tests and
## tools.
func test_only_game_and_the_clock_step_the_kernel() -> void:
	assert_eq(_offences(OUTSIDE, "\\.(post|step|drain_outbox)\\(", ["session.gd"]).filter(
		func(o: String) -> bool: return o.contains("kernel.")), [], "the kernel's queues used past the session")
	assert_eq(_offences(OUTSIDE, "session\\.run\\(", ["play_clock.gd"]), [],
		"run in scripts/: use session.send or session.ask")
	assert_eq(__runs_in(SourceCode.of("res://scripts/ui/session.gd")), ["return run(&\"fixture\", [edit])"],
		"run in the session's own functions: use send or ask")
	assert_eq(_offences(OUTSIDE, "\\bsession\\.fixture\\(|&\"fixture\"", ["session.gd"]), [],
		"the fixture command in scripts/")

## The lines of the session's `code` that call its `run`.
static func __runs_in(code: String) -> Array:
	var call_of := RegEx.create_from_string("(?<!func )(?<!\\w)run(\\(|\\.call|\\.bind)|&?\"run\"")
	return Array(code.split("\n")).map(func(line: String) -> String: return line.strip_edges()).filter(
		func(line: String) -> bool: return call_of.search(line) != null)


func test_the_scan_sees_run_within_the_session() -> void:
	for line: String in ["run(&\"hear\", [])", "result.done = run(&\"apply_order\", [answer])", "self.run(&\"hear\")", "later(run.bind(&\"hear\"))"]:
		assert_eq(__runs_in(line).size(), 1, line)
	for line: String in ["func run(kind: StringName) -> Variant:", "send(&\"hear\", [])", "__run(x)", "overrun(x)"]:
		assert_eq(__runs_in(line).size(), 0, line)


## What has happened, and that something changed, comes as an event (KERNEL_INTERFACE.md §2.4): nobody outside the
## kernel compares its counts to find out.
func test_nobody_outside_compares_the_kernels_counts() -> void:
	assert_eq(_offences(OUTSIDE, "\\bkernel\\.revision\\b"), [], "register for state_changed or revision")
	assert_eq(_offences(OUTSIDE, "\\b(next_missive_id|next_courier_id)\\b"), [], "register for letter_came or courier_set_out")

## Only the test suite pumps on every send (Session.pump_on_send).
func test_scripts_never_pump_on_send() -> void:
	assert_eq(_offences(OUTSIDE, "\\bpump_on_send\\s*=", ["session.gd"]), [], "pump_on_send set in scripts/")
