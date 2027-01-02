extends GutTest
## Alias reissues must retain the original route budget, including metres walked
## while the replacement courier is pending. 400 + 400 + 77 + 77 + 46 = 1000.
const SuiteData := preload("res://tests/suite_data.gd")
const Personnel := preload("res://tests/kernel/personnel_helpers.gd")
const WarrantGiven := preload("res://tests/fixtures/warrant_given.gd")

## p1 fights f1 and p2 fights f2, whose block (3000 m) touches p1's: the two battles merge.
func _fixture(flip: bool) -> Dictionary:
	var repo := SuiteData.open_country(SuiteData.repo())
	var state := SuiteData.summoned(repo, SuiteData.campaign(repo, 9448))
	SuiteData.no_seats(state) # These encounters contain mobile field columns.
	var mine := state.force.regiments.keys()
	mine.sort()
	var foes := state.force.foes.keys()
	foes.sort()
	var p1 := String(mine[0])
	var p2 := String(mine[1])
	var f1 := String(foes[0])
	var f2 := String(foes[1])
	var at := {p1: Vector2i(0, 0), f1: Vector2i(0, 3000), p2: Vector2i(5000, 20000), f2: Vector2i(3000, 0)}
	for code: String in at:
		var e := Regiment.edit_of(state, code)
		e.x_m = at[code].x
		e.y_m = at[code].y
		Personnel.replace(repo, state, code, 40)
	var b1 := Battle.from_dict({"id": 1, "att": {"units": [f1] if flip else [p1]}, "def": {"units": [p1] if flip else [f1]}, "rounds": 1, "start_day": 5, "town": "",
		"place_x_m": 0, "place_y_m": 0, "parley": {"battle_id": 1, "agreed": {}, "parties": {"att": [f1], "def": [p1]}}})
	var b2 := Battle.from_dict({"id": 2, "att": {"units": [p2]}, "def": {"units": [f2]}, "rounds": 3, "start_day": 3,
		"town": "", "place_x_m": 80, "place_y_m": 0, "parley": {"battle_id": 2, "agreed": {}, "parties": {"att": [p2], "def": [f2]}}})
	Battle.take_off(state, Battle.ids(state))
	state.battle.add_battle(b1)
	state.battle.add_battle(b2)
	state.tick = 1
	state.day = 7
	state.realm.treasury = 100
	for b: Battle in state.battle.battles:
		BattleFormation._ensure(b)
		BattleReport._enroll(state, b, String(b.att.units[0]), "att")
		BattleReport._enroll(state, b, String(b.def.units[0]), "def")
		BattleDeployment._choose_ground(repo, state, b)
	return {"repo": repo, "state": state, "p1": p1, "p2": p2, "f1": f1, "f2": f2}


func _receive(f: Dictionary, id: String, extra: Dictionary = {}) -> UnitTask:
	var order := {"id": id, "unit": f.p2, "battle_id": 2, "task": "pursue",
		"target_unit": f.f2, "max_route_m": 1000}
	order.merge(extra, true)
	assert_true(BattleTaskSystem.issue_task(f.repo, f.state, order).is_ok())
	return BattleTaskSystem.deliver_task(f.repo, f.state, id)

func test_alias_reissue_keeps_pending_metres_and_stops_the_real_walk_after_json() -> void:
	for flip: bool in [false, true]:
		var f := _fixture(flip)
		assert_eq(_receive(f, "original").status, "received")
		assert_false(BattleTaskSystem.credit_pursuit(f.repo, f.state, f.p2, 400))
		assert_eq(BattleMerge._day(f.repo, f.state).size(), 1)
		assert_eq(Battle.canonical(f.state, 2), 1)
		var req := ActionRequest.make("BATTLE_TASK", {"request_id": "reissue", "regiment": f.p2,
			"battle_id": 1, "task": "pursue", "target_unit": f.f2, "max_route_m": 1000})
		assert_eq(WarrantGiven.give(f.repo, f.state, req), "reissue")
		assert_eq(BattleTaskSystem._current(f.state, f.p2).request.id, "original")
		assert_false(BattleTaskSystem.credit_pursuit(f.repo, f.state, f.p2, 400))
		f.state = SuiteData.reloaded(f.state)
		assert_eq(BattleTaskSystem.deliver_task(f.repo, f.state, "reissue").status, "received")
		var current := BattleTaskSystem._current(f.state, f.p2)
		assert_eq(current.pursuit.route_m, 800)
		assert_eq(current.pursuit.start_x_m, 5000)
		assert_eq(current.pursuit.start_y_m, 20000)
		assert_eq(current.request.max_route_m, 1000)
		assert_eq(f.state.battle.unit_tasks[f.p2].orders.original.status, "replaced")
		var before: Dictionary = f.state.to_dict()
		BattleTaskSystem.deliver_task(f.repo, f.state, "original")
		assert_eq(f.state.to_dict(), before, "late delivery cannot replace the newer task")
		_walk_to_bound(f)

func _walk_to_bound(f: Dictionary) -> void:
	var repo: DataRepository = f.repo
	var state: GameState = f.state
	SuiteData.flat_ground(repo)
	for arm in repo.arm_rules:
		repo.arm_rules[arm].km_per_day = 1
	repo.balance["army_clearance_on"] = 0.0
	repo.balance["army_supply_per_head_permille"] = 3000 # 1000 commoners still use 3000 a month.
	assert_true(Personnel.add(repo, state, f.p2, 960).is_ok())   # 1000 with those it has
	var entry := Regiment.edit_of(state, f.p2)
	entry.morale = 100
	entry.training = 100
	entry.carry_days = 10
	entry.supplies = 1000
	entry.x_m = 1000000
	entry.y_m = 1000000
	entry.dest_x_m = 1000000
	entry.dest_y_m = 1000000
	state.tick = 1
	state.day = 10
	Battle.take_off(state, Battle.ids(state)) # after disengagement, the received pursuit uses the ordinary march
	ArmyRoute.set_march_m(repo, state, f.p2, Vector2i(1002300, 1000000))
	var tx := DayResolution.begin(state.day, false, state.absolute_day(), int(repo.bal("battle_substeps")))
	tx.march_entries[f.p2] = DayColumn.of_unit(state.force.regiments[f.p2], ArmyMarch.day_walk_budget(repo, state, f.p2))
	state.day_resolution = tx
	for i: int in range(10):
		ArmyMarch._march_day_saved(repo, state, 10, i, tx.march_entries)
	entry = state.force.regiments[f.p2]
	assert_eq(int(entry.x_m) - 1000000, 200, "the third substep clips to the remaining 46 m of the original budget")
	assert_eq(entry.order, ArmySystem.ORDER_GARRISON)
	assert_eq(BattleTaskSystem._current(state, f.p2).status, "bounded")
	assert_eq(BattleTaskSystem._current(state, f.p2).pursuit.route_m, 1000)

func test_alias_reissue_canonical_region_keeps_progress_but_new_limits_or_target_restart() -> void:
	var f := _fixture(true)
	var codes: Array = f.repo.provinces.keys()
	codes.sort()
	f.state.force.unit_to_write(f.p2).province_code = String(codes[0])   # off the land a unit counts as in its own province
	var here := ArmyTerrain.province_of(f.repo, f.state, Units.row(f.repo, f.p2, f.state))
	var other := String(codes[0]) if String(codes[0]) != here else String(codes[1])
	var region := here + "|" + other if here < other else other + "|" + here
	_receive(f, "original", {"region": region})
	assert_false(BattleTaskSystem.credit_pursuit(f.repo, f.state, f.p2, 800))
	BattleMerge._day(f.repo, f.state)
	var same := _receive(f, "same", {"battle_id": 1,
		"region": other + "|" + here + "|" + other})
	assert_eq(same.pursuit.route_m, 800)
	assert_eq(same.request.region, region)
	var outside := ""
	for code: String in codes:
		if code != here and code != other:
			outside = code
			break
	assert_ne(outside, "")
	var away := Regiment.edit_of(f.state, f.p2)
	away.x_m = 100000000
	away.y_m = 100000000
	away.order = ArmySystem.ORDER_MARCH
	f.state.force.unit_to_write(f.p2).province_code = outside
	assert_true(BattleTaskSystem.credit_pursuit(f.repo, f.state, f.p2, 0))
	assert_eq(BattleTaskSystem._current(f.state, f.p2).status, "bounded")
	assert_eq(f.state.force.regiments[f.p2].order, ArmySystem.ORDER_GARRISON)
	assert_eq(BattleTaskSystem._combat_action(f.repo, f.state, f.state.battle.battles[0], f.p2).kind, "hold")
	for patch: Dictionary in [{"max_route_m": 2000}, {"region": other}, {"target_unit": f.f1}]:
		f.state.force.unit_to_write(f.p2).province_code = here
		Regiment.edit_of(f.state, f.p2).x_m = 5000
		Regiment.edit_of(f.state, f.p2).y_m = 20000
		_receive(f, "base_" + str(patch), {"region": region})
		assert_false(BattleTaskSystem.credit_pursuit(f.repo, f.state, f.p2, 10))
		var changed := {"region": region}
		changed.merge(patch, true)
		var fresh := _receive(f, "new_" + str(patch), changed)
		assert_eq(fresh.pursuit.route_m, 0)

func test_a_distinct_battle_starts_a_new_pursuit() -> void:
	var f := _fixture(false)
	_receive(f, "original")
	assert_false(BattleTaskSystem.credit_pursuit(f.repo, f.state, f.p2, 400))
	f.state.battle.battles[1].id = 3 # another encounter, with no alias connecting the two
	Regiment.edit_of(f.state, f.p2).x_m = 6000
	var fresh := _receive(f, "new_battle", {"battle_id": 3})
	assert_eq(fresh.status, "received")
	assert_eq(fresh.pursuit.route_m, 0)
	assert_eq(fresh.pursuit.start_x_m, 6000)
