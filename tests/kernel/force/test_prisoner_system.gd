extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const Person := preload("res://scripts/kernel/people/character.gd")
const Prisoners := preload("res://scripts/kernel/force/prisoner_system.gd")

func test_capture_has_one_holder() -> void:
	assert_eq(Prisoners.allocate({"u_b": 3, "u_c": 2, "u_a": 5}, 7), {"u_a": 4, "u_b": 2, "u_c": 1} as Dictionary[String, int])
	assert_eq(Prisoners.allocate({"u_b": 1, "u_a": 1}, 1), {"u_a": 1, "u_b": 0} as Dictionary[String, int])

func _fixture() -> Dictionary:
	var repo := SuiteData.repo()
	var state := GameState.new()
	state.rng = Rng.new(501)
	var province := String(repo.provinces.keys()[0])
	for code: String in ["source", "u_a", "u_b", "rescue", "other"]:
		var realm := "origin" if code in ["source", "rescue"] else "captor"
		state.force.put_unit(code, Unit.from_row({"code": code, "kingdom_code": realm, "is_naval": "0"}))
		state.force.put_regiment(code, Regiment.new())
		var id := code + "_cohort"
		state.force.put_roster(code, UnitRoster.from_dict({"cohort_ids": [id], "commander_id": ""}))
		state.force.put_cohort(id, MilitaryCohort.from_dict({"id": id, "unit_code": code, "stage": "active", "identity": "commoner",
			"source_province": province, "source_population_field": "rural_population", "initial": 10,
			"fit": 8, "wounded": 2, "captured_current": 0, "dead": 0, "released": 0}))
	return {"repo": repo, "state": state}

func _request() -> PrisonerSystem.Capture:
	return Prisoners.Capture.new("capture_one", 1, {"u_a": 1, "u_b": 1},
		[MenMove.OfCohort.new("source_cohort", "fit", "captured_current", 8),
			MenMove.OfCohort.new("source_cohort", "wounded", "captured_current", 2)], "Accepted surrender")

func test_capture_is_atomic_and_replays_before_source_validation() -> void:
	var f := _fixture()
	var s: GameState = f.state
	var request := _request()
	request.moves.append(request.moves[0].clone() as MenMove.OfCohort)
	var before := s.to_dict()
	assert_false(BattleCaptives._take(f.repo, s, request).is_ok())
	assert_eq(s.to_dict(), before)
	request = _request()
	var result := BattleCaptives._take(f.repo, s, request)
	assert_true(result.is_ok(), str(result.error))
	assert_eq(result.men, 10)
	assert_eq(s.force.military_cohorts.source_cohort.fit, 0)
	assert_eq(s.force.military_cohorts.source_cohort.wounded, 0)
	assert_eq(s.force.military_cohorts.source_cohort.captured_current, 10)
	assert_eq(PrisonerBatch.held_counts(s, "u_a").total() + PrisonerBatch.held_counts(s, "u_b").total(), 10)
	assert_eq(PrisonerBatch.held_counts(s, "u_a").wounded + PrisonerBatch.held_counts(s, "u_b").wounded, 2)
	before = s.to_dict()
	var again := BattleCaptives._take(f.repo, s, request)
	assert_eq([again.is_ok(), again.batch_ids, again.men], [true, result.batch_ids, result.men])
	assert_eq(s.to_dict(), before)
	request.reason = "Conflicting retry"
	assert_false(BattleCaptives._take(f.repo, s, request).is_ok())
	assert_eq(s.to_dict(), before)

func test_named_captives_reserve_places_and_king_is_rejected() -> void:
	var f := _fixture()
	var s: GameState = f.state
	var person := Person.new()
	person.id = "officer"
	person.category = "noble"
	s.people.characters.officer = person
	var record := s.force.military_cohorts.source_cohort.to_dict()
	record.merge({"id": "officer_cohort", "initial": 1, "fit": 1, "wounded": 0,
		"person_id": "officer", "identity": "noble"}, true)
	s.force.military_cohorts.officer_cohort = MilitaryCohort.from_dict(record)
	s.force.military_rosters.source.cohort_ids.append("officer_cohort")
	s.force.military_rosters.source.commander_id = "officer"
	s.force.military_rosters.source.commander_cohort_id = "officer_cohort"
	var request := _request()
	request.named_holders = {"officer": "u_b"}
	request.moves.append(MenMove.OfCohort.new("officer_cohort", "fit", "captured_current", 1))
	person.category = "player"
	var before := s.to_dict()
	assert_false(BattleCaptives._take(f.repo, s, request).is_ok())
	assert_eq(s.to_dict(), before)
	person.category = "noble"
	var result := BattleCaptives._take(f.repo, s, request)
	assert_true(result.is_ok(), str(result.error))
	assert_eq(PrisonerBatch.held_counts(s, "u_b").nobles, 1)
	assert_eq(s.force.military_rosters.source.commander_id, "")
	for batch: PrisonerBatch in s.force.prisoner_batches:
		if "officer" in batch.named_ids:
			assert_eq(batch.holder_code, "u_b")
	s.court.promise(RoyalPromise.new("officer", "LEVY_RAISE", 0, 9))
	var promises := StateRecord.save_list(s.court.promises)
	var rescue := Prisoners.holder_defeated(f.repo, s, "u_b", ["rescue"])
	assert_true(rescue.is_ok(), str(rescue.error))
	assert_gt(Prisoners.given_up(s, "u_b").count, 0)
	assert_eq(s.force.military_cohorts.officer_cohort.released, 1)
	assert_eq(s.force.military_rosters.source.commander_id, "")
	assert_eq(StateRecord.save_list(s.court.promises), promises)
	before = s.to_dict()
	assert_true(Prisoners.holder_defeated(f.repo, s, "u_b", ["rescue"]).is_ok())
	assert_eq(s.to_dict(), before, "a holder with no prisoners has nothing to give up")

func test_holder_defeat_transfers_or_releases_and_requires_live_controllers() -> void:
	var f := _fixture()
	var s: GameState = f.state
	var request := _request()
	request.receivers = {"u_a": 1}
	assert_true(BattleCaptives._take(f.repo, s, request).is_ok())
	var before := s.to_dict()
	assert_false(Prisoners.holder_defeated(f.repo, s, "u_a", ["missing"]).is_ok())
	assert_eq(s.to_dict(), before)
	assert_true(Prisoners.holder_defeated(f.repo, s, "u_a", ["other"], "defeat_one").is_ok())
	assert_eq([Prisoners.given_up(s, "u_a").count, Prisoners.given_up(s, "u_a").to], [10, "other"])
	assert_eq(s.force.prisoner_events["defeat_one"].handover.transferred, 10)
	assert_eq(PrisonerBatch.held_counts(s, "u_a").total(), 0)
	assert_eq(PrisonerBatch.held_counts(s, "other").total(), 10)
	before = s.to_dict()
	assert_true(Prisoners.holder_defeated(f.repo, s, "u_a", ["other"], "defeat_one").is_ok())
	assert_false(Prisoners.holder_defeated(f.repo, s, "u_a", ["rescue"], "defeat_one").is_ok(), "the id stands for another defeat")
	assert_eq(s.to_dict(), before)
	assert_true(Prisoners.holder_defeated(f.repo, s, "other", ["rescue"], "defeat_two").is_ok())
	assert_eq(s.force.prisoner_events["defeat_two"].handover.released, 10)
	assert_eq(s.force.military_cohorts.source_cohort.released, 10)
	assert_eq(s.force.military_cohorts.source_cohort.captured_current, 0)
	assert_eq(MilitaryRoster.living(s, "source"), 0)
	assert_eq(PrisonerBatch.held_counts(s, "rescue").total(), 0)
	before = s.to_dict()
	assert_true(Prisoners.holder_defeated(f.repo, s, "other", ["rescue"], "defeat_two").is_ok())
	assert_true(Prisoners.holder_defeated(f.repo, s, "other", [], "no_prisoners").is_ok())
	assert_eq(s.to_dict(), before)

func test_receivers_must_be_fit_live_land_units() -> void:
	for invalid: String in ["missing", "dead", "fleet", "removed"]:
		var f := _fixture()
		var s: GameState = f.state
		if invalid == "dead":
			s.force.military_cohorts.u_a_cohort.fit = 0
		elif invalid == "fleet":
			s.force.unit_to_write("u_a").is_naval = true
		elif invalid == "removed":
			s.force.regiments.erase("u_a")
		var request := _request()
		request.receivers = {"missing" if invalid == "missing" else "u_a": 1}
		var before := s.to_dict()
		assert_false(BattleCaptives._take(f.repo, s, request).is_ok(), invalid)
		assert_eq(s.to_dict(), before)

func test_save_round_trip_replays_custody_and_defaults_old_keys() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 501)
	var batch := PrisonerBatch.taken("i7", state.force.military_cohorts.values()[0], "origin", "i5", 3, 1, 0, "taken")
	state.force.prisoner_batches = [batch] as Array[PrisonerBatch]
	CustodyEvent.file(state, "i7", {"kind": "capture"}, [batch.id])
	var record := BattleRecord.new()
	record.personnel.att.fit = 3
	state.battle.add_record(record)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(state.to_dict()))
	var restored := SuiteData.load_save(repo, saved)
	assert_eq(StateRecord.save_list(restored.force.prisoner_batches), StateRecord.save_list(state.force.prisoner_batches))
	assert_eq(StateRecord.save_table(restored.force.prisoner_events), StateRecord.save_table(state.force.prisoner_events))
	assert_eq(StateRecord.save_list(restored.battle.battle_records), StateRecord.save_list(state.battle.battle_records))
	for key: String in ["prisoner_batches", "prisoner_events", "battle_records"]:
		saved.erase(key)
	restored = SuiteData.load_save(repo, saved)
	assert_true(restored.force.prisoner_batches.is_empty())
	assert_true(restored.force.prisoner_events.is_empty())
	assert_true(restored.battle.battle_records.is_empty())

func test_battle_receivers_need_actual_opposing_presence() -> void:
	var f := _fixture()
	var s: GameState = f.state
	Battle.take_off(s, Battle.ids(s))
	s.battle.add_battle(Battle.from_dict({"id": 1, "att": {"units": ["source"]}, "def": {"units": ["u_a"]}}))
	var before := s.to_dict()
	assert_false(BattleCaptives._take(f.repo, s, _request()).is_ok())
	assert_eq(s.to_dict(), before)
	var request := _request()
	request.receivers = {"u_a": 1}
	assert_true(BattleCaptives._take(f.repo, s, request).is_ok())

func test_invalid_capture_shapes_are_atomic_and_null_preview_is_empty() -> void:
	for value: int in [0, -1]:
		for part: String in ["share", "men"]:
			var f := _fixture()
			var request := _request()
			if part == "share":
				request.receivers["u_a"] = value
			else:
				request.moves[0].count = value
			var before: Dictionary = f.state.to_dict()
			assert_false(BattleCaptives._take(f.repo, f.state, request).is_ok(), part)
			assert_eq(f.state.to_dict(), before)
	assert_eq(PrisonerBatch.held_counts(null, "u_a").total(), 0)

func test_no_surviving_controller_explicitly_releases_civilians_once() -> void:
	var f := _fixture()
	var s: GameState = f.state
	var request := _request()
	request.receivers = {"u_a": 1}
	assert_true(BattleCaptives._take(f.repo, s, request).is_ok())
	assert_true(Prisoners.holder_defeated(f.repo, s, "u_a", [], "mutual_destruction").is_ok())
	assert_eq([Prisoners.given_up(s, "u_a").count, Prisoners.given_up(s, "u_a").to], [10, ""])
	assert_eq(s.force.military_cohorts.source_cohort.captured_current, 0)
	assert_eq(s.force.military_cohorts.source_cohort.released, 10)
	for batch: PrisonerBatch in s.force.prisoner_batches:
		assert_eq([batch.disposition, batch.holder_code, batch.released_count], ["released", "", batch.initial_count])
		assert_eq(batch.reason, Msg.make("army.personnel.prisoners_unguarded", {"regiment": "u_a"}))
		assert_true("No one is left to guard" in Words.text(NameAnswers._of(f.repo, s), batch.reason))
	var before := s.to_dict()
	assert_true(Prisoners.holder_defeated(f.repo, s, "u_a", [], "mutual_destruction").is_ok())
	assert_eq(s.to_dict(), before)

func test_saved_capture_replays_after_sources_and_holders_change() -> void:
	var f := _fixture()
	var s: GameState = f.state
	var request := _request()
	request.receivers = {"u_a": 1}
	var result := BattleCaptives._take(f.repo, s, request)
	assert_true(result.is_ok())
	var restored := SuiteData.reloaded(s)
	restored.force.regiments.erase("u_a")
	var before := restored.to_dict()
	assert_eq(BattleCaptives._take(f.repo, restored, request).batch_ids, result.batch_ids)
	assert_eq(restored.to_dict(), before)

func test_the_same_men_named_in_parts_are_the_same_capture() -> void:
	var f := _fixture()
	var request := _request()
	var result := BattleCaptives._take(f.repo, f.state, request)
	request.moves = [MenMove.OfCohort.new("source_cohort", "wounded", "captured_current", 2),
		MenMove.OfCohort.new("source_cohort", "fit", "captured_current", 4),
		MenMove.OfCohort.new("source_cohort", "fit", "captured_current", 4)]
	assert_eq(BattleCaptives._take(f.repo, f.state, request).batch_ids, result.batch_ids)

func test_unpinned_named_people_use_stable_ids_and_remaining_slots() -> void:
	var f := _fixture()
	var s: GameState = f.state
	var request := _request()
	request.moves.clear()
	for name: String in ["zeta", "alpha"]:
		var person := Person.new()
		person.id = name
		person.category = "noble"
		s.people.add_person(name, person)
		var id := name + "_cohort"
		var record := s.force.military_cohorts.source_cohort.to_dict()
		record.merge({"id": id, "initial": 1, "fit": 1, "wounded": 0,
			"person_id": name, "identity": "noble"}, true)
		s.force.put_cohort(id, MilitaryCohort.from_dict(record))
		s.force.military_rosters.source.cohort_ids.append(id)
		request.moves.append(MenMove.OfCohort.new(id, "fit", "captured_current", 1))
	assert_true(BattleCaptives._take(f.repo, s, request).is_ok())
	for batch: PrisonerBatch in s.force.prisoner_batches:
		assert_eq(batch.holder_code, "u_a" if "alpha" in batch.named_ids else "u_b")
		assert_eq(batch.nobles, 1)
		assert_eq(batch.initial_count, 1)
