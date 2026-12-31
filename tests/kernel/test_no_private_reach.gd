extends GutTest
## Who may use a name, by how it begins (docs/architecture/KERNEL_INTERNALS.md §1):
##
## - `__name`: its own file. `SomeClass.__name` from any other is refused, in the game's scripts, the tests and the
##   tools alike.
## - `_name`: in the kernel its own subject, the files of one folder; anywhere else its own file. The tests and the tools
##   may use a subject's, for they arrange and measure what it keeps to itself.
## - `name`: everybody.
##
## A comment may mention a private; code may not.
## A script reached through a preload alias (`const _Math:= preload(...)`)
## counts as another class too.

const SourceCode := preload("res://tests/source_code.gd")
const Subjects := preload("res://tests/kernel/test_rule_subjects.gd")

const ROOTS := ["res://scripts", "res://tests", "res://tools"]

static func _scripts_under(dir: String, out: PackedStringArray) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for sub in d.get_directories():
		if not sub.begins_with("."):
			_scripts_under(dir + "/" + sub, out)

func test_no_class_calls_or_reads_another_class_private() -> void:
	var paths := PackedStringArray()
	for root: String in ROOTS:
		_scripts_under(root, paths)
	assert_gt(paths.size(), 300, "the scripts, tests and tools are found")
	var name_re := RegEx.create_from_string("(?m)^class_name\\s+([A-Za-z_][A-Za-z0-9_]*)")
	var own: Dictionary = {}   # path -> its class_name
	var classes: Dictionary = {}   # class_name -> its path
	for path in paths:
		var m := name_re.search(SourceCode.of(path))
		if m != null:
			own[path] = m.get_string(1)
			classes[m.get_string(1)] = path
	var alias_re := RegEx.create_from_string("(?m)^(?:static\\s+)?(?:const|var)\\s+(\\w+)\\s*(?::\\s*\\w+\\s*)?:?=\\s*(?:preload|load)\\(\"([^\"]+\\.gd)\"\\)")
	var reach := RegEx.create_from_string("\\b(_?[A-Z][A-Za-z0-9_]*)\\.(_+[A-Za-z][A-Za-z0-9_]*)")
	var offences: Array = []
	for path in paths:
		var text := SourceCode.of(path)
		var aliases: Dictionary = {}   # alias -> the script it preloads
		for a in alias_re.search_all(text):
			if a.get_string(2) != path:
				aliases[a.get_string(1)] = true
		var n := 0
		for line in text.split("\n"):
			n += 1
			for m in reach.search_all(line):
				var cls := m.get_string(1)
				var foreign: bool = classes.has(cls) and String(own.get(path, "")) != cls
				if aliases.has(cls) or foreign and not may_use(path, classes[cls], m.get_string(2)):
					offences.append("%s:%d  %s.%s" % [path.trim_prefix("res://"), n, cls, m.get_string(2)])
	assert_eq(offences, [], "make the member public, or keep the call inside its class")


## Whether the script `path` may use the private `name` of the class at `of`, another file.
static func may_use(path: String, of: String, name: String) -> bool:
	var subject := Subjects.subject_of(of)
	return subject != "" and not name.begins_with("__") \
		and (Subjects.subject_of(path) == subject or not path.begins_with("res://scripts/"))


func test_a_subjects_private_is_its_folders() -> void:
	var of := "res://scripts/kernel/siege/siege_mine.gd"
	for case: Array in [["res://scripts/kernel/siege/siege_tactics.gd", "_dig", true], ["res://scripts/kernel/siege/siege_tactics.gd", "__dig", false],
			["res://scripts/kernel/letters/siege_letters.gd", "_dig", false], ["res://scripts/kernel/pages/siege_page.gd", "_dig", false],
			["res://scripts/kernel/kernel.gd", "_dig", false], ["res://scripts/ui/session.gd", "_dig", false],
			["res://tests/kernel/siege/test_siege_mine.gd", "_dig", true], ["res://tests/kernel/siege/test_siege_mine.gd", "__dig", false]]:
		assert_eq(may_use(case[0], of, case[1]), case[2], str(case))
	assert_false(may_use("res://scripts/ui/map/a.gd", "res://scripts/ui/map/b.gd", "_x"), "outside the kernel a file is alone")


## A private of an object: `rec._add_host(…)` from outside the subject whose class has it, `rec.__log` from outside the file;
## called, or handed on by its name. What a class of `base` has under one underscore, its heirs in every subject share, but
## nobody off the state (`state.court._put(…)`). Not seen is a name in a text (`o.call("_add_host")`), nor one that a class
## outside the kernel has too, for which class the object is of is not known here.
func test_nobody_reaches_a_private_of_a_kernels_object() -> void:
	var made := RegEx.create_from_string("(?m)^\\t*(?:static )?(?:func|var|const|class) (_\\w*)")
	var use := RegEx.create_from_string("[\\w)\\]]\\.(_\\w*)\\b")
	var off_the_state := RegEx.create_from_string("\\bstate\\.\\w+\\._\\w+")
	var homes: Dictionary[String, Dictionary] = {}   # name -> {home that has one of that name: true}
	for path: String in SourceCode.scripts():
		for m in made.search_all(SourceCode.of(path)):
			homes.get_or_add(m.get_string(1), {})[__home_of(path, m.get_string(1))] = true
	var offences: Array[String] = []
	for path: String in SourceCode.scripts():
		for m in use.search_all(SourceCode.of(path)):
			var name := m.get_string(1)
			var of: Dictionary = homes.get(name, {})
			if of.is_empty() or of.has("base") or of.has(__home_of(path, name)) or not of.keys().all(func(home: String) -> bool: return __is_kernels(home)):
				continue
			offences.append("%s uses %s of %s" % [SourceCode.shown(path), name, of.keys()])
		for m in off_the_state.search_all(SourceCode.of(path)):
			offences.append("%s uses %s" % [SourceCode.shown(path), m.get_string()])
	assert_gt(homes.size(), 500)
	assert_eq(offences, [] as Array[String])


## Where a private name is at home: its subject for one underscore in the kernel, else its file.
static func __home_of(path: String, name: String) -> String:
	var subject := Subjects.subject_of(path)
	return subject if subject != "" and not name.begins_with("__") else path


static func __is_kernels(home: String) -> bool:
	return not home.begins_with("res://") or home.begins_with("res://scripts/kernel/")
