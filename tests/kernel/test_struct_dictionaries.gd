extends GutTest
## A value whose fields are known when the code is written is a class, not a Dictionary with fixed keys
## (docs/architecture/KERNEL_INTERNALS.md §4, "A struct is a class").
##
## MOST is how many dictionaries the kernel writes with two fixed keys or more, all its scripts together. The
## test fails on one more. Fewer, and one that moved to another script, are fine: whoever makes some of them
## classes writes the new number in the same change (#2090), and nobody writes a higher one. Not counted is what
## stays a Dictionary: a constant table, what `to_dict` or a function called `saved_…` writes, a message itself (Msg), and the words of a message
## and the parameters of an order, what the council judges it by (CrownOrder.judged) among them. Those are told by
## where they stand: handed to a call of HANDED_TO, in a variable called `words`, `params`, `judged` or `decreed`
## (or `pace_words`), or in a function whose name ends so. So is a table of numbers or of words by name that its
## readers go through, typed as one (Dictionary[String, int], float or String) where it is written. So is a cache beside the key it is good
## for (StateCache), in a variable called `kept`, and a `request` whose digest a PersonnelReceipt keeps: nobody reads
## it by its keys.

const SourceCode := preload("res://tests/source_code.gd")
const KERNEL := "res://scripts/kernel/"

## The calls whose dictionary is words or an order's parameters: its keys come with the message or the action.
const HANDED_TO: Array[String] = ["Msg.make", "Msg.diag", "OrderOffer.make", "ActionRequest.make",
	"MissiveLog.letter_words", "SupplyLines.words", "Named.new", "_Deed.new", "FamilyLosses.consume",
	"FactionOrders.split_refusal", "pattern.format", "_sug", "__sentence", "__say", "__line", "__quote", "__with_weather",
	"kept.merge", "PersonnelReceipt.file"]
const MESSAGE := KERNEL + "base/msg.gd"

## The four: the kernel's two registers of its commands and of its queries, whose values are the functions they
## call, and the two of the trade routes (MarketSystem).
const MOST := 4


func test_the_kernel_writes_no_new_struct_as_a_dictionary() -> void:
	var where: Array[String] = []
	var found := 0
	var scanned := 0
	for path: String in SourceCode.scripts():
		if path.begins_with(KERNEL) and path != MESSAGE:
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
		'var words := {"x": 1, "y": 2}': 0,
		'var pace_words: Dictionary[String, int] = {"x": 1, "y": 2}': 0,
		'params.merge({"x": 1, "y": 2})': 0,
		'static func siege_words() -> Dictionary:\n\treturn {"x": 1, "y": 2}': 0,
		'var passwords := {"x": 1, "y": 2}': 1,
		'var request := {"x": 1, "y": 2}': 0,
		'kept.merge({"x": 1, "y": 2})': 0,
		'var a := {"x": "{", "y": "\\"}"}': 1,
		'var a: Dictionary[String, int] = {"x": 1, "y": 2}': 0,
		'var a: Dictionary[String, Dictionary] = {"x": {}, "y": {}}': 1,
		'func f() -> Dictionary[String, float]:\n\treturn {"x": 1.0, "y": 2.0}': 0,
		'func f() -> Dictionary[String, float]:\n\tg({"x": 1.0, "y": 2.0})': 1,
	}
	for code in counted:
		assert_eq(structs_in(code).size(), counted[code], code)


## The lines of `code` on which such a dictionary opens.
static func structs_in(code: String) -> Array[int]:
	var token := RegEx.create_from_string(
		"\"(?:[^\"\\\\]|\\\\.)*+\"(?<key>\\s*:)?|[(\\[{]|[)\\]}]|(?m)^\\s*(?:static )?(?<head>func (?<name>\\w+)|const |var )")
	var gives_table := RegEx.create_from_string("^[^\n]*-> Dictionary\\[String, (int|float|String)\\]:")
	var a_table := RegEx.create_from_string("Dictionary\\[String, (int|float|String)\\]\\s*=\\s*$")
	var callee := RegEx.create_from_string("([\\w.]+)\\s*$")
	var by_name := RegEx.create_from_string("(\\b|_)(words|params|judged|decreed|request)(\\.\\w+$|(:\\s*[\\w\\[\\], ]+)?\\s*:?=\\s*$)")
	var out: Array[int] = []
	var open: Array[Dictionary] = []   # bracket, where it opened, its keys, whether it is not counted
	var function := ""
	var constant := false
	var table := false   # what the function returns
	for m in token.search_all(code):
		var text := m.get_string()
		if m.get_string("head") != "":
			if open.is_empty():   # not the function or the variable of a lambda inside a bracket
				constant = m.get_string("head").begins_with("const")
				if m.get_string("name") != "":
					function = m.get_string("name")
					table = gives_table.search(code.substr(m.get_start("name"), 400)) != null
		elif text.begins_with("\""):
			if m.get_string("key") != "" and not open.is_empty() and open[-1].bracket == "{":
				open[-1].keys += 1
		elif text in ["(", "[", "{"]:
			var from := m.get_start()
			var before := code.substr(maxi(from - 60, 0), mini(from, 60))
			var words := false
			if text == "(":
				var called := callee.search(before)
				words = called != null and (called.get_string(1) in HANDED_TO or by_name.search(before) != null)
			else:
				words = not open.is_empty() and open[-1].words or text == "{" and (by_name.search(before) != null
					or a_table.search(before) != null or table and before.ends_with("return "))
			open.append({"bracket": text, "at": from, "keys": 0, "words": words})
		elif not open.is_empty():
			var closed: Dictionary = open.pop_back()
			if closed.bracket == "{" and closed.keys >= 2 and not closed.words and not constant \
					and function != "to_dict" and not function.ends_with("words") and not function.ends_with("params") and not function.ends_with("request") \
					and not function.trim_prefix("_").begins_with("saved_"):
				out.append(code.count("\n", 0, closed.at) + 1)
	out.sort()
	return out
