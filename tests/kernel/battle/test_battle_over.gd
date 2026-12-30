extends GutTest
## A battle that is over is told on the bus, once, whatever ended it (BattleOver), and each who hears of it takes what
## concerns him.
const SuiteData := preload("res://tests/suite_data.gd")
const BattleScenario := preload("res://tests/fixtures/battle_scenario.gd")

const SUBJECTS: Array[String] = [CouncilListener.NAME, LettersListener.NAME, OutsideListener.NAME]

var repo: DataRepository
var state: GameState


func before_each() -> void:
	repo = SuiteData.open_country(SuiteData.repo())
	state = BattleScenario.contact(repo, 10)
	BattleDay.prepare_day(repo, state)
	assert_eq(state.battle.battles.size(), 1)


## `phase`: where the day stands.
func _end_it(phase: String) -> BattleNews.Over:
	state.day_resolution = DayResolution.begin(state.day, false, state.absolute_day())
	state.day_resolution.phase_cursor = DayResolution.PHASES.find(phase)
	state.day_resolution.phase = phase
	var events: Array[BattleNews] = []
	var battle := Battle.edit_of(state, state.battle.battles[0].id)
	battle.rounds = 2
	BattleSystem.close(repo, state, battle, "rounds", events)
	return events[0] as BattleNews.Over


func test_every_subject_hears_of_it_once_with_the_end_as_it_was_written() -> void:
	var end := _end_it("FIXED_TACTICAL_SUBSTEPS")
	for subject in SUBJECTS:
		var came := NewsBus.collect(state, subject)
		assert_eq(came.size(), 1, subject)
		assert_eq((came[0] as BattleOver).end.to_dict(), end.to_dict(), subject)


## The story counts a battle that ended in the fighting, the letters take the one that was called off, and outside
## both are told.
func test_each_takes_the_ends_that_concern_him() -> void:
	var want := {"FIXED_TACTICAL_SUBSTEPS": [1, 0, 1], "SIEGES": [0, 1, 1]}
	for phase: String in want:
		before_each()
		_end_it(phase)
		var letters := LettersListener.of_the_day(state).called_off
		assert_eq([CouncilListener._of_battles(state).over.size(), letters.size(),
			OutsideListener.of_the_day(state).battles_over.size()], want[phase], phase)
		assert_does_not_have(state.to_dict(), "news_box", "read, and gone")
