extends GutTest
## The scenes of the open revolt and the deposition (PROLOGUE_ACTS.md §5.1, C0-34 and C0-35): when the
## Duke's party takes up arms by itself, which text opens for which king, what each answer does to the war,
## and how the war's end comes before the council. Each council is answered as the game answers it.

const SuiteData := preload("res://tests/suite_data.gd")
const StateRules := preload("res://tools/state_rules.gd")

const PARTY := "half_brother"
const DUKE := "char_duke_tomas"
const CORINA := "char_lady_corina"
const EDGAR := "char_lord_edgar"
const QUEEN := "char_queen"
const BRANDT := "char_marshal"
const HALE := "char_captain_hale"
const NORA := "char_princess"
const AYMER := "char_aymer"
const FORCED := 33
## The beats before the revolt that a party in arms has long had answered, or never brings again.
const EARLIER: Array[String] = ["petition", "obstruction"]

var data: DataRepository
var events: EventSystem
var s: GameState


func before_all() -> void:
	data = SuiteData.repo()
	events = EventSystem.new(data)


func before_each() -> void:
	s = SuiteData.campaign(data, 7)
	s.metrics["peasant_contentment"] = 50.0
	s.tick = FORCED - 1
	__clear()


## Nothing waits before the council or is to come before it.
func __clear() -> void:
	s.court.close_event()
	s.court.event_state_to_write().scheduled = [] as Array[EventState.Beat]


## The party at `stage`, reached a step at a time, with `members` at 70.
func __party(stage: String, members: Array = [CORINA, EDGAR]) -> Faction:
	FactionSystem.found(data, s, PARTY, "petition", 70, members)
	var f := Faction.edit_of(s, PARTY)
	for next: String in ["obstruction", "conspiracy"]:
		if f.stage == stage:
			break
		FactionSystem.log_line(s, f, "stage", "", 1, Msg.make("faction.reason.stronger"))
		f.log[-1].tick = s.tick - 5
		f.stage = next
	f.stage_tick = s.tick
	for heard in EARLIER:
		f.heard[heard] = s.tick - 5
	return f


## The next month of the party and its council: the scene that opens, "" for none.
func __month() -> String:
	s.tick += 1
	FactionCourse.settle_month(data, s)
	return __council()


func __council() -> String:
	if s.court.pending_event == null:
		events.roll(s)
	var id := PendingEvent.id_of(s.court.pending_event)
	return id if id.begins_with("c0_3") else ""


## Answers the scene before the council; the one that opens behind it.
func __answer(choice: String) -> String:
	assert_not_null(events.apply_choice(choice, s), choice)
	assert_eq(StateRules.broken(data, s, false), [] as Array[String])
	var id := PendingEvent.id_of(s.court.pending_event)
	return id if id.begins_with("c0_3") else ""


func __rise(members: Array = [CORINA, EDGAR], stage := "conspiracy") -> String:
	__party(stage, members)
	return __month()


## The war is over so, and the month after it brings its council.
func __over(verdict: String) -> String:
	__clear()
	Revolts._end(data, s, verdict, Msg.make("faction.reason.stronger"))
	return __month()


func __has(flag: String) -> bool:
	return flag in s.court.event_state.flags


func __raise(flags: Array) -> void:
	for flag: String in flags:
		s.court.event_state_to_write()._raise_flag(flag)


func test_the_party_rises_by_month_33_from_obstruction_on() -> void:
	for stage: String in ["petition", "obstruction", "conspiracy"]:
		before_each()
		s.tick = FORCED - 2
		__party(stage).stage_tick = s.tick
		__month()
		assert_null(s.realm.revolt, stage + ", a month too early")
		__clear()
		Faction.edit_of(s, PARTY).stage = stage
		__month()
		assert_eq(s.realm.revolt != null, stage != "petition", stage)


## The story forces a party that the king has been warned of for three months, and none after month 35.
func test_the_forced_rising_waits_for_the_warning() -> void:
	for case: Array in [["obstruction", 30, 33], ["obstruction", 31, 34], ["obstruction", 32, 35], ["obstruction", 33, 0],
			["conspiracy", 30, 33], ["conspiracy", 32, 35]]:
		assert_eq(__rises_in(case[0], case[1]), case[2], str(case))


## A party that has fallen back from a conspiracy still obstructs: its months count from the first of them.
func test_a_conspiracy_given_up_does_not_begin_the_warning_again() -> void:
	s.tick = FORCED - 1
	var f := __party("conspiracy")
	FactionSystem.log_line(s, f, "stage", "", -1, Msg.make("faction.reason.weaker"))
	f.stage = "obstruction"
	f.stage_tick = s.tick
	__month()
	assert_not_null(s.realm.revolt)


## The month in which a party of too little power, at `stage` since it came to obstruction in month `since`,
## is made to rise; 0 where it is not by month 38.
func __rises_in(stage: String, since: int) -> int:
	before_each()
	s.tick = since
	var f := __party(stage)
	for line in f.log:
		line.tick = since
	for month in range(FORCED, 39):
		var one := s.copy()
		one.tick = month
		Faction.edit_of(one, PARTY).stage_tick = month - 1 if stage == "conspiracy" else since
		FactionCourse.settle_month(data, one)
		if one.realm.revolt != null:
			return month
	return 0


## The king who has won hears of it from the letter of the war's end and from the scene, and no letter tells him that a
## beaten party obstructs him.
func test_a_beaten_party_moves_no_stage_before_its_scene() -> void:
	__rise()
	__clear()
	for who: String in s.realm.factions[PARTY].members:
		Faction.edit_of(s, PARTY).members[who].commitment = 30
	Revolts._end(data, s, Revolt.WON, Msg.make("faction.reason.stronger"))
	var letters := s.post.missives.size()
	assert_eq(__month(), "c0_34v")
	assert_eq([s.realm.factions[PARTY].stage, s.post.missives.size()], ["open_revolt", letters])


func test_a_party_without_land_never_rises() -> void:
	__party("conspiracy", [])
	for who: String in s.people.characters:   # nobody is drawn into it either
		if who != DUKE:
			Character.edit_of(s, who).opinion = 100
	__month()
	assert_null(s.realm.revolt)
	assert_ne(s.realm.factions[PARTY].stage, "open_revolt")


func test_a_party_rises_once() -> void:
	__rise()
	__over(Revolt.WON)
	s.court.close_event()
	Faction.edit_of(s, PARTY).stage = "conspiracy"
	var day := s.realm.revolt.day
	__month()
	assert_eq([s.realm.revolt.day, s.realm.revolt.is_open()], [day, false])


func test_each_king_wakes_to_his_own_opening() -> void:
	assert_eq(__rise(), "c0_34", "he was at court, and nobody had found it out")
	before_each()
	s.court.event_state_to_write().flags.append("spears_rode")
	assert_eq(__rise(), "c0_34a", "he had ridden to his army")
	before_each()
	__raise(["conspiracy_named"])
	assert_eq(__rise(), "c0_34k", "he had named it")
	before_each()
	assert_eq(__rise([CORINA, EDGAR], "obstruction"), "c0_34o", "there never was a plot")
	before_each()
	Character.edit_of(s, CORINA).opinion = 100
	assert_eq(__rise([EDGAR]), "c0_34o", "Lady Corina warmed no cup")
	before_each()
	s.court.event_state_to_write().once.append("c0_32")
	assert_eq(__rise(), "c0_34o", "he had been told of it")


func test_the_king_who_signs_loses_the_crown() -> void:
	__rise()
	assert_eq(__answer("pen"), "c0_35s")
	__answer("cloak")
	assert_eq(s.realm.factions[PARTY].stage, "deposition")
	s.court.close_event()
	assert_eq(__month(), "", "he is deposed once")


func test_the_king_who_walks_out_gives_them_three_days() -> void:
	__rise()
	var day := s.realm.revolt.day
	assert_eq(__answer("door"), "c0_34m")
	assert_eq(s.realm.revolt.day, day - 3)


func test_the_duke_lets_go_only_a_brother_he_thinks_well_of() -> void:
	Character.edit_of(s, DUKE).opinion = 9
	__rise()
	assert_false(s.court.pending_event.offers("ask"))
	before_each()
	Character.edit_of(s, DUKE).opinion = 10
	__rise()
	assert_true(s.court.pending_event.offers("ask"))


func test_the_marshal_offers_his_baton_and_hale_can_take_it() -> void:
	__rise([CORINA, EDGAR], "obstruction")
	assert_eq(__answer("look"), "c0_34m")
	assert_eq(__answer("hale"), "c0_34n", "nobody else has gone, and Nora is at court")
	assert_eq(String(s.people.council["marshal"]), HALE)
	assert_eq([(s.people.characters[HALE] as Character).seat, (s.people.characters[BRANDT] as Character).seat], ["marshal", ""])
	assert_eq(__answer("stay"), "")


## The Queen's list has a second text where her cousin does not sit in the Steward's seat, whoever does.
func test_the_queens_list_without_her_cousin() -> void:
	__party("obstruction", [CORINA, EDGAR, QUEEN])
	EventEffects.apply("leave_court:char_steward:gone", s, data)
	__raise([])
	assert_eq(__month(), "c0_34o")
	assert_eq(__answer("look"), "c0_34m")
	assert_eq(__answer("keep"), "c0_34qc")
	assert_eq(__answer("seal"), "c0_34n")
	assert_eq(__offered("c0_34n"), ["van", "stay", "king"])
	CouncilSeats.put(s, "marshal", NORA)
	assert_eq(__offered("c0_34n"), ["van_baton", "stay", "king"], "she takes it from nobody")


## The answers whose own condition holds.
func __offered(event_id: String) -> Array:
	return data.chapter_event_choices.filter(func(c: EventChoice) -> bool:
		return c.event_id == event_id and (c.requires == "" or TriggerDsl.evaluate(c.requires, s, data))) \
		.map(func(c: EventChoice) -> String: return c.choice_id)


## W-01 has a Marshal to blame, or the king himself.
func test_a_lost_town_without_a_marshal() -> void:
	assert_eq(__offered("war_01"), ["rally", "blame"])
	EventEffects.apply("leave_court:char_marshal:gone", s, data)
	assert_eq(__offered("war_01"), ["rally", "own"])


func test_everybody_who_went_has_a_scene_behind_the_opening() -> void:
	__party("obstruction", [CORINA, EDGAR, BRANDT, QUEEN])
	CouncilSeats._go_over(s, NORA)
	FactionSystem.join(s, PARTY, NORA, 70, Msg.make("faction.reason.stronger"))
	__raise(["nora_defected"])
	assert_eq(__month(), "c0_34o")
	assert_eq(__answer("look"), "c0_34b")
	assert_false(s.people.council.has("marshal"))
	assert_eq(__answer("leave"), "c0_34q")
	assert_false(s.people.council.has("marshal"), "the baton stays on the table")
	assert_eq(__answer("ask"), "c0_34d")
	assert_eq(__answer("send"), "")


## A month after the rising, with the opening's council behind them.
func __a_month_in(members: Array, held: bool) -> String:
	Character.edit_of(s, AYMER).hold(held)
	__rise(members, "obstruction")
	__clear()
	return __month()


func test_the_son_is_sent_for_by_the_house_that_can_be_spared() -> void:
	assert_eq(__a_month_in([CORINA, EDGAR], true), "c0_34s")
	__answer("horse")
	assert_eq(s.realm.revolt.houses, ["Ashvale"] as Array[String])
	assert_false((s.people.characters[AYMER] as Character).is_held())
	before_each()
	assert_eq(__a_month_in([CORINA, QUEEN], true), "c0_34sh")
	__answer("horse")
	assert_eq(s.realm.revolt.houses.size(), 1)
	before_each()
	assert_eq(__a_month_in([CORINA], true), "c0_34sg")
	__answer("cloak")
	assert_true((s.people.characters[AYMER] as Character).is_held())
	before_each()
	assert_eq(__a_month_in([CORINA, EDGAR], false), "")


func __decree_the_rites() -> void:
	for law: String in ["truce_days", "envoys"]:
		LawDecrees.impose(data, s, law, "on")


func test_he_comes_under_a_white_cloth_where_the_law_protects_him() -> void:
	__decree_the_rites()
	assert_eq(__a_month_in([CORINA, EDGAR], true), "c0_34s", "his son comes first")
	__answer("cloak")
	assert_eq(__month(), "c0_34ta")
	__answer("home")
	assert_eq([s.realm.revolt.verdict, FactionSystem.stands(s, PARTY), (s.people.characters[AYMER] as Character).is_held()],
		[Revolt.TERMS, false, false])
	ChapterArcs.settle_month(data, s)
	assert_eq(ChapterArcs.outcome_of(s, PARTY), "marginalized")


func test_half_of_the_crown_brings_him_back_to_court() -> void:
	__decree_the_rites()
	assert_eq(__a_month_in([CORINA, EDGAR], false), "c0_34t")
	__answer("half")
	assert_true(FactionSystem.at_court(s, DUKE))
	assert_true(FactionSystem.at_court(s, AYMER))
	ChapterArcs.settle_month(data, s)
	assert_eq(ChapterArcs.outcome_of(s, PARTY), "conceded")


func test_a_son_who_is_held_goes_free_on_terms_and_stays_without_them() -> void:
	for answer: String in ["home", "half", "away"]:
		before_each()
		__decree_the_rites()
		assert_eq(__a_month_in([CORINA, EDGAR], true), "c0_34s")
		__answer("cloak")
		assert_eq(__month(), "c0_34ta")
		__answer(answer)
		assert_eq((s.people.characters[AYMER] as Character).is_held(), answer == "away")
	assert_eq(__month(), "", "he does not bring the table twice")


func test_a_war_won_ends_the_party_whatever_the_answer() -> void:
	for answer: String in ["block", "cell", "border"]:
		for held: bool in [false, true]:
			before_each()
			Character.edit_of(s, AYMER).hold(held)
			__rise()
			assert_eq(__over(Revolt.WON), "c0_34va" if held else "c0_34v")
			__answer(answer)
			assert_false(FactionSystem.stands(s, PARTY))
			assert_false((s.people.characters[AYMER] as Character).is_held())
			assert_eq([MilitaryIndex.is_dead(s, DUKE), (s.people.characters[DUKE] as Character).is_held()], [answer == "block", answer == "cell"])
			assert_eq(ChapterArcs.outcome_of(s, PARTY), "crushed")


## The Queen, Ser Brandt and Nora come back in one council, each in the text of what the king did.
func test_those_who_had_gone_over_come_back() -> void:
	for road: Array in [["c0_34qa", ["queen_column"], "c0_34bm", ["brandt_over"], HALE],
			["c0_34qs", ["queen_signed"], "c0_34bl", ["brandt_over"], ""],
			["c0_34qh", ["queen_sealed"], "c0_34bx", ["brandt_over", "brandt_struck"], HALE]]:
		before_each()
		__party("obstruction", [CORINA, EDGAR, BRANDT, QUEEN])
		CouncilSeats._go_over(s, NORA)
		__month()
		__raise(road[1] + road[3] + ["nora_defected"])
		if road[4] != "":
			CouncilSeats.put(s, "marshal", road[4])
		assert_eq(__over(Revolt.WON), "c0_34v")
		assert_eq(__answer("cell"), road[0])
		assert_true(s.court.pending_event.offers("cost"))
		assert_eq(__answer("stay"), road[2])
		assert_true(FactionSystem.at_court(s, QUEEN))
		assert_eq(__answer("watch"), "c0_34vn")
		assert_eq(String(s.people.council.get("marshal", "")), road[4] if road[4] != "" else BRANDT)
		__answer("answer")
		assert_true((s.people.characters[NORA] as Character).is_held())


func test_after_terms_nobody_answers_for_it() -> void:
	__decree_the_rites()
	__raise(["queen_signed", "brandt_over", "nora_defected"])
	CouncilSeats._go_over(s, NORA)
	assert_eq(__a_month_in([CORINA, EDGAR, BRANDT, QUEEN], false), "c0_34t")
	assert_eq(__answer("home"), "c0_34qs")
	assert_false(s.court.pending_event.offers("cost"))
	assert_eq(__answer("away"), "c0_34bl")
	assert_false(s.court.pending_event.offers("oath"))
	assert_eq(__answer("harrow"), "c0_34vn")
	assert_false(s.court.pending_event.offers("answer"))


func test_the_dead_do_not_come_back() -> void:
	__rise()
	__raise(["brandt_over", "nora_defected"])
	CouncilSeats._go_over(s, NORA)
	for who: String in [BRANDT, NORA]:
		EventEffects.apply("die:%s:a test" % who, s, data)
	assert_eq(__over(Revolt.WON), "c0_34v")
	assert_eq(__answer("cell"), "")


func test_a_war_lost_costs_the_crown() -> void:
	__rise()
	assert_eq(__over(Revolt.LOST), "c0_35")
	__answer("door")
	assert_eq(s.realm.factions[PARTY].stage, "deposition")
	before_each()
	__party("obstruction")
	CouncilSeats._go_over(s, NORA)
	FactionSystem.join(s, PARTY, NORA, 70, Msg.make("faction.reason.stronger"))
	__month()
	assert_eq(__over(Revolt.LOST), "c0_35n")


## The deadlines wait for the king's answer to the end of the war, to month 41 at the latest.
func test_the_deadline_never_calls_a_war_that_is_won_unsettled() -> void:
	s.tick = 34
	__rise()
	Revolts._end(data, s, Revolt.WON, Msg.make("faction.reason.stronger"))
	for month: int in [36, 40, 41]:
		s.tick = month
		ChapterArcs.settle_month(data, s)
		assert_eq(ChapterArcs.outcome_of(s, PARTY), "crushed" if month == 41 else "", "month %d" % month)


## No scene of the party's peace is looked for while it is in arms.
func test_a_party_in_arms_comes_with_no_candle() -> void:
	Character.edit_of(s, DUKE).opinion = 60
	__raise(["nora_told"])
	assert_eq(__a_month_in([CORINA, EDGAR], false), "")
	assert_true(s.realm.revolt.is_open())


## The crown may have no Marshal once the revolt has begun: no later scene needs one.
func test_no_scene_after_the_revolt_needs_a_marshal() -> void:
	for id: String in data.event_scenes_authored:
		if id.begins_with("c0_38") or id.begins_with("c0_40"):
			assert_false(String(data.event_scenes_authored[id]).contains("Marshal"), id)
	for line: TemplateLine in data.templates:
		if line.key.begins_with("event_c0_38") or line.key.begins_with("event_c0_40"):
			assert_false(line.text.contains("Marshal"), line.key)
