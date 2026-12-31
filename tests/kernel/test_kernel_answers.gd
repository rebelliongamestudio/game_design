extends GutTest
## Code outside the kernel asks the kernel and is answered (docs/architecture/KERNEL_INTERFACE.md §6). It holds no
## state: it neither names GameState nor reads `kernel.state`, so it can hand one to nobody and work no answer out
## itself. Tools and tests may.

const SourceCode := preload("res://tests/source_code.gd")
const KERNEL := "res://scripts/kernel/"


func test_nothing_outside_the_kernel_holds_its_state() -> void:
	assert_eq(__held("var s := session.kernel.state").size(), 1)
	assert_eq(__held("func f(s: GameState) -> void:").size(), 1)
	assert_eq(__held("if session.kernel.has_reign() and host.state == GameShell.State.MENU:").size(), 0)
	var found: Array[String] = []
	for path: String in SourceCode.scripts():
		if not path.begins_with(KERNEL):
			for one in __held(SourceCode.of(path)):
				found.append("%s: %s" % [path.trim_prefix("res://scripts/"), one])
	assert_eq(found, [] as Array[String], "ask the kernel instead: KERNEL_INTERFACE.md §6")


## Each line of `code` that names the state or reads the kernel's.
func __held(code: String) -> Array[String]:
	var names := RegEx.create_from_string("\\bGameState\\b|\\b[kK]ernel(\\(\\))?\\.state\\b")
	var out: Array[String] = []
	for line in code.split("\n"):
		if names.search(line) != null:
			out.append(line.strip_edges())
	return out
