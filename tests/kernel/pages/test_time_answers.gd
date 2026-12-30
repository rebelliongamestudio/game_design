extends GutTest
## What the kernel answers about the time of the reign (TimeAnswers).

const SuiteData := preload("res://tests/suite_data.gd")

var __state: GameState


func before_each() -> void:
	__state = GameState.new()


func test_counts_the_months_and_the_days() -> void:
	var time := __time()
	__state.tick = 17
	__state.day = 8
	assert_eq(time.tick(), 17)
	assert_eq(time.day_of_month(), 8)
	assert_eq(time.today(), 16 * Calendar.DAYS_PER_TICK + 8, "from the reign's first day")
	assert_eq(time.day_of_season(), 38)
	assert_eq(time.season(), "Summer", "the code the words are found by")
	assert_eq(time.year(), 2)


func test_says_the_date_and_when_the_month_ends() -> void:
	var time := __time()
	__state.tick = 17
	__state.day = 8
	assert_eq(time.date(), Calendar.date(17, 8))
	assert_eq(time.month_ends(), Calendar.date(17, Calendar.DAYS_PER_TICK))
	assert_eq(time.month(), Calendar.month(17))


func test_only_the_reigns_first_day_is_the_first() -> void:
	var time := __time()
	for at: Array in [[1, 1, true], [1, 2, false], [2, 1, false]]:
		__state.tick = at[0]
		__state.day = at[1]
		assert_eq(time.is_first_day(), at[2], "month %d, day %d" % [at[0], at[1]])


func test_a_day_is_under_way_until_it_is_resolved() -> void:
	assert_false(__time().is_day_under_way())
	__state.day_resolution = DayResolution.new()
	assert_true(__time().is_day_under_way())


func test_the_saved_speed_is_the_saves() -> void:
	assert_eq(__time().saved_speed(), 0, "none was saved")
	__state.resume_speed = 4
	assert_eq(__time().saved_speed(), 4)


func test_with_no_reign_nothing_is_counted() -> void:
	__state = null
	var time := __time()
	assert_eq([time.tick(), time.day_of_month(), time.today(), time.saved_speed()], [0, 0, 0, 0])
	assert_false(time.is_first_day())
	assert_false(time.is_day_under_way())
	assert_eq(time.season(), "Spring", "the title's caption has a season")


func __time() -> TimeAnswers:
	return TimeAnswers.new(SuiteData.repo(), func() -> GameState: return __state)
