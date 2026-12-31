extends GutTest
## KnownStrength: what the crown knows of a unit's strength in a battle. A foe's never tells more
## than the seers' estimate, an own unit's no more than its last report.

const SuiteData = preload("res://tests/suite_data.gd")
const Personnel := preload("res://tests/kernel/personnel_helpers.gd")
const Scenario := preload("res://tests/fixtures/battle_scenario.gd")

var repo: DataRepository
var state: GameState
var foe := ""
var own := ""


func before_each() -> void:
	repo = SuiteData.repo()
	state = Scenario.contact(repo, 10)
	foe = String(state.force.foes.keys()[0])


## The two units in a battle, `men` strong each as they came.
func _battle(men: int) -> Battle:
	own = ""
	for code: String in state.force.regiments:
		if MapCoords.within_m(Units.at_m(repo, state, code), Units.at_m(repo, state, foe), 2000):
			own = code
	for code: String in [own, foe]:
		assert_true(Personnel.replace(repo, state, code, men).is_ok())
	BattleContacts.discover_contacts(repo, state)
	return Battle.of(state, foe)


func test_a_foes_strength_is_the_estimate_in_quarters() -> void:
	var battle := _battle(1200)
	var by_estimate := {}
	var seen := {}
	var before := 1200
	for men: int in [1200, 1190, 1130, 1050, 1030, 840, 770, 730, 600, 460, 430, 360, 160, 50, 1]:
		Personnel.move(repo, state, foe, "fit", "dead", before - men)
		before = men
		var known := KnownStrength.of(repo, state, battle, foe)
		var about := Sight.about(repo, men, int(repo.bal("player_sight_estimate_quality")), 0)
		assert_true(known.estimate)
		assert_eq(known.men % 300, 0, "%d men: whole quarters of a full unit" % men)
		assert_gt(known.men, 0, "a foe that stands is never shown as gone")
		assert_almost_eq(known.men, maxi(about, 300), 150, "%d men, reckoned %d" % [men, about])
		assert_eq(by_estimate.get_or_add(about, known.men), known.men, "two strengths the seers cannot tell apart look the same")
		assert_eq(known.brought, 1200)
		assert_false(known.shaken, "the crown does not know a foe's heart")
		seen[known.men] = Map3DBlock.figures(known.men)
	assert_eq(seen, {1200: 12, 900: 9, 600: 6, 300: 3}, "his block falls by the quarter, as his bar does")


## The crown's own unit in a battle is known to the man, the king however far.
func test_an_own_unit_in_a_battle_is_known_to_the_man() -> void:
	var battle := _battle(900)
	assert_true(BattleReports.local_unit(state, own))
	Personnel.move(repo, state, own, "fit", "wounded", 60)
	Personnel.move(repo, state, own, "fit", "dead", 17)
	var known := KnownStrength.of(repo, state, battle, own)
	assert_eq([known.men, known.brought, known.estimate], [823, 900, false])
	for morale: int in [31, 30, 20]:
		Regiment.edit_of(state, own).morale = morale
		assert_eq(KnownStrength.of(repo, state, battle, own).shaken, morale <= 30, "morale %d; it breaks at 20" % morale)
