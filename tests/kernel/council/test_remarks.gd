extends GutTest
## Remarks: when a councillor lets fall a word about something the king once did, and who
## (COUNCIL_SYSTEM.md, "Deeds remembered").

const SuiteData := preload("res://tests/suite_data.gd")
const TestDeeds := preload("res://tests/kernel/council/test_deeds.gd")

const DONE := 4
const ALL: Array[String] = ["chancellor", "marshal", "steward", "spymaster", "chaplain"]

var data: DataRepository
var s: GameState


func before_all() -> void:
	data = SuiteData.repo()


func before_each() -> void:
	s = SuiteData.campaign(data, 7)
	s.tick = DONE


func after_each() -> void:
	TranslationServer.set_locale("en")


## The month `tick` closes with a matter for each of `seats`; what is said then, null for nothing.
func __month(tick: int, seats: Array[String] = ALL) -> Change.Entry:
	s.tick = tick
	var report := TickReport.new()
	report.tick = tick
	report.concerns.assign(seats.map(func(seat: String) -> Concern: return Concern.new(seat)))
	Remarks.settle_month(data, s, report)
	s.court.hear([], true)   # the king hears them all
	return s.court.remarks.back() if not s.court.remarks.is_empty() and s.court.remarks.back().tick == tick else null


func test_a_deed_is_spoken_of_after_half_a_year_and_for_two() -> void:
	TestDeeds.report(s, 1, false, 410)
	for months: int in [0, 5, 25]:
		assert_null(__month(DONE + months), "%d months on" % months)
	for months: int in [6, 24]:
		s.court = CourtData.new()
		assert_not_null(__month(DONE + months), "%d months on" % months)


func test_the_words_name_the_place_and_the_dead() -> void:
	TestDeeds.report(s, 1, false, 410)
	var said := __month(10)
	assert_eq(said.source, String(s.people.council["marshal"]))
	assert_eq(said.reason, Remarks.of(data, s, 10, said.source))
	var words := Words.text(NameAnswers._of(data, s), said.reason)
	assert_string_contains(words, TestDeeds.FIELD)
	assert_string_contains(words, "410")


func test_the_court_rests_three_months_between_two_words() -> void:
	TestDeeds.report(s, 1, false, 410)
	TestDeeds.report(s, 2, true, 300)
	assert_not_null(__month(10))
	assert_null(__month(11))
	assert_null(__month(12))
	assert_not_null(__month(13))


func test_a_deed_is_spoken_of_twice_by_two_people() -> void:
	TestDeeds.report(s, 1, false, 410)
	var first := __month(10)
	var second := __month(13)
	assert_ne(first.source, second.source)
	assert_null(__month(16))


## One man in two chairs would be the same person speaking.
func test_the_same_person_does_not_speak_of_it_again() -> void:
	TestDeeds.report(s, 1, false, 410)
	assert_not_null(__month(10, ["marshal"]))
	assert_null(__month(13, ["marshal"]))


func test_only_one_who_has_a_matter_speaks() -> void:
	TestDeeds.report(s, 1, false, 410)
	assert_null(__month(10, []))
	assert_null(__month(10, ["chaplain"]), "he has no line about a battle")
	assert_eq(__month(10, ["steward"]).source, String(s.people.council["steward"]))


## The standing menu is no matter: the minister does not speak for it.
func test_a_standing_order_is_no_matter() -> void:
	TestDeeds.report(s, 1, false, 410)
	s.tick = 10
	var report := TickReport.new()
	report.suggestions = [Suggestion.new("marshal", null, "", "", Suggestion.STANDING)]
	Remarks.settle_month(data, s, report)
	assert_eq(s.court.remarks.size(), 0)
	report.suggestions = [Suggestion.new("marshal")]
	Remarks.settle_month(data, s, report)
	assert_eq(s.court.remarks.size(), 1)


## Four lost battles, four lines about one: then nobody has anything new to say of a fifth.
func test_no_line_is_said_twice() -> void:
	for id in 6:
		TestDeeds.report(s, id, false, 400 + id)
	var keys := {}
	for month in range(10, 28, 3):
		var said := __month(month)
		if said != null:
			assert_false(keys.has(Msg.key_of(said.reason)))
			keys[Msg.key_of(said.reason)] = true
	assert_eq(keys.size(), 4)


## Two people one after the other on the same battle would sound like an echo.
func test_the_largest_deed_first_and_each_once_before_any_twice() -> void:
	TestDeeds.report(s, 1, false, 100)
	TestDeeds.report(s, 2, false, 410)
	assert_eq(__month(10).about, "battle:2")
	assert_eq(__month(13).about, "battle:1")
	assert_eq(__month(16).about, "battle:2")


func test_who_sits_in_the_exiles_chair_speaks_of_their_work() -> void:
	Deeds.note(s, Deeds.EXILED, "char_aymer", "chancellor")
	Character.edit_of(s, "char_aymer").flags.append(Character.LEFT_COURT)
	assert_null(__month(10, ["steward"]))
	var said := __month(10, ["chancellor"])
	assert_string_contains(Msg.key_of(said.reason), "deed_exiled_own_seat")
	assert_eq(said.source, String(s.people.council["chancellor"]))


func test_the_same_save_says_the_same() -> void:
	TestDeeds.report(s, 1, false, 410)
	TestDeeds.report(s, 2, true, 80, 200)
	var twin := SuiteData.reloaded(s)
	for month in range(10, 20):
		__month(month)
	var one := StateRecord.save_list(s.court.remarks)
	s = twin
	for month in range(10, 20):
		__month(month)
	assert_eq(StateRecord.save_list(s.court.remarks), one)
	assert_gt(one.size(), 2)


## Every line is about a deed there is, said by a seat there is, and leaves no placeholder open.
func test_every_line_fills_in_both_languages() -> void:
	var params := {Deeds._BATTLE_LOST: {"place": "Ford", "dead": "410"}, Deeds._BATTLE_WON: {"place": "Ford", "dead": "30"},
		Deeds._LAND_LOST: {"place": "Ford"}, Deeds._LAND_GAINED: {"place": "Ford"},
		Deeds.IMPRISONED: {"character": "char_aymer"}, Deeds.EXILED: {"character": "char_aymer"}, "wax_stopped": {}}
	var spoken := {}
	for row: TemplateLine in data.templates:
		if not row.key.begins_with("deed_"):
			continue
		var kind := ""
		for one: String in params:
			if row.key.begins_with(Deeds._LINE % one):
				kind = one
		assert_ne(kind, "", row.key)
		var by := row.key.trim_prefix(Deeds._LINE % kind)
		assert_true(data.seats.has(by) or by == "own_seat", row.key)
		spoken[kind] = true
		var key := Msg.key_of(row.spoken())
		var said := {}
		for locale: String in ["en", "zh"]:
			TranslationServer.set_locale(locale)
			said[locale] = Words.text(NameAnswers._of(data, s), Msg.make(key, params[kind]))
			assert_false(String(said[locale]).contains("{"), said[locale])
		assert_ne(said["en"], said["zh"], "worded in Chinese")
	assert_eq(spoken.size(), params.size(), "every kind of deed has a line")


## A line the king did not hear was not said: it comes again, and nobody has to rest from it.
func test_a_remark_nobody_heard_is_not_used_up() -> void:
	TestDeeds.report(s, 1, false, 410)
	var first := __month(10, ["marshal"])
	s.court.hear_anew()
	s.court.hear(["char_steward"])
	var again := __month(11, ["marshal"])
	assert_eq(s.court.remarks.size(), 1)
	assert_eq(again.reason, first.reason)
	s.court.hear_anew()
	s.court.hear([again.source])
	assert_null(__month(12, ["marshal"]), "heard, so the court rests")
	assert_eq(s.court.remarks.size(), 1)


## The month began with a word about a prisoner, and the king opens the cell before he hears it.
func test_a_remark_that_is_true_no_longer_is_not_made() -> void:
	CrownOrders.of(data, s, ActionRequest.make(Punishments.ORDER, {"mode": Punishments.IMPRISON}, TestDeeds.ANSEL)).carry_out()
	var said := __month(10, ["spymaster"])
	assert_eq(Remarks.of(data, s, 10, said.source), said.reason)
	CrownOrders.of(data, s, ActionRequest.make(Punishments.FREE, {}, TestDeeds.ANSEL)).carry_out()
	assert_eq(Remarks.of(data, s, 10, said.source), "")
