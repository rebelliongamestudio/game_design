extends GutTest
## The letters of a town that changes realm (TownLetters): who is written to, what stops him, and that every line reads.

const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository
var s: GameState
var ours: String
var raider: String


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 7)
	s.post.missives.clear()
	ours = repo.resolve_realm("player_realm")
	raider = repo.resolve_realm("raider_realm")


func __told(event: Dictionary) -> Missive:
	TownLetters.route(repo, s, SiegeNews.of_rows([event]))
	return s.post.missives[-1] if not s.post.missives.is_empty() else null


func __text(letter: Missive) -> String:
	var said := " ".join(letter.facts.map(func(f: Missive.Fact) -> String: return Words.text(NameAnswers.of(repo, s), f.told())))
	assert_false(said.contains("{") or said.contains("letter."), said)
	return Words.text(NameAnswers.of(repo, s), letter.title) + ". " + said


func __passed(from: String, to: String) -> Dictionary:
	return {"kind": SiegeNews.PASSED, "town": "maldock_2", "from": from, "to": to, "into": "maldock", "manors": 2}


func test_a_town_lost_for_good_stops_the_king_and_one_won_does_not() -> void:
	var lost := __told(__passed(ours, raider))
	assert_true(MissiveBoard.opens_itself(lost))
	assert_string_contains(__text(lost), repo.realm_label(raider))
	var won := __told(__passed(raider, ours))
	assert_false(MissiveBoard.opens_itself(won))
	assert_string_contains(__text(won), repo.province_label("maldock"))


func test_he_is_warned_of_his_own_towns_alone() -> void:
	s.occupations["maldock_2"] = Occupation.make("maldock_2", raider, ours, "", "", "a test", s.absolute_day(), {})
	assert_null(__told({"kind": SiegeNews.NEAR, "town": "maldock_2", "from": raider}))
	var letter := __told({"kind": SiegeNews.NEAR, "town": "maldock_2", "from": ours})
	assert_true(MissiveBoard.opens_itself(letter))
	assert_string_contains(__text(letter), "Maldock")


func test_a_town_no_land_of_his_reaches_is_told_so() -> void:
	s.occupations["castleton"] = Occupation.make("castleton", raider, ours, "", "", "a test", s.absolute_day(), {})
	assert_string_contains(__text(__told({"kind": SiegeNews.NEAR, "town": "castleton", "from": ours})), "the land between")


func test_the_letter_of_the_fall_names_the_term_but_for_the_rebels() -> void:
	s.occupations["maldock_2"] = Occupation.make("maldock_2", raider, ours, "", "", "a test", s.absolute_day(), {})
	assert_string_contains(Words.text(NameAnswers.of(repo, s), TownLetters.term(repo, s, "maldock_2")), "180 days")
	s.revolt = Revolt.of("", raider, 1, [] as Array[String], "maldock_2")
	assert_true(Msg.is_ok(TownLetters.term(repo, s, "maldock_2")))
