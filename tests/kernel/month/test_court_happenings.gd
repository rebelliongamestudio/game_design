extends GutTest
## When a thing may happen at court is a cell of data/realm/happenings.csv (HappeningRule): the same table, one cell
## changed, brings it on a day inside the month (CourtHappenings).

const SuiteData := preload("res://tests/suite_data.gd")
const PoolMonths := preload("res://tests/kernel/pool_months.gd")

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
	for other in CourtHappenings._ORDER:
		__may_come(other, HappeningRule._MONTH_END)
	__may_come(happening, HappeningRule._ANY_DAY)
	CourtHappenings._of_the_day(data, s, events, day)


func test_the_table_has_each_happening_once_and_the_order_names_those_that_can_be_moved() -> void:
	assert_eq(data.happenings.keys(), CourtHappenings._ORDER + HappeningRule._BOUND.keys())


func test_a_cell_says_on_which_days() -> void:
	var asked := {HappeningRule._MONTH_END: [30], HappeningRule._TWICE: [15, 30], HappeningRule._ANY_DAY: range(1, 31)}
	for when: String in HappeningRule._EVERY:
		var rule := HappeningRule.new()
		rule.when = when
		var days := range(1, Calendar.DAYS_PER_TICK + 1).filter(rule._comes_on)
		assert_eq(days, asked[when], when)
		assert_eq(rule.askings(), days.size(), when)


func test_what_needs_the_months_end_cannot_be_moved() -> void:
	for happening: String in HappeningRule._BOUND:
		assert_eq(__rule(happening, HappeningRule._MONTH_END).error, "")
		assert_string_contains(__rule(happening, HappeningRule._ANY_DAY).error, "at the turn of the month alone")
	for happening in CourtHappenings._ORDER:
		for when: String in HappeningRule._EVERY:
			assert_eq(__rule(happening, when).error, "", "%s %s" % [happening, when])
	assert_string_contains(__rule("court_tie", "on_sundays").error, "is none of")


## The engine's own day: nothing comes by the month's end, and the cell alone brings it on the day before.
func test_a_changed_cell_brings_it_on_a_day_of_the_engine() -> void:
	data.balance["event_base_chance"] = 1.0
	for when: String in [HappeningRule._MONTH_END, HappeningRule._TWICE, HappeningRule._ANY_DAY]:
		var one := s.copy()
		one.day = 15
		__may_come("chance_event", when)
		assert_not_null(TickEngine.new(data).resolve_day(one))
		assert_eq(one.court.pending_event != null, when != HappeningRule._MONTH_END, when)


## All its draws together bring a month an event with `event_base_chance`: a draw brings one just when the dice lie below
## the share that adds up to it. How many come over whole reigns: tests/simulation/test_pool_months.gd.
func test_the_draws_of_a_month_add_up_to_its_chance() -> void:
	data.balance["event_base_chance"] = 0.2
	for when: String in HappeningRule._EVERY:
		__may_come("chance_event", when)
		var draws := range(1, Calendar.DAYS_PER_TICK + 1).filter(data.happenings["chance_event"]._comes_on).size()
		var one := s.copy()
		var came := 0
		for i in 25 * draws:
			one.rng = Rng.new(i)
			var dice := Rng.new(i).randf()
			events.draw_in(one)
			var drawn := one.court.pending_event != null
			if drawn != (1.0 - pow(1.0 - dice, draws) < 0.2):
				fail_test("%s: dice %f, an event %s" % [when, dice, drawn])
			if drawn:
				came += 1
				one = s.copy()
		assert_gt(came, 0, when)


## Whole reigns of the story: one a month at the most, and none on the days of a month whose turn opened an event.
func test_a_month_has_one_event_and_none_beside_a_scene() -> void:
	var plain := SuiteData.repo()   # as before_each has it: its campaign is built already
	var came := 0
	for when: String in [HappeningRule._TWICE, HappeningRule._ANY_DAY]:
		var reign := SuiteData.campaign(plain, 42)
		__may_come("chance_event", when)
		for month in PoolMonths.of_a_reign(data, reign):
			assert_lte(month.at_the_turn + month.on_the_days, 1, when)
			assert_true(month.on_the_days == 0 or not month.opened_by_the_turn, when)
			came += month.on_the_days
	assert_gt(came, 0, "the days brought some")


func test_no_event_is_drawn_while_one_waits() -> void:
	data.balance["event_base_chance"] = 1.0
	s.court.open_event(PendingEvent._of("ev_test"))
	var dice := s.rng.to_dict()
	events.draw_in(s)
	assert_eq([PendingEvent.id_of(s.court.pending_event), s.rng.to_dict()], ["ev_test", dice])


func test_a_tie_comes_on_a_day_and_one_a_month() -> void:
	for pair: Array in [[MARSHAL, CHANCELLOR], [STEWARD, CHANCELLOR]]:
		for i in 9:
			for who: String in pair:
				var delta := 3 if who == CHANCELLOR else -3
				Character.edit_of(s, who).change_opinion(delta, Msg.make(OpinionDrift.REASON, {"label": "the salt duty %s" % pair[0],
					"stance": "approves" if delta > 0 else "opposes", "axis": "militarism"}), s.tick)
	var formed := func() -> int: return s.people.relationships.filter(func(tie: Tie) -> bool:
		return tie.log.any(func(line: Change.Entry) -> bool: return Msg.key_of(line.reason) in CourtTies._REASONS)).size()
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
		var c := Character.edit_of(s, who)
		c.opinion = 35
		c.change_opinion(-45, Msg.make(OpinionDrift.REASON, {"label": "the levy", "stance": "opposes", "axis": "militarism"}), s.tick)
	__ask("faction_forms")
	assert_true(FactionSystem.stands(s, "war_weary"))
	Character.edit_of(s, STEWARD).opinion = 100
	__ask("faction_ends", 13)
	assert_false(FactionSystem.stands(s, "war_weary"), "its leader has made his peace")


## It goes a stage down as soon as its power is gone, one a month, and nobody's commitment moves by a day.
func test_a_faction_moves_on_a_day_one_stage_a_month() -> void:
	FactionSystem.found(data, s, DUKES, "conspiracy", 1, [])
	var goes := StateRecord._fingerprint_of(s.realm.factions[DUKES].members)
	s.tick += 1
	var rank := func() -> int: return data.faction_stages[s.realm.factions[DUKES].stage].rank
	var was: int = rank.call()
	__ask("faction_moves")
	assert_eq(rank.call(), was - 1)
	__ask("faction_moves", 13)
	assert_eq(rank.call(), was - 1, "no more this month")
	assert_eq(StateRecord._fingerprint_of(s.realm.factions[DUKES].members), goes)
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
	for happening in CourtHappenings._ORDER:
		__may_come(happening, HappeningRule._ANY_DAY)
	var twin := SuiteData.reloaded(s)
	for i in 8:
		for one: GameState in [s, twin]:
			assert_not_null(TickEngine.new(data).resolve_day(one))
			one.court.close_event()
		assert_eq(SaveLoad._state_hash(twin), SaveLoad._state_hash(s), "day %d" % s.day)
