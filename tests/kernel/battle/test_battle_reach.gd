extends GutTest
## A round is fought only when somebody is in contact or in range, and a pursuit closes on
## the unit that withdraws or the battle ends (BattleSystem._fight, BattleDeployment._pursue).
const SuiteData := preload("res://tests/suite_data.gd")
const Personnel := preload("res://tests/kernel/personnel_helpers.gd")


## One unit of foot a side, 100 fit men each, in the open: the crown's `a` attacks from
## `apart_m` east of the foe, which holds at the origin. No stand-off unless asked for.
func _fixture(apart_m := 4000, standoff := false) -> Dictionary:
	var repo := SuiteData.open_country(SuiteData.repo())
	if standoff:
		SuiteData.with_standoff(repo)
	var state := SuiteData.campaign(repo, 896)
	SuiteData.no_seats(state)
	var codes := state.force.regiments.keys()
	codes.sort()
	var a := String(codes[0])
	var enemy := String(state.force.foes.keys()[0])
	var battle := Battle.from_dict({"id": 896, "att": {"units": [a], "order": {"kind": "attack"}}, "def": {"units": [enemy], "order": {"kind": "hold"}}, "rounds": 0, "start_day": state.absolute_day(),
		"town": "", "place_x_m": 0, "place_y_m": 0})
	for code: String in [a, enemy]:
		for arm: String in repo.arms:
			state.force.unit_to_write(code).set_men(arm, 0)
		state.force.unit_to_write(code).infantry = 500
		assert_true(Personnel.replace(repo, state, code, 100).is_ok())
		var entry := Regiment.edit_of(state, code)
		entry.supplies = 100000
		entry.morale = 100
		entry.order = ArmySystem.ORDER_GARRISON
		entry.x_m = apart_m if code == a else 0
		entry.y_m = 0
	Battle.take_off(state, Battle.ids(state))
	state.battle.add_battle(battle)
	BattleFormation._ensure(battle)
	BattleDeployment._choose_ground(repo, state, battle)
	return {"repo": repo, "state": state, "a": a, "enemy": enemy, "battle": battle, "events": [] as Array[BattleNews]}


func _at(f: Dictionary, code: String) -> Vector2i:
	return Units.at_m(f.repo, f.state, code)


## The foe withdraws but its march is held: it stands where it is, as a unit does that is
## halted before its own side's camps.
func _held_withdrawal(f: Dictionary) -> void:
	var entry := Regiment.edit_of(f.state, f.enemy)
	entry.tie.battle_retreat = true
	entry.tie.withdrawal_cause = "retreat"
	entry.order = ArmySystem.ORDER_MARCH
	entry.dest_x_m = -60000
	entry.dest_y_m = 0


## The crown's unit is ordered after it.
func _pursue(f: Dictionary) -> void:
	assert_true(BattleTaskSystem.issue_task(f.repo, f.state, {"id": "p", "unit": f.a, "battle_id": 896, "task": "pursue"}).is_ok())
	BattleTaskSystem.deliver_task(f.repo, f.state, "p")


## One battle day without the marches: the deployment step, then the fight.
func _day(f: Dictionary) -> bool:
	f.state.day += 1
	BattleDeployment._deploy_day(f.repo, f.state, f.battle)
	return bool(BattleSystem._fight(f.repo, f.state, f.battle, f.events).get("ended", false))


func _rounds(f: Dictionary) -> Array:
	return (f.events as Array).filter(func(e: BattleNews) -> bool: return e.kind == "round")


func _lost(round: BattleNews.Round) -> int:
	var lost := 0
	for code in round.results:
		lost += round.results[code].dead + round.results[code].wounded
	return lost


func test_a_field_battle_fights_no_round_out_of_reach() -> void:
	var f := _fixture()
	var rng: Dictionary = f.state.rng.to_dict()
	var supplies := Units.record(f.state, f.a).supplies
	BattleSystem._fight(f.repo, f.state, f.battle, f.events)
	assert_eq(f.battle.rounds, 0, "4 km apart: no round")
	assert_eq(f.state.rng.to_dict(), rng, "no draw")
	assert_eq(Units.record(f.state, f.enemy).morale, 100, "no verdict on anyone's morale")
	assert_eq(Units.record(f.state, f.a).supplies, supplies, "and no attack to feed")
	for i in 4:
		_day(f)
	assert_gt(_rounds(f).size(), 0, "the attack closes and is fought")
	assert_gt(_lost(_rounds(f)[0]), 0, "its first round costs men")


func test_a_pursuit_closes_on_a_withdrawal_that_is_held() -> void:
	for standoff: bool in [false, true]:
		var f := _fixture(4000, standoff)
		_held_withdrawal(f)
		_pursue(f)
		var ended := false
		for i in 6:
			ended = _day(f) or ended
		assert_false(ended, "the battle stands while the pursuit closes and fights")
		assert_true(BattleEngagement.reaches(f.repo, f.state, f.a, f.enemy), "the pursuer reaches it")
		assert_gt(_rounds(f).size(), 0, "and fights it")
		for round: BattleNews.Round in _rounds(f):
			assert_gt(_lost(round), 0, "round %d costs men" % round.round)


func test_a_pursuer_steps_no_farther_than_a_days_deployment() -> void:
	var f := _fixture(9000)
	_held_withdrawal(f)
	_pursue(f)
	f.state.day += 1
	BattleDeployment._deploy_day(f.repo, f.state, f.battle)
	assert_eq(_at(f, f.a), Vector2i(9000 - int(f.repo.bal("battle_deploy_step_m")), 0))
	assert_eq(_at(f, f.enemy), Vector2i.ZERO, "the withdrawing unit moves by its march alone")


func test_a_pursuit_that_cannot_close_ends_the_battle() -> void:
	var f := _fixture(4900)
	_held_withdrawal(f)
	_pursue(f)
	# Five 1000 m cells along x, the one at 3000..3999 water: the step into contact enters it.
	f.repo.balance["army_march_grid_px"] = 1.0
	MarchPath._use(f.repo, MarchPath._build(f.repo, 5, 1, 1000, PackedByteArray([0, 0, 0, 255, 0])))
	var ended := false
	var days := 0
	while not ended and days < 10:
		ended = _day(f)
		days += 1
	assert_eq(_at(f, f.a), Vector2i(4900, 0), "water between them")
	assert_true(ended, "a battle nobody can fight is not kept")
	assert_eq(days, int(f.repo.bal("battle_quiet_end_days")) + 1, "ended once it stood quiet")
	assert_eq(_rounds(f).size(), 0)
	assert_false(Units.record(f.state, f.enemy).tie.holds("battle_retreat"), "the withdrawal is over")
	assert_eq(Units.record(f.state, f.enemy).tie.let_go, [f.a], "let go on its march")


func test_nobody_follows_a_withdrawal_under_way_unbidden() -> void:
	var f := _fixture()
	_held_withdrawal(f)
	f.state.day += 1
	BattleDeployment._deploy_day(f.repo, f.state, f.battle)
	assert_eq(_at(f, f.a), Vector2i(4000, 0))


func test_a_bounded_pursuit_stops_at_its_farthest() -> void:
	var f := _fixture(4900)
	_held_withdrawal(f)
	f.battle.att.order = Battle.Order.new("hold")
	var order := {"id": "p", "unit": f.a, "battle_id": 896, "task": "pursue", "max_route_m": 1000}
	assert_true(BattleTaskSystem.issue_task(f.repo, f.state, order).is_ok())
	BattleTaskSystem.deliver_task(f.repo, f.state, "p")
	var ended := false
	while not ended and int(f.state.day) < 20:
		ended = _day(f)
		assert_eq(_at(f, f.a), Vector2i(3900, 0), "1 000 m and no farther")
	assert_true(ended, "nobody pursues any more: the battle ends")


func test_pursuing_archers_stop_within_their_reach() -> void:
	var f := _fixture()
	f.state.force.unit_to_write(f.a).infantry = 0
	f.state.force.unit_to_write(f.a).archers = 500
	assert_eq(BattleRanged._share(f.repo, f.state, f.a), 1000)
	_held_withdrawal(f)
	_pursue(f)
	for i in 4:
		_day(f)
	assert_false(BattleCells.touch(f.repo, _at(f, f.a), _at(f, f.enemy)), "never into contact")
	assert_true(BattleRanged._fires(f.repo, f.state, f.battle, f.a), "in range and shooting")
	assert_gt(_rounds(f).size(), 0)
	for round: BattleNews.Round in _rounds(f):
		assert_gt(_lost(round), 0, "round %d costs men" % round.round)


## Only a field battle has pursuers: at a town the defenders keep their posts and SiegeStorm
## brings the stormers up.
func test_nobody_pursues_in_a_battle_at_a_town() -> void:
	var f := _fixture(4900)
	_held_withdrawal(f)
	f.battle["town"] = String(f.repo.burgs.keys()[0])
	var ended := false
	var days := 0
	while not ended and days < 10:
		ended = _day(f)
		days += 1
		assert_eq(_at(f, f.a), Vector2i(4900, 0))
	assert_true(ended, "nobody closes: the days are quiet and the battle ends")
	assert_eq(days, int(f.repo.bal("battle_quiet_end_days")) + 1)
