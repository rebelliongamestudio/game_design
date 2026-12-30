extends GutTest
## C0-32S (docs/design/PROLOGUE_ACTS.md §5.1): the sign of the rising that the king is given, when it comes
## and what his answers do.

const SuiteData := preload("res://tests/suite_data.gd")

const PARTY := "half_brother"
const DUKE := "char_duke_tomas"
const MEMBERS: Array[String] = ["char_lady_corina", "char_lord_edgar"]
const SCENE := "c0_32s"

var data: DataRepository
var s: GameState


func before_all() -> void:
	data = SuiteData.repo()


## The Duke's party, at obstruction since month 25, and the king has answered for it.
func before_each() -> void:
	s = SuiteData.campaign(data, 7)
	s.court.event_state_to_write().scheduled.clear()
	FactionSystem.found(data, s, PARTY, "obstruction", 60, MEMBERS)
	s.realm.factions[PARTY].heard.merge({"petition": 16, "obstruction": 25})
	Faction.edit_of(s, PARTY).stage_tick = 25
	Character.edit_of(s, DUKE).opinion = -40
	s.court.event_state_to_write().once.append("c0_24")


## What the party brings before the council of `month`.
func __brought(month: int) -> Array:
	var one := s.copy()
	one.tick = month
	FactionCourse.settle_month(data, one)
	return one.court.event_state.scheduled.map(func(beat: EventState.Beat) -> String: return beat.event_id)


func test_it_comes_in_the_months_before_a_forced_rising() -> void:
	for case: Array in [[27, []], [28, [SCENE]], [30, [SCENE]], [31, []]]:
		assert_eq(__brought(case[0]), case[1], "month %d" % case[0])


func test_it_comes_once() -> void:
	Faction.edit_of(s, PARTY).heard["c0_br_horses"] = 28
	assert_eq(__brought(29), [])


func test_it_waits_for_the_obstruction_and_its_answer() -> void:
	s.court.event_state_to_write().once.erase("c0_24")
	assert_eq(__brought(28), [], "the king has not answered C0-24")
	s.court.event_state_to_write().once.append("c0_24w")
	assert_eq(__brought(28), [SCENE], "its text of the war will do")
	Faction.edit_of(s, PARTY).stage = "petition"
	Faction.edit_of(s, PARTY).stage_tick = 28
	assert_eq(__brought(28), [], "a party that only petitions")


func test_a_king_who_knows_of_the_plot_needs_no_sign() -> void:
	for found: String in ["c0_32", "c0_32c", "c0_32q", "c0_32g", "c0_32cg"]:
		s.court.event_state_to_write().once.append(found)
		assert_eq(__brought(28), [], found)
		s.court.event_state_to_write().once.erase(found)


## [answer, gold, whether the party's will falls, whether the regiments are the better for it, whether the Duke is]
func test_what_the_answers_do() -> void:
	for case: Array in [["smiths", -1000, true, false, false], ["ours", -600, false, true, false], ["ask", 0, true, false, true]]:
		var one := s.copy()
		one.tick = 28
		one.metrics["treasury"] = 5000.0
		one.court.event_state_to_write().scheduled = [EventState.Beat.new(SCENE, 28)]
		var events := EventSystem.new(data)
		events.roll(one)
		var trained := ArmyTraining.quality(data, one)
		assert_not_null(events.apply_choice(case[0], one), case[0])
		assert_eq(int(one.metrics["treasury"]) - 5000, case[1], case[0])
		for who in MEMBERS:
			assert_eq(one.realm.factions[PARTY].members[who].commitment < s.realm.factions[PARTY].members[who].commitment, case[2], case[0])
		assert_eq(ArmyTraining.quality(data, one) > trained, case[3], case[0])
		assert_eq(one.people.characters[DUKE].opinion > s.people.characters[DUKE].opinion, case[4], case[0])
