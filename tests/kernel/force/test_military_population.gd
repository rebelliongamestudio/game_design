extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
var repo: DataRepository
var state: GameState
var province: String

func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 42)
	# This fixture exercises a fresh explicit enlistment, not the opening host.
	state.force.military_rosters.clear()
	state.force.military_cohorts.clear()
	state.force.military_events.clear()
	repo.balance["recruitment_eligible_permille"] = 1000
	province = state.land.provinces_of(repo.resolve_realm("player_realm"))[0]
	state.land.set_people(province, "rural_population", 1000)
	state.land.set_people(province, "urban_population", 500)

func _path(field: String) -> String:
	return "economy.provinces.%s.%s" % [province, field]

func _recruit(id: String, count: int, field := "rural_population", stage := "active") -> MilitaryCohort:
	return MilitaryCohort.of(id, "unit", province, field, "commoner", count, stage)

func _change(id: String, from_status: String, to_status: String, count: int) -> MenMove.OfCohort:
	return MenMove.OfCohort.new(id, from_status, to_status, count)

func test_death_capture_release_conserve_original_population() -> void:
	assert_true(MilitaryRoster.mobilize(repo, state, "raise", [_recruit("c", 600)], "levy raised").is_ok())
	assert_eq(MilitaryCohort.held_from(state, province, "rural_population"), 600)
	assert_eq(MilitaryPopulation.available(repo, state, province, "rural_population"), 400)
	assert_true(MilitaryRoster.transition(repo, state, "death", [_change("c", "fit", "dead", 40)], "battle loss").is_ok())
	assert_eq(int(WorldFigures.value_of(repo, state, _path("rural_population"))), 960)
	assert_eq(MilitaryCohort.held_from(state, province, "rural_population"), 560)
	assert_eq(MilitaryPopulation.available(repo, state, province, "rural_population"), 400)
	MilitaryRoster.transition(repo, state, "capture", [_change("c", "fit", "captured_current", 60)], "surrender accepted")
	assert_eq(MilitaryCohort.held_from(state, province, "rural_population"), 560)
	MilitaryRoster.transition(repo, state, "release", [_change("c", "captured_current", "released", 60)], "prisoners released")
	assert_eq(MilitaryCohort.held_from(state, province, "rural_population"), 500)
	assert_eq(MilitaryPopulation.available(repo, state, province, "rural_population"), 460)
	assert_eq(int(WorldFigures.value_of(repo, state, _path("rural_population"))), 960)
	assert_eq(MilitaryRoster.fit(state, "unit"), 500)
	assert_eq(MilitaryRoster.living(state, "unit"), 500)

func test_two_origins_and_failed_batch_are_atomic() -> void:
	MilitaryRoster.mobilize(repo, state, "raise", [_recruit("r", 80), _recruit("u", 20, "urban_population")], "levy raised")
	var before := SaveLoad._state_hash(state)
	var invalid: Array[MenMove.OfCohort] = [_change("r", "fit", "dead", 8), _change("u", "fit", "dead", 21)]
	assert_false(MilitaryRoster.transition(repo, state, "loss", invalid, "battle loss").is_ok())
	assert_eq(SaveLoad._state_hash(state), before, "no partial rural death or consumed token")
	assert_true(MilitaryRoster.transition(repo, state, "loss", [_change("r", "fit", "dead", 8), _change("u", "fit", "dead", 2)], "battle loss").is_ok())
	assert_eq(int(WorldFigures.value_of(repo, state, _path("rural_population"))), 992)
	assert_eq(int(WorldFigures.value_of(repo, state, _path("urban_population"))), 498)
	assert_eq(MilitaryRoster.living(state, "unit"), 90)

func test_wounded_captives_and_recovery_use_mutually_exclusive_counts() -> void:
	MilitaryRoster.mobilize(repo, state, "raise", [_recruit("c", 100)], "levy raised")
	MilitaryRoster.transition(repo, state, "wound", [_change("c", "fit", "wounded", 20)], "wounds")
	MilitaryRoster.transition(repo, state, "heal", [_change("c", "wounded", "fit", 5)], "recovery")
	assert_eq(MilitaryRoster.fit(state, "unit"), 85)
	assert_eq(MilitaryRoster.living(state, "unit"), 100)
	MilitaryRoster.transition(repo, state, "capture", [_change("c", "fit", "captured_current", 50), _change("c", "wounded", "captured_current", 10)], "surrender accepted")
	assert_eq(MilitaryRoster.fit(state, "unit"), 35)
	assert_eq(MilitaryRoster.living(state, "unit"), 40)
	assert_eq(MilitaryCohort.held_from(state, province, "rural_population"), 100)
	assert_eq(state.force.military_cohorts["c"].captured_current, 60)
	assert_eq(state.force.military_cohorts["c"].wounded, 5)

func test_duplicate_after_json_does_not_repeat_and_changed_request_is_refused() -> void:
	MilitaryRoster.mobilize(repo, state, "raise", [_recruit("c", 100)], "levy raised")
	var changes: Array[MenMove.OfCohort] = [_change("c", "fit", "dead", 10)]
	MilitaryRoster.transition(repo, state, "loss", changes, "battle loss")
	var original_hash := SaveLoad._state_hash(state)
	state = SuiteData.reloaded(state)
	assert_eq(SaveLoad._state_hash(state), original_hash, "integer event facts survive JSON exactly")
	var before := SaveLoad._state_hash(state)
	assert_true(MilitaryRoster.transition(repo, state, "loss", changes, "battle loss").is_ok())
	assert_eq(SaveLoad._state_hash(state), before)
	assert_false(MilitaryRoster.transition(repo, state, "loss", [_change("c", "fit", "dead", 11)], "battle loss").is_ok())
	assert_eq(SaveLoad._state_hash(state), before)

func test_gathering_is_reserved_once_and_released_people_need_new_enlistment() -> void:
	MilitaryRoster.mobilize(repo, state, "raise", [_recruit("c", 600, "rural_population", "assembling")], "paid recruitment")
	var levy := RecruitmentProject.new()
	levy.cohort_ids = ["c"]
	state.army.add_project(levy)
	assert_eq(MilitaryCohort.held_from(state, province, "rural_population"), 600)
	assert_eq(MilitaryRoster.fit(state, "unit"), 0)
	var before := SaveLoad._state_hash(state)
	assert_false(MilitaryRoster.mobilize(repo, state, "overbook", [_recruit("d", 401)], "extra levy").is_ok())
	assert_eq(SaveLoad._state_hash(state), before)
	MilitaryRoster.transition(repo, state, "discharge", [_change("c", "fit", "released", 60)], "cancelled recruitment")
	before = SaveLoad._state_hash(state)
	assert_false(MilitaryRoster.transition(repo, state, "undo", [_change("c", "released", "fit", 60)], "automatic return").is_ok())
	assert_eq(SaveLoad._state_hash(state), before)

func test_invalid_origins_and_reason_cannot_change_state() -> void:
	var before := SaveLoad._state_hash(state)
	var invalid := _recruit("c", 100, "grain")
	assert_false(MilitaryRoster.mobilize(repo, state, "raise", [invalid], "levy raised").is_ok())
	invalid = _recruit("c", 100)
	invalid.source_province = "unknown"
	assert_false(MilitaryRoster.mobilize(repo, state, "raise", [invalid], "levy raised").is_ok())
	assert_false(MilitaryRoster.mobilize(repo, state, "raise", [_recruit("c", 100)], "").is_ok())
	assert_eq(SaveLoad._state_hash(state), before)

func test_inconsistent_origin_cannot_partially_apply_a_death() -> void:
	MilitaryRoster.mobilize(repo, state, "raise", [_recruit("c", 600)], "levy raised")
	state.land.set_people(province, "rural_population", 500)  # legacy conflict to be reported, not hidden
	var before := SaveLoad._state_hash(state)
	assert_false(MilitaryRoster.transition(repo, state, "loss", [_change("c", "fit", "dead", 10)], "battle loss").is_ok())
	assert_eq(SaveLoad._state_hash(state), before, "failed population write must not leave casualty changes")

func test_an_enlistment_met_again_after_a_save_enlists_nobody() -> void:
	assert_true(MilitaryRoster.mobilize(repo, state, "raise", [_recruit("c", 100)], "levy raised").is_ok())
	var before := SaveLoad._state_hash(state)
	state = SuiteData.reloaded(state)
	assert_eq(SaveLoad._state_hash(state), before)
	assert_true(MilitaryRoster.mobilize(repo, state, "raise", [_recruit("c", 100)], "levy raised").is_ok())
	assert_eq(SaveLoad._state_hash(state), before)

func test_transition_cannot_consume_people_created_earlier_in_the_batch() -> void:
	assert_true(MilitaryRoster.mobilize(repo, state, "raise", [_recruit("c", 12)], "levy raised").is_ok())
	assert_true(MilitaryRoster.transition(repo, state, "prior_wounds", [_change("c", "fit", "wounded", 2)], "prior wounds").is_ok())
	var before := state.to_dict()
	assert_false(MilitaryRoster.transition(repo, state, "chained", [
		_change("c", "fit", "wounded", 5), _change("c", "wounded", "dead", 7)], "invalid chained loss").is_ok())
	assert_eq(state.to_dict(), before, "original ten fit and two wounded remain untouched")

func test_eligible_population_subtracts_service_and_promises() -> void:
	assert_true(MilitaryRoster.mobilize(repo, state, "raise", [_recruit("c", 200)], "levy raised").is_ok())
	assert_true(MilitaryRoster.transition(repo, state, "release", [_change("c", "fit", "released", 20)], "civilian promise").is_ok())
	var word := MilitaryCohort.Promise.new()
	word.count = 20
	word.reason = "Civilian service promise"
	state.force.military_cohorts["c"].add_promise(word)
	repo.balance["recruitment_eligible_permille"] = 250
	assert_eq(MilitaryPopulation.available(repo, state, province, "rural_population"), 50, "1000 * 250 / 1000 - 180 - 20")


## MilitaryPopulation._service_refusal in its plain form: the whole ledger's ids sorted for
## every question, the person's first cohort (by id) with an active promise answering.
func _service_refusal_reference(state: GameState, person: String) -> Dictionary:
	if person.is_empty():
		return Msg.ok()
	var ids := state.force.military_cohorts.keys()
	ids.sort()
	for id: String in ids:
		var cohort: MilitaryCohort = state.force.military_cohorts[id]
		if cohort.person_id != person:
			continue
		for promise in cohort.civilian_promises:
			if not promise.is_live(state):
				continue
			var until_day := promise.until_day
			var said: Dictionary = promise.reason
			return Msg.make("order.refused.commander_promised", {"reason": said}) if until_day == 0 \
				else Msg.make("order.refused.commander_promised_until", {"reason": said, "day": Calendar.date_of_day(until_day)})
	return Msg.ok()


## Asked of every marching unit's commander twice a tactical substep (UnitGait), and of every
## commander in a battle each round: it must look the person up (ForceData.cohorts_of), never go through the whole ledger again.
func test_service_refusal_looks_the_person_up_and_answers_the_same() -> void:
	var ledger := GameState.new()
	ledger.day = 12
	var today := ledger.absolute_day()
	# 3,000 cohorts written in an order unlike their ids'; `ser` holds four of them
	for i: int in 3000:
		ledger.force.put_cohort("cohort_%05d" % ((i * 7919) % 3000), MilitaryCohort.from_dict({"person_id": "other_%d" % (i % 40), "civilian_promises": []}))
	var promise := func(reason: String, count: int, until: int) -> Dictionary:
		return {"reason": Msg.make("prisoner.agreed_not_to_fight", {"reason": reason}), "count": count, "until_day": until}
	ledger.force.put_cohort("cohort_02000", MilitaryCohort.from_dict({"person_id": "ser", "civilian_promises": [promise.call("Late oath", 1, 0)]}))
	ledger.force.put_cohort("cohort_00900", MilitaryCohort.from_dict({"person_id": "ser", "civilian_promises": [
		promise.call("Spent oath", 0, 0), promise.call("Lapsed oath", 1, today - 1), promise.call("Harvest oath", 1, today + 3)]}))
	ledger.force.put_cohort("cohort_00100", MilitaryCohort.from_dict({"person_id": "ser", "civilian_promises": [promise.call("Lapsed oath", 2, today - 5)]}))
	ledger.force.put_cohort("cohort_01500", MilitaryCohort.from_dict({"person_id": "ser", "civilian_promises": [promise.call("Open oath", 3, 0)]}))
	ledger.force.put_cohort("cohort_00050", MilitaryCohort.from_dict({"person_id": "dame", "civilian_promises": [promise.call("Open oath", 3, 0)]}))
	assert_eq(MilitaryPopulation._service_refusal(ledger, "ser"), Msg.make("order.refused.commander_promised_until",
		{"reason": Msg.make("prisoner.agreed_not_to_fight", {"reason": "Harvest oath"}), "day": Calendar.date_of_day(today + 3)}),
		"the first cohort by id that still holds a promise (cohort_00900), and its first live promise")
	for person: String in ["ser", "dame", "other_3", "nobody", ""]:
		assert_eq(MilitaryPopulation._service_refusal(ledger, person), _service_refusal_reference(ledger, person), person)
	# a person struck from the index is not found: the ledger itself is not gone through again
	ledger.force.by_person.erase("ser")
	assert_true(Msg.is_ok(MilitaryPopulation._service_refusal(ledger, "ser")), "answered from the index")
	ledger.force.indexed = -1
	assert_false(Msg.is_ok(MilitaryPopulation._service_refusal(ledger, "ser")), "and from a new one once it is dropped")
