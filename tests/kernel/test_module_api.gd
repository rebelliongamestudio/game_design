extends GutTest
## What a subject of the kernel gives the others changes where all can see it (docs/architecture/KERNEL_INTERNALS.md §1):
## the code and the subject's list (tests/kernel/api/) say the same, and nothing is public that nobody uses.

const ModuleApi := preload("res://tests/kernel/module_api.gd")

## Public before the work that will use it is in, and the issue of that work.
const AWAITED: Dictionary[String, String] = {"MarketCauses.of": "#2428", "MarketAnswers.gold_a_cart": "#2428"}


func test_each_subject_gives_what_its_list_says() -> void:
	for subject in ModuleApi.LISTED:
		var now := ModuleApi.text_of(subject).split("\n")
		var listed := FileAccess.get_file_as_string(ModuleApi.path_of(subject)).split("\n")
		var less := Array(listed).filter(func(line: String) -> bool: return not line in now)
		var more := Array(now).filter(func(line: String) -> bool: return not line in listed)
		assert_true(now == listed, ("what %s gives the others is not what its list says. If it is meant, and the issue says so, "
			+ "write the list anew: godot --headless --path . -s tools/module_api.gd\nno longer there: %s\nnew: %s") % [subject, less, more])


func test_what_nobody_outside_uses_is_private() -> void:
	var found: Array[String] = []
	for subject in ModuleApi.LISTED:
		found.append_array(ModuleApi.unused(subject))
	assert_eq(found.filter(func(name: String) -> bool: return not name in AWAITED), [] as Array[String], "no other subject uses it: give it an underscore")
	assert_eq(AWAITED.keys().filter(func(name: String) -> bool: return not name in found), [], "it is used, or gone: take it out of AWAITED")


func test_the_members_of_a_script() -> void:
	var code := "class_name A\nconst MOST := 3\nconst _LESS := 2\nvar held: Array[int] = []\n\nclass In:\n\textends RefCounted\n\tvar n := 0\n\tvar __m := 0\n" \
		+ "class __Own:\n\tvar n := 0\n\nstatic func f(a: int,\n\t\tb := {\"k\": 1}) -> Dictionary[String, int]:\n\tvar c := 1\n\treturn {}\nfunc _g() -> void:\n\tpass\nfunc h(): return 1\n"
	var found := ModuleApi.members_in(code)
	assert_eq(found.map(func(m: ModuleApi.Member) -> String: return m.line), ["const MOST := 3", "var held: Array[int] = []", "class In:",
		"static func f(a: int, b := {\"k\": 1}) -> Dictionary[String, int]", "func h()"])
	assert_eq(found[2].inside.map(func(m: ModuleApi.Member) -> String: return m.line), ["var n := 0"])
