extends SessionTest
## A marching piece on the real map, fed by the real play clock: a pause, the
## resume and a change of speed leave it where it is drawn.

const FixtureWorld := preload("res://tests/map3d/fixture_world.gd")

var _code := ""


func before_all() -> void:
	FixtureWorld.open_in_views()


func after_all() -> void:
	FixtureWorld.close_in_views()


func _run(days: float) -> void:
	session.clock.step(session.kernel.data.bal("time_day_seconds") * days / float(session.clock.speed),
		func() -> bool: return true, func(_out: Dictionary) -> void: pass)


## A new reign's map with the camera near the crown's first land regiment, `_code`.
func _near_a_regiment() -> Map3DView:
	session.run(&"start_campaign", [42])
	var v := map_view()
	v.size = Vector2(800, 450)
	add_child_autofree(v)
	v.activate()
	v.set_military(true)
	v.set_process(false)
	var repo := session.kernel.data
	for r: Unit in Units.regiments_of(repo, repo.resolve_realm("player_realm"), session.kernel.state):
		if not r.is_naval and ArmySystem.headcount(repo, r) > 0:
			_code = r.regiment_code
			break
	v.look_at_pack(_stands_at(), Map3DGeometry.distance_for_bar(repo, v._ctx.meta, repo.bal("map3d_unit_symbol_leave_scale") * 0.5, v._ctx.cam.view_size.y))
	return v


func _stands_at() -> Vector2:
	var row := Units.row(session.kernel.data, _code, session.kernel.state)
	return Vector2(float(row.x), float(row.y))


func _order_march() -> void:
	var repo := session.kernel.data
	var to := MapCoords.pack_to_metres(repo, _stands_at()) + Vector2i(40000, 0)
	session.fixture(func(st: GameState) -> void: ArmyRoute.set_march_m(repo, st, _code, to))


func test_a_marching_piece_holds_still_on_a_pause_and_goes_on_from_there() -> void:
	var units := _near_a_regiment()._units as Map3DLayerUnits
	_order_march()
	units.step(0.0)
	var start: Vector2 = units._walk.position_of(_code)
	session.clock.set_speed(1)
	_run(0.6)
	units.step(0.1)
	var there: Vector2 = units._walk.position_of(_code)
	assert_gt(there.distance_to(start), 1.0, "it has walked")
	session.clock.set_speed(0)
	units.step(0.1)
	assert_eq(units._walk.position_of(_code), there, "paused where it was")
	session.clock.set_speed(4)
	_run(0.0)
	units.step(0.1)
	assert_eq(units._walk.position_of(_code), there, "resumed from there, at another speed")
	_run(0.2)
	units.step(0.1)
	assert_gt((units._walk.position_of(_code) as Vector2).distance_to(start), there.distance_to(start), "and walks on")


## On the way in, a counter's hidden piece already knows its day when the figures come, also the day
## of an order given a moment before.
func test_a_piece_has_its_day_before_the_camera_is_near_enough() -> void:
	var view := _near_a_regiment()
	var units := view._units as Map3DLayerUnits
	var leave := view._ctx.cam.distance * 2.0
	view.look_at_pack(_stands_at(), leave * 1.4)
	assert_false(units.shown, "counters")
	var share: FrameShare = autofree(FrameShare.new(session.kernel.data))
	share.steps_a_frame = 1000
	session.kernel.data.balance["frame_share_ms"] = 6.0   # only frames with time to spare make it ready
	units.ctx.share = share
	_order_march()
	units.step(0.0)
	share.share_out()
	session.kernel.data.balance["frame_share_ms"] = 0.0
	var day: Map3DDayMarch = units._walk._days[_code]
	assert_true(day.goes(), "the order's march")
	view.look_at_pack(_stands_at(), leave * 0.9)
	assert_true(units.shown, "figures")
	units.step(0.0)
	assert_same(units._walk._days[_code], day, "nothing is reckoned again in the frame that shows them")


## The new day comes to the pieces one a frame. Until its turn a marching one walks yesterday's last
## stretch: it never stands and never steps back.
func test_a_marching_piece_walks_on_while_the_others_get_their_day() -> void:
	var units := _near_a_regiment()._units as Map3DLayerUnits
	_order_march()
	units.step(0.0)
	session.clock.set_speed(1)
	_run(0.97)
	units.step(0.1)
	var share: FrameShare = autofree(FrameShare.new(session.kernel.data))
	share.steps_a_frame = 1
	session.kernel.data.balance["frame_share_ms"] = 6.0
	units.ctx.share = share
	session.run(&"advance_day")
	session.clock.set_banked(-0.03)  # the state's day is done a little before the map's
	var was := units._walk._days[_code] as Map3DDayMarch
	var at: Vector2 = units._walk.position_of(_code)
	var held := 0
	var turned := false
	for i in units._build.pieces.size() + 3:
		_run(0.0005)
		units.step(0.1)
		var now: Vector2 = units._walk.position_of(_code)
		var day: Map3DDayMarch = units._walk._days[_code]
		assert_gt((now - at).dot(day.to - day.from), 0.0, "frame %d" % i)
		at = now
		turned = turned or day != was
		held += int(not turned)
		share.share_out()
	session.kernel.data.balance["frame_share_ms"] = 0.0
	assert_gt(held, 1, "it waited for its turn")
	assert_true(turned, "and got its new day")
	assert_eq(units._walk.next_owed(), "", "as did every other")


## Units that stand cost a frame next to nothing, and one ordered to march is not left standing.
func test_standing_pieces_rest_until_the_state_moves() -> void:
	var v := _near_a_regiment()
	var units := v._units as Map3DLayerUnits
	for i in 100:   # every piece in view has turned its way
		units.step(0.1)
	var game := v._ctx.game
	var reads := [0]
	var state_fn := game.state_fn
	game.state_fn = func() -> GameState:
		reads[0] += 1
		return state_fn.call()
	assert_gt(units._build.pieces.size(), 20)
	units.step(0.1)
	assert_gt(reads[0], 0, "the step ran")
	assert_lt(reads[0], units._build.pieces.size(), "less than one look at the state for each piece")
	_order_march()
	units.step(0.0)
	var start: Vector2 = units._walk.position_of(_code)
	session.clock.set_speed(1)
	_run(0.5)
	units.step(0.1)
	assert_gt(units._walk.position_of(_code).distance_to(start), 1.0, "it marches")


## Every day's end brings a battle snapshot. One that tells a piece nothing new leaves it at rest.
func test_a_battle_snapshot_stirs_only_the_pieces_it_is_about() -> void:
	var units := _near_a_regiment()._units as Map3DLayerUnits
	for i in 3:
		units.step(0.1)
	assert_true(units._resting.has(_code), "it stands")
	var at_rest := units._resting.size()
	units.apply_battle_snapshot(BattleMapView.new())
	assert_eq(units._resting.size(), at_rest, "no battle: nobody is asked")
	var fights := BattleMapView.new()
	fights.map_units[_code] = "ATTACK"
	units.apply_battle_snapshot(fights)
	assert_false(units._resting.has(_code))
	assert_eq(units._resting.size(), at_rest - 1)
	units.step(0.1)
	units.apply_battle_snapshot(BattleMapView.new())
	assert_false(units._resting.has(_code), "nor does it go on fighting when the battle is gone")


## Who is drawn changes while the pieces still get their day: with one step a frame the cut has its turn, and
## every piece its day after it.
func test_the_cut_is_not_kept_waiting_by_the_days_in_hand() -> void:
	var units := _near_a_regiment()._units as Map3DLayerUnits
	units.step(0.1)
	var share: FrameShare = autofree(FrameShare.new(session.kernel.data))
	share.steps_a_frame = 1
	session.kernel.data.balance["frame_share_ms"] = 6.0
	units.ctx.share = share
	session.run(&"advance_day")
	session.clock.set_banked(0.0)
	units.step(0.1)
	for i in 3:
		share.share_out()  # the cut the new day asks for, and the first days after it
	assert_false(units._walk._owed.is_empty(), "days are still to come")
	units._build.roster_was = []
	for i in units._build.pieces.size() + 4:
		units.step(0.1)
		share.share_out()
	session.kernel.data.balance["frame_share_ms"] = 0.0
	assert_eq(units._build.roster_was, Map3DUnitBuild.roster_key(units.game))
	assert_eq(units._walk.next_owed(), "")


## A standing piece that waits for the new day stands on: it is asked again only once it has it.
func test_a_piece_at_rest_rests_until_its_day_comes() -> void:
	var units := _near_a_regiment()._units as Map3DLayerUnits
	for i in 3:
		units.step(0.1)
	var share: FrameShare = autofree(FrameShare.new(session.kernel.data))
	share.steps_a_frame = 1
	session.kernel.data.balance["frame_share_ms"] = 6.0
	units.ctx.share = share
	session.run(&"advance_day")
	session.clock.set_banked(0.0)
	units.step(0.1)
	assert_true(units._walk.owes(_code), "the new day is not here yet")
	assert_true(units._resting.has(_code))
	_order_march()
	for i in units._build.pieces.size() + 3:
		share.share_out()
		units.step(0.1)
	session.kernel.data.balance["frame_share_ms"] = 0.0
	assert_false(units._resting.has(_code), "with its day it is asked again, and marches")
	assert_true(units._walk._days[_code].goes())


## `_code`, standing, is told to face about; stepped until its men are in their stepped turn.
func _turning_about() -> Map3DLayerUnits:
	var units := _near_a_regiment()._units as Map3DLayerUnits
	for i in 100:   # every piece in view has turned its way
		units.step(0.1)
	var yaw := units._walk.yaw_of(_code)
	var behind := MapCoords.facing_deg(Vector2(sin(yaw), cos(yaw)))  # a piece at yaw 0 faces -y
	session.fixture(func(st: GameState) -> void: Regiment.of(st, _code).facing_deg = behind)
	units.step(0.0)
	assert_not_null(units.built_piece(_code).turn, "it steps round")
	return units


## The men of `_code` play the clip they stood in before the turn, every one of them.
func _assert_standing(units: Map3DLayerUnits, action: String) -> void:
	var piece := units.built_piece(_code)
	assert_null(piece.turn, "the turn is over")
	assert_eq(piece.clip.action, action)
	for anim: AnimationPlayer in piece.build.anims:
		assert_eq(anim.current_animation, Map3DAnimator.clip_named(anim, action), "nobody is left in the turn's last pose")


## What a piece does next waits for its day, but a turn that ends meanwhile leaves nobody in its last pose.
func test_a_turn_that_ends_before_the_new_day_comes_leaves_nobody_frozen() -> void:
	var units := _turning_about()
	var stood := units.built_piece(_code).clip.action
	var share: FrameShare = autofree(FrameShare.new(session.kernel.data))
	share.steps_a_frame = 1
	session.kernel.data.balance["frame_share_ms"] = 6.0
	units.ctx.share = share
	session.run(&"advance_day")
	session.clock.set_banked(0.0)
	units.step(session.kernel.data.bal("map3d_unit_pivot_max_s") + 0.1)
	session.kernel.data.balance["frame_share_ms"] = 0.0
	assert_true(units._walk.owes(_code), "the new day is not here yet")
	_assert_standing(units, stood)


## The same while a day settles over several frames.
func test_a_turn_that_ends_while_a_day_settles_leaves_nobody_frozen() -> void:
	var units := _turning_about()
	var stood := units.built_piece(_code).clip.action
	units.game.settling_fn = func() -> bool: return true
	units.step(session.kernel.data.bal("map3d_unit_pivot_max_s") + 0.1)
	_assert_standing(units, stood)
