extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const H := preload("res://tests/kernel/conduct_helpers.gd")
const Play := preload("res://tests/invasion_play.gd")
const MONTHS := 24
## Explicit opt-in: 24-month conduct replay, twice, with the same seed.

var repo: DataRepository
var state: GameState
var a: String
var b: String
var home: String
var foreign: String


func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 11)
	var two := H.land_units(repo, state)
	assert_gte(two.size(), 2)
	a = String(two[0])
	b = String(two[1])
	home = H.home_province(repo, state)
	foreign = H.foreign_province(repo, state)
	H.set_stance(repo, state, state.land.realm_of(foreign), "Enemy")
	state.tick = 5
	for t in range(0, 12):
		state.tick = t
		if Forage._season_permille(repo, state) == 1000:
			break
	state.day = 1
	SuiteData.grow_again(state)
	state.army.conduct_marks.clear()
	state.force.men_marks.clear()
	SuiteData.no_hazards(state)
	state.army.grievance.clear()
	state.realm.legitimacy = 50.0
	for c: String in state.force.regiments:
		var e := Regiment.edit_of(state, c)
		e.provisions.forage = ""
		e.provisions.forage_days = 0
		e.desertion.desert_rem = 0


## Stand `c` in the first manor cell of `province`.
func _place(c: String, province: String) -> void:
	var cells: Array = state.land.manors_of(province)
	assert_false(cells.is_empty())
	var at := MapCoords.cell_center(repo, repo.cells[int(cells[0])])
	var m := MapCoords.pack_to_metres(repo, at)
	Regiment.edit_of(state, c).x_m = m.x
	Regiment.edit_of(state, c).y_m = m.y
	assert_eq(ArmyTerrain.province_of(repo, state, Units.row(repo, c, state)), province)


func _law(c: String, law: String, value: String) -> void:
	var key: String = LawsHeld.UNIT_PREFIX + c
	LawsHeld.follow(state, key, law, LawVersion.new(value, 1))


## `days` whole days in hand (at least), with the given morale and training.
func _put(c: String, days: int, morale: int, training: int) -> void:
	var use := ArmyStores.supply_use(repo, Units.row(repo, c, state), state)
	var s := 0
	while ArmyStores.days_in_hand(s, use) < days:
		s += 1
	Regiment.edit_of(state, c).supplies = s
	Regiment.edit_of(state, c).morale = morale
	Regiment.edit_of(state, c).training = training


func test_twenty_four_months_twice_identical() -> void:
	var runs: Array = []
	var busy := false
	for i in range(2):
		state = SuiteData.campaign(repo, 11)
		_place(a, foreign)
		Regiment.edit_of(state, a).camp_town = ""   # in the field, no town feeds it
		_law(a, "plunder", "forbid")
		_place(b, home)
		_put(b, 30, 90, 90)
		var engine := TickEngine.new(repo)
		var run_log: Array = []
		var from := state.tick
		for m in range(MONTHS):
			if state.force.regiments.has(a):
				Regiment.edit_of(state, a).supplies = 0
			for d in Calendar.DAYS_PER_TICK:
				Play.day(engine, state, true)
			run_log.append(JSON.stringify([StateRecord.save_table(state.force.regiments), StateRecord.save_table(state.force.military_cohorts), state.land.tables()["forage_stripped"], state.army.grievance, state.army.conduct_marks, state.force.men_marks]))
			busy = busy or not state.land.stripped_provinces().is_empty() or not state.army.conduct_marks.is_empty() \
				or (state.force.regiments.has(a) and state.force.regiments[a].provisions.forage_days > 0)
		assert_eq([state.tick, state.day], [from + MONTHS, 1], "a question nobody answers stops the reign, and then nothing is compared")
		runs.append(run_log)
	assert_true(busy, "something happened during the 24 months")
	assert_eq(runs[0], runs[1])
