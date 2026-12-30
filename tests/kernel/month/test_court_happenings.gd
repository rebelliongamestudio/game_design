extends GutTest
## When a thing may happen at court is a cell of data/realm/happenings.csv (HappeningRule): the same table, one cell
## changed, brings it on a day inside the month (CourtHappenings).

const SuiteData := preload("res://tests/suite_data.gd")

const STEWARD := "char_steward"
const CHAPLAIN := "char_chaplain"
const MARSHAL := "char_marshal"
const CHANCELLOR := "char_chancellor"
const DUKES := "half_brother"

var data: DataRepository
var s: GameState
var events: EventSystem


func before_each() -> void:
	data = SuiteData.repo()
	data.happenings = data.happenings.duplicate()
	s = SuiteData.campaign(data, 42)
	s.tick = 6
	s.day = 12
	s.court.close_event()
	s.court.event_state_to_write().scheduled.clear()
	events = EventSystem.new(data)


static func __rule(happening: String, when: String) -> CsvLine:
	var line := CsvLine.new("happenings.csv", ["happening", "when"])
	line.take(2, [happening, when])
	HappeningRule.of(line)
	return line


func __may_come(happening: String, when: String) -> void:
	var rule := HappeningRule.new()
	rule.happening = happening
	rule.when = when
	data.happenings[happening] = rule


## The day ends with nothing on the table but what `happening` brings.
func __ask(happening: String, day := 12) -> void:
	for other in CourtHappenings.ORDER:
		__may_come(other, HappeningRule.MONTH_END)
	__may_come(happening, HappeningRule.ANY_DAY)
	CourtHappenings.of_the_day(data, s, events, day)


func test_the_table_has_each_happening_once_and_the_order_names_those_that_can_be_moved() -> void:
	assert_eq(data.happenings.keys(), CourtHappenings.ORDER + HappeningRule.BOUND.keys())


func test_a_cell_says_on_which_days() -> void:
	var asked := {HappeningRule.MONTH_END: [30], HappeningRule.TWICE: [15, 30], HappeningRule.ANY_DAY: range(1, 31)}
	for when: String in HappeningRule.EVERY:
		var rule := HappeningRule.new()
		rule.when = when
		var days := range(1, Calendar.DAYS_PER_TICK + 1).filter(rule.comes_on)
		assert_eq(days, asked[when], when)
		assert_eq(rule.askings(), days.size(), when)


func test_what_needs_the_months_end_cannot_be_moved() -> void:
	for happening: String in HappeningRule.BOUND:
		assert_eq(__rule(happening, HappeningRule.MONTH_END).error, "")
		assert_string_contains(__rule(happening, HappeningRule.ANY_DAY).error, "at the turn of the month alone")
	for happening in CourtHappenings.ORDER:
		for when: String in HappeningRule.EVERY:
			assert_eq(__rule(happening, when).error, "", "%s %s" % [happening, when])
	assert_string_contains(__rule("court_tie", "on_sundays").error, "is none of")


## The engine's own day: nothing comes by the month's end, and the cell alone brings it on the day before.
func test_a_changed_cell_brings_it_on_a_day_of_the_engine() -> void:
	data.balance["event_base_chance"] = 1.0
	for when: String in [HappeningRule.MONTH_END, HappeningRule.TWICE, HappeningRule.ANY_DAY]:
		var one := s.copy()
		one.day = 15
		__may_come("chance_event", when)
		assert_not_null(TickEngine.new(data).resolve_day(one))
		assert_eq(one.court.pending_event != null, when != HappeningRule.MONTH_END, when)


## The month's events over whole reigns of the story, each answered as it comes: whatever its cell says, the pool brings as
## many, one a month at the most, and none in a month whose turn opens a scene.
func test_a_month_brings_as_many_events_with_any_cell() -> void:
	var came: Dictionary[String, int] = {}
	for when: String in HappeningRule.EVERY:
		__may_come("chance_event", when)
		came[when] = 0
		for reign in 20:
			came[when] += __events_of_a_reign(reign + 1)
	for when: String in came:
		gut.p("%s: %.3f a month" % [when, came[when] / 600.0])
		assert_almost_eq(float(came[when]), float(came[HappeningRule.MONTH_END]), 0.3 * came[HappeningRule.MONTH_END], when)


## How many of the pool come in thirty months.
func __events_of_a_reign(reign: int) -> int:
	var one := SuiteData.campaign(data, reign)
	var count := 0
	for month in 30:
		one.tick += 1
		one.day = 1
		one.month_report = TickReport.new()
		one.month_report.event = events.roll(one)
		var in_the_month := __answered(one)
		assert_true(in_the_month == 0 or one.month_report.event != null)
		for day in range(1, Calendar.DAYS_PER_TICK):
			one.day = day
			if data.happenings["chance_event"].comes_on(day):
				events.draw_in(one)
				var drawn := __answered(one)
				assert_true(drawn == 0 or one.month_report.event == null, "none after a scene of the turn")
				in_the_month += drawn
		assert_lte(in_the_month, 1)
		count += in_the_month
	return count


## Every event that waits is answered; how many of them were the pool's.
func __answered(one: GameState) -> int:
	var count := 0
	while one.court.pending_event != null:
		count += int(not StoryEvent.is_beat(data, one.court.pending_event.event_id))
		events.apply_choice(one.court.pending_event.choices[0].choice_id, one)
	return count


func test_no_event_is_drawn_while_one_waits() -> void:
	data.balance["event_base_chance"] = 1.0
	s.court.open_event(PendingEvent.of("ev_test"))
	var dice := s.rng.to_dict()
	events.draw_in(s)
	assert_eq([PendingEvent.id_of(s.court.pending_event), s.rng.to_dict()], ["ev_test", dice])


func test_a_tie_comes_on_a_day_and_one_a_month() -> void:
	for pair: Array in [[MARSHAL, CHANCELLOR], [STEWARD, CHANCELLOR]]:
		for i in 9:
			for who: String in pair:
				var delta := 3 if who == CHANCELLOR else -3
				s.characters[who].change_opinion(delta, Msg.make(OpinionDrift.REASON, {"label": "the salt duty %s" % pair[0],
					"stance": "approves" if delta > 0 else "opposes", "axis": "militarism"}), s.tick)
	var formed := func() -> int: return s.people.relationships.filter(func(tie: Tie) -> bool:
		return tie.log.any(func(line: Change.Entry) -> bool: return Msg.key_of(line.reason) in CourtTies.REASONS)).size()
	__ask("court_tie")
	assert_eq(formed.call(), 2, "one pair, both ways")
	s.people.tie_or_new(MARSHAL, CHANCELLOR).become(Tie.MET, 0.0)   # nothing but the month stands in the way of the next
	s.people.tie_or_new(CHANCELLOR, MARSHAL).become(Tie.MET, 0.0)
	var was := s.people.relationships.map(func(tie: Tie) -> int: return tie.log.size())
	__ask("court_tie", 13)
	assert_eq(s.people.relationships.map(func(tie: Tie) -> int: return tie.log.size()), was, "none more in the same month")
	s.tick += 1
	__ask("court_tie", 1)
	assert_ne(s.people.relationships.map(func(tie: Tie) -> int: return tie.log.size()), was, "the next month brings one")


func test_a_faction_forms_and_ends_on_a_day() -> void:
	s.tick = int(data.bal("faction_found_from_tick"))
	for who: String in [STEWARD, CHAPLAIN]:
		var c: Character = s.characters[who]
		c.opinion = 35
		c.change_opinion(-45, Msg.make(OpinionDrift.REASON, {"label": "the levy", "stance": "opposes", "axis": "militarism"}), s.tick)
	__ask("faction_forms")
	assert_true(FactionSystem.stands(s, "war_weary"))
	s.characters[STEWARD].opinion = 100
	__ask("faction_ends", 13)
	assert_false(FactionSystem.stands(s, "war_weary"), "its leader has made his peace")


## It goes a stage down as soon as its power is gone, one a month, and nobody's commitment moves by a day.
func test_a_faction_moves_on_a_day_one_stage_a_month() -> void:
	FactionSystem.found(data, s, DUKES, "conspiracy", 1, [])
	var goes := StateRecord.fingerprint_of(s.realm.factions[DUKES].members)
	s.tick += 1
	var rank := func() -> int: return data.faction_stages[s.realm.factions[DUKES].stage].rank
	var was: int = rank.call()
	__ask("faction_moves")
	assert_eq(rank.call(), was - 1)
	__ask("faction_moves", 13)
	assert_eq(rank.call(), was - 1, "no more this month")
	assert_eq(StateRecord.fingerprint_of(s.realm.factions[DUKES].members), goes)
	s.tick += 1
	__ask("faction_moves", 1)
	assert_eq(rank.call(), was - 2)


## Another scene that is due waits for its council: what the day has laid is what opens.
func test_a_scene_laid_on_a_day_opens_before_one_that_was_due() -> void:
	FactionSystem.found(data, s, DUKES, "petition", 75, ["char_lady_corina"])
	s.tick = 16
	s.court.event_state_to_write().scheduled = [EventState.Beat.new("c0_22", 16)]
	__ask("faction_moves")
	assert_string_starts_with(PendingEvent.id_of(s.court.pending_event), "c0_23", "the petition")
	assert_eq(s.court.event_state.scheduled.map(func(beat: EventState.Beat) -> String: return beat.event_id), ["c0_22"])


func test_a_story_ends_on_a_day_and_its_scene_opens() -> void:
	s.tick = 38   # the last month, in which every story's last rule holds
	__ask("story_moves")
	assert_eq(ChapterArcs.ids(data).filter(func(arc: String) -> bool: return ChapterArcs.outcome_of(s, arc) == ""), [])
	assert_not_null(s.court.pending_event, "it waits for no council")


## A run of months is counted as the month turns, however often a story is asked about.
func test_a_run_of_months_is_not_counted_by_days() -> void:
	var runs := func() -> Array: return s.court.arcs.values().map(func(arc: ChapterArc) -> Dictionary: return arc.months_held)
	ChapterArcs.settle_month(data, s)
	var was: Array = runs.call()
	__ask("story_moves")
	assert_eq(runs.call(), was)


func test_a_debate_settles_itself_thirty_days_after_it_broke_out() -> void:
	var quarrel := CouncilDebate.new()
	quarrel.favours = MARSHAL
	quarrel.opposes = STEWARD
	quarrel.order = "LEVY_RAISE"
	quarrel.label = "the levy"
	quarrel.since_day = s.absolute_day() - Calendar.DAYS_PER_TICK + 1
	s.court.open_debate(quarrel)
	__ask("debate_settles")
	assert_not_null(s.court.debate)
	s.day += 1
	__ask("debate_settles", 13)
	assert_null(s.court.debate)
	assert_true(s.orders.is_resting(CouncilDebates.RULE, s.tick), "and the council rests")


## With everything on any day a reign goes on from a save in the middle of a month as it would have without.
func test_a_save_inside_a_month_goes_on_the_same() -> void:
	for happening in CourtHappenings.ORDER:
		__may_come(happening, HappeningRule.ANY_DAY)
	var twin := SuiteData.reloaded(s)
	for i in 8:
		for one: GameState in [s, twin]:
			assert_not_null(TickEngine.new(data).resolve_day(one))
			one.court.close_event()
		assert_eq(SaveLoad.state_hash(twin), SaveLoad.state_hash(s), "day %d" % s.day)
