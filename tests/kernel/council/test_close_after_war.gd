extends GutTest
## The chapter's close (C0-40) and the war with the Duke: it waits until the war is over, month 40 at the latest,
## and a king who has lost the crown hears no more of the chapter (PROLOGUE_ACTS.md §5.1).
const SuiteData := preload("res://tests/suite_data.gd")
const PARTY := "half_brother"

var data: DataRepository
var events: EventSystem
var s: GameState


func before_each() -> void:
	data = SuiteData.repo()
	events = EventSystem.new(data)
	s = SuiteData.campaign(data, 7)
	s.court.close_event()
	s.court.event_state_to_write().scheduled = [] as Array[EventState.Beat]
	FactionSystem.found(data, s, PARTY, "petition", 70, ["char_lady_corina", "char_lord_edgar"])
	Faction.edit_of(s, PARTY).stage = "obstruction"
	for heard in ["petition", "obstruction"]:
		Faction.edit_of(s, PARTY).heard[heard] = 20
	s.court.event_state_to_write().flags.append_array(["c0_end_just", "north_acknowledged", "spears_turned"])
	s.metrics.merge({"grain": 0.0, "unrest": 80.0, "peasant_contentment": 20.0}, true)
	s.court.story("spears")._end("spears_turned", 23, Msg.make("ui.close"))
	Revolts._open(data, s, PARTY)
	s.realm.revolt_to_write().day = Calendar.absolute_day(35, 1)   # the realm waits beyond month 40


## The scenes of the councils from month `from` to `to`: month -> what was read, in order. `at`: month -> what
## happens before that month's council. `answers`: scene -> the answer it gets; any other gets its last.
func __play(from: int, to: int, at: Dictionary, answers := {}) -> Dictionary:
	var out := {}
	for month in range(from, to + 1):
		s.tick = month
		if at.has(month):
			(at[month] as Callable).call()
		FactionCourse.settle_month(data, s)
		ChapterArcs.settle_month(data, s)
		var read: Array[String] = []
		if s.court.pending_event == null:
			events.roll(s)
		while s.court.pending_event != null and read.size() < 12:
			var scene := s.court.pending_event.event_id
			read.append(scene)
			assert_not_null(events.apply_choice(answers.get(scene, s.court.pending_event.choices[-1].choice_id), s), scene)
		out[month] = read
	return out


func __end(verdict: String) -> Callable:
	return func() -> void: Revolts._end(data, s, verdict, Msg.make("faction.reason.stronger"))


## What the councils read of the close's pages, and in which month: {} where it never came.
static func __closed(read: Dictionary) -> Dictionary:
	var out := {}
	for month: int in read:
		var pages: Array = (read[month] as Array).filter(func(id: String) -> bool: return id.begins_with("c0_40"))
		if not pages.is_empty():
			out[month] = pages
	return out


## `scene` is the chapter's last, in the council of `month`.
func __ends_with(read: Dictionary, month: int, scene: String) -> void:
	assert_eq((read[month] as Array)[-1], scene, "it is the last scene of its council, month %d" % month)
	assert_eq(__closed(read), {}, "no close, month %d" % month)
	for later in range(month + 1, 43):
		assert_eq((read[later] as Array).filter(func(id: String) -> bool: return id.begins_with("c0_")), [],
			"lost for month %d, read in month %d" % [month, later])


## The war lost before, in and after the month that ends every story of a reign without one.
func test_nothing_of_the_chapter_follows_a_deposition() -> void:
	for month: int in [35, 36, 37, 39, 40]:
		before_each()
		__ends_with(__play(34, 42, {month: __end(Revolt.LOST)}), month, "c0_35")


## The king who wakes at Ashvale and signs has lost the crown in the council of the rising.
func test_nor_does_anything_follow_the_king_who_signs() -> void:
	Faction.edit_of(s, PARTY).heard["open_revolt"] = 33
	s.court.event_state_to_write()._schedule("c0_34", 33)
	__ends_with(__play(33, 42, {}, {"c0_34": "pen"}), 33, "c0_35s")


## The council that hears of the victory judges the Duke and those who went with him; the roll is read in the next.
## A victory heard of in month 41 has no council after it before the chapter's last.
func test_the_close_comes_the_month_after_the_victory() -> void:
	for month: int in [35, 36, 37, 38, 39, 40, 41]:
		before_each()
		var read := __play(month, 42, {month: __end(Revolt.WON)})
		assert_has(read[month], "c0_34v")
		var pages := __closed(read)
		var told := mini(month + 1, 41)
		assert_eq(pages.keys(), [told], "won in month %d" % month)
		assert_has(pages.get(told, []), "c0_40tv")
		assert_eq((pages.get(told, [""]) as Array)[-1], "c0_40np" if told == 36 else "c0_40npw")


## The Duke comes under a white cloth, and everybody goes home or he is given half. The terms are made in the
## council itself, so the close comes in the next; in month 40 it lies before the same council already, and
## tells of the terms all the same.
func test_the_close_comes_with_the_terms() -> void:
	var rites := func() -> void:
		for law: String in ["truce_days", "envoys"]:
			LawDecrees.impose(data, s, law, "on")
	for answer: String in ["home", "half"]:
		for month: int in [36, 38, 40]:
			before_each()
			var read := __play(34, 42, {month: rites}, {"c0_34t": answer})
			assert_has(read[month], "c0_34t")
			var pages := __closed(read)
			var told := mini(month + 1, 40)
			assert_eq(pages.keys(), [told], "terms in month %d, %s" % [month, answer])
			assert_has(pages.get(told, []), "c0_40tp" if answer == "home" else "c0_40tg")


func test_a_war_without_end_closes_in_month_40() -> void:
	var pages := __closed(__play(34, 42, {}))
	assert_eq(pages.keys(), [40])
	assert_has(pages[40], "c0_40to")
	assert_eq((pages[40] as Array)[-1], "c0_40npw")


func test_a_reign_without_a_war_closes_in_month_36() -> void:
	s.realm.revolt = null
	s.realm.factions.erase(PARTY)
	var pages := __closed(__play(34, 42, {}))
	assert_eq(pages.keys(), [36])
	assert_eq((pages[36] as Array)[-1], "c0_40np")
