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
	s.court.close_event()
	s.court.event_state_to_write().scheduled = [] as Array[EventState.Beat]
	FactionSystem.found(data, s, PARTY, "obstruction", 70, ["char_lady_corina", "char_lord_edgar"])
	assert_true(Revolts._open(data, s, PARTY))
	s.realm.factions[PARTY].heard = {"petition": 20, "obstruction": 27, "open_revolt": 33}


## The realm waits no longer for the king.
func __out_of_patience() -> void:
	s.realm.revolt_to_write().day -= int(data.bal("revolt_patience_days")) + 1


func __day() -> void:
	var day := engine.resolve_day(s)
	while day.status == Progress.BLOCKED:   # two bands met: the king lets it go on
		s.day_resolution.acknowledge(String(day.decision["token"]), "continue")
		day = engine.resolve_day(s)
	assert_eq(day.status, Progress.COMPLETE)


func __waits() -> String:
	return PendingEvent.id_of(s.court.pending_event)


func test_the_scene_comes_the_day_the_war_is_lost() -> void:
	__day()
	assert_eq([s.realm.revolt.is_open(), __waits()], [true, ""], "an ordinary day of the war brings nothing")
	__out_of_patience()
	__day()
	assert_eq([s.realm.revolt.verdict, s.tick, __waits()], [Revolt.LOST, 34, "c0_35"])
	__day()
	assert_eq(__waits(), "c0_35", "it waits for its answer")
	assert_false(s.court.event_state.scheduled.any(func(beat: EventState.Beat) -> bool: return beat.event_id.begins_with("c0_35")), "once")


func test_it_takes_the_place_of_an_ambient_matter() -> void:
	assert_not_null(engine.events.open(AMBIENT, s))
	__out_of_patience()
	__day()
	assert_eq(__waits(), "c0_35")
	assert_true(s.court.event_state.scheduled.any(func(beat: EventState.Beat) -> bool: return beat.event_id == AMBIENT), "which is put off")


func test_it_waits_behind_no_other_scene() -> void:
	s.court.event_state_to_write()._schedule("c0_38w", s.tick)
	s.court.event_state_to_write()._schedule("c0_34t", s.tick)
	__out_of_patience()
	__day()
	assert_eq(__waits(), "c0_35")


func test_nothing_is_ordered_and_nothing_follows_after_it() -> void:
	var order := ActionRequest.make("ARMY_GARRISON", {})
	assert_ne(Msg.key_of(engine.actions.validate(order, s)), "order.refused.crown_lost")
	__out_of_patience()
	__day()
	s.court.event_state_to_write()._schedule("c0_38w", s.tick)
	assert_false(FactionCourse.crown_is_lost(s), "not before the answer")
	assert_not_null(engine.events.apply_choice("door", s))
	assert_true(FactionCourse.crown_is_lost(s))
	assert_eq(__waits(), "", "the valley's scene lay before the same council")
	assert_eq(Msg.key_of(engine.actions.validate(order, s)), "order.refused.crown_lost")
	assert_eq(FactionOrders.offers(data, s, PARTY), [] as Array[OrderOffer], "and nothing is offered against the party")


func test_only_a_lost_war_opens_a_scene_within_the_month() -> void:
	s.court.event_state_to_write()._schedule("c0_38w", s.tick)
	__day()
	assert_eq(__waits(), "")


## The night before the first of month 40, the last of the days the realm waits for the king, with every story of the
## chapter over but the war's and no raider about.
func __last_night() -> void:
	for host: String in s.force.hosts.keys():
		if host != s.realm.revolt.host:
			EnemyRoll.dismiss(s, host)
	s.tick = 39
	s.day = Calendar.DAYS_PER_TICK
	s.realm.revolt_to_write().day = Calendar.absolute_day(40, 1) - int(data.bal("revolt_patience_days"))
	for arc in ChapterArcs.ids(data):
		if arc != PARTY:
			s.court.story(arc)._end("unsettled", 38, Msg.make("ui.close"))
			s.court.story(arc)._tell(38)


func test_no_close_on_the_morning_of_the_day_the_war_is_lost() -> void:
	__last_night()
	__day()
	assert_eq([s.tick, s.day, s.realm.revolt.is_open(), __waits()], [40, 1, true, ""], "the king has the day itself")
	__day()
	assert_eq([s.realm.revolt.verdict, __waits()], [Revolt.LOST, "c0_35"])


## He may still turn it on that day: the chapter closes a month later then, over the war as it stands.
func test_the_close_comes_a_month_later_to_a_king_who_turns_the_war() -> void:
	__last_night()
	__day()
	s.realm.revolt_to_write().day += 90
	s.day = Calendar.DAYS_PER_TICK
	__day()
	assert_eq([s.tick, s.realm.revolt.is_open()], [41, true])
	assert_true(__waits().begins_with("c0_40"), __waits())


func test_what_is_due_is_what_the_night_brings() -> void:
	assert_null(Revolts._due_end(data, s))
	assert_false(TriggerDsl.evaluate("revolt_due=lost", s, data))
	__out_of_patience()
	assert_eq(Revolts._due_end(data, s).verdict, Revolt.LOST)
	assert_true(TriggerDsl.evaluate("revolt_due=lost", s, data))
	Revolts._end(data, s, Revolt.WON, Msg.make("faction.reason.stronger"))
	assert_false(TriggerDsl.evaluate("revolt_due=lost", s, data), "a war that is over is due nothing")
