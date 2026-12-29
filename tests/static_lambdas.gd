extends RefCounted
## What the static vars of scripts/ hold when a run ends, looked through for lambdas. A static lives until the
## engine leaves, and a lambda in one, or in anything it holds, is freed after the script it was written in:
## the heap is corrupted and the engine aborts on its way out, now and then, in a test run and in the game
## (#2107). A class with a method is held instead. tests/post_run.gd asks this after every run, when the
## statics hold what the suites have put there.

## The types of a variable that may hold a lambda, or something that does; TYPE_NIL is a Variant's.
const MAY_HOLD := [TYPE_NIL, TYPE_CALLABLE, TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY]


## "folder/file.gd:name.field[…]" for every lambda that a static var of a loaded script holds. Which there are
## is told by the lists of test_static_state.gd, which fails when one is missing.
static func found() -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	var listed: GDScript = load("res://tests/kernel/test_static_state.gd")   # not preloaded: it names this script
	for list: Array in [listed.DATA, listed.ASSETS, listed.SWITCHES, listed.INSTRUMENTS, listed.ERRORS, listed.SCOPED]:
		for at: String in list:
			var path := "res://scripts/" + at.get_slice(":", 0)
			if ResourceLoader.has_cached(path):
				look((load(path) as Script).get(at.get_slice(":", 1)), at, seen, out)
	return out


## Looks through `value`, which stands at `where`, and all it holds; adds the place of each lambda to `out`.
static func look(value: Variant, where: String, seen: Dictionary, out: Array[String]) -> void:
	match typeof(value):
		TYPE_CALLABLE:
			if is_lambda(value):
				out.append(where)
		TYPE_ARRAY:
			if __holds((value as Array).get_typed_builtin()):
				for i in (value as Array).size():
					look(value[i], "%s[%d]" % [where, i], seen, out)
		TYPE_DICTIONARY:
			if __holds((value as Dictionary).get_typed_value_builtin()):
				for key: Variant in value:
					look(value[key], "%s[%s]" % [where, key], seen, out)
		TYPE_OBJECT:
			if not is_instance_valid(value) or value is Script or seen.has(value.get_instance_id()):
				return
			seen[value.get_instance_id()] = true
			for field in __fields(value, seen):
				look(value.get(field), where + "." + field, seen, out)


## A lambda, bound to arguments or not. A method with arguments bound to it is custom too, but it names a method
## of its object or script and holds no code of its own: it goes in peace.
static func is_lambda(callable: Callable) -> bool:
	var of := callable.get_object()
	return callable.is_custom() and not (is_instance_valid(of) and of.has_method(callable.get_method()))


static func __holds(type: int) -> bool:
	return type in MAY_HOLD


## The variables of `object`'s script that may hold a lambda, worked out once a script (kept in `seen`).
static func __fields(object: Object, seen: Dictionary) -> PackedStringArray:
	var script: Script = object.get_script()
	if script == null:
		return PackedStringArray()
	if not seen.has(script):
		var out := PackedStringArray()
		for p: Dictionary in object.get_property_list():
			if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and __holds(p["type"]):
				out.append(p["name"])
		seen[script] = out
	return seen[script]
