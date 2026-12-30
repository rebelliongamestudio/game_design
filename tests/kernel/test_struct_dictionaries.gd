extends GutTest
## A value whose fields are known when the code is written is a class, not a Dictionary with fixed keys
## (docs/architecture/KERNEL_INTERNALS.md §4, "A struct is a class").
##
## MOST is how many dictionaries the kernel writes with two fixed keys or more, all its scripts together. The
## test fails on one more. Fewer, and one that moved to another script, are fine: whoever makes some of them
## classes writes the new number in the same change (#2090), and nobody writes a higher one. Not counted is what
## stays a Dictionary: the words of a message and the parameters of an order (HANDED_TO), a constant table, and
## what `to_dict` writes.

const SourceCode := preload("res://tests/source_code.gd")
const KERNEL := "res://scripts/kernel/"

## The calls whose dictionary is words or an order's parameters: its keys come with the message or the action.
const HANDED_TO: Array[String] = ["Msg.make", "Msg.diag", "OrderOffer.make", "ActionRequest.make",
	"MissiveLog.letter_words"]

const MOST := 373


func test_the_kernel_writes_no_new_struct_as_a_dictionary() -> void:
	var where: Array[String] = []
	var found := 0
	var scanned := 0
	for path: String in SourceCode.scripts():
		if path.begins_with(KERNEL):
			scanned += 1
			var lines := structs_in(SourceCode.of(path))
			found += lines.size()
			if not lines.is_empty():
				where.append("%s: %s" % [path.trim_prefix(KERNEL), ", ".join(lines)])
	assert_gt(scanned, 100, "the scan reads the kernel")
	where.sort()
	assert_true(found <= MOST, ("the kernel writes %d dictionaries with fixed keys, %d more than MOST: make the new one a class. "
		+ "All of them, by script and line; look at the scripts you changed:\n%s") % [found, found - MOST, "\n".join(where)])


func test_what_the_scan_counts() -> void:
	var counted: Dictionary[String, int] = {
		'var a := {"x": 1, "y": 2}': 1,
		'events.append({"kind": "a", "town": t})': 1,
		'return [{"x": 1, "y": {"z": 1, "w": 2}}]': 2,
		'var a := {"x": 1}': 0,
		'var a := {x: 1, y: 2}': 0,
		'Msg.make("k", {"x": 1, "y": 2})': 0,
		'Msg.make("k", {"x": Msg.make("l", {"a": 1, "b": 2}), "y": 2})': 0,
		'Msg.make("k", {"x": f({"a": 1, "b": 2}), "y": 2})': 1,
		'const T := {"x": 1, "y": 2}': 0,
		'func to_dict() -> Dictionary:\n\treturn {"x": 1, "y": 2}': 0,
		'func to_dict() -> Dictionary:\n\treturn {}\n\nfunc other() -> Dictionary:\n\treturn {"x": 1, "y": 2}': 1,
		'var a := {"x": "{", "y": "\\"}"}': 1,
	}
	for code in counted:
		assert_eq(structs_in(code).size(), counted[code], code)


## The lines of `code` on which such a dictionary opens.
static func structs_in(code: String) -> Array[int]:
	var token := RegEx.create_from_string(
		"\"(?:[^\"\\\\]|\\\\.)*+\"(?<key>\\s*:)?|[(\\[{]|[)\\]}]|(?m)^\\s*(?:static )?(?<head>func (?<name>\\w+)|const |var )")
	var callee := RegEx.create_from_string("([\\w.]+)\\s*$")
	var out: Array[int] = []
	var open: Array[Dictionary] = []   # bracket, where it opened, its keys, whether it is not counted
	var function := ""
	var constant := false
	for m in token.search_all(code):
		var text := m.get_string()
		if m.get_string("head") != "":
			if open.is_empty():   # not the function or the variable of a lambda inside a bracket
				constant = m.get_string("head").begins_with("const")
				if m.get_string("name") != "":
					function = m.get_string("name")
		elif text.begins_with("\""):
			if m.get_string("key") != "" and not open.is_empty() and open[-1].bracket == "{":
				open[-1].keys += 1
		elif text in ["(", "[", "{"]:
			var from := m.get_start()
			var words := false
			if text == "(":
				var called := callee.search(code.substr(maxi(from - 60, 0), mini(from, 60)))
				words = called != null and called.get_string(1) in HANDED_TO
			elif not open.is_empty():
				words = open[-1].words
			open.append({"bracket": text, "at": from, "keys": 0, "words": words})
		elif not open.is_empty():
			var closed: Dictionary = open.pop_back()
			if closed.bracket == "{" and closed.keys >= 2 and not closed.words and not constant and function != "to_dict":
				out.append(code.count("\n", 0, closed.at) + 1)
	out.sort()
	return out
