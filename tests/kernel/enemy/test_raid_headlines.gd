extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## The news bar's raid lines:
## DayNews words a raid begun and spoils paid (DayEvents) as one message each
## (news.raid.*); in words the bound raider realm is filled in.

var repo: DataRepository


func before_each() -> void:
	repo = SuiteData.repo()


## The lines of a day on which `told` was heard of the raids.
func __lines(told: Array[RaidTold]) -> Array:
	var outside := OutsideListener.Heard.new()
	outside.raids = told
	return DayNews.lines(repo, null, DayEvents.of(DayJournal.new(), 40, [], [], [], outside))


func test_a_raid_begun_and_spoils_make_one_line_each() -> void:
	var raider := String(repo.realm_vars()["raider_realm"])
	var lines := Words.each(NameAnswers.of_the_tables(repo), __lines([RaidBegun.of("H1", 7, "Walborough", Vector2i.ZERO),
		SpoilsPaid.of("H2", 3, 340, 500, "Treton", Vector2i.ZERO)]))
	assert_eq(lines.size(), 2)
	assert_eq(lines[0], "%s's raiders are stripping Walborough." % raider)
	assert_eq(lines[1], "Spoils at Treton: 340 in strategic goods come into the stores.")


func test_no_raid_event_makes_no_line() -> void:
	assert_eq(__lines([]).size(), 0)
