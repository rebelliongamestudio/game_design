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
	for entry in data.book_entries:
		for figure in entry.figures:
			assert_not_null(figure.shown(data), "%s: %s" % [entry.code, figure.name])
			rows += 1
	assert_eq(rows, DataCsv.parse_csv(DataCsv.table_path("res://data", "book_figures"), ["entry"]).size(),
		"every figure belongs to an entry")


func test_a_figure_follows_the_table() -> void:
	var figure: BookFigure = __entry("infantry").figures.filter(
		func(f: BookFigure) -> bool: return f.name == "horse_attack_signed")[0]
	var met := FightFactor.of_arm(data, "infantry")["cavalry"]
	var was := met.attack
	met.attack = 1250
	assert_eq(figure.shown(data), 25)
	met.attack = was


## No placeholder left empty, no figure written by hand, and the Chinese line there.
func test_every_line_is_whole_in_both_languages() -> void:
	for lang in LANGUAGES:
		TranslationServer.set_locale(lang)
		for entry in data.book_entries:
			for column: String in ["title", "rule", "lines", "quote", "history"]:
				var told: Variant = entry.told(data, column)
				var text := Words.text(data, null, told)
				assert_false(text.contains("{") or text.contains("data.book."), "%s %s %s: %s" % [lang, entry.code, column, text])
				if lang == "zh" and text != "":
					assert_ne(text, String(entry.get(column)), "%s %s is in Chinese" % [entry.code, column])


func test_an_entry_writes_no_number_of_a_rule_itself() -> void:
	var digits := RegEx.create_from_string("[0-9]")
	for entry in data.book_entries:
		assert_null(digits.search(entry.rule + entry.lines), entry.code)


func test_every_entry_points_at_others_there_are() -> void:
	var codes := data.book_entries.map(func(e: BookEntry) -> String: return e.code)
	for entry in data.book_entries:
		for code in entry.see:
			assert_has(codes, code, entry.code)
			assert_ne(code, entry.code)
	for code: String in codes:
		assert_eq(codes.count(code), 1, code)


func test_what_is_true_of_our_own_past_says_where_it_was_read() -> void:
	for entry in data.book_entries:
		assert_eq(entry.history == "", entry.history_source == "", entry.code)


func __entry(code: String) -> BookEntry:
	return data.book_entries.filter(func(e: BookEntry) -> bool: return e.code == code)[0]
