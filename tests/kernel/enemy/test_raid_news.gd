extends GutTest
## RaidNews: every kind is saved with the keys it has always had, reads back as its class and is copied whole; the
## raids' day keeps it beside what the hosts did.

const EveryValue := preload("res://tests/fixtures/every_value.gd")
const PLACE := {"key": "place", "params": {"n": 1}}
const ROWS: Array[Dictionary] = [
	{"kind": "raid_begin", "host": "h", "day": 4, "cell": 7, "place": PLACE, "place_x_m": 10, "place_y_m": 20},
	{"kind": "raid_day", "host": "h", "day": 4, "cell": 7, "take": 12, "food": 3, "plunder": 90, "debit": 5, "purse": "treasury"},
	{"kind": "raid_spoils", "host": "h", "day": 4, "battle_id": 9, "spoils": 45, "plunder": 90, "place": PLACE, "place_x_m": 10, "place_y_m": 20},
]


func test_each_row_reads_back_and_every_value_of_it_shows() -> void:
	for row in ROWS:
		var news := RaidNews.of_rows([row])[0]
		assert_eq(news.to_dict(), row)
		assert_eq(news.extra, {}, "a key no class declares: %s" % row)
		for way in EveryValue.ways(row):
			if way == ["kind"]:
				continue
			var spoilt := row.duplicate(true)
			EveryValue.spoil(spoilt, way)
			var other := RaidNews.of_rows([spoilt])[0]
			assert_eq(other.to_dict(), spoilt, str(way))
			assert_ne(other.fingerprint(), news.fingerprint(), str(way))
			assert_eq((other.clone() as RaidNews).to_dict(), spoilt, "%s in the copy" % [way])


func test_the_raids_day_keeps_its_news_in_order() -> void:
	var saved: Array = [ROWS[2], ROWS[0], ROWS[1], {"type": "host_mode", "host": "h", "day": 4, "mode": "ADVANCE", "why": "w"}]
	var journal := DayJournal.new()
	journal.read({"raids": saved})
	assert_eq(journal.to_dict()["raids"], saved)
	assert_true(journal.raids[3] is HostNews.Turn)
	assert_eq(RaidSystem.news(journal.raids).map(func(news: RaidNews) -> String: return news.kind), [RaidNews.SPOILS, RaidNews.BEGIN])
	var copy := journal.clone() as DayJournal
	(copy.raids[2] as RaidNews.Taken).worth = 0
	assert_eq(journal.to_dict()["raids"], saved)
	assert_ne(copy.fingerprint(), journal.fingerprint())
