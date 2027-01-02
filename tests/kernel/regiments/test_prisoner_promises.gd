extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
var repo: DataRepository
var state: GameState
var province: String
var code: String
var officer: String

func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 42)
	state.force.military_rosters.clear()
	state.force.military_cohorts.clear()
	state.force.military_events.clear()
	state.tick = 2
	state.day = 1
	var realm := repo.resolve_realm("player_realm")
	province = state.land.provinces_of(realm)[0]
	var codes := state.force.regiments.keys()
	codes.sort()
	for unit: String in codes:
		if not Units.is_naval(repo, unit, state):
			code = unit
			break
	var ids := repo.commissions.keys()
	ids.sort()
	for person: String in ids:
		if (state.people.characters[person] as Character).kingdom == realm and Msg.is_ok(MilitaryCommanders.candidate_error(repo, state, person)):
			officer = person
			break
	assert_ne(officer, "")
	repo.balance["recruitment_eligible_permille"] = 1000
	state.land.set_people(province, "rural_population", 1000)

func _recruit(id: String, count: int, person := "") -> Answer:
	return MilitaryRoster.mobilize(repo, state, "raise:" + id, [MilitaryCohort.of(id, code, province, "rural_population",
			"commoner" if person == "" else "noble", count, "active", "" if person == "" else (state.people.characters[person] as Character).family_name, person)], "Test enlistment")

func _release(id: String, count: int) -> void:
	for move: Array in [["fit", "captured_current"], ["captured_current", "released"]]:
		var result := MilitaryRoster.transition(repo, state, id + ":" + String(move[1]),
			[MenMove.OfCohort.new(id, move[0], move[1], count)], "Test prisoner release")
		assert_true(result.is_ok(), str(result.error))

func __oath() -> Dictionary:
	return Msg.make("prisoner.agreed_not_to_fight", {"reason": "Go home in peace"})


func _promise(id: String, count: int, until_day: int) -> void:
	var word := MilitaryCohort.Promise.new()
	word.count = count
	word.until_day = until_day
	word.reason = __oath()
	word.proposal_id = "release:" + id
	state.force.military_cohorts[id].civilian_promises = [word]

func test_partial_release_restricts_source_after_conquest_and_json() -> void:
	assert_true(_recruit("source", 60).is_ok())
	_release("source", 10)
	_promise("source", 10, 0)
	MapOwnership.set_owner(repo, state, province, repo.resolve_realm("raider_realm"), "Test conquest")
	state = SuiteData.reloaded(state)
	assert_eq(MilitaryCohort.held_from(state, province, "rural_population"), 50)
	assert_eq(MilitaryPopulation.available(repo, state, province, "rural_population"), 940, "1000 residents - 50 serving - 10 promised civilians")
	assert_eq(int(WorldFigures.value_of(repo, state, WorldField.people_path(province, "rural_population"))), 1000)
	assert_eq(int(state.force.military_cohorts["source"]["released"]), 10)
	assert_false(_recruit("too_many", 941).is_ok())
	assert_true(_recruit("remaining", 940).is_ok())
	assert_eq(MilitaryPopulation.available(repo, state, province, "rural_population"), 0)
	assert_eq(state.force.military_cohorts["source"].civilian_promises[0].count, 10)

func test_expiry_is_inclusive_and_zero_or_expired_promises_do_not_reserve_people() -> void:
	assert_true(_recruit("source", 60).is_ok())
	_release("source", 10)
	_promise("source", 10, state.absolute_day())
	assert_eq(MilitaryPopulation.available(repo, state, province, "rural_population"), 940)
	state.day += 1
	assert_eq(MilitaryPopulation.available(repo, state, province, "rural_population"), 950)
	_promise("source", 0, 0)
	assert_eq(MilitaryPopulation.available(repo, state, province, "rural_population"), 950)

func test_named_promise_blocks_reenlistment_pool_and_appointment() -> void:
	assert_true(_recruit("old_officer", 1, officer).is_ok())
	_release("old_officer", 1)
	_promise("old_officer", 1, 0)
	state = SuiteData.reloaded(state)
	var before := SaveLoad._state_hash(state)
	assert_eq(MilitaryCommanders.candidate_error(repo, state, officer), Msg.make("order.refused.commander_promised", {"reason": __oath()}), "an open promise: indefinite")
	assert_false(_recruit("new_officer", 1, officer).is_ok())
	assert_eq(SaveLoad._state_hash(state), before, "refused reenlistment changes nothing")
	var arm := repo.commissions[officer].arms[0]
	assert_false(RecruitmentSystem.available_commanders(repo, state, arm).has(officer))
	state.force.military_cohorts["old_officer"].civilian_promises = []
	assert_true(_recruit("new_officer", 1, officer).is_ok())
	_promise("old_officer", 1, 0)
	before = SaveLoad._state_hash(state)
	var result := MilitaryCommanders._assign(repo, state, code, officer, "Test appointment")
	assert_false(result.is_ok())
	assert_eq(result.get("error"), Msg.make("order.refused.commander_promised", {"reason": __oath()}))
	assert_eq(SaveLoad._state_hash(state), before)

func test_named_expiry_and_zero_promises_restore_service_eligibility() -> void:
	assert_true(_recruit("old_officer", 1, officer).is_ok())
	_release("old_officer", 1)
	_promise("old_officer", 1, state.absolute_day())
	var refusal := MilitaryCommanders.candidate_error(repo, state, officer)
	assert_eq(refusal, Msg.make("order.refused.commander_promised_until",
		{"reason": __oath(), "day": Calendar.date_of_day(state.absolute_day())}))
	state.day += 1
	assert_eq(MilitaryCommanders.candidate_error(repo, state, officer), Msg.ok())
	_promise("old_officer", 0, 0)
	assert_eq(MilitaryCommanders.candidate_error(repo, state, officer), Msg.ok())
	assert_true(_recruit("new_officer", 1, officer).is_ok())

func test_restrictions_filter_population_fields_and_optional_field() -> void:
	assert_true(_recruit("source", 60).is_ok())
	_release("source", 10)
	_promise("source", 10, 0)
	assert_eq(MilitaryPopulation._restricted(state, province, "rural_population"), 10)
	assert_eq(MilitaryPopulation._restricted(state, province, "urban_population"), 0)
	assert_eq(MilitaryPopulation._restricted(state, province), 10)
	assert_eq(MilitaryPopulation._restricted(state, "unknown"), 0)
	assert_eq(MilitaryPopulation._service_refusal(state, ""), Msg.ok())
