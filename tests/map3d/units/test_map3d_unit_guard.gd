extends SessionTest
## A foot unit under a garrison order (Map3DUnitGuard): in three ranks the front one kneels on guard, the others
## stand, and their outer men face their own flank; with fewer figures it keeps its loose crowd. It is seen to go
## into it and out of it, and nobody walks while a man still kneels.

const FixtureWorld := preload("res://tests/map3d/fixture_world.gd")
const Drawn := preload("res://tests/fixtures/battle_drawn_up.gd")
const DT := 1.0 / 60.0

var _view: Map3DView


func before_all() -> void:
	FixtureWorld.open_in_views()


func after_all() -> void:
	FixtureWorld.close_in_views()


## A land regiment of the crown's made `men` of `arm`, under a garrison order, the camera over it.
func _regiment(arm: String, men: int) -> String:
	session.run(&"start_campaign", [42])
	_view = map_view()
	_view.size = Vector2(1600, 900)
	add_child_autofree(_view)
	_view.activate()
	_view.set_military(true)
	_view.set_process(false)
	var repo := session.kernel.data
	for reg: Unit in Units.regiments_of(repo, repo.resolve_realm("player_realm"), session.kernel.state):
		if reg.is_naval or ArmySystem.headcount(repo, reg) <= 0 or Map3DFormation.figure_of(UnitSign.of(repo, reg)) not in ["infantry", "archers"]:
			continue
		var code := reg.regiment_code
		session.fixture(func(st: GameState) -> void:
			Drawn.set_arm(repo, st, code, arm, men)
			st.force.unit_to_write(code).organization_arm = arm
			Regiment.edit_of(st, code).order = ArmySystem.ORDER_GARRISON)
		_view.look_at_pack(session.kernel.units.position_of(code), Map3DGeometry.distance_for_bar(repo, _view._ctx.meta,
			LookTables.number("map3d_unit_symbol_leave_scale") * 0.5, _view._ctx.cam.view_size.y))
		return code
	return ""


func _units() -> Map3DLayerUnits:
	return _view._units as Map3DLayerUnits


func _frame() -> void:
	session.clock.step(DT, func() -> bool: return true, func(_o: Variant) -> void: pass)
	_units().step(DT)


func _watch(seconds: float) -> void:
	for f in roundi(seconds / DT):
		_frame()


## What each man of `piece` plays, by his place in the ranks.
static func _plays(piece: Map3DPiece) -> Array:
	var out: Array = []
	out.resize(piece.build.figs.size())
	for i in piece.build.figs.size():
		out[Map3DMarchMen.slot_for(piece, i)] = String((piece.build.anims[i] as AnimationPlayer).current_animation)
	return out


func test_the_table_has_every_place_of_three_ranks() -> void:
	assert_eq(Map3DTables.all().guard_deep(), 3)
	var seen := {}
	for place in Map3DTables.all().guard_ranks:
		assert_true(place.side in [GuardPlace.LEFT, GuardPlace.MIDDLE, GuardPlace.RIGHT], place.side)
		seen["%d %s" % [place.rank, place.side]] = true
	assert_eq(seen.size(), 9)
	assert_eq(Map3DTables.all().guard_ranks.size(), 9, "and each once")


func test_the_front_rank_kneels_and_the_outer_men_behind_it_face_their_flank() -> void:
	var b := Map3DPieceBuild.new()
	b.figures = 10
	b.crowd_pitch = Vector2.ONE
	Map3DFormation.draw_up(b, "a", true, true)
	assert_eq(b.kneels, [true, true, true, true, false, false, false, false, false, false] as Array[bool])
	var looks: Array = range(10).map(func(i: int) -> int: return roundi(rad_to_deg(b.turn_of(i))))
	assert_eq(looks, [0, 0, 0, 0, 90, 0, 0, -90, 90, -90], "a yaw to the left is above 0")
	for i in [4, 7, 8, 9]:
		var ahead := -Basis(Vector3.UP, b.turn_of(i)).z
		assert_gt(ahead.x * (b.slots[i] as Vector3).x, 0.0, "place %d looks away from the middle" % i)
	b.figures = 9
	Map3DFormation.draw_up(b, "a", true, true)
	assert_eq(b.turn_of(8), 0.0, "one alone in the last rank looks ahead")
	var close := b.extent
	Map3DFormation.draw_up(b, "a", true)
	assert_lt(close.x, b.extent.x * 0.8, "on guard they stand closer abreast")
	assert_lt(close.y, b.extent.y * 0.8, "and rank to rank")
	assert_true(b.kneels.is_empty() and b.turn_of(4) == 0.0, "a besieger under no garrison order stands as ever")
	Map3DFormation.draw_up(b, "a", false, true)
	assert_false(b.on_guard, "and a crowd has no guard")


func test_they_get_up_before_they_march_and_go_down_where_they_halt() -> void:
	var code := _regiment("infantry", 1000)
	_units().step(DT)
	var piece := _units().built_piece(code)
	assert_eq(piece.build.figs.size(), 10)
	_frame()
	assert_true(piece.build.on_guard)
	assert_true(piece.lag.men.is_empty())
	assert_eq(_plays(piece), ["BRACE", "BRACE", "BRACE", "BRACE", "DEFEND", "DEFEND", "DEFEND", "DEFEND", "DEFEND", "DEFEND"],
		"one that stood here when it is first seen is on guard at once")
	for i in 10:
		assert_almost_eq(piece.build.figs[i].rotation.y, piece.build.turn_of(i), 0.001)
	var repo := session.kernel.data
	var to := Units.at_m(repo, session.kernel.state, code) + Vector2i(3000, 3000)
	session.fixture(func(st: GameState) -> void: ArmyRoute.set_march_m(repo, st, code, to))
	session.clock.set_speed(1)
	var stood: Array = piece.build.figs.map(func(fig: Node3D) -> Vector3: return fig.global_position)
	var up := 0.0
	while not piece.guard.men.is_empty() and up < 3.0:
		_frame()
		up += DT
		if not piece.guard.men.is_empty():
			for i in 10:
				assert_lt(piece.build.figs[i].global_position.distance_to(stood[i]), 0.05, "nobody walks yet")
	assert_between(up, 0.5, 1.5, "getting up takes its clip's time")
	_watch(1.0)
	assert_eq(piece.clip.action, Map3DLayerUnits.MARCH)
	assert_true(_plays(piece).all(func(clip: String) -> bool: return clip == "MARCH"), str(_plays(piece)))
	assert_false(piece.build.anims.any(func(a: AnimationPlayer) -> bool: return a.has_meta("duel")))
	for day in 6:
		_watch(LookTables.number("time_day_seconds"))
		if piece.build.on_guard:
			break
	assert_true(piece.build.on_guard, "at its goal it holds the ground it was sent to")
	var clips := {}
	var before: Array = piece.build.figs.map(func(fig: Node3D) -> float: return fig.global_rotation.y)
	for f in roundi(LookTables.number("time_day_seconds") * 1.5 / DT):
		_frame()
		for i in 10:
			clips[String(piece.build.anims[i].current_animation)] = true
			var now: float = piece.build.figs[i].global_rotation.y
			assert_lt(absf(angle_difference(before[i], now)), deg_to_rad(LookTables.number("map3d_rally_turn_deg_per_s")) * DT + 0.001, "nobody snaps round")
			before[i] = now
	assert_true(clips.has("CROUCH_IN"), "they are seen to go down")
	assert_eq(_plays(piece).slice(0, 4), ["BRACE", "BRACE", "BRACE", "BRACE"])
	assert_eq(_plays(piece).count("DEFEND"), 6)
	assert_true(_units().rests(code), "and there is nothing left to do")


func test_fewer_ranks_stand_as_a_crowd() -> void:
	var code := _regiment("infantry", 800)
	_units().step(DT)
	_frame()
	var piece := _units().built_piece(code)
	assert_eq(piece.build.figs.size(), 8)
	assert_false(piece.build.drawn_up or piece.build.on_guard)
	assert_eq(piece.clip.action, Map3DLayerUnits.GARRISON)
	assert_true(piece.guard.men.is_empty())


func test_archers_have_no_kneeling_guard_and_stand() -> void:
	var code := _regiment("archers", 1000)
	_units().step(DT)
	_frame()
	var piece := _units().built_piece(code)
	assert_true(piece.build.on_guard)
	assert_true(_plays(piece).all(func(clip: String) -> bool: return clip == "GARRISON"), str(_plays(piece)))
	assert_true(Map3DUnitGuard.settled(piece))


func test_only_foot_with_a_guard_of_its_own_stands_in_ranks() -> void:
	for arm: String in ["infantry", "heavy_infantry", "militia", "axemen", "spearman", "halberdier", "scale_infantry", "archers"]:
		assert_true(Map3DUnitGuard.can(arm), arm)
	for arm: String in ["cavalry", "royal", "artillery"]:
		assert_false(Map3DUnitGuard.can(arm), arm)
