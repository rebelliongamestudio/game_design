extends RefCounted
## What a subject of the kernel gives the others, read from its source: its public names, those without an underscore
## (docs/architecture/KERNEL_INTERNALS.md §1). tools/module_api.gd writes it into DIR, a file a subject, and
## test_module_api.gd holds the code to that.
##
## A class, and one inside another, is on the list when a script outside the subject names it, or when a name that is on
## the list gives or takes it. Its fields are there to be read. What holds and saves the state (Layers.STATE_TOO) is no such script.

const SourceCode := preload("res://tests/source_code.gd")
const Subjects := preload("res://tests/kernel/test_rule_subjects.gd")
const Layers := preload("res://tests/kernel/test_kernel_layers.gd")

## The subjects that have a list.
const LISTED: Array[String] = ["base", "battle", "council", "enemy", "force", "land", "letters", "march", "market", "month", "orders", "pages", "people", "post", "realm", "regiments", "siege", "sight"]
const DIR := "res://tests/kernel/api"
const __HEAD := "What the rest of the game may use of scripts/kernel/%s (KERNEL_INTERNALS.md §1). Written by tools/module_api.gd.\n"


## A public name: `const`, `var`, `class`, `func` and the like.
class Member:
	extends RefCounted
	var kind := ""
	var name := ""
	var line := ""  ## as it is declared, on one line
	var inside: Array[Member] = []  ## of a class: its own


static func path_of(subject: String) -> String:
	return "%s/%s.txt" % [DIR, subject]


## The list of `subject` as the code has it now.
static func text_of(subject: String) -> String:
	var all := classes_of(subject)
	var shown := __shown(subject, all)
	var out := __HEAD % subject
	var words := __words(shown, all)
	var used := __used(subject)
	for name: String in shown:
		out += "\n%s (%s)\n" % [name, __parent_of(name)]
		for member in all[name]:
			if member.kind != "class":
				out += "\t%s\n" % member.line
			elif words.has(member.name) or used.has(name + "." + member.name):
				out += "\tclass %s\n" % member.name
				for of_it in member.inside:
					out += "\t\t%s\n" % of_it.line
	return out


## Class -> its public members, in the order of the file, for each class of `subject`, by name.
static func classes_of(subject: String) -> Dictionary[String, Array]:
	var out: Dictionary[String, Array] = {}
	var names: Dictionary[String, String] = {}
	for path: String in SourceCode.scripts():
		if Subjects.subject_of(path) == subject:
			names[SourceCode.shown(path)] = path
	names.sort()
	for name in names:
		out[name] = members_in(SourceCode.of(names[name]))
	return out


## The public members that `code` declares, those of a class inside it with that class.
static func members_in(code: String) -> Array[Member]:
	var out: Array[Member] = []
	var within: Member = null
	var declared := RegEx.create_from_string("^(\\t?)((?:static )?(?:func|var|const|class|enum|signal)) ([A-Za-z]\\w*)")
	var lines := code.split("\n")
	for i in lines.size():
		if lines[i] != "" and not lines[i].begins_with("\t"):
			within = null
			if lines[i].begins_with("class "):   # a private one too, whose members are nobody's
				within = Member.new()
		var m := declared.search(lines[i])
		if m == null or (m.get_string(1) != "" and within == null):
			continue
		var member := Member.new()
		member.kind = m.get_string(2).trim_prefix("static ")
		member.name = m.get_string(3)
		member.line = __whole(lines, i)
		if m.get_string(1) != "":
			within.inside.append(member)
			continue
		out.append(member)
		if member.kind == "class":
			within = member
	return out


## The scripts that may not go past the list of `subject`.
static func outside(subject: String) -> Array[String]:
	var out: Array[String] = []
	for path: String in SourceCode.scripts():
		if Subjects.subject_of(path) != subject and not SourceCode.shown(path) in Layers.STATE_TOO:
			out.append(path)
	return out


## The functions, constants and classes of `subject`, "<class>.<name>", that no script outside it uses and that should be
## private. Not asked of what the state keeps (StateRecord, SubjectData), whose names the save has, nor of what a class
## has from the one it extends.
static func unused(subject: String) -> Array[String]:
	var all := classes_of(subject)
	var used := __used(subject)
	var words := __words(__shown(subject, all), all)
	var out: Array[String] = []
	for name in all:
		var parent := __parent_of(name)
		if parent in ["StateRecord", "SubjectData"]:
			continue
		for member: Member in all[name]:
			var at_class := not member.line.begins_with("func ")
			if member.kind != "var" and not used.has((name if at_class else "") + "." + member.name) \
					and not (member.kind == "class" and words.has(member.name)) and not __inherits(name, member.name):
				out.append(name + "." + member.name)
	return out


## What the scripts outside `subject` take with a dot: "<name>.<member>", and ".<member>" whatever it is taken from.
static func __used(subject: String) -> Dictionary:
	var out := {}
	var off := RegEx.create_from_string("(\\w*)\\.([A-Za-z]\\w*)")
	for path: String in SourceCode.scripts():
		if Subjects.subject_of(path) == subject:
			continue
		for m in off.search_all(SourceCode.of(path)):
			out[m.get_string()] = true
			out["." + m.get_string(2)] = true
	return out


## The classes on the list, by name.
static func __shown(subject: String, all: Dictionary[String, Array]) -> Array[String]:
	var out: Array[String] = []
	for path in outside(subject):
		for other: String in SourceCode.named_by(path):
			var name := SourceCode.shown(other)
			if all.has(name) and not name in out:
				out.append(name)
	var i := 0
	while i < out.size():   # and those that these hand out
		for word: String in __words([out[i]], all):
			if all.has(word) and not word in out:
				out.append(word)
		i += 1
	out.sort()
	return out


## Every word in the lines of the members of `names`.
static func __words(names: Array[String], all: Dictionary[String, Array]) -> Dictionary:
	var out := {}
	var word := RegEx.create_from_string("\\w+")
	for name in names:
		for member: Member in all[name]:
			for line: String in [member.line] if member.kind != "class" else member.inside.map(func(of_it: Member) -> String: return of_it.line):
				for m in word.search_all(line):
					out[m.get_string()] = true
	return out


static func __script_of(name: String) -> Script:
	for path: String in SourceCode.scripts():
		if SourceCode.shown(path) == name:
			return load(path)
	return null


static func __parent_of(name: String) -> String:
	var script := __script_of(name)
	var parent := script.get_base_script()
	return String(parent.get_global_name()) if parent != null else String(script.get_instance_base_type())


static func __inherits(name: String, method: String) -> bool:
	var parent := __script_of(name).get_base_script()
	return parent != null and parent.get_script_method_list().any(func(m: Dictionary) -> bool: return m["name"] == method)


## The declaration that begins at line `i`, on one line: a function without its body.
static func __whole(lines: PackedStringArray, i: int) -> String:
	var out := lines[i].strip_edges()
	while out.count("(") + out.count("[") + out.count("{") > out.count(")") + out.count("]") + out.count("}") and i + 1 < lines.size():
		i += 1
		out += " " + lines[i].strip_edges()
	if "func " in out:
		out = RegEx.create_from_string("^(.*?\\)(?: -> [^:]+)?):.*$").sub(out, "$1")
	return out
