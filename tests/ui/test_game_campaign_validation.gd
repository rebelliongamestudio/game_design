extends SessionTest
const SuiteData := preload("res://tests/suite_data.gd")
const Scenario := preload("res://tests/fixtures/battle_scenario.gd")

var _old_data: DataRepository
var _old_maker: Callable

func before_each() -> void:
	_old_data = session.kernel.data
	_old_maker = session.kernel.campaign_maker

func after_each() -> void:
	session.kernel.campaign_maker = _old_maker
	session.run(&"restart")
	session.use_data(_old_data)

func test_rejected_campaign_preserves_the_existing_reign() -> void:
	session.run(&"restart")
	session.use_data(SuiteData.repo())
	session.run(&"adopt_state", [SuiteData.campaign(session.kernel.data, 42)])
	var previous: GameState = session.kernel.state
	session.kernel.campaign_maker = CampaignFactory.new_campaign
	session.kernel.data.balance["army_living_cap_men"] = 0
	session.kernel.data.derived_cache.drop(&"army_split")
	assert_eq(session.run(&"start_campaign", [44]), Kernel.Result.CAMPAIGN_INVALID)
	assert_same(session.kernel.state, previous, "an invalid army configuration must not replace the current campaign")
	assert_false(session.kernel.last_error_detail.is_empty(), "player can see why creation failed")

func test_loading_a_day_half_done_replays_none_of_it() -> void:
	session.run(&"restart")
	session.use_data(SuiteData.repo())
	var state := SuiteData.campaign(session.kernel.data, 42)
	state.day_resolution = DayResolution.begin(state.day, false, state.absolute_day())
	state.day_resolution.phase = "SIEGES"
	state.day_resolution.phase_cursor = DayResolution.PHASES.find("SIEGES")
	state.day_resolution.journal.battles = BattleNews._of_rows([{"kind": "round", "battle_id": 99}])
	var path := "user://half_day_load_test.json"
	assert_true(SaveLoad.save_game(state, path))
	assert_eq(session.run(&"load_campaign", [path]), Kernel.Result.OK, session.kernel.last_error_detail)
	assert_eq(session.kernel.state.day_resolution.to_dict(), state.day_resolution.to_dict())
	assert_eq(StateRecord.save_table(session.kernel.state.force.foes), StateRecord.save_table(state.force.foes), "loading does not move or feed columns")
	assert_eq(session.kernel.state.day, state.day)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func test_unknown_day_protocol_refuses_before_ui_journal_write() -> void:
	session.run(&"restart")
	session.use_data(SuiteData.repo())
	session.run(&"adopt_state", [SuiteData.campaign(session.kernel.data, 42)])
	session.run(&"adopt_state", [session.kernel.state])
	session.fixture(func(s: GameState) -> void:
		var row := DayResolution.begin(s.day, false).to_dict()
		row["protocol_version"] = 999
		s.day_resolution = DayResolution.of_saved(row))
	session.clock.set_speed(4)
	var before := SaveLoad._state_hash(session.kernel.state)
	var result: DayReply = session.run(&"advance_day")
	assert_eq(result.status, "error")
	assert_eq(session.clock.speed, 0)
	assert_eq(SaveLoad._state_hash(session.kernel.state), before, "the UI cannot annotate an unsupported transaction")

func test_failed_personnel_round_pauses_clock_and_preserves_transaction() -> void:
	session.run(&"restart")
	session.use_data(SuiteData.no_clearance(SuiteData.open_country(SuiteData.repo())))
	session.run(&"adopt_state", [Scenario.contact(session.kernel.data, 10)])
	session.run(&"adopt_state", [session.kernel.state])
	session.kernel.data.battle_events.clear()
	var player := String(preload("res://tests/invasion_play.gd").land_regiments(session.kernel.data, 400)[0])
	var at := Units.at_m(session.kernel.data, session.kernel.state, player)
	session.fixture(func(st: GameState) -> void:
		for code: String in st.force.foes:
			preload("res://tests/invasion_play.gd").place(session.kernel.data, st, code, at + Vector2i(140, 0), ArmySystem.ORDER_STANDBY))
	session.fixture(func(st: GameState) -> void: BattleContacts._detect_contacts(session.kernel.data, st))
	session.fixture(func(st: GameState) -> void:
		st.battle.battles[0].att.order = Battle.Order.new("attack")
		st.battle.battles[0].def.order = Battle.Order.new("hold")
		for code: String in st.force.regiments.keys() + st.force.foes.keys():
			var entry := Regiment.edit_of(st, code)
			entry.morale = 80
			entry.supplies = 10000)
	var battle: Battle = session.kernel.state.battle.battles[0]
	var defender := String(battle.def.units[0])
	var cohort := String(session.kernel.state.force.military_rosters[defender]["cohort_ids"][0])
	session.fixture(func(s: GameState) -> void: s.force.cohort_to_write(cohort).source_population_field = "invalid")
	var attacker := String(battle.att.units[0])
	# This injected write failure needs melee damage, independent of ranged reach.
	var fit := ArmySystem.fit_count(session.kernel.data, session.kernel.state, attacker)
	for arm: String in session.kernel.data.arms:
		session.fixture(func(s: GameState) -> void: s.force.unit_to_write(attacker).set_men(arm, 0))
	session.fixture(func(s: GameState) -> void: s.force.unit_to_write(attacker).infantry = fit)
	session.fixture(func(st: GameState) -> void: BattleDeployment._deploy_day(session.kernel.data, st, battle))
	assert_false(BattleEngagement.pairs(session.kernel.data, session.kernel.state, battle).is_empty(), "the two fight today")
	var food := Units.record(session.kernel.state, attacker).supplies
	session.fixture(func(s: GameState) -> void: s.day_resolution = DayResolution.begin(session.kernel.state.absolute_day(), false))
	session.fixture(func(s: GameState) -> void: s.day_resolution.phase = "FIXED_TACTICAL_SUBSTEPS")
	session.fixture(func(s: GameState) -> void: s.day_resolution.phase_cursor = DayResolution.PHASES.find("FIXED_TACTICAL_SUBSTEPS"))
	session.fixture(func(s: GameState) -> void: s.day_resolution.battle_step = "fighting")
	session.fixture(func(s: GameState) -> void: s.day_resolution.battle_ids = [battle.id])
	session.fixture(func(s: GameState) -> void: s.day_resolution.acknowledged_encounters = [battle.id])
	assert_true(session.kernel.state.day_resolution.refusal().is_empty(), "the fixture must reach personnel validation")
	session.clock.set_speed(4)
	var day := session.kernel.state.absolute_day()
	var out: DayReply = session.run(&"advance_day")
	assert_eq(out.status, "error")
	assert_eq(session.clock.speed, 0)
	assert_eq(session.kernel.state.absolute_day(), day)
	assert_eq(session.kernel.state.day_resolution.battle_index, 0)
	assert_eq(battle.rounds, 0)
	assert_eq(Units.record(session.kernel.state, attacker).supplies, food)
	assert_false(Msg.is_blank(out.error))

func test_a_save_whose_army_does_not_hold_together_does_not_replace_the_reign() -> void:
	session.run(&"restart")
	session.use_data(SuiteData.repo())
	session.run(&"adopt_state", [SuiteData.campaign(session.kernel.data, 42)])
	var previous: GameState = session.kernel.state
	var broken := SuiteData.campaign(session.kernel.data, 43)
	broken.force.drop_cohort(broken.force.military_cohorts.keys()[0])
	var path := "user://broken_army.json"
	assert_true(SaveLoad.save_game(broken, path))
	assert_ne(session.run(&"load_campaign", [path]), Kernel.Result.OK)
	assert_same(session.kernel.state, previous)
	assert_false(session.kernel.last_error_detail.is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
