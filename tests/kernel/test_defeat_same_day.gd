extends GutTest
## A war lost to the Duke brings its scene, C0-35, on the day it is lost (PROLOGUE_ACTS.md §5.1).
const SuiteData := preload("res://tests/suite_data.gd")
const PARTY := "half_brother"
const AMBIENT := "ev_01"

var data: DataRepository
var engine: TickEngine
var s: GameState


## The Duke in arms since the last month but one, on the tenth of a month.
func before_each() -> void:
	data = SuiteData.repo()
	engine = TickEngine.new(data)
	s = SuiteData.campaign(data, 7)
	s.tick = 34
	s.day = 10
	s.pending_event = null
	EventState.edit_of(s).scheduled = [] as Array[EventState.Beat]
	FactionSystem.found(data, s, PARTY, "obstruction", 70, ["char_lady_corina", "char_lord_edgar"])
	assert_true(Revolts.open(data, s, PARTY))
	s.factions[PARTY].heard = {"petition": 20, "obstruction": 27, "open_revolt": 33}


## The realm waits no longer for the king.
func __out_of_patience() -> void:
	Revolt.edit_of(s).day -= int(data.bal("revolt_patience_days")) + 1


func __day() -> void:
	assert_eq(engine.resolve_day(s).status, Progress.COMPLETE)


func __waits() -> String:
	return PendingEvent.id_of(s.pending_event)


func test_the_scene_comes_the_day_the_war_is_lost() -> void:
	__day()
	assert_eq([s.revolt.is_open(), __waits()], [true, ""], "an ordinary day of the war brings nothing")
	__out_of_patience()
	__day()
	assert_eq([s.revolt.verdict, s.tick, __waits()], [Revolt.LOST, 34, "c0_35"])
	__day()
	assert_eq(__waits(), "c0_35", "it waits for its answer")
	assert_false(s.event_state.scheduled.any(func(beat: EventState.Beat) -> bool: return beat.event_id.begins_with("c0_35")), "once")


func test_it_takes_the_place_of_an_ambient_matter() -> void:
	assert_not_null(engine.events.open(AMBIENT, s))
	__out_of_patience()
	__day()
	assert_eq(__waits(), "c0_35")
	assert_true(s.event_state.scheduled.any(func(beat: EventState.Beat) -> bool: return beat.event_id == AMBIENT), "which is put off")


func test_it_waits_behind_no_other_scene() -> void:
	EventState.edit_of(s).schedule("c0_38w", s.tick)
	EventState.edit_of(s).schedule("c0_34t", s.tick)
	__out_of_patience()
	__day()
	assert_eq(__waits(), "c0_35")


func test_only_a_lost_war_opens_a_scene_within_the_month() -> void:
	EventState.edit_of(s).schedule("c0_38w", s.tick)
	__day()
	assert_eq(__waits(), "")
