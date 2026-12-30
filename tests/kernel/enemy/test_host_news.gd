extends GutTest
## HostNews: every kind is saved with the keys it has always had, `type` among them, reads back as its class and is
## copied whole; how it is told (HostTold).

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


## On the bus it is a copy, and a save has it in the letters' inbox as its own class.
func test_it_is_told_and_saved_as_its_own_class() -> void:
	for news in HostNews.of_rows(ROWS):
		var told := HostTold.of(news)
		var back := HostTold.new()
		back.read(JSON.parse_string(JSON.stringify(told.to_dict())))
		assert_eq(back.what.get_script(), news.get_script(), news.kind)
		assert_eq(back.what.host, news.host)
		news.host = "another"
		assert_ne(told.what.host, news.host, "the one who tells it may write on")


## What the king knows for himself is told to nobody (HostNews.Turn.cause), and what the spies brought in the morning
## stands before what was seen in the evening.
func test_the_letters_order_and_what_they_leave_out() -> void:
	var news := HostNews.of_rows(ROWS)
	(news[1] as HostNews.Turn).cause = HostNews.Turn.TERMS
	var told: Array[News] = []
	for i: int in [4, 3, 0, 1, 2]:
		told.append(HostTold.of(news[i]))
	told[0].step = DayResolution.PHASES.find("COURIERS")
	told[1].step = DayResolution.PHASES.find("REPORTS")
	told[2].step = DayResolution.PHASES.find("AI_AND_SCOUT")
	told[4].step = DayResolution.PHASES.find("SIEGES")
	assert_eq(LettersNews.of_hosts(told).map(func(one: HostNews) -> Dictionary: return one.to_dict()), [ROWS[0], ROWS[2], ROWS[4], ROWS[3]])
