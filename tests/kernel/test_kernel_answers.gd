extends GutTest
## Code outside the kernel asks the kernel and is answered (docs/architecture/KERNEL_INTERFACE.md §6); it does
## not hand the whole state to one of the kernel's static functions and work the answer out itself.
##
## Ratchet: KNOWN lists the static functions with a GameState among their parameters that scripts outside
## scripts/kernel/ still name, by class. The test fails on one that is not in KNOWN and on an entry that
## nobody names any more. Nothing joins KNOWN (#2040).
##
## Nor does it hand a state to an object of the kernel's, as that is made or by one of its methods: of these
## there is none, and no list. A state is known by its name, `state` at the end of the argument.

const SourceCode := preload("res://tests/source_code.gd")
const KERNEL := "res://scripts/kernel/"

## Class -> its functions, both sorted.
const KNOWN := {
	"Companies": "of_unit",
	"RoadCut": "roads",
	"SupplyLines": "state_of",
	"SupplyRoad": "route_px",
	"Units": "label_of regiments_of",
}


func test_nothing_outside_the_kernel_works_an_answer_out_of_the_state() -> void:
	var asked := __asked()
	var functions := __taking_a_state()
	assert_gt(functions.size(), 100, "the scan reads the kernel's functions")
	var found: Array[String] = []
	for function in asked:
		if functions.has(function):
			found.append(function)
	var known: Array[String] = []
	for owner: String in KNOWN:
		for function: String in (KNOWN[owner] as String).split(" "):
			known.append("%s.%s" % [owner, function])
	found.sort()
	known.sort()
	assert_eq(found.filter(func(f: String) -> bool: return f not in known), [] as Array[String],
		"ask the kernel instead: KERNEL_INTERFACE.md §6 (#2040)")
	assert_eq(known.filter(func(f: String) -> bool: return f not in found), [] as Array[String],
		"nobody outside the kernel names these any more: delete them from KNOWN")


func test_nothing_outside_the_kernel_hands_an_object_of_its_a_state() -> void:
	var made: Dictionary[String, bool] = {}
	var methods: Dictionary[String, bool] = {}
	__taking_a_state_as_objects(made, methods)
	assert_true(made.has("MonthAhead") and methods.has("validate"), "the scan reads the kernel's objects")
	assert_eq(__handed("var a := MonthAhead.new(session.kernel.data, session.kernel.state)", made, methods).size(), 1)
	assert_eq(__handed("actions.validate(ActionRequest.make(\"A\", {\"b\": f(1, 2)}), __state())", made, methods).size(), 1)
	assert_eq(__handed("orders.refusal_of(request(state))", made, methods).size(), 0)
	var found: Array[String] = []
	for path: String in SourceCode.scripts():
		if not path.begins_with(KERNEL):
			for one in __handed(SourceCode.of(path), made, methods):
				found.append("%s: %s" % [path.get_file(), one])
	assert_eq(found, [] as Array[String], "ask the kernel instead: KERNEL_INTERFACE.md §6 (#2040)")


## The classes of the kernel made with a GameState, and the names of the methods that take one.
func __taking_a_state_as_objects(made: Dictionary[String, bool], methods: Dictionary[String, bool]) -> void:
	var named := RegEx.create_from_string("(?m)^class_name (\\w+)")
	var part := RegEx.create_from_string("(?m)^(?:class (\\w+)|(\\t?)func (\\w+)\\(([^)]*(?:\\(\\)[^)]*)*)\\))")
	for path: String in SourceCode.scripts():
		if not path.begins_with(KERNEL):
			continue
		var text := SourceCode.of(path)
		var owner := named.search(text)
		var inner := ""
		for one in part.search_all(text):
			if one.get_string(1) != "":
				inner = one.get_string(1)
			elif ": GameState" in one.get_string(4):
				if one.get_string(3) != "_init":
					methods[one.get_string(3)] = true
				elif one.get_string(2) != "":
					made[inner] = true
				elif owner != null:
					made[owner.get_string(1)] = true


## The calls in `text` that hand a state to one of these.
func __handed(text: String, made: Dictionary[String, bool], methods: Dictionary[String, bool]) -> Array[String]:
	var call := RegEx.create_from_string("(?:(\\w+)\\.new|\\.(\\w+))\\(")
	var out: Array[String] = []
	for one in call.search_all(text):
		if not (made.has(one.get_string(1)) or methods.has(one.get_string(2))):
			continue
		for argument in __arguments(text, one.get_end()):
			if argument.trim_suffix("()").ends_with("state"):
				out.append(one.get_string() + argument + ")")
	return out


## The arguments of the call whose bracket opens before `at`.
static func __arguments(text: String, at: int) -> Array[String]:
	var out: Array[String] = []
	var depth := 0
	var from := at
	for i in range(at, text.length()):
		var c := text[i]
		if c in "([{":
			depth += 1
		elif c in ")]}":
			if depth == 0:
				out.append(text.substr(from, i - from).strip_edges())
				break
			depth -= 1
		elif c == "," and depth == 0:
			out.append(text.substr(from, i - from).strip_edges())
			from = i + 1
	return out


## The kernel's static functions that take a GameState, as "Class.function".
func __taking_a_state() -> Dictionary[String, bool]:
	var named := RegEx.create_from_string("(?m)^class_name (\\w+)")
	var function := RegEx.create_from_string("(?ms)^static func (\\w+)\\((.*?)\\)(?: ->[^:]*)?:")
	var out: Dictionary[String, bool] = {}
	for path: String in SourceCode.scripts():
		if not path.begins_with(KERNEL):
			continue
		var text := SourceCode.of(path)
		var owner := named.search(text)
		if owner == null:
			continue
		for one in function.search_all(text):
			if ": GameState" in one.get_string(2):
				out["%s.%s" % [owner.get_string(1), one.get_string(1)]] = true
	return out


## What scripts outside the kernel name as "Class.function".
func __asked() -> Array[String]:
	var call := RegEx.create_from_string("\\b([A-Z]\\w+)\\.([a-z_]\\w*)")
	var out: Dictionary[String, bool] = {}
	for path: String in SourceCode.scripts():
		if not path.begins_with(KERNEL):
			for one in call.search_all(SourceCode.of(path)):
				out[one.get_string()] = true
	return out.keys()
