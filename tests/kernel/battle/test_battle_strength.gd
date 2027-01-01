extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")

func _factor(category: String, source: String, permille: int) -> BattleStrength.Factor:
	return BattleStrength.Factor.new(category, source, permille, "Strength fixture: " + source)


func _power(base: int, factors: Array[BattleStrength.Factor]) -> int:
	return BattleStrength._combine(base, factors, 0, 3000).power


func test_fixed_category_order_truncates_each_stage_and_keeps_reasons() -> void:
	var factors: Array[BattleStrength.Factor] = [_factor("discipline", "discipline", 1000),
		_factor("morale", "morale", 900), _factor("training", "training", 800)]
	var result := BattleStrength._combine(641, factors, 0, 3000)
	assert_eq(result.power, 460, "641 * 800 / 1000 = 512; 512 * 900 / 1000 = 460, not the 461 of one rounding")
	assert_eq(result.factors.map(func(factor: BattleStrength.Factor) -> String: return factor.source), ["training", "morale", "discipline"])
	assert_eq(result.factors[0].reason, "Strength fixture: training")
	assert_eq(factors[0].source, "discipline", "the caller's list stays as it was")


func test_same_category_adds_deviations_and_applies_only_once() -> void:
	var factors: Array[BattleStrength.Factor] = [_factor("formation_terrain", "terrain", 1100),
		_factor("formation_terrain", "formation", 1200)]
	assert_eq(_power(630, factors), 819, "630 * (1000 + 100 + 200) / 1000")
	factors.reverse()
	assert_eq(_power(630, factors), 819)


func test_category_clamps_once_after_merging() -> void:
	assert_eq(_power(630, [_factor("action", "positive", 5000), _factor("action", "negative", -1000)]), 1890)
	assert_eq(_power(630, [_factor("action", "large", 9000)]), 1890)
	assert_eq(_power(630, [_factor("supply", "empty", -100)]), 0)


func test_what_is_no_factor_is_refused() -> void:
	var good := _factor("training", "training", 1000)
	assert_true(BattleStrength._combine(630, [good], 0, 3000).is_ok())
	assert_false(BattleStrength._combine(630, [good, _factor("morale", "training", 1000)], 0, 3000).is_ok(), "one source twice")
	assert_false(BattleStrength._combine(630, [_factor("weather", "rain", 1000)], 0, 3000).is_ok(), "no such category")
	assert_false(BattleStrength._combine(630, [_factor("training", " ", 1000)], 0, 3000).is_ok(), "no source")
	assert_false(BattleStrength._combine(630, [BattleStrength.Factor.new("training", "training", 1000, "")], 0, 3000).is_ok(), "no reason")
	assert_false(BattleStrength._combine(630, [good], 3000, 0).is_ok(), "bounds the wrong way round")
	assert_false(BattleStrength._combine(-1, [], 0, 3000).is_ok())
	assert_eq(_power(630, []), 630)


## A 600-man infantry regiment (570 commoners, 30 nobles: base 630) at training 30, morale 80,
## full supplies, on flat ground with no matchup, terrain or works tables: [repo, state, code].
func _unit_fixture() -> Array:
	var repo := SuiteData.flat_ground(SuiteData.repo())
	var state := SuiteData.campaign(repo, 7)
	repo.balance["battle_strength_factor_min_permille"] = 0
	repo.balance["battle_strength_factor_max_permille"] = 3000
	state.force.military_rosters.clear()
	state.force.military_cohorts.clear()
	state.force.military_events.clear()
	var codes := state.force.regiments.keys()
	codes.sort()
	var code := ""
	for candidate: String in codes:
		if not Units.is_naval(repo, candidate, state):
			code = candidate
			break
	var row := state.force.unit_to_write(code)
	for arm: String in repo.arms:
		row.set_men(arm, 0)
	row.infantry = 600
	repo.arms["infantry"].crew = 1
	repo.army_matchups.clear()
	repo.army_terrain.clear()
	repo.army_town_defence.clear()
	var province := String(state.land.provinces_of(repo.resolve_realm("player_realm"))[0])
	state.land.set_people(province, "rural_population", 10000)
	repo.balance["recruitment_eligible_permille"] = 1000
	for pair: Array in [["commoner", 570], ["noble", 30]]:
		var identity := String(pair[0])
		var raised := MilitaryRoster.mobilize(repo, state, "strength:" + identity, [MilitaryCohort.of(identity, code, province, "rural_population", identity, int(pair[1]))], "Strength test enlistment")
		assert_true(raised.is_ok(), str(raised.error))
	Regiment.edit_of(state, code).training = 30
	Regiment.edit_of(state, code).morale = 80
	Regiment.edit_of(state, code).supplies = 100000
	return [repo, state, code]

func test_unit_applies_identity_training_morale_discipline_supply_and_action_once() -> void:
	var fixture := _unit_fixture()
	var repo: DataRepository = fixture[0]
	var state: GameState = fixture[1]
	var code: String = fixture[2]
	var row := state.force.unit_to_write(code)
	var extra: Array[BattleStrength.Factor] = [_factor("action", "action:attack", 800)]
	var result := BattleStrength.unit(repo, state, code, true, extra)
	assert_true(result.is_ok(), str(result.error))
	assert_eq(result.base, 630, "570 commoners + 30 nobles at double equipment power")
	assert_eq(result.power, 380, "630 -> 504 training -> 453 morale -> 475 discipline -> 380 action")
	Regiment.edit_of(state, code).supplies = 0
	assert_eq(BattleStrength.unit(repo, state, code, true).power, 0)
	Regiment.edit_of(state, code).supplies = 100000
	row.infantry = 0
	row.fleet = 20
	repo.arms["fleet"].crew = 30
	var fleet := BattleStrength.unit(repo, state, code, true)
	assert_eq(fleet.base, 21, "20 equipment * 1050 identity / 1000, never 600 crew power")
	assert_eq(fleet.power, 14, "21 -> 16 training -> 14 morale -> 14 discipline")
	var duplicate: Array[BattleStrength.Factor] = [_factor("training", "unit:training", 1000)]
	assert_false(BattleStrength.unit(repo, state, code, true, duplicate).is_ok())
	assert_eq(extra.size(), 1, "the caller's list stays as it was")

## A unit attacking a town
## gets its arm's army_town_defence attack_permille for the town's works; nobody else does.
func test_unit_storming_weights_attack_permille_for_the_attacker_only() -> void:
	var fixture := _unit_fixture()
	var repo: DataRepository = fixture[0]
	var state: GameState = fixture[1]
	var code: String = fixture[2]
	var row := state.force.unit_to_write(code)
	var towns := repo.burgs.keys()
	towns.sort()
	var town := String(towns[0])
	SuiteData.own(repo.burgs, town)
	repo.burgs[town].features = ["walls"]
	var label := repo.burgs[town].label
	repo.army_town_defence["walls|axemen"] = SuiteData.filled(FightFactor.new(), {"defend": 1150, "attack": 1200})
	repo.army_town_defence["walls|infantry"] = SuiteData.filled(FightFactor.new(), {"defend": 1300, "attack": 1000})
	repo.arms["axemen"].crew = 1
	state.battle.add_battle(Battle.from_dict({"id": 1, "att": {"units": [code]}, "def": {"units": ["strength_foe"]}, "town": town}))
	row.infantry = 0
	row.axemen = 600
	var axes := BattleStrength.unit(repo, state, code, true)
	assert_true(axes.is_ok(), str(axes.error))
	assert_eq(axes.power, 570, "630 -> 504 training -> 453 morale -> 475 discipline -> 570 terrain 1000 + storming 1200")
	var storm := _source(axes, "town:storming")
	assert_eq(storm.permille, 1200)
	assert_eq(storm.category, "formation_terrain")
	assert_eq(storm.reason, Msg.make("battle.reason.storming", {"works": "walls", "town": town, "items": ["axemen 1200"]}))
	assert_eq(Words.text(NameAnswers._of(repo, state), storm.reason), "storming the walls of %s (axemen 1200)" % label)
	row.axemen = 0
	row.infantry = 600
	var foot := BattleStrength.unit(repo, state, code, true)
	assert_eq(foot.power, 475, "infantry storm at 1000: no change")
	assert_eq(_source(foot, "town:storming").permille, 1000)
	assert_eq(_source(foot, "town:storming").reason, Msg.make("battle.reason.storming", {"works": "walls", "town": town, "items": ["infantry 1000"]}))
	assert_null(_source(BattleStrength.unit(repo, state, code, false), "town:storming"), "holding this round: no storming")
	row.infantry = 0
	row.axemen = 600
	state.battle.battles[0].att.units.assign(["strength_foe"])
	state.battle.battles[0].def.units.assign([code])
	var sally := BattleStrength.unit(repo, state, code, true)
	assert_eq(sally.power, 475, "a defender attacking out of its town gets no storming factor")
	assert_null(_source(sally, "town:storming"))

func _source(result: BattleStrength.Strength, source: String) -> BattleStrength.Factor:
	for factor in result.factors:
		if factor.source == source:
			return factor
	return null
