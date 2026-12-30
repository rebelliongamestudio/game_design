extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")

func _fixture() -> Dictionary:
	var repo := SuiteData.repo()
	SuiteData.open_country(repo)
	var state := SuiteData.campaign(repo, 551)
	var codes: Array = state.regiments.keys()
	codes.sort()
	var code := String(codes[0])
	var extra := String(codes[1])
	for unit: String in [code, extra]:
		for id: String in state.military_rosters[unit].cohort_ids:
			state.military_cohorts.erase(id)
		state.military_rosters[unit] = UnitRoster.from_dict({"commander_id": "", "cohort_ids": [unit + ":common", unit + ":noble"]})
		for identity: String in ["common", "noble"]:
			var count := (540 if identity == "common" else 60) if unit == code else (90 if identity == "common" else 10)
			var id := unit + ":" + identity
			state.military_cohorts[id] = MilitaryCohort.from_dict({"id": id, "unit_code": unit, "stage": "active",
				"source_province": state.army_roster[unit].province_code,
				"source_population_field": "rural_population", "family_name": "",
				"identity": "commoner" if identity == "common" else "noble", "initial": count,
				"fit": count, "wounded": 0, "dead": 0, "captured_current": 0, "released": 0})
	var enemy := String(state.foes.keys()[0])
	var battle := Battle.from_dict({"id": 5551, "att": {"units": [code]}, "def": {"units": [enemy]}, "rounds": 0,
		"start_day": state.absolute_day(), "place_x_m": 0, "place_y_m": 0, "town": ""})
	state.battle.add_battle(battle)
	return {"repo": repo, "state": state, "code": code, "extra": extra, "enemy": enemy, "battle": battle}

func test_600_and_700_unique_participants_and_wounded_captives() -> void:
	var report: GDScript = load("res://scripts/kernel/battle/battle_report.gd")
	assert_not_null(report)
	if report == null:
		return
	var f := _fixture()
	report.enroll(f.state, f.battle, f.code, "att")
	var id := String(f.code) + ":common"
	assert_true(MilitaryRoster.transition(f.repo, f.state, "600-losses", [
		MenMove.OfCohort.new(id, "fit", "wounded", 78),
		MenMove.OfCohort.new(id, "fit", "dead", 35),
		MenMove.OfCohort.new(String(f.code) + ":noble", "fit", "wounded", 12),
		MenMove.OfCohort.new(String(f.code) + ":noble", "fit", "dead", 5)], "Authored conservation example").is_ok())
	assert_true(BattleCaptives._take(f.repo, f.state, PrisonerSystem.Capture.new("example-60", 5551, {f.enemy: 1},
		[MenMove.OfCohort.new(id, "fit", "captured_current", 37),
			MenMove.OfCohort.new(id, "wounded", "captured_current", 18),
			MenMove.OfCohort.new(String(f.code) + ":noble", "fit", "captured_current", 3),
			MenMove.OfCohort.new(String(f.code) + ":noble", "wounded", "captured_current", 2)], "Sixty intercepted survivors")).is_ok())
	var totals: Dictionary = report.tally(f.state, f.battle).att.to_dict()
	assert_eq(totals, {"participants": 600, "fit": 430, "wounded": 70, "dead": 40, "captured": 60, "released": 0})
	assert_eq(report.tally(f.state, f.battle, "commoner").att.to_dict(), {"participants": 540, "fit": 390, "wounded": 60, "dead": 35, "captured": 55, "released": 0})
	assert_eq(report.tally(f.state, f.battle, "noble").att.to_dict(), {"participants": 60, "fit": 40, "wounded": 10, "dead": 5, "captured": 5, "released": 0})
	report.enroll(f.state, f.battle, f.extra, "att")
	report.enroll(f.state, f.battle, f.extra, "att")
	var second: Dictionary = report.tally(f.state, f.battle).att.to_dict()
	assert_eq(second.participants, 700)
	assert_eq(second.fit + second.wounded + second.dead + second.captured + second.released, 700)
	var first: Dictionary = report.snapshot(f.repo, f.state, 5551).to_dict()
	var restored := SuiteData.reloaded(f.state)
	var controllers: Array[String] = [f.extra]
	assert_true(PrisonerSystem.holder_defeated(f.repo, restored, f.enemy, controllers, "rescue-for-snapshot").is_ok())
	assert_eq(report.snapshot(f.repo, restored, 5551).to_dict(), first, "The historical snapshot survives later civilian release and save/load")

func test_surrender_captures_all_100_with_their_camp() -> void:
	var f := _fixture()
	var common := StateRecord.edit(f.state.military_cohorts, String(f.code) + ":common") as MilitaryCohort
	common.initial = 90
	common.fit = 70
	common.wounded = 20
	(StateRecord.edit(f.state.military_cohorts, String(f.code) + ":noble") as MilitaryCohort).initial = 10
	(StateRecord.edit(f.state.military_cohorts, String(f.code) + ":noble") as MilitaryCohort).fit = 10
	f.battle.talk.parley = ParleyTerms.from_dict({"agreed": {"surrender": {"policy": "accept"}}, "parties": Battle._members_of(f.battle).to_dict()})
	Regiment.edit_of(f.state, f.code).camp_state = Regiment.from_dict({"camp_state": {"phase": "camped", "site_x_m": 0, "site_y_m": 0}}).camp_state
	var outcome := BattleOrders._surrender(f.repo, f.state, f.battle, "att", "100-survivors")
	assert_true(outcome.is_ok() and outcome.handoff.accepted)
	assert_eq(MilitaryRoster.living(f.state, f.code), 0)
	var held := PrisonerSystem.held_counts(f.state, f.enemy)
	assert_eq(held.total(), 100)
	assert_eq(held.nobles, 10)
	assert_eq(held.wounded, 20)
	assert_true(Battle.by_id(f.state, f.battle.id).att.units.is_empty())
	assert_eq(String(f.state.regiments[f.code].camp_state.phase), "camped")

func test_shared_meal_phase_charges_current_holder_once() -> void:
	var f := _fixture()
	var ai: GDScript = load("res://scripts/kernel/enemy/enemy_host_march.gd")
	assert_true(ai.has_method("eat_day"))
	if not ai.has_method("eat_day"):
		return
	var host: String = f.state.foes[f.enemy].host
	HostIntent.turn(f.repo, f.state, host, EnemyHost.MODE_RETREAT, "test")
	f.state.day = 30
	var enemy_before: int = f.state.foes[f.enemy].supplies
	EnemyAi.step_day(f.repo, f.state)
	assert_eq(f.state.foes[f.enemy].supplies, enemy_before, "AI anticipates its meal without charging before surrender")
	f.state.force.host_to_write(host).put_depot(0)   # no wagons come (HostRoad)
	assert_true(BattleCaptives._take(f.repo, f.state, PrisonerSystem.Capture.new("meal-captives", 5551, {f.enemy: 1},
		[MenMove.OfCohort.new(String(f.code) + ":common", "fit", "captured_current", 60)], "Receiving prisoners before meal")).is_ok())
	var expected := ArmyStores.day_bite(ArmyStores.supply_use(f.repo, Units.row(f.repo, f.enemy, f.state), f.state), 30)
	ai.eat_day(f.repo, f.state)
	assert_eq(f.state.foes[f.enemy].supplies, maxi(0, enemy_before - expected))
	ai.eat_day(f.repo, f.state)
	assert_eq(f.state.foes[f.enemy].supplies, maxi(0, enemy_before - expected), "Saved meal ownership is idempotent")

func test_entry_baseline_excludes_previous_dead_and_captured() -> void:
	var report: GDScript = load("res://scripts/kernel/battle/battle_report.gd")
	var f := _fixture()
	var cohort := StateRecord.edit(f.state.military_cohorts, String(f.code) + ":common") as MilitaryCohort
	cohort.initial = 120
	cohort.fit = 100
	cohort.dead = 10
	cohort.captured_current = 10
	report.enroll(f.state, f.battle, f.code, "att")
	var totals: Dictionary = report.tally(f.state, f.battle).att.to_dict()
	assert_eq(totals.participants, 160, "100 entrants plus the sixty noble entrants")
	assert_eq(totals.dead, 0)
	assert_eq(totals.captured, 0)

func test_departed_personnel_do_not_take_another_battles_losses() -> void:
	var report: GDScript = load("res://scripts/kernel/battle/battle_report.gd")
	assert_true(report.has_method("leave"))
	if not report.has_method("leave"):
		return
	var f := _fixture()
	report.enroll(f.state, f.battle, f.code, "att")
	report.leave(f.state, f.battle, f.code)
	assert_true(MilitaryRoster.transfer_units(f.repo, f.state, "elsewhere-deaths", [MenMove.OfUnit.new(f.code, "fit", "dead", 10)], "Losses after leaving this battlefield").is_ok())
	assert_eq(report.tally(f.state, f.battle).att.dead, 0)
	assert_eq(report.tally(f.state, f.battle).att.fit, 600)
	report.enroll(f.state, f.battle, f.code, "att")
	assert_true(MilitaryRoster.transfer_units(f.repo, f.state, "here-deaths", [MenMove.OfUnit.new(f.code, "fit", "dead", 5)], "Losses after rejoining this battlefield").is_ok())
	var totals: Dictionary = report.tally(f.state, f.battle).att.to_dict()
	assert_eq(totals.participants, 600)
	assert_eq(totals.dead, 5)
	assert_eq(totals.fit, 595)

## Who came wounded is no loss of the battle, whether he lies there still, is healed at the month's turn or is taken.
func test_the_wounded_of_a_battle_are_its_own() -> void:
	var f := _fixture()
	var id := String(f.code) + ":common"
	assert_true(MilitaryRoster.transition(f.repo, f.state, "weeks-before", [MenMove.OfCohort.new(id, "fit", "wounded", 50)], "An earlier battle").is_ok())
	BattleReport._enroll(f.state, f.battle, f.code, "att")
	var told := func() -> Array:
		var men := BattleReport._tally(f.state, f.battle).att
		return [men.participants, men.wounded, men.dead, men.captured]
	assert_eq(told.call(), [600, 0, 0, 0], "no blow was struck")
	assert_true(MilitaryRoster.transfer_units(f.repo, f.state, "round", [MenMove.OfUnit.new(f.code, "fit", "wounded", 20),
		MenMove.OfUnit.new(f.code, "fit", "dead", 5)], "This battle").is_ok())
	assert_eq(told.call(), [600, 20, 5, 0])
	BattleReport.recovered(f.state, ArmySystem.recover_month(f.repo, f.state, Battle.striking(f.state)))
	assert_eq(ArmySystem.wounded_count(f.repo, f.state, f.code), 56, "a fifth are back in the ranks")
	assert_eq(told.call(), [600, 20, 5, 0], "and they are of those who came wounded")
	f.state = SuiteData.reloaded(f.state)
	f.battle = Battle.by_id(f.state, 5551)
	assert_eq(told.call(), [600, 20, 5, 0], "after a load")
	assert_true(BattleCaptives._take(f.repo, f.state, PrisonerSystem.Capture.new("taken", 5551, {f.enemy: 1},
		[MenMove.OfCohort.new(id, "wounded", "captured_current", 40)], "Taken where they lay")).is_ok())
	assert_eq(told.call(), [600, ArmySystem.wounded_count(f.repo, f.state, f.code), 5, 40], "all who lie there still are of this battle")
	var record := BattleReport._snapshot(f.repo, f.state, 5551)
	assert_eq(record.personnel.att.wounded, told.call()[1], "the record, the window and the storm's letter read this one count")

func test_battle_defeat_rescues_custody_before_removing_holder() -> void:
	var f := _fixture()
	assert_true(BattleCaptives._take(f.repo, f.state, PrisonerSystem.Capture.new("held-before-defeat", 5551, {f.enemy: 1},
		[MenMove.OfCohort.new(String(f.code) + ":common", "fit", "captured_current", 60)], "Enemy held sixty prisoners")).is_ok())
	assert_true(MilitaryRoster.transfer_units(f.repo, f.state, "holder-wiped", [MenMove.OfUnit.new(f.enemy, "fit", "dead", MilitaryRoster.fit(f.state, f.enemy))], "The holder is wiped out").is_ok())
	assert_true(PrisonerSystem.settle_unguarded(f.repo, f.state, Battle.fighters(f.state)).is_ok())
	assert_eq(PrisonerSystem.held_counts(f.state, f.enemy).total(), 60, "An active battlefield retains controller-based settlement")
	var result := BattleSystem.step_battle(f.repo, f.state, 5551)
	assert_eq(result.status, "complete")
	assert_eq(PrisonerSystem.held_counts(f.state, f.enemy).total(), 0)
	assert_eq(int(f.state.military_cohorts[String(f.code) + ":common"].released), 60)
	assert_true(f.state.battle.battles.is_empty())
	assert_true(BattleRecord.find(f.state, 5551) != null)

func test_outside_recovery_then_battle_deaths_never_create_negative_survivors() -> void:
	var f := _fixture()
	var id := String(f.code) + ":common"
	var report: GDScript = load("res://scripts/kernel/battle/battle_report.gd")
	var cohort := StateRecord.edit(f.state.military_cohorts, id) as MilitaryCohort
	cohort.fit = 520
	cohort.wounded = 20
	report.enroll(f.state, f.battle, f.code, "att")
	report.leave(f.state, f.battle, f.code)
	assert_true(MilitaryRoster.transition(f.repo, f.state, "outside-heal", [MenMove.OfCohort.new(id, "wounded", "fit", 20)], "Recovery away from this battle").is_ok())
	report.enroll(f.state, f.battle, f.code, "att")
	assert_true(MilitaryRoster.transfer_units(f.repo, f.state, "all-die-after-return", [MenMove.OfUnit.new(f.code, "fit", "dead", 600)], "Final casualties in this battle").is_ok())
	assert_eq(report.tally(f.state, f.battle).att.to_dict(), {"participants": 600, "fit": 0, "wounded": 0, "dead": 600, "captured": 0, "released": 0})

func test_production_day_phases_feed_surrendered_people_only_at_the_new_holder() -> void:
	var f := _fixture()
	f.state.day = 12
	Regiment.edit_of(f.state, f.code).x_m = 0
	Regiment.edit_of(f.state, f.code).y_m = 0
	Regiment.edit_of(f.state, f.enemy).x_m = 1000
	Regiment.edit_of(f.state, f.enemy).y_m = 0
	HostIntent.turn(f.repo, f.state, f.state.foes[f.enemy].host, EnemyHost.MODE_RETREAT, "test")
	f.state.march.supply_lines.clear()
	Regiment.edit_of(f.state, f.code).supplies = 100000
	var engine := TickEngine.new(f.repo)
	var prior_enemy: int = f.state.foes[f.enemy].supplies
	f.state.day_resolution = DayResolution.begin(12, false, f.state.absolute_day())
	_run_phases(engine, f.state, "WORKS", "FIXED_TACTICAL_SUBSTEPS")
	assert_eq(f.state.foes[f.enemy].supplies, prior_enemy)
	f.battle.talk.parley = ParleyTerms.from_dict({"agreed": {"surrender": {"policy": "accept"}}, "parties": Battle._members_of(f.battle).to_dict()})
	assert_true(BattleOrders._surrender(f.repo, f.state, f.battle, "def", "foe-day-surrender").handoff.accepted)
	var expected := ArmyStores.day_bite(ArmyStores.supply_use(f.repo, Units.row(f.repo, f.code, f.state), f.state), 12)
	var restored := SuiteData.reloaded(f.state)
	_run_phases(engine, f.state, "SIEGES", "DAILY_ECONOMY")
	assert_eq(f.state.foes[f.enemy].supplies, prior_enemy, "Captured troops do not eat again at their former unit")
	assert_eq(f.state.regiments[f.code].supplies, 100000 - expected, "One combined meal includes all received captives")
	var resumed := TickEngine.new(f.repo)
	_run_phases(resumed, restored, "SIEGES", "DAILY_ECONOMY")
	assert_eq(restored.regiments[f.code].supplies, f.state.regiments[f.code].supplies)
	assert_eq(restored.foes[f.enemy].supplies, f.state.foes[f.enemy].supplies)

## The day's phases from `first` up to `until`, which is not run.
func _run_phases(engine: TickEngine, state: GameState, first: String, until: String) -> void:
	for phase: String in DayResolution.PHASES.slice(DayResolution.PHASES.find(first), DayResolution.PHASES.find(until)):
		assert_eq(engine._resolve_phase(state, phase).status, Progress.COMPLETE, phase)

func test_day_entry_releases_prisoners_after_the_last_guard_is_lost_outside_battle() -> void:
	var f := _fixture()
	Battle.take_off(f.state, Battle.ids(f.state))
	assert_true(PrisonerSystem.capture(f.repo, f.state, PrisonerSystem.Capture.new("noncombat-holder", 0, {f.enemy: 1},
		[MenMove.OfCohort.new(String(f.code) + ":common", "fit", "captured_current", 60)], "Prisoners before loss of the guards")).is_ok())
	assert_true(MilitaryRoster.transfer_units(f.repo, f.state, "last-guard-deserts", [MenMove.OfUnit.new(f.enemy, "fit", "released", MilitaryRoster.fit(f.state, f.enemy))], "Desertion removes the last fit guard").is_ok())
	var restored := SuiteData.reloaded(f.state)
	TickEngine.new(f.repo).resolve_day(f.state)
	assert_eq(PrisonerSystem.held_counts(f.state, f.enemy).total(), 0)
	assert_eq(int(f.state.military_cohorts[String(f.code) + ":common"].released), 60)
	TickEngine.new(f.repo).resolve_day(restored)
	assert_eq(StateRecord.save_list(restored.prisoner_batches), StateRecord.save_list(f.state.prisoner_batches))
	assert_eq(StateRecord.save_table(restored.prisoner_events), StateRecord.save_table(f.state.prisoner_events))


## A crown unit with no stored row that surrenders is marked captured in its table, not in a row
## nobody keeps.
func test_a_surrendered_unit_with_no_row_is_kept_captured() -> void:
	var f := _fixture()
	f.battle.talk.parley = ParleyTerms.from_dict({"agreed": {"surrender": {"policy": "accept"}}, "parties": Battle._members_of(f.battle).to_dict()})
	f.state.regiments.erase(f.code)
	assert_true(BattleOrders._surrender(f.repo, f.state, f.battle, "att", "no-row").handoff.accepted)
	assert_true(Units.record(f.state, f.code).tie.captured, "the capture is kept")
