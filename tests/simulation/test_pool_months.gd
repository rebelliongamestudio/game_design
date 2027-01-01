extends GutTest
## Explicit opt-in: the random pool over whole reigns of the story. Whatever the cell of `chance_event` says
## (data/realm/happenings.csv), a month brings as many of its events.

const SuiteData := preload("res://tests/suite_data.gd")
const PoolMonths := preload("res://tests/kernel/pool_months.gd")

const REIGNS := 20


func test_a_month_brings_as_many_events_with_any_cell() -> void:
	var data := SuiteData.repo()
	data.happenings = data.happenings.duplicate()
	var plain := SuiteData.repo()   # as the game has it: a campaign is built once for it, not for every cell
	var came: Dictionary[String, int] = {}
	for when: String in HappeningRule._EVERY:
		var rule := HappeningRule.new()
		rule.happening = "chance_event"
		rule.when = when
		data.happenings["chance_event"] = rule
		came[when] = 0
		for reign in REIGNS:
			for month in PoolMonths.of_a_reign(data, SuiteData.campaign(plain, reign + 1)):
				came[when] += month.at_the_turn + month.on_the_days
	for when: String in came:
		gut.p("%s: %.3f a month" % [when, came[when] / float(REIGNS * PoolMonths.MONTHS)])
		assert_almost_eq(float(came[when]), float(came[HappeningRule._MONTH_END]), 0.3 * came[HappeningRule._MONTH_END], when)
