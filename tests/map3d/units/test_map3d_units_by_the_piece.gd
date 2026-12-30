extends SessionTest
## The day a state asks for new pieces they are made one a step, hidden, and what is drawn changes for all of them in
## one frame (Map3DUnitBuild.ready_next, the cut): a battle that begins never shows half its units formed up.

const FixtureWorld := preload("res://tests/map3d/fixture_world.gd")
const UNITS := 4

var _share: FrameShare
var _codes: Array[String] = []


func before_all() -> void:
	FixtureWorld.open_in_views()


func after_all() -> void:
	FixtureWorld.close_in_views()


func after_each() -> void:
	LookTables.numbers["frame_share_ms"] = 0.0


## The units of a new reign's map, shown and settled, a step of shared work a frame from here on.
func _units() -> Map3DLayerUnits:
	session.run(&"start_campaign", [42])
	var v := map_view()
	v.size = Vector2(800, 450)
	add_child_autofree(v)
	v.activate()
	v.set_military(true)
	v.set_process(false)
	var units := v._units as Map3DLayerUnits
	units.set_shown(true)
	units.step(0.0)
	_codes.clear()
	for code: String in units._build.live:
		if _codes.size() < UNITS and session.kernel.units.row(code) != null:
			_codes.append(code)
	assert_eq(_codes.size(), UNITS)
	LookTables.numbers["frame_share_ms"] = 6.0
	_share = autofree(FrameShare.new())
	_share.steps_a_frame = 1
	units.ctx.share = _share
	return units


## The first `count` of `_codes` stand in a battle, in one line.
func _fight(count: int) -> void:
	session.fixture(func(st: GameState) -> void:
		var row := Units.row(session.kernel.data, _codes[0], st)
		var cells := {}
		for i in count:
			cells[_codes[i]] = {"line": BattleCells.FRONT, "file": i}
		var battle := Battle.from_dict({"id": 1, "town": "", "rounds": 0, "place_x_m": int(row.x), "place_y_m": int(row.y), "att": {"units": []},
			"def": {"units": _codes.slice(0, count)}, "deployment_axis_deg": 0, "cells": cells, "cells_version": 1})
		for i in count:
			BattleReport._enroll(st, battle, _codes[i], "def")
		Battle.take_off(st, Battle.ids(st))
		st.battle.add_battle(battle))


func _nodes(units: Map3DLayerUnits) -> Array:
	return _codes.map(func(code: String) -> int: return units.built_piece(code).build.node.get_instance_id())


func _formed(units: Map3DLayerUnits) -> int:
	return _codes.filter(func(code: String) -> bool: return units.built_piece(code).in_battle()).size()


## Frames until nothing is left to do; the most nodes that came under the layer in one of them.
func _settle(units: Map3DLayerUnits, each: Callable) -> int:
	var most := 0
	for i in 2000:
		units.step(0.0)
		var before := units.get_child_count()
		_share.share_out()
		most = maxi(most, units.get_child_count() - before)
		each.call()
		if units._build.roster_was == Map3DUnitBuild.roster_key(units.game) and units._walk.next_owed() == "" \
				and not units.__recut.pending:
			return most
	fail_test("it never came to an end")
	return most


func test_a_battles_units_form_up_in_one_frame_though_made_one_by_one() -> void:
	var units := _units()
	var were := _nodes(units)
	_fight(UNITS)
	var seen := {}
	var most := _settle(units, func() -> void:
		var formed := _formed(units)
		seen[formed] = int(seen.get(formed, 0)) + 1
		if formed == 0:
			assert_eq(_nodes(units), were, "until then the men stand as they stood")
			for code in _codes:
				assert_true(units.built_piece(code).build.node.visible))
	assert_eq(seen.keys(), [0, UNITS], "none, then all")
	assert_gte(seen[0], UNITS - 1, "a unit a frame")
	assert_eq(most, 1, "no frame makes two")
	assert_eq(units._build.__spares.size(), 0, "none is left over")
	for code in _codes:
		var piece := units.built_piece(code)
		assert_true(piece.build.node.visible)
		assert_false(piece.battle.starts.is_empty() and piece.battle.forming, "they walk in from where they stood")


## What the steps come to is what the cut makes at once.
func test_made_ahead_or_at_once_the_same_is_drawn() -> void:
	var units := _units()
	_fight(UNITS)
	_settle(units, func() -> void: pass)
	var stepped := _codes.map(func(code: String) -> Array: return [units.built_piece(code).build.figures, units.built_piece(code).battle.sample_key])
	units._build.roster_was = []
	for code in _codes:
		units._build.drop(code)
	units.refresh()
	assert_eq(_codes.map(func(code: String) -> Array: return [units.built_piece(code).build.figures, units.built_piece(code).battle.sample_key]), stepped)


## The state moves while the pieces are being made: those of a unit that is not to change after all are let go.
func test_a_piece_made_for_a_battle_that_is_over_is_let_go() -> void:
	var units := _units()
	var were := _nodes(units)
	var count := units.get_child_count()
	_fight(UNITS)
	for i in 60:
		units.step(0.0)
		if units._build.__spares.size() >= 2:
			break
		_share.share_out()
	assert_eq(units._build.__spares.size(), 2, "half are made")
	session.fixture(func(st: GameState) -> void: Battle.take_off(st, Battle.ids(st)))
	_settle(units, func() -> void: assert_eq(_formed(units), 0))
	assert_eq(_nodes(units), were, "nobody was built anew")
	assert_eq(units._build.__spares.size(), 0)
	await wait_process_frames(1)
	assert_eq(units.get_child_count(), count, "and nothing stays hidden under the layer")


## The next day may begin to settle while the pieces are still being made: nothing is cut of a day half done, and
## those that are made serve once it is.
func test_a_day_that_settles_meanwhile_is_waited_for() -> void:
	var units := _units()
	var settling := [false]
	units.game.settling_fn = func() -> bool: return settling[0]
	var were := _nodes(units)
	_fight(UNITS)
	for i in 60:
		units.step(0.0)
		if units._build.__spares.size() >= 2:
			break
		_share.share_out()
	var made := units._build.__spares.values().map(func(spare: Map3DUnitBuild.Spare) -> int: return spare.piece.build.node.get_instance_id())
	settling[0] = true
	for i in 40:
		units.step(0.0)
		_share.share_out()
	assert_eq(_nodes(units), were, "the day before is what is drawn")
	assert_eq(units._build.__spares.size(), 2, "none is made of a day half done")
	settling[0] = false
	_settle(units, func() -> void: pass)
	assert_eq(_formed(units), UNITS)
	assert_eq(_nodes(units).filter(func(id: int) -> bool: return id in made).size(), 2, "the two that were made are drawn")


## Two battles may become one with every man where he stood: a piece made for the first is not the second's.
func test_a_piece_made_for_another_battle_is_not_taken() -> void:
	var units := _units()
	_fight(1)
	var build := units._build
	var look: Map3DUnitBuild.Look = build.call("__look_of", units.ctx, units.game, _codes[0])
	var other: Map3DUnitBuild.Look = build.call("__look_of", units.ctx, units.game, _codes[0])
	assert_true(look.is_like(other))
	other.sampled.battle += 1
	assert_false(look.is_like(other))


## A state that stands costs a frame nothing: the pieces are looked through once for it.
func test_the_pieces_are_looked_through_once_for_a_state() -> void:
	var units := _units()
	session.fixture(func(st: GameState) -> void: st.day += 1)
	_settle(units, func() -> void: pass)
	assert_true(units._build.ready_next(units.ctx, units.game))
	assert_true(units._build.__to_look.is_empty())
	assert_false(units.__recut.pending)
