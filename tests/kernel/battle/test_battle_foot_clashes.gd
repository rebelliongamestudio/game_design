extends GutTest
## Which units of foot go at each other today (BattleTacticUse.clashing_foot): the map plays their clash from it.
## It names them only; the day's fight is the same as any other.
const SuiteData := preload("res://tests/suite_data.gd")
const Drawn := preload("res://tests/fixtures/battle_drawn_up.gd")

const SEED := 9471


## Two units of `att` against two of `def`, on the morning the lines close; `tactics`: code index -> tactic.
func _field(att: Array, def: Array, own: String, theirs: String) -> Dictionary:
	var f := Drawn.field(SuiteData.with_standoff(SuiteData.repo()), SEED, att, def, 400)
	f.battle.conduct.tactics = {f.att[0]: own, f.def[0]: theirs}
	return f


func _close(f: Dictionary) -> void:
	while not BattleDeployment._closes_today(f.repo, f.state, f.battle):
		BattleDay._settle_day(f.repo, f.state)
		f.state.day += 1


func _clashes(f: Dictionary) -> Dictionary:
	return BattleTacticUse.clashing_foot(f.repo, f.state, f.battle)


func test_two_units_of_foot_face_to_face_go_at_each_other_once_the_lines_close() -> void:
	var f := _field(["infantry"], ["infantry"], "advance", "turtle")
	while not BattleDeployment._closes_today(f.repo, f.state, f.battle):
		assert_eq(_clashes(f), {}, "nobody goes at anyone out of the stand-off")
		BattleDay._settle_day(f.repo, f.state)
		f.state.day += 1
	var frozen := SaveLoad.state_hash(f.state)
	assert_eq(_clashes(f), {f.att[0]: f.def[0], f.def[0]: f.att[0]}, "from the morning the lines close")
	assert_eq(SaveLoad.state_hash(f.state), frozen, "asking changes nothing")
	BattleDay._settle_day(f.repo, f.state)
	f.state.day += 1
	assert_eq(_clashes(f), {f.att[0]: f.def[0], f.def[0]: f.att[0]}, "and every day they face each other")


func test_any_two_of_the_three_tactics_of_foot() -> void:
	for own: String in ["advance", "guard_flanks", "turtle"]:
		for theirs: String in ["advance", "guard_flanks", "turtle"]:
			var f := _field(["infantry"], ["militia"], own, theirs)
			_close(f)
			assert_eq(_clashes(f).size(), 2, "%s against %s" % [own, theirs])


func test_not_without_both_tactics_and_not_with_horse_or_bows() -> void:
	for row: Array in [["infantry", "infantry", "advance", ""], ["infantry", "cavalry", "advance", "charge"],
			["infantry", "archers", "advance", "volley"], ["cavalry", "cavalry", "charge", "charge"]]:
		var f := _field([row[0]], [row[1]], row[2], row[3])
		if row[3] == "":
			f.battle.conduct.tactics.erase(f.def[0])
		_close(f)
		assert_eq(_clashes(f), {}, str(row))


func test_horse_that_come_at_one_of_them_call_it_off() -> void:
	var f := _field(["infantry", "cavalry"], ["infantry", "infantry"], "advance", "advance")
	f.battle.conduct.tactics[f.att[1]] = "strike_flank"
	_close(f)
	var struck: String = BattleTacticUse.riding_out(f.repo, f.state, f.battle)[f.att[1]].foe
	assert_false(_clashes(f).has(struck), "he who is ridden at stands as he did")
	assert_false(_clashes(f).values().has(struck), "and nobody goes at him")


func test_a_unit_set_to_face_another_file_does_not() -> void:
	var f := _field(["infantry", "infantry"], ["infantry", "infantry"], "advance", "advance")
	f.battle.conduct.tactics[f.att[1]] = "advance"
	f.battle.conduct.tactics[f.def[1]] = "advance"
	_close(f)
	assert_eq(_clashes(f).size(), 4, "two files, two clashes")
	f.battle.conduct.targets[f.att[0]] = f.def[1]
	assert_false(_clashes(f).has(f.att[0]))
	assert_false(_clashes(f).has(f.def[0]), "his own foe has turned from him")
	assert_false(_clashes(f).has(f.def[1]), "and the one set upon is come at from the side")


func test_the_kernels_answer_is_the_same() -> void:
	var f := _field(["infantry"], ["infantry"], "turtle", "guard_flanks")
	_close(f)
	var answers := BattleAnswers.new(f.repo, func() -> GameState: return f.state)
	assert_eq(answers.clashing_foot(f.battle.id), _clashes(f))
	assert_eq(answers.clashing_foot(9999), {})
