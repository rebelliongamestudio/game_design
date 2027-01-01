extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const Rows := preload("res://tests/view_rows.gd")
## Formations are retired in ordinary play — no order is
## accepted, no saved deployment adds a combat factor, old records still load.

func test_foes_far_off_on_either_side_do_not_flank() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.summoned(repo, SuiteData.campaign(repo, 97))
	var ours := state.force.regiments.keys()
	ours.sort()
	var foes := state.force.foes.keys()
	foes.sort()
	var code := String(ours[0])
	Regiment.edit_of(state, code).x_m = 1000
	Regiment.edit_of(state, code).y_m = 0
	Regiment.edit_of(state, foes[0]).x_m = 0
	Regiment.edit_of(state, foes[0]).y_m = 0
	Regiment.edit_of(state, foes[1]).x_m = 2000
	Regiment.edit_of(state, foes[1]).y_m = 0
	var battle := Battle.from_dict({"att": {"units": [code]}, "def": {"units": [foes[0], foes[1]]}, "place_x_m": 0, "place_y_m": 0, "town": ""})
	BattleDeployment._lay_out(repo, state, battle)
	assert_false(BattleEngagement._flanked(repo, state, battle, battle.att.units), "nobody has closed yet")

func _unit_fixture() -> Dictionary:
	var repo := SuiteData.repo()
	var state := SuiteData.summoned(repo, SuiteData.campaign(repo, 981))
	var codes := state.force.regiments.keys()
	codes.sort()
	var battle := Battle.from_dict({"id": 981, "att": {"units": [codes[0], codes[1]]}, "def": {"units": [state.force.foes.keys()[0]]},
		"place_x_m": 0, "place_y_m": 0, "town": ""})
	Battle.take_off(state, Battle.ids(state))
	state.battle.add_battle(battle)
	BattleFormation._ensure(battle)
	return {"repo": repo, "state": state, "battle": battle, "a": String(codes[0]), "b": String(codes[1])}

func test_every_formation_is_refused_without_mutation() -> void:
	var f := _unit_fixture()
	var before := SaveLoad._state_hash(f.state)
	for formation: String in f.repo.battle_formations:
		assert_eq(BattleFormation._refusal(f.repo, f.state, 981, "att", formation, f.a), Msg.make(BattleFormation._RETIRED))
	assert_eq(SaveLoad._state_hash(f.state), before)
	assert_eq(BattleFormation._refusal(f.repo, f.state, 12345, "att", "line"), Msg.make("order.refused.formation_army_left"),
		"a missing battlefield keeps its own reason")

func test_saved_deployments_add_no_combat_factor_and_round_trip() -> void:
	var f := _unit_fixture()
	f.battle.att.formation = null
	f.battle.def.formation = null
	var plain := BattleRounds._unit_strength(f.repo, f.state, f.a, Callable(), false).power
	BattleFormation._ensure(f.battle)
	f.battle.att.formation.current = "wedge"
	f.battle.att.formation.target = "line"
	f.battle.att.formation.disorder_until = f.state.absolute_day() + 10
	f.battle.conduct.unit_formations[f.a] = f.battle.att.formation.clone() as Battle.Formation
	f.battle.conduct.unit_formations[f.a].current = "line"
	for attacking: bool in [false, true]:
		var strength := BattleRounds._unit_strength(f.repo, f.state, f.a, Callable(), attacking)
		assert_false(strength.factors.any(func(factor: BattleStrength.Factor) -> bool:
			return factor.source.begins_with("formation:")), "no formation factor")
	assert_eq(BattleRounds._unit_strength(f.repo, f.state, f.a, Callable(), false).power, plain,
		"an old saved line and its disorder change nothing")
	var restored := SuiteData.reloaded(f.state)
	assert_eq(Rows.of(restored.battle.battles[0].conduct.unit_formations), Rows.of(f.battle.conduct.unit_formations), "old records load unchanged")
	BattleSystem.finish_day(f.repo, f.state)
	assert_eq(f.battle.att.formation.current, "wedge", "nothing advances a retired deployment")
