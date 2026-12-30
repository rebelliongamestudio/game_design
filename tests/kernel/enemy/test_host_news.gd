extends GutTest
## HostNews: every kind is saved with the keys it has always had, `type` among them, reads back as its class and is
## copied whole.

const EveryValue := preload("res://tests/fixtures/every_value.gd")
const ROWS: Array[Dictionary] = [
	{"type": "host_advance", "host": "h", "day": 4},
	{"type": "host_mode", "host": "h", "day": 4, "mode": "SIEGE", "why": "w"},
	{"type": "host_mode", "host": "h", "day": 4, "mode": "ADVANCE", "why": "w", "left": "t"},
	{"type": "host_food", "host": "h", "day": 4, "news": "starving"},
	{"type": "host_food", "host": "h", "day": 4, "news": "road_cut", "by": "u"},
]


func test_each_row_reads_back_and_every_value_of_it_shows() -> void:
	for row in ROWS:
		var news := HostNews.of_rows([row])[0]
		assert_eq(news.to_dict(), row)
		assert_eq(news.extra, {}, "a key no class declares: %s" % row)
		for way in EveryValue.ways(row):
			if way == ["type"]:
				continue
			var spoilt := row.duplicate(true)
			EveryValue.spoil(spoilt, way)
			var other := HostNews.of_rows([spoilt])[0]
			assert_eq(other.to_dict(), spoilt, str(way))
			assert_ne(other.fingerprint(), news.fingerprint(), str(way))
			assert_eq((other.clone() as HostNews).to_dict(), spoilt, "%s in the copy" % [way])


func test_the_days_list_keeps_them_and_its_copy_has_its_own() -> void:
	var journal := DayJournal.new()
	journal.read({"host_events": ROWS})
	assert_eq(journal.to_dict()["host_events"], ROWS)
	assert_true(journal.host_events[1] is HostNews.Turn)
	assert_true(journal.host_events[3] is HostNews.Food)
	var copy := journal.clone() as DayJournal
	(copy.host_events[1] as HostNews.Turn).mode = "HOLD"
	assert_eq(journal.to_dict()["host_events"], ROWS)
	assert_ne(copy.fingerprint(), journal.fingerprint())
