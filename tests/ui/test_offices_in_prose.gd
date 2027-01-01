extends GutTest
## Prose that names an office (CouncilSeats.spoken_of): a scene or an outcome line that can play once the
## Marshal's, the Steward's or the Spymaster's seat may be somebody else's or nobody's reads true of both,
## in every language (COUNCIL_SYSTEM.md, "Filling a seat").

const SuiteData := preload("res://tests/suite_data.gd")

## The scenes after the council that follows the second wave (W-04), and the two war beats and the pool,
## which come when they come.
const LATE := "^(c0_2[34]|c0_3|c0_40|war_01|war_05|ev_)"
## What plays only while the office, or the very person, is there: event -> the offices it may name outright.
const SEATED: Dictionary[String, Array] = {"c0_31q": ["Spymaster"], "c0_32": ["Spymaster"], "c0_32g": ["Spymaster"],
	"c0_32c": ["Spymaster"], "c0_32cg": ["Spymaster"], "c0_34m": ["Marshal"], "c0_34q": ["Steward"],
	"ev_02": ["Steward"], "ev_04": ["Marshal"], "ev_17": ["Marshal"]}
## Outcome lines that name an office rightly: its accounts are there whoever keeps them, and the last answer
## is offered only while there is a Marshal.
const RIGHT: Array[String] = ["event_war_05_keep", "event_war_01_blame"]
const OFFICES: Array[String] = ["Marshal", "Steward", "Spymaster"]
const LANGUAGES: Array[String] = ["en", "zh"]

var data: DataRepository
var state: GameState


func before_each() -> void:
	data = SuiteData.repo()
	state = SuiteData.campaign(data, 7)


func after_each() -> void:
	TranslationServer.set_locale("en")


func __empty(seats: Array[String]) -> void:
	for seat in seats:
		EventEffects.apply("leave_court:%s:gone" % state.people.council[seat], state, data)


func __scene(event_id: String) -> String:
	var event := PendingEvent.new()
	event.event_id = event_id
	return Words.text(NameAnswers._of(data, state), Voicer.scene(event, SuiteData.kernel(data, state)))


func __outcome(key: String) -> String:
	return Words.text(NameAnswers._of(data, state), TemplateVoicer.line(data, key, [], 25, CouncilSeats.spoken_of(state)))


func __late_scenes() -> Array:
	var late := RegEx.create_from_string(LATE)
	return data.event_scenes.keys().filter(func(id: String) -> bool: return late.search(id) != null)


## The outcome lines of the late events, by key: [its event, its words].
func __late_outcomes() -> Dictionary[String, Array]:
	var out: Dictionary[String, Array] = {}
	var late := RegEx.create_from_string(LATE)
	for row: EventChoice in data.chapter_event_choices + data.event_choices:
		var key := "event_%s_%s" % [row.event_id, row.choice_id]
		if late.search(row.event_id) != null:
			out[key] = [row.event_id, TemplateVoicer.line(data, key, [], 25, {})]
	return out


func test_a_scene_names_who_does_the_work() -> void:
	assert_string_contains(__scene("c0_24"), "you anything. The Marshal wants")
	assert_string_contains(__scene("c0_40j"), "The Steward has brought up")
	assert_string_contains(__outcome("event_c0_34k_sign"), "and the Steward sands them")
	__empty(["marshal", "steward"])
	assert_string_contains(__scene("c0_24"), "you anything. The Marshal's clerk wants")
	assert_string_contains(__outcome("event_c0_34k_sign"), "and the Steward's clerk sands them")
	CouncilSeats.put(state, "steward", "char_guildmaster_tessa")
	assert_string_contains(__scene("c0_37"), "The Steward has noticed")
	assert_string_contains(__scene("c0_40j"), "The Steward's clerk has brought up", "Tessa was not there three years ago")
	TranslationServer.set_locale("zh")
	assert_string_contains(__scene("c0_24"), "元帅的书记官要先把这一点说清楚")


func test_no_placeholder_is_left_open_whoever_sits() -> void:
	for empty: Array[String] in [[] as Array[String], ["marshal", "steward", "spymaster"] as Array[String]]:
		state = SuiteData.campaign(data, 7)
		__empty(empty)
		for locale in LANGUAGES:
			TranslationServer.set_locale(locale)
			var left: Array[String] = []
			for id: String in __late_scenes():
				if __scene(id).contains("{"):
					left.append(id)
			for key: String in __late_outcomes():
				if __outcome(key).contains("{"):
					left.append(key)
			assert_eq(left, [] as Array[String], locale)


## A new line that names an office asks for its placeholder, or belongs in SEATED with the condition that
## makes it true.
func test_no_late_line_names_an_office_outright() -> void:
	var wrong: Array[String] = []
	for id: String in __late_scenes():
		wrong.append_array(__named(id, String(data.event_scenes[id]), id))
	var outcomes := __late_outcomes()
	for key: String in outcomes:
		if not key in RIGHT:
			TranslationServer.set_locale("en")
			wrong.append_array(__named(outcomes[key][0], Words.text(NameAnswers._of(data, state), outcomes[key][1]), key))
	assert_eq(wrong, [] as Array[String])


func __named(event_id: String, words: String, where: String) -> Array[String]:
	var out: Array[String] = []
	for office in OFFICES:
		if words.contains(office) and not office in SEATED.get(event_id, []):
			out.append("%s: the %s" % [where, office])
	return out
