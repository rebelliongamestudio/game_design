extends GutTest
const Fixture := preload("res://tests/map3d/piece_fixture.gd")

const SuiteData = preload("res://tests/suite_data.gd")
const Groups := preload("res://scripts/map3d/battle/map3d_battle_groups.gd")
## A unit entering a battle WALKS its figures from where its block stood to
## their saved battle points; the
## saved points themselves are never touched.


func test_a_walk_starts_where_it_stood_and_ends_on_the_saved_point() -> void:
	var from := Vector2(10, 20)
	var to := Vector2(110, 20)
	var way := Map3DUnits.facing_yaw(to - from)
	var side := way + PI / 2.0  # a quarter turn at the end: 0.2 x 0.5 = 0.1 of the walk
	var first := Map3DBattleWalk.eased(from, way, to, side, 0.0)
	assert_eq(first.xz, from)
	assert_almost_eq(first.yaw, way, 0.0001)
	var half := Map3DBattleWalk.eased(from, way, to, side, 0.45)
	assert_eq(half.xz, Vector2(60, 20), "halfway along its 0.9 of walking")
	assert_almost_eq(half.yaw, way, 0.0001, "it faces the way it walks")
	var turning := Map3DBattleWalk.eased(from, way, to, side, 0.95)
	assert_eq(turning.xz, to, "it turns on its point, never on the move")
	assert_almost_eq(turning.yaw, way + PI / 4.0, 0.0001)
	var last := Map3DBattleWalk.eased(from, way, to, side, 1.0)
	assert_eq(last.xz, to)
	assert_almost_eq(last.yaw, side, 0.0001, "it ends on its saved facing")
	assert_eq(Map3DBattleWalk.eased(to, 1.0, to, 2.0, 0.5).xz, to, "a group already on its point only turns")


## A figure that turned while it walked would move sideways in its guard. It moves only while
## facing its way: off its two ends, every frame's yaw is the way.
func test_a_walking_figure_never_crabs() -> void:
	var from := Vector2(0, 0)
	var to := Vector2(30, 40)
	var way := Map3DUnits.facing_yaw(to - from)
	assert_almost_eq(Map3DBattleWalk.walk_share(Map3DPiece.Stand.new(from, way + PI), to, way - PI / 2.0, 0.0), 0.7, 0.0001,
		"an about-turn 0.2, a quarter turn 0.1")
	for i in 101:
		var at := Map3DBattleWalk.eased(from, way + PI, to, way - PI / 2.0, i / 100.0)
		var moved := not at.xz.is_equal_approx(from) and not at.xz.is_equal_approx(to)
		if moved:
			assert_almost_eq(at.yaw, way, 0.0001, "t %d: on the move it faces its way" % i)


func test_lanes_pair_starts_and_targets_along_the_front_without_crossing() -> void:
	var across := Vector2(1, 0)
	var starts: Array[Map3DPiece.Stand] = [Map3DPiece.Stand.new(Vector2(5, 0)), Map3DPiece.Stand.new(Vector2(-5, 0))]
	var targets := PackedVector2Array([Vector2(-40, 30), Vector2(40, 30), Vector2(0, 30)])
	var paired := Map3DBattleWalk.lanes(starts, targets, across)
	# along the front the targets run -40, 0, 40 and the starts -5, 5: shares 0, 0, 1 (k * 2 / 3)
	assert_eq(paired[0].xz, Vector2(-5, 0), "the leftmost target walks from the leftmost start")
	assert_eq(paired[2].xz, Vector2(-5, 0))
	assert_eq(paired[1].xz, Vector2(5, 0), "the rightmost from the rightmost")
	# the way is (0, 90) summed, so a lane leads by its start's y, then its target's: the start
	# at y 0 is shared, so the tie falls to the targets (all y 30), then the sort's order —
	# every lane gets one of 0, .2, .4 (FILE_OUT .4 over three lanes), each once
	var delays: Array = paired.map(func(p: Map3DPiece.Stand) -> float: return snappedf(p.delay, 0.0001))
	delays.sort()
	assert_eq(delays, [0.0, 0.2, 0.4], "the lanes file out, the last 0.4 of the walk after the first")


func test_the_rider_furthest_along_the_way_files_out_first() -> void:
	var starts: Array[Map3DPiece.Stand] = [Map3DPiece.Stand.new(Vector2(0, 0)), Map3DPiece.Stand.new(Vector2(0, 10))]   # the unit walks toward +y
	var targets := PackedVector2Array([Vector2(-1, 100), Vector2(1, 100)])
	var paired := Map3DBattleWalk.lanes(starts, targets, Vector2(1, 0))
	var by_start := {}
	for p: Map3DPiece.Stand in paired: by_start[p.xz] = p.delay
	assert_almost_eq(float(by_start[Vector2(0, 10)]), 0.0, 0.0001, "the one ahead goes first")
	assert_almost_eq(float(by_start[Vector2(0, 0)]), 0.4, 0.0001, "the one behind waits its turn")


## The least any two of `spots` lie apart.
func _least(spots: Array) -> float:
	var out := INF
	for i in spots.size():
		for j in i:
			out = minf(out, (spots[i] as Vector2).distance_to(spots[j]))
	return out


## Out of any unit's loose crowd, whichever way it looked on the road, the men come into their block in step
## without closing on one another: never under 1/√2 of the room they have where they set off or stand.
func test_no_two_lanes_out_of_a_crowd_run_into_one_another() -> void:
	var repo := SuiteData.repo()
	var room := Vector2(30, 40)
	var targets := PackedVector2Array(range(Map3DBlock.full(repo)).map(func(slot: int) -> Vector2:
		var place := Map3DBlock.place_of("", slot)
		return Vector2(300, 0) + Vector2(place.across, place.back) * room))
	for unit in 12:
		for turned in 8:
			var starts: Array[Map3DPiece.Stand] = []
			for spot in Map3DFormation.crowd("unit%d" % unit, targets.size(), room):
				starts.append(Map3DPiece.Stand.new(spot.rotated(TAU * turned / 8.0)))
			var paired := Map3DBattleWalk.lanes(starts, targets, Vector2(1, 0))
			var stood: Array = paired.map(func(lane: Map3DPiece.Stand) -> Vector2: return lane.xz)
			var room_kept := minf(_least(stood), _least(Array(targets))) / sqrt(2.0)
			var least := INF
			for step in 41:
				least = minf(least, _least(range(targets.size()).map(func(i: int) -> Vector2:
					return (stood[i] as Vector2).lerp(targets[i], step / 40.0))))
			assert_gte(least, room_kept - 0.01, "unit %d turned %d eighths" % [unit, turned])


## The whole way in through the layer, for each arm that fights hand to hand on foot: no two men of a unit
## come so near that their bodies or their shields meet.
func test_the_men_of_a_unit_keep_clear_of_one_another_on_the_way_into_their_block() -> void:
	for arm: String in ["infantry", "spearman", "halberdier"]:
		var repo := SuiteData.open_country(SuiteData.repo())
		var state := preload("res://tests/fixtures/battle_scenario.gd").contact(repo, 10)
		var foe := String(state.force.foes.keys()[0])
		ArmySystem.ensure(repo, state)
		state.force.unit_to_write(foe).figure = arm
		var layer := _layer(repo, state, foe)
		layer.refresh()
		assert_false(BattleContacts.discover_contacts(repo, state).is_empty())
		layer.refresh()
		var piece: Map3DPiece = layer.built_piece(foe)
		assert_eq(piece.build.model, arm)
		var spots := func() -> Array: return piece.battle.groups.map(func(group: Map3DPiece.Group) -> Vector2: return group.figure.figure.at.xz)
		var set_off := _least(spots.call())
		var least := set_off
		var frames := 0
		while piece.battle.easing and frames < 2000:
			layer.step(0.1)
			least = minf(least, _least(spots.call()))
			frames += 1
		assert_false(piece.battle.easing, arm + ": the block stands")
		var stands := _least(spots.call())
		assert_gte(least, minf(set_off, stands) / sqrt(2.0) - 0.01,
			"%s: %.1f m apart where they set off, %.1f m in the block, %.1f m at the nearest" % [arm, set_off, stands, least])


## A units' layer that shows `state` about where `code` stands.
func _layer(repo: DataRepository, state: GameState, code: String) -> Map3DLayerUnits:
	var ctx := Map3DContext.new(repo, {"pack_origin": [0, 0], "m_per_px": 50.0})
	ctx.game.reign = ReignAnswers.of(ctx.game.repo, state)
	ctx.cam.view_size = Vector2(2560, 1600)
	ctx.cam.camera = Camera3D.new()
	add_child_autofree(ctx.cam.camera)
	var here := ctx.to_world(Units.position_of(repo, state, Units.row(repo, code, state)))
	ctx.cam.camera.position = Vector3(here.x, 500, here.y + 500)
	ctx.cam.camera.look_at(Vector3(here.x, 0, here.y))
	var layer := Map3DLayerUnits.new()
	add_child_autofree(layer)
	layer.bind(ctx, ctx.cam, ctx.game)
	layer.shown = true
	return layer


func test_entering_a_battle_walks_the_figures_in() -> void:
	var repo := SuiteData.open_country(SuiteData.repo())
	var state := preload("res://tests/fixtures/battle_scenario.gd").contact(repo, 10)
	var foe := String(state.force.foes.keys()[0])
	var ctx := Map3DContext.new(repo, {"pack_origin": [0, 0], "m_per_px": 50.0})
	ctx.game.reign = ReignAnswers.of(ctx.game.repo, state)
	ctx.cam.view_size = Vector2(2560, 1600)
	ctx.cam.camera = Camera3D.new()
	add_child_autofree(ctx.cam.camera)
	var here := ctx.to_world(Units.position_of(repo, state, Units.row(repo, foe, state)))
	ctx.cam.camera.position = Vector3(here.x, 500, here.y + 500)
	ctx.cam.camera.look_at(Vector3(here.x, 0, here.y))
	var layer := Map3DLayerUnits.new()
	add_child_autofree(layer)
	layer.bind(ctx, ctx.cam, ctx.game)
	layer.shown = true
	layer.refresh()
	var block: Map3DPiece = layer.built_piece(foe)
	assert_false(block.in_battle())
	var stood: Array = (block.build.figs as Array).map(func(fig: Node3D) -> Vector2: return Vector2(fig.global_position.x, fig.global_position.z))
	assert_false(BattleContacts.discover_contacts(repo, state).is_empty(), "real contact starts the encounter")
	var frozen := SaveLoad._state_hash(state)
	layer.refresh()
	var piece: Map3DPiece = layer.built_piece(foe)
	assert_true(piece.in_battle())
	var node: Node3D = piece.battle.groups[0].figure.build.node
	assert_eq(piece.battle.groups.size(), stood.size(), "as many men in the battle as before it")
	for group: Map3DPiece.Group in piece.battle.groups:
		var man := Vector2(group.figure.build.node.global_position.x, group.figure.build.node.global_position.z)
		var from := stood.filter(func(spot: Vector2) -> bool: return spot.distance_to(man) < 0.01)
		assert_eq(from.size(), 1, "each man starts where one of the unit's men stood")
		stood.erase(from[0] if not from.is_empty() else null)
	assert_true(stood.is_empty(), "and every one of them walks in")
	assert_true(bool(piece.battle.easing))
	layer.step(0.1)
	assert_eq(String(piece.clip.action), "MARCH", "it walks in, on a stopped clock too")
	var walk_s := 0.0
	var there := -1.0  # seconds until the men are on their places, before each turns to the front
	for group: Map3DPiece.Group in piece.battle.groups:
		var walk := group.figure.figure.walk
		assert_gte(walk.s, LookTables.number("map3d_battle_walk_s"), "a walk-in lasts its paced length, never under the gentle floor")
		walk_s = maxf(walk_s, walk.s)
		var wait := walk.from.delay * walk.s
		var way := Map3DUnits.facing_yaw(walk.to.xz - walk.from.xz, group.figure.build.stand_deg)
		var at := wait + (walk.s - wait) * (1.0 - Map3DBattleWalk.turn_share(way, walk.to.yaw))
		there = at if there < 0.0 else there
		assert_almost_eq(at, there, 0.001, "every man of the block is on his place at one moment")
	layer.step(walk_s)
	var row: Map3DPiece.Group = piece.battle.groups[0]
	assert_almost_eq(Vector2(node.global_position.x, node.global_position.z), Groups.stand_xz(ctx, piece, row), Vector2(0.01, 0.01),
		"and ends in its place in the block, at the block's spacing")
	assert_false(bool(piece.battle.easing))
	layer.step(0.1)
	assert_ne(String(piece.clip.action), "MARCH", "arrived, it stands")
	assert_eq(SaveLoad._state_hash(state), frozen, "drawing never changes the saved battle")


func test_a_loaded_save_places_its_battle_without_a_walk() -> void:
	var repo := SuiteData.open_country(SuiteData.repo())
	var state := preload("res://tests/fixtures/battle_scenario.gd").contact(repo, 10)
	var foe := String(state.force.foes.keys()[0])
	var ctx := Map3DContext.new(repo, {"pack_origin": [0, 0], "m_per_px": 50.0})
	ctx.game.reign = ReignAnswers.of(ctx.game.repo, state)
	ctx.cam.view_size = Vector2(2560, 1600)
	ctx.cam.camera = Camera3D.new()
	add_child_autofree(ctx.cam.camera)
	ctx.cam.camera.position = Vector3(0, 500, 500)
	ctx.cam.camera.look_at(Vector3.ZERO)
	var here := ctx.to_world(Units.position_of(repo, state, Units.row(repo, foe, state)))
	ctx.cam.camera.position = Vector3(here.x, 500, here.y + 500)
	ctx.cam.camera.look_at(Vector3(here.x, 0, here.y))
	var layer := Map3DLayerUnits.new()
	add_child_autofree(layer)
	layer.bind(ctx, ctx.cam, ctx.game)
	layer.shown = true
	layer.refresh()
	assert_false(layer.built_piece(foe).seat.key.is_empty(), "the block stood seated before the load")
	var loaded := SuiteData.reloaded(state)   # another state object: a save loaded
	assert_false(BattleContacts.discover_contacts(repo, loaded).is_empty())
	ctx.game.reign = ReignAnswers.of(ctx.game.repo, loaded)
	layer.refresh()
	var piece: Map3DPiece = layer.built_piece(foe)
	assert_true(piece.in_battle())
	assert_false(bool(piece.battle.easing), "nobody walks in from the previous campaign's ground")


## A block's walk-in lasts what its farthest walker needs at the stride's own pace
## (k 10: 1.4838 model m a 1.1 s loop = 13.489091 world m/s), a late lane over
## the share it has left; never shorter than `map3d_battle_walk_s` (1.6 here).
func test_a_walk_in_lasts_its_farthest_walkers_pace() -> void:
	assert_almost_eq(Map3DBattleWalk.walk_in_s([40.0, 20.0], [0.0, 0.4], 10.0, 1.1, 1.4838, 1.6), 2.965373, 0.0001,
		"40 m at 13.489091 m/s; the late 20 m needs only 2.471144")
	assert_almost_eq(Map3DBattleWalk.walk_in_s([40.0, 30.0], [0.0, 0.4], 10.0, 1.1, 1.4838, 1.6), 3.706716, 0.0001,
		"the late lane's 30 m over 0.6 of the walk wins")
	assert_almost_eq(Map3DBattleWalk.walk_in_s([10.0], [0.0], 10.0, 1.1, 1.4838, 1.6), 1.6, 0.0001, "a short walk keeps the gentle floor")
	assert_almost_eq(Map3DBattleWalk.walk_in_s([40.0], [0.0], 10.0, 1.1, 0.0, 1.6), 1.6, 0.0001, "no stride: the floor")


func _walker() -> Array:
	var anim := AnimationPlayer.new()
	var lib := AnimationLibrary.new()
	for spec: Array in [["GARRISON", 1.0], ["MARCH", 1.1]]:
		var clip := Animation.new()
		clip.length = spec[1]
		clip.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation(spec[0], clip)
	anim.add_animation_library("", lib)
	add_child_autofree(anim)
	anim.play("MARCH")
	var child := Fixture.figure(null, [anim])
	child.figure.walking = true
	child.build.clip_s = 1.1
	child.build.stride_m = 1.4838
	child.figure.at = Map3DPiece.Stand.new(Vector2(0, 50), 0.0)
	var piece := Fixture.battle(null)
	piece.clip.action = "MARCH"
	return [piece, child, anim]


## Each frame a walking figure's MARCH plays at its ground over its stride
## (2 world m in 0.1 s facing its way at k 10: 2 / 0.1 / 10 × 1.1 / 1.4838 = 1.482679).
func test_a_walking_figure_marches_at_its_ground_pace() -> void:
	var w := _walker()
	var piece: Map3DPiece = w[0]
	var child: Map3DPiece = w[1]
	var anim: AnimationPlayer = w[2]
	for i in 3:
		piece.battle.clock = 0.1 * i
		child.figure.at = Map3DPiece.Stand.new(Vector2(0, 50 - 2.0 * i), 0.0)
		Groups.pace_walk(Map3DTables.all().animation, piece, child, 10.0)
	assert_eq(anim.current_animation, "MARCH")
	assert_almost_eq(anim.speed_scale, 1.482679, 0.0001, "its feet keep the ground")
	for i in 2:  # its lane held back: it stands where it is
		piece.battle.clock = 0.3 + 0.1 * i
		Groups.pace_walk(Map3DTables.all().animation, piece, child, 10.0)
	assert_eq(anim.current_animation, "GARRISON", "held back, it stands its guard, never marches on the spot")
	piece.battle.clock = 0.5
	child.figure.at = Map3DPiece.Stand.new(Vector2(0, 42), 0.0)
	Groups.pace_walk(Map3DTables.all().animation, piece, child, 10.0)
	assert_eq(anim.current_animation, "MARCH", "and steps off again")
	child.figure.walking = false
	Groups.pace_walk(Map3DTables.all().animation, piece, child, 10.0)
	assert_eq(anim.speed_scale, 1.0, "arrived, its clips play at their own speed")


## A figure whose step is a clip of its own takes it up where its MARCH has come to, at that clip's own
## stride (2 world m in 0.1 s at k 10: 2 / 0.1 / 10 × 1.1 / 1.5356 = 1.432665), and halts and stands in its guard.
func test_a_spearman_steps_with_his_spear_levelled() -> void:
	var root := (load("res://scenes/models/units/spearman.tscn") as PackedScene).instantiate() as Node3D
	add_child_autofree(root)
	var anim := Map3DUnits.find_anim(root)
	var w := _walker()
	var piece: Map3DPiece = w[0]
	var child: Map3DPiece = w[1]
	piece.build.model = "spearman"
	child.build.anims = [anim]
	child.build.step_stride_m = 1.5356
	child.build.step_clip_s = 1.1
	Map3DAnimator.play_from(anim, "MARCH", 0.0, 0.4)
	var step := func(clock: float, z: float) -> void:
		piece.battle.clock = clock
		child.figure.at = Map3DPiece.Stand.new(Vector2(0, z), 0.0)
		Groups.pace_walk(Map3DTables.all().animation, piece, child, 10.0)
	step.call(0.0, 50.0)
	step.call(0.1, 48.0)
	assert_eq(anim.current_animation, "WALK")
	assert_almost_eq(anim.current_animation_position / anim.current_animation_length, 0.4, 0.001, "the feet go on")
	assert_almost_eq(anim.speed_scale, 1.432665, 0.0001, "at his own stride")
	step.call(0.2, 48.0)
	assert_eq(anim.current_animation, "STANDBY", "held back, he stands his levelled guard")
	step.call(0.3, 46.0)
	assert_eq(anim.current_animation, "WALK", "and steps off again")
	piece.clip.action = "GARRISON"
	child.figure.walking = false
	Groups.pace_walk(Map3DTables.all().animation, piece, child, 10.0)
	assert_eq(anim.current_animation, "GARRISON", "arrived, he takes his piece's own action")
	assert_eq(anim.speed_scale, 1.0)


func test_a_duellist_is_left_to_its_driver() -> void:
	var w := _walker()
	var anim: AnimationPlayer = w[2]
	anim.set_meta("duel", true)
	anim.speed_scale = 0.7
	for i in 2:
		w[0].battle.clock = 0.1 * i
		w[1].figure.at = Map3DPiece.Stand.new(Vector2(0, 50 - 2.0 * i), 0.0)
		Groups.pace_walk(Map3DTables.all().animation, w[0], w[1], 10.0)
	assert_almost_eq(anim.speed_scale, 0.7, 0.0001, "the duel driver paces its own steps")


## A battle figure sits as a marching piece does (Map3DUnits.seat_at): tilted with its own
## ground, its origin at that ground plus the seat's clearance. Raised to the HIGHEST ground
## under its footprint and upright, its feet would hang over a hillside by the slope across it.
func test_battle_figures_stand_on_a_hillside() -> void:
	var repo := SuiteData.open_country(SuiteData.repo())
	var state := preload("res://tests/fixtures/battle_scenario.gd").contact(repo, 10)
	var foe := String(state.force.foes.keys()[0])
	var ctx := Map3DContext.new(repo, {"pack_origin": [0, 0], "m_per_px": 50.0})
	ctx.game.reign = ReignAnswers.of(ctx.game.repo, state)
	ctx.height_fn = func(xz: Vector2) -> float: return 0.12 * xz.x - 0.05 * xz.y  # a plane, grade 0.13
	ctx.cam.view_size = Vector2(2560, 1600)
	ctx.cam.camera = Camera3D.new()
	add_child_autofree(ctx.cam.camera)
	var here := ctx.to_world(Units.position_of(repo, state, Units.row(repo, foe, state)))
	ctx.cam.camera.position = Vector3(here.x, 500, here.y + 500)
	ctx.cam.camera.look_at(Vector3(here.x, 0, here.y))
	var layer := Map3DLayerUnits.new()
	add_child_autofree(layer)
	layer.bind(ctx, ctx.cam, ctx.game)
	layer.shown = true
	layer.refresh()
	assert_false(BattleContacts.discover_contacts(repo, state).is_empty())
	layer.refresh()
	var piece: Map3DPiece = layer.built_piece(foe)
	assert_true(piece.in_battle())
	layer.step(60.0)  # the walk-in done
	for group: Map3DPiece.Group in piece.battle.groups:
		var child: Map3DPiece = group.figure
		var node: Node3D = child.build.node
		var k := node.global_transform.basis.get_scale().x
		var clear := float(child.build.height_m) * k * LookTables.number("map3d_unit_seat_clear") - LookTables.number("map3d_unit_sink_m")
		var p := node.global_position
		assert_almost_eq(p.y - ctx.height_at(Vector2(p.x, p.z)), clear, 0.01, "its feet on its own ground")
		assert_gt(node.global_transform.basis.y.normalized().dot(Vector3.UP), cos(deg_to_rad(LookTables.number("map3d_unit_tilt_max_deg") + 0.1)))
