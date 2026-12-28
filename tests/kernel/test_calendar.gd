extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## A tick is a month of 30 days, twelve a year, three a season.

func test_first_day_of_campaign() -> void:
	assert_eq(Calendar.DAYS_PER_TICK, 30)
	assert_eq(Calendar.TICKS_PER_YEAR, 12)
	assert_eq(Calendar.absolute_day(1, 1), 1)
	assert_eq(Words.text(null, null, Calendar.date(1, 1)), "Spring 1, Year 1")

func test_season_blocks_are_three_ticks() -> void:
	assert_eq(Calendar.season_name(3), "Spring")   # days 61..90
	assert_eq(Calendar.season_name(4), "Summer")   # day 91
	assert_eq(Calendar.season_name(7), "Autumn")
	assert_eq(Calendar.season_name(10), "Winter")

func test_year_boundary() -> void:
	assert_eq(Words.text(null, null, Calendar.date(12, 30)), "Winter 90, Year 1")
	assert_eq(Words.text(null, null, Calendar.date(13, 1)), "Spring 1, Year 2")

func test_day_within_tick_advances() -> void:
	# tick 2 covers days 31..60 of spring
	assert_eq(Calendar.day_of_season(2, 1), 31)
	assert_eq(Calendar.day_of_season(2, 30), 60)

## A whole month (a steward's report, an entry of the chronicle) is told by its days, counted as every date
## counts them, in both languages; an older save's month reads the same.
func test_a_month_is_told_by_its_days() -> void:
	assert_eq([1, 2, 3, 4, 13].map(func(t: int) -> int: return Calendar.month_ordinal_in_season(t)), [1, 2, 3, 1, 1])
	assert_eq(Words.text(null, null, Calendar.month(1)), "Spring 1\u2060–\u206030, Year 1")
	assert_eq(Words.text(null, null, Calendar.month(18)), "Summer 61\u2060–\u206090, Year 2")
	var title := Msg.make("letter.title.monthly", {"season": "Spring", "month": "II", "year": 1})
	assert_string_ends_with(Words.text(null, null, title), "Spring 31\u2060–\u206060, Year 1")
	assert_eq(Words.say(null, null, "{month}", {"month": "1,200"}), "1,200", "a month's gold is a figure")
	var was := TranslationServer.get_locale()
	TranslationServer.set_locale("zh")
	assert_eq(Words.text(null, null, Calendar.month(2)), "第 1 年春季第 31\u2060–\u206060 日")
	TranslationServer.set_locale(was)


func test_date_of_day_names_an_absolute_day() -> void:
	assert_eq(Words.text(null, null, Calendar.date_of_day(1)), "Spring 1, Year 1")
	assert_eq(Calendar.date_of_day(31), Calendar.date(2, 1))
	assert_eq(Words.text(null, null, Calendar.date_of_day(361)), "Spring 1, Year 2")
