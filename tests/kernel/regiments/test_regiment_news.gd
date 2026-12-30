extends GutTest
## RegimentNews: each kind in its class, and the row a save has of it.

const ROWS: Array[Dictionary] = [
	{"type": "low", "regiment": "a", "town": "t"},
	{"type": "set_out", "regiment": "a", "town": "t", "days": 3},
	{"type": "cut", "regiment": "a", "town": "t", "by": "k", "place_x_m": 350, "place_y_m": 400},
	{"type": "cut", "regiment": "a", "town": "t", "by": "k", "place_x_m": 350, "place_y_m": 400, "host": "h"},
	{"type": "order_void", "regiment": "a", "town": "t", "from": "u"},
	{"type": "town_dry", "regiment": "a", "town": "t", "depot": "u", "realm": false},
	{"type": "fed_on_way", "regiment": "a", "town": "t", "units": 5},
	{"type": "stripped_bare", "regiment": "a", "province": "p"},
	{"type": "forage_incident", "regiment": "a", "province": "p", "kingdom": "k", "legitimacy": 0},
	{"type": "deserting", "regiment": "a", "lost": 2},
	{"type": "deserting_big", "regiment": "a"},
]


func test_a_day_s_news_is_saved_as_it_was_read() -> void:
	var journal := DayJournal.new()
	journal.read({"supply": ROWS.slice(0, 7), "conduct": ROWS.slice(7)})
	assert_eq(journal.supply.map(func(news: RegimentNews) -> bool: return news is RegimentNews.Supply).count(true), 7)
	var saved := journal.to_dict()
	assert_eq(saved["supply"] + saved["conduct"], ROWS)
	var back := DayJournal.new()
	back.read(JSON.parse_string(JSON.stringify(saved)))
	assert_eq(StateRecord.save_list(back.supply) + StateRecord.save_list(back.conduct), ROWS, "through a file, where a point would come back a text")


func test_a_kind_has_the_fields_it_needs_and_no_other() -> void:
	for row in ROWS:
		var news := RegimentNews.of_rows([row])[0]
		assert_eq(news.extra, {}, news.kind)
		assert_eq(news.clone().fingerprint(), news.fingerprint(), news.kind)


func test_a_copy_of_the_list_has_its_own_news() -> void:
	var news := RegimentNews.of_rows(ROWS)
	var copies := RegimentNews.copies_of(news)
	(copies[0] as RegimentNews.Supply).town = "elsewhere"
	assert_eq((news[0] as RegimentNews.Supply).town, "t")


## In the letters' inbox a save has it as the kind it is.
func test_what_is_told_is_read_back_in_its_class() -> void:
	for row in ROWS:
		var told := RegimentTold.of(RegimentNews.of_rows([row])[0])
		var back := RegimentTold.new()
		back.read(told.to_dict())
		assert_eq(back.what.get_script(), told.what.get_script(), row["type"])
		assert_eq(back.to_dict(), told.to_dict(), row["type"])
