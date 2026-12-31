extends GutTest
## The council's warning of a capital that nobody holds while a party that can rise in arms stands in the king's
## way (CapitalGuard; COUNCIL_SYSTEM.md, "Factions"): when it is said, how often, and by whom.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
const PARTY := "half_brother"

var data: DataRepository
var s: GameState
var capital := ""


func before_each() -> void:
	data = SuiteData.repo()
	s = SuiteData.campaign(data, 7)
	s.tick = 25
	s.day = 1
	capital = data.capital_of(data.resolve_realm("player_realm")).code
	FactionSystem.found(data, s, PARTY, "obstruction", 70, ["char_lady_corina", "char_lord_edgar"])
	Faction.edit_of(s, PARTY).told = "obstruction"
	__empty_the_capital()


## Every regiment of the crown's stands at another town.
func __empty_the_capital() -> void:
	var away: String = TownStores.realm_towns(data, s).filter(func(town: String) -> bool: return town != capital)[0]
	for code: String in s.force.regiments.keys():
		Play.place(data, s, code, Play.town_m(data, away), ArmySystem.ORDER_STANDBY)
	assert_eq(SiegeSystem.garrison_fit(data, s, capital), 0)


func __man_the_capital() -> void:
	var code: String = Play.land_regiments(data)[0]
	Play.place(data, s, code, Play.town_m(data, capital), ArmySystem.ORDER_GARRISON)
	assert_gt(SiegeSystem.garrison_fit(data, s, capital), 0)


## A month closes: what the council says in the new one of the capital, a concern each.
func __month(heard := true) -> Array:
	s.court.hear_anew()
	s.court.hear([], heard)
	s.tick += 1
	CapitalGuard.settle_month(data, s)
	return __said()


func __said() -> Array:
	return ConcernScanner._scan(s, data).filter(func(c: Dictionary) -> bool: return c["told"] == "empty_capital")


func test_the_marshal_says_it_once() -> void:
	var first := __month()
	assert_eq(first.size(), 1)
	assert_eq(first[0]["seat"], "marshal")
	assert_eq(__said().size(), 1, "he says the same until the month is out")
	assert_eq(__month(), [], "the king has heard it")
	assert_eq(__month(), [])


func test_its_words_name_the_party_and_the_town() -> void:
	var c: Dictionary = __month()[0]
	var vars: Dictionary = {"faction": data.factions[String(c["faction"])].named()}.merged(c["said"])
	assert_eq(Words.text(NameAnswers.of(data, s), TemplateVoicer.line(data, "concern_empty_capital", [], s.tick, vars)),
		"My lord, there is not a man in %s who can fight. If the Duke's party takes up arms and the capital falls, the crown falls with it. Let us keep a regiment there." % data.burg_label(capital))


func test_unheard_it_is_said_again() -> void:
	assert_eq(__month().size(), 1)
	assert_eq(__month(false).size(), 1, "he heard nobody last month")
	assert_eq(__month(), [])


func test_he_who_was_heard_alone_does_not_repeat_it() -> void:
	assert_eq(__month().size(), 1)
	s.court.hear_anew()
	s.court.hear([s.people.council["marshal"]])
	s.tick += 1
	CapitalGuard.settle_month(data, s)
	assert_eq(__said(), [])


func test_it_is_said_again_when_the_party_has_been_quiet_between() -> void:
	assert_eq(__month().size(), 1)
	Faction.edit_of(s, PARTY).told = "petition"
	assert_eq(__month(), [])
	Faction.edit_of(s, PARTY).told = "obstruction"
	assert_eq(__month().size(), 1)


func test_a_manned_capital_needs_no_word() -> void:
	__man_the_capital()
	assert_eq(__month(), [])
	__empty_the_capital()
	assert_eq(__month().size(), 1, "it was not used up")
	__man_the_capital()
	assert_eq(__said(), [], "a regiment that comes in the month ends it")


func test_only_a_party_the_king_knows_to_be_that_far_and_not_yet_in_arms() -> void:
	for told: String in ["", "grumbling", "petition", "open_revolt"]:
		Faction.edit_of(s, PARTY).told = told
		assert_eq(__month(), [], told)
	Faction.edit_of(s, PARTY).told = "conspiracy"
	assert_eq(__month().size(), 1, "a conspiracy he was told of")


func test_a_party_that_never_rises_is_no_danger_to_it() -> void:
	data.factions[PARTY].stage_cap = data.faction_stages["obstruction"].rank
	assert_eq(__month(), [])


func test_a_capital_besieged_or_lost_is_not_told_as_empty() -> void:
	var siege := Siege.new()
	siege.town = capital
	s.siege.put("siege:1", siege)
	assert_eq(__month(), [])
