extends GutTest
const SourceCode := preload("res://tests/source_code.gd")
const SuiteData := preload("res://tests/suite_data.gd")
## The laws have one way in: `LawSystem.value` for a province,
## `CampLaws.value` for a unit. What the crown decreed is a figure of the realm's (`LawSystem.figure`), and no
## script but the one that answers for the figures reads it as the rate in force; and no script reads `law_in_force`,
## by its name or through `LawsHeld.at`, but the law layer and the save. A source scan of scripts/ and tools/.

## The one file that asks what a decree stands for as a figure.
const FIGURE_FILES := ["res://scripts/kernel/realm/world_figures.gd"]
## Files that may read law_in_force: the law layer and the save.
const FORCE_FILES := ["res://scripts/kernel/land/country_data.gd", "res://scripts/kernel/land/law_system.gd", "res://scripts/kernel/force/law_effects.gd",
	"res://scripts/kernel/force/camp_laws.gd", "res://scripts/kernel/post/law_decrees.gd",
	"res://scripts/kernel/land/laws_held.gd", "res://scripts/kernel/base/game_state.gd"]
## Functions elsewhere that may: path -> function names. The realm
## economy's cache signature hashes the laws in force (a courier's arrival
## turns it); it reads no rate.
const FUNCTIONS := {"res://scripts/kernel/realm/realm_economy.gd": ["realm_signature"]}

const FIGURE_RX := '\\bLawSystem\\.figure\\b'
const FORCE_RX := '\\blaw_in_force\\b|\\bLawsHeld\\.at\\b'


func _scripts(dir: String) -> Array:
	var out: Array = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out


## Every line of every script outside `allowed` matching `pattern`, as
## "path:line", the exempt functions' lines skipped. `scanned` receives the
## number of files read.
func _scan(pattern: String, allowed: Array, scanned: Array) -> Array:
	var rx := RegEx.create_from_string(pattern)
	var found: Array = []
	var files: Array = _scripts("res://scripts") + _scripts("res://tools")
	scanned.append(files.size())
	for path: String in files:
		if not path in allowed:
			found.append_array(_scan_text(path, SourceCode.of(path), rx, FUNCTIONS.get(path, [])))
	return found


## One script's matching lines ("path:line"), the lines
## of the functions named in `exempt` skipped. A function runs from its
## `func` line to the next line that starts at the margin.
func _scan_text(path: String, text: String, rx: RegEx, exempt: Array) -> Array:
	var head_rx := RegEx.create_from_string("^(static\\s+)?func\\s+(\\w+)")
	var found: Array = []
	var in_func := ""
	var lines := text.split("\n")
	for i in lines.size():
		var line: String = lines[i]
		var head := head_rx.search(line)
		if head != null:
			in_func = head.get_string(2)
		elif line != "" and not line.begins_with("\t") and not line.begins_with(" "):
			in_func = ""
		if in_func in exempt:
			continue
		if rx.search(line) != null:
			found.append("%s:%d" % [path, i + 1])
	return found


func test_the_scan_reads_the_scripts() -> void:
	var n: Array = []
	_scan(FIGURE_RX, FIGURE_FILES, n)
	assert_gt(int(n[0]), 100, "the scan found the scripts")
	assert_true(FileAccess.file_exists("res://scripts/kernel/realm/realm_economy.gd"), "the exempt file exists")
	assert_true(SourceCode.of("res://scripts/kernel/realm/realm_economy.gd").contains("func realm_signature"),
		"and its exempt function")


func test_no_script_reads_the_decreed_figure_as_the_rate_in_force() -> void:
	var n: Array = []
	var found := _scan(FIGURE_RX, FIGURE_FILES, n)
	assert_eq(found, [], "read the law in force (LawSystem.value), not what was decreed: %s" % [found])


func test_no_script_reads_law_in_force_but_the_law_layer() -> void:
	var n: Array = []
	var found := _scan(FORCE_RX, FORCE_FILES, n)
	assert_eq(found, [], "read a law through LawSystem.value: %s" % [found])


## The exemption is the function alone: the same read anywhere else in the
## file is caught.
func test_the_exemption_is_one_function() -> void:
	var rx := RegEx.create_from_string(FORCE_RX)
	var text := "\n".join([
		"static func realm_signature(state: GameState) -> String:",
		"\treturn str(state.country.law_in_force.hash())",
		"",
		"",
		"const X := 1",
		"static func income(state: GameState) -> int:",
		"\treturn state.country.law_in_force.size()",
	])
	assert_eq(_scan_text("f", text, rx, ["realm_signature"]), ["f:7"], "only the other function's read")
	assert_eq(_scan_text("f", text, rx, []), ["f:2", "f:7"], "both, with no exemption")


## A law's figure moves only with a decree: EventEffects refuses the op `metric:tax_rate:…`, nothing applied, no result
## line (it pushes an error), while any other metric still moves.
func test_a_metric_op_on_a_laws_figure_is_refused() -> void:
	var repo := SuiteData.repo()
	var s := SuiteData.campaign(repo, 42)
	for metric in LawSystem.FIGURES:
		var before := RealmFigures.now(repo, s, metric)
		var out := EventEffects.apply("metric:%s:1:a test" % metric, s, repo)
		assert_eq(RealmFigures.now(repo, s, metric), before, metric + " unmoved")
		assert_true(out.is_empty(), metric + ": no result line")
	var unrest := float(s.metrics.get("unrest", 0.0))
	assert_eq(EventEffects.apply("metric:unrest:1:a test", s, repo).size(), 1)
	assert_eq(float(s.metrics["unrest"]), unrest + 1.0, "another metric still moves")


## No data row's op names a law's figure as a metric: the event choices (the
## chapter's too), the laws' cost ops and the order costs all speak the
## EventEffects grammar; a law changes by `law:<code>:<value>`.
func test_no_data_op_moves_a_laws_figure() -> void:
	var repo := SuiteData.repo()
	var sources: Array = []
	for c in repo.event_choices_all():
		sources.append(["%s/%s" % [c.event_id, c.choice_id], c.effects])
	for law: String in repo.laws:
		sources.append(["laws.csv " + law, repo.laws[law].cost_ops])
	for code: String in repo.order_costs:
		sources.append(["order_costs.csv " + code, repo.order_costs[code].cost])
	assert_gt(sources.size(), 20, "the scan reads the tables")
	for src: Array in sources:
		for raw: String in String(src[1]).split(";", false):
			var p := raw.strip_edges().split(":")
			if p.size() > 1 and p[0] == "metric":
				assert_false(p[1] in LawSystem.FIGURES,
					"%s moves the law's figure %s: use law:<code>:<value>" % [src[0], p[1]])
