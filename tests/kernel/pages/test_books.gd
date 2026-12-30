extends GutTest
## THE BOOKS' entries (BookEntry): each says what the tables hold, points at entries there are, and
## is written in both languages.

const SuiteData := preload("res://tests/suite_data.gd")
const LANGUAGES: Array[String] = ["en", "zh"]

var data: DataRepository
var __locale := ""


func before_all() -> void:
	data = SuiteData.repo()


func before_each() -> void:
	__locale = TranslationServer.get_locale()


func after_each() -> void:
	TranslationServer.set_locale(__locale)


func test_every_figure_is_read_from_a_table() -> void:
	var rows := 0
	for entry in LookTables.all().book_entries:
		for figure in entry.figures:
			assert_not_null(figure.shown(data), "%s: %s" % [entry.code, figure.name])
			rows += 1
	assert_eq(rows, DataCsv.parse_csv(DataCsv.table_path("res://data", "book_figures"), ["entry"]).size(),
		"every figure belongs to an entry")


func test_a_figure_follows_the_table() -> void:
	var figure: BookFigure = __entry("spearman").figures.filter(
		func(f: BookFigure) -> bool: return f.name == "horse_attack_signed")[0]
	var met := FightFactor.of_arm(data, "spearman")["cavalry"]
	var was := met.attack
	met.attack = 1250
	assert_eq(figure.shown(data), 25)
	met.attack = was


## No placeholder left empty, no figure written by hand, and the Chinese line there.
func test_every_line_is_whole_in_both_languages() -> void:
	for lang in LANGUAGES:
		TranslationServer.set_locale(lang)
		for entry in LookTables.all().book_entries:
			for column: String in ["title", "rule", "lines", "quote", "history"]:
				var told: Variant = entry.told(data, column)
				var text := Words.text(NameAnswers.of_the_tables(data), told)
				assert_false(text.contains("{") or text.contains("data.book."), "%s %s %s: %s" % [lang, entry.code, column, text])
				if lang == "zh" and text != "":
					assert_ne(text, String(entry.get(column)), "%s %s is in Chinese" % [entry.code, column])


func test_an_entry_writes_no_number_of_a_rule_itself() -> void:
	var digits := RegEx.create_from_string("[0-9]")
	for entry in LookTables.all().book_entries:
		assert_null(digits.search(entry.rule + entry.lines), entry.code)


func test_every_entry_points_at_others_there_are() -> void:
	var codes := LookTables.all().book_entries.map(func(e: BookEntry) -> String: return e.code)
	for entry in LookTables.all().book_entries:
		for code in entry.see:
			assert_has(codes, code, entry.code)
			assert_ne(code, entry.code)
	for code: String in codes:
		assert_eq(codes.count(code), 1, code)


func test_what_is_true_of_our_own_past_says_where_it_was_read() -> void:
	for entry in LookTables.all().book_entries:
		assert_eq(entry.history == "", entry.history_source == "", entry.code)


func __entry(code: String) -> BookEntry:
	return LookTables.all().book_entries.filter(func(e: BookEntry) -> bool: return e.code == code)[0]


## Every name that leads to an entry (book_terms.csv) is one the game shows, and its entry is there.
func test_every_term_is_a_name_of_the_game() -> void:
	assert_gt(LookTables.all().book_terms.size(), 0)
	var named: Dictionary[String, bool] = {}
	for sec in LookTables.all().fact_card_sections:
		for field: String in sec.fields:
			named["fact:" + field] = true
	for sec in LookTables.all().manor_card_sections:
		for key: String in sec.keys:
			named["fact:" + key] = true
	for name: String in ["morale", "supplies", "in_hand", "line"]:
		named["fact:war.folio.label." + name] = true
	for term: String in LookTables.all().book_terms:
		assert_not_null(BookEntry.by_code(LookTables.all().book_terms[term]), term)
		var code := term.get_slice(":", 1)
		match term.get_slice(":", 0):
			"fact":
				assert_true(named.has(term), "%s stands on a card" % term)
			"good":
				assert_true(data.goods_economy.has(code), term)
			"building":
				assert_true(data.manor_buildings.has(code), term)
			"law":
				assert_not_null(LawRule.def(data, code), term)
			"learning":
				assert_true(data.learnings.has(code), term)
			"axis":
				assert_true(code in DevelopmentTier.AXES, term)
			"tactic":
				assert_true(data.battle_tactics.has(code) or code in AiDoctrine.SIEGE_TACTICS, term)
			"window":
				assert_true(code in ["envoys", "champions", "fled", "arms", "siege", "prisoners", "ransom"], term)
			_:
				fail_test("%s is of no kind" % term)


## Both scores and everything the realm can master have an entry.
func test_all_that_is_learned_has_an_entry() -> void:
	for code: String in data.learnings:
		assert_true(LookTables.all().book_terms.has("learning:" + code), code)
	for axis: String in DevelopmentTier.AXES:
		assert_true(LookTables.all().book_terms.has("axis:" + axis), axis)
