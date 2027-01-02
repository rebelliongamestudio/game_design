extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
var repo: DataRepository
var state: GameState
var code: String
var province: String
var officer := "char_captain_hale"

func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 42)
	# This fixture exercises a fresh explicit enlistment, not the opening host.
	state.force.military_rosters.clear()
	state.force.military_cohorts.clear()
	state.force.military_events.clear()
	repo.balance["recruitment_eligible_permille"] = 1000
	for unit: String in state.force.army_roster:
		var row: Unit = state.force.army_roster[unit]
		if row.kingdom_code == repo.resolve_realm("player_realm") and Units.arm_of(repo, row) == "infantry":
			code = unit
			break
	var realm := repo.resolve_realm("player_realm")
	var capital := repo.kingdoms[realm].capital_burg
	province = repo.burgs[capital].province_code

func _recruit(id: String, person: String = "", count: int = 1) -> MilitaryCohort:
	return MilitaryCohort.of(id, code, province, "rural_population",
			"noble", count, "active", "Fenwick", person)

func _assign(target: String, person: String) -> Answer:
	return MilitaryRoster.assign_commander(repo, state, target, person, "appointed before departure")

func test_named_commander_is_one_existing_noble_not_an_extra_person() -> void:
	MilitaryRoster.mobilize(repo, state, "raise", [_recruit("named", officer), _recruit("others", "", 9)], "raised nobles")
	assert_eq(state.force.military_cohorts["named"].person_id, officer)
	var before := MilitaryCohort.held_from(state, province)
	assert_true(_assign(code, officer).is_ok())
	assert_eq(state.force.military_rosters[code]["commander_id"], officer)
	assert_eq(state.force.military_rosters[code]["commander_cohort_id"], "named")
	assert_eq(MilitaryRoster.fit(state, code), 10)
	assert_eq(MilitaryCohort.held_from(state, province), before)
	var saved := SaveLoad._state_hash(state)
	assert_true(_assign(code, officer).is_ok())
	assert_eq(SaveLoad._state_hash(state), saved, "same appointment does not duplicate history")

func test_named_person_cannot_be_enlisted_twice_or_as_a_group() -> void:
	var before := SaveLoad._state_hash(state)
	assert_false(MilitaryRoster.mobilize(repo, state, "bad", [_recruit("two", officer, 2)], "invalid enlistment").is_ok())
	assert_eq(SaveLoad._state_hash(state), before)
	assert_true(MilitaryRoster.mobilize(repo, state, "raise", [_recruit("one", officer)], "raised officer").is_ok())
	before = SaveLoad._state_hash(state)
	assert_false(MilitaryRoster.mobilize(repo, state, "again", [_recruit("duplicate", officer)], "duplicate officer").is_ok())
	assert_eq(SaveLoad._state_hash(state), before)

func test_ineligible_named_people_never_enter_capturable_cohorts() -> void:
	var before := SaveLoad._state_hash(state)
	for person: String in ["you", "char_queen", "char_king_osric"]:
		var row := _recruit("forbidden", person)
		row["family_name"] = state.people.characters[person].family_name
		assert_false(MilitaryRoster.mobilize(repo, state, "invalid", [row], "attempted enlistment").is_ok(), person)
		assert_eq(SaveLoad._state_hash(state), before)

func test_dead_named_person_cannot_be_raised_in_a_new_cohort() -> void:
	assert_true(MilitaryRoster.mobilize(repo, state, "raise", [_recruit("one", officer)], "raised officer").is_ok())
	MilitaryRoster.transition(repo, state, "death", [MenMove.OfCohort.new("one", "fit", "dead", 1)], "killed in battle")
	var before := SaveLoad._state_hash(state)
	assert_false(MilitaryRoster.mobilize(repo, state, "resurrect", [_recruit("two", officer)], "invalid re-enlistment").is_ok())
	assert_eq(SaveLoad._state_hash(state), before)

func test_assignment_refuses_king_councillor_foreigner_and_unenlisted_person() -> void:
	MilitaryRoster.mobilize(repo, state, "raise", [_recruit("named", officer)], "raised officer")
	for id: String in ["you", "char_king_osric", "char_queen", "char_lord_edgar"]:
		var before := SaveLoad._state_hash(state)
		assert_false(_assign(code, id).is_ok(), id)
		assert_eq(SaveLoad._state_hash(state), before)
	state.people.fill_seat("marshal", officer)
	var before := SaveLoad._state_hash(state)
	assert_false(_assign(code, officer).is_ok(), "active council office conflicts")
	assert_eq(SaveLoad._state_hash(state), before)

func test_assignment_is_unique_and_respects_realm_and_unit_kind() -> void:
	MilitaryRoster.mobilize(repo, state, "raise", [_recruit("named", officer)], "raised officer")
	assert_true(_assign(code, officer).is_ok())
	var other := "test_other_unit"
	state.force.put_unit(other, state.force.army_roster[code].clone())
	state.force.put_roster(other, UnitRoster.from_dict({"commander_id": "", "cohort_ids": []}))
	var before := SaveLoad._state_hash(state)
	assert_false(_assign(other, officer).is_ok())
	assert_eq(SaveLoad._state_hash(state), before)
	state.force.unit_to_write(code).kingdom_code = repo.resolve_realm("raider_realm")
	assert_false(_assign(code, officer).is_ok(), "appointment is revalidated, even on repeat")
	state.force.unit_to_write(code).kingdom_code = repo.resolve_realm("player_realm")
	SuiteData.own(repo.commissions, officer)
	repo.commissions[officer].arms = ["fleet"]
	assert_false(_assign(code, officer).is_ok(), "wrong arm is refused")

func test_captured_commander_loses_appointment_and_release_needs_new_enlistment() -> void:
	MilitaryRoster.mobilize(repo, state, "raise", [_recruit("named", officer)], "raised officer")
	_assign(code, officer)
	MilitaryRoster.transition(repo, state, "capture", [MenMove.OfCohort.new("named", "fit", "captured_current", 1)], "captured in battle")
	assert_eq(state.force.military_rosters[code]["commander_id"], "")
	assert_false(_assign(code, officer).is_ok())
	MilitaryRoster.transition(repo, state, "release", [MenMove.OfCohort.new("named", "captured_current", "released", 1)], "ransom fulfilled")
	assert_false(_assign(code, officer).is_ok(), "civilian does not automatically return")
	assert_true(MilitaryRoster.mobilize(repo, state, "reraise", [_recruit("new", officer)], "paid re-enlistment").is_ok())
	assert_true(_assign(code, officer).is_ok())
	assert_eq(MilitaryRoster.fit(state, code), 1)
	var saved := SaveLoad._state_hash(state)
	state = SuiteData.reloaded(state)
	assert_eq(SaveLoad._state_hash(state), saved)
	assert_eq(state.force.military_rosters[code]["commander_cohort_id"], "new")
