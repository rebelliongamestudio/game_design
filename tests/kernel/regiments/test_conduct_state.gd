extends GutTest
const Personnel := preload("res://tests/kernel/personnel_helpers.gd")
const SuiteData := preload("res://tests/suite_data.gd")
## The saved state of foraging and desertion: three maps on GameState.

var repo: DataRepository
var s: GameState

func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 42)

func test_new_maps_round_trip() -> void:
	var prov: String = String(repo.provinces.keys()[0])
	var realm := repo.resolve_realm("player_realm")
	var code: String = String(s.force.regiments.keys()[0])
	s.land.strip_to(prov, 250)
	s.army.grievance[realm] = 7
	s.army.conduct_marks["mark_a"] = 11
	Regiment.edit_of(s, code).provisions.forage = "law"
	Regiment.edit_of(s, code).provisions.forage_days = 4
	assert_true(Personnel.move(repo, s, code, "fit", "released", 12).is_ok())
	Regiment.edit_of(s, code).desertion.desert_rem = 3
	var back := SuiteData.reloaded(s)
	assert_eq(back.land.tables()["forage_stripped"], {prov: 250})
	assert_eq(back.army.grievance, {realm: 7})
	assert_eq(back.army.conduct_marks, {"mark_a": 11})
	assert_eq(back.force.regiments[code].provisions.forage, "law")
	assert_eq(back.force.regiments[code].provisions.forage_days, 4)
	assert_eq(Personnel.count(back, code, "released"), 12)
	assert_eq(back.force.regiments[code].desertion.desert_rem, 3)
	assert_eq(typeof(back.land.tables()["forage_stripped"][prov]), TYPE_INT)
