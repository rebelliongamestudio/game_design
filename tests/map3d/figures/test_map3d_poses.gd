extends GutTest
## Map3DPoses: how often a figure is posed, by its height on the screen. What a player would notice:
## a far soldier's clip running slow or fast, or one that jumps as the camera comes nearer.

const SuiteData := preload("res://tests/suite_data.gd")
const Fixture := preload("res://tests/map3d/piece_fixture.gd")

const FRAME := 1.0 / 60.0
const CLIP_S := 10.0

var _repo: DataRepository
var _cam: Map3DCameraView
var _bone: Node3D  ## what the clip moves: its height is the clip's time
var _anim: AnimationPlayer
var _piece: Map3DPiece
var _poses: Map3DPoses


func before_each() -> void:
	_repo = SuiteData.repo()
	_cam = Map3DContext.new(_repo, {}).cam
	_cam.view_size = Vector2(1920.0, 1080.0)
	_cam.camera = Camera3D.new()
	add_child_autofree(_cam.camera)
	var node := Node3D.new()
	_bone = Node3D.new()
	_bone.name = "Bone"
	node.add_child(_bone)
	_anim = AnimationPlayer.new()
	node.add_child(_anim)
	var library := AnimationLibrary.new()
	for clip: String in ["STANDBY", "MARCH"]:
		library.add_animation(clip, _rising())
	_anim.add_animation_library("", library)
	add_child_autofree(node)
	_piece = Fixture.piece(node, [_anim])
	_piece.build.height_m = 1.0
	_piece.seat.camp_scale = 1.0
	_poses = Map3DPoses.new()


## A clip that lifts the bone a metre a second.
func _rising() -> Animation:
	var clip := Animation.new()
	clip.length = CLIP_S
	var track := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(track, "Bone")
	clip.position_track_insert_key(track, 0.0, Vector3.ZERO)
	clip.position_track_insert_key(track, CLIP_S, Vector3.UP * CLIP_S)
	return clip


## Puts the camera where the piece stands `px` high.
func _seen_at(px: float) -> void:
	_cam.camera.position = Vector3(0.0, 0.0, 1.0 / (px * _cam.px_per_dist()))


## Plays `seconds` of the map's frames; how often the figure's pose changed.
func _play(seconds: float) -> int:
	var posed := 0
	for i in roundi(seconds / FRAME):
		var was := _bone.position
		_poses.step(_cam, {"a": _piece}, FRAME)
		if _bone.position != was:
			posed += 1
	return posed


func test_a_far_figure_is_posed_seldom_and_its_clip_keeps_its_time() -> void:
	_seen_at(40.0)
	_anim.play("STANDBY")
	var posed := _play(4.0)
	var hz := LookTables.number("map3d_pose_small_hz")
	assert_almost_eq(float(posed), 4.0 * hz, 2.0, "it is posed as often as the table says")
	assert_almost_eq(_bone.position.y, 4.0, 1.0 / hz + FRAME, "and four seconds of its clip have run")


func test_a_figure_that_comes_nearer_stands_where_its_clip_is_by_then() -> void:
	_seen_at(40.0)
	_anim.play("STANDBY")
	_play(2.05)
	_seen_at(LookTables.number("map3d_pose_full_px") * 1.5)
	_play(FRAME)
	assert_almost_eq(_bone.position.y, 2.05 + FRAME, FRAME, "no jump: the time it was behind is made up in one frame")
	assert_eq(_play(1.0), 60, "and near by it is posed in every frame")


func test_a_figure_that_walks_is_posed_oftener_and_oftener_still_when_it_hurries() -> void:
	_seen_at(40.0)
	_anim.play("MARCH")
	var walking := _play(2.0)
	assert_almost_eq(float(walking), 2.0 * LookTables.number("map3d_pose_mid_hz"), 2.0, "its feet are seen on the ground")
	_anim.speed_scale = 4.0
	assert_gt(_play(1.0), 58, "at four times the pace, as many poses a stride")


func test_the_poses_of_figures_side_by_side_fall_on_different_frames() -> void:
	_seen_at(40.0)
	var players: Array = []
	for i in 40:
		var anim := AnimationPlayer.new()
		anim.add_animation_library("", _anim.get_animation_library(""))
		add_child_autofree(anim)
		anim.play("STANDBY")
		players.append(anim)
	_piece.build.anims = players
	var most := 0
	var last := players.map(func(a: AnimationPlayer) -> float: return a.current_animation_position)
	for i in 60:
		_poses.step(_cam, {"a": _piece}, FRAME)
		var now := players.map(func(a: AnimationPlayer) -> float: return a.current_animation_position)
		most = maxi(most, range(40).filter(func(k: int) -> bool: return now[k] != last[k]).size())
		last = now
	var share := LookTables.number("map3d_pose_small_hz") * FRAME
	assert_almost_eq(float(most), 40.0 * share, 2.0, "each frame works out its share of a regiment's figures")


func test_a_figure_off_the_view_is_not_posed_and_goes_on_from_there() -> void:
	_seen_at(40.0)
	_anim.play("STANDBY")
	_play(1.02)
	Map3DUnits.show_piece(_piece, true, false)
	assert_eq(_play(1.0), 0)
	Map3DUnits.show_piece(_piece, true, true)
	_seen_at(1000.0)
	_play(FRAME)
	assert_almost_eq(_bone.position.y, 1.02 + FRAME, FRAME)


func test_a_still_map_poses_a_new_figure_once_and_then_leaves_it() -> void:
	_seen_at(1000.0)
	_anim.play("STANDBY")
	_anim.seek(2.0)
	_bone.position = Vector3.ZERO
	_poses.step(_cam, {"a": _piece}, 0.0)
	assert_almost_eq(_bone.position.y, 2.0, 0.001, "nobody stands in the shape his bones were built in")
	_bone.position = Vector3.ZERO
	_poses.step(_cam, {"a": _piece}, 0.0)
	assert_eq(_bone.position, Vector3.ZERO, "a figure that stands costs no pose")
	_play(FRAME)
	assert_almost_eq(_bone.position.y, 2.0 + FRAME, 0.001, "and goes on from there")


## In the engine's own frames, beside a twin that is left to its player: however often the camera
## comes and goes, both stand at the same moment of the clip.
func test_a_camera_that_comes_and_goes_leaves_no_figure_behind_its_twin() -> void:
	var twin := AnimationPlayer.new()
	twin.add_animation_library("", _anim.get_animation_library(""))
	var stepper := Stepper.new()
	stepper.test = self
	add_child_autofree(stepper)  # before the figure's player in the frame, as the map's view is
	_piece.build.node.reparent(stepper)
	stepper.add_child(twin)
	_seen_at(1000.0)
	_anim.play("STANDBY")
	twin.play("STANDBY")
	await wait_process_frames(3)
	var apart := _anim.current_animation_position - twin.current_animation_position  # they did not start on one frame
	for i in 24:
		_seen_at(40.0 if i % 2 == 0 else 1000.0)
		await wait_process_frames(7)
	assert_almost_eq(_anim.current_animation_position - twin.current_animation_position, apart, 0.0001)


class Stepper:
	extends Node
	var test: Node

	func _process(delta: float) -> void:
		test._poses.step(test._cam, {"a": test._piece}, delta)


## The scale infantryman of the game in the piece, playing `clip`; his player.
func _man_with_a_skirt(clip: String) -> AnimationPlayer:
	var man: Node3D = load("res://scenes/models/units/scale_infantry.tscn").instantiate()
	add_child_autofree(man)
	var anim: AnimationPlayer = man.find_children("*", "AnimationPlayer", true, false)[0]
	anim.play(clip)
	_piece.build.anims = [anim]
	return anim


func test_a_small_figures_skirt_stands_still_and_his_clip_goes_on() -> void:
	var anim := _man_with_a_skirt("MARCH")
	var cloth := FarCloth.of(anim)
	var skeleton: Skeleton3D = anim.get_node(anim.root_node).get_node(cloth.skeleton)
	var line := LookTables.number("map3d_pose_cloth_px")
	_seen_at(line * 1.05)
	_play(0.2)
	assert_false(cloth.worn(anim), "above the line he wears his own clips")
	_seen_at(line * 0.9)
	_play(0.1)
	assert_true(cloth.worn(anim))
	assert_eq(anim.current_animation, "MARCH")
	assert_almost_eq(anim.current_animation_position, 0.3, 2.0 * FRAME, "the march goes on from where it was")
	var thigh := skeleton.find_bone("thigh_stretch.l")
	var was := [skeleton.get_bone_pose(cloth.bones[0]), skeleton.get_bone_pose(thigh)]
	_play(0.2)
	assert_eq(skeleton.get_bone_pose(cloth.bones[0]), was[0], "the skirt stands still")
	assert_ne(skeleton.get_bone_pose(thigh), was[1], "his legs do not")
	anim.play("DEFEND")
	_play(0.1)
	assert_true(skeleton.get_bone_pose(cloth.bones[5]).is_equal_approx(cloth.hangs[&"DEFEND"][5]), "in another clip it hangs as it does there")
	_seen_at(line * 1.05)
	_play(0.1)
	assert_true(cloth.worn(anim), "a zoom that rests at the line changes nothing")
	_seen_at(line * 1.2)
	_play(0.1)
	assert_false(cloth.worn(anim))


func test_a_figure_handed_to_the_engine_has_his_own_clips_again() -> void:
	var anim := _man_with_a_skirt("DEATH")
	_seen_at(20.0)
	_play(0.1)
	assert_true(FarCloth.of(anim).worn(anim))
	Map3DAnimator.by_hand(anim, false)
	assert_false(FarCloth.of(anim).worn(anim))
	assert_eq(anim.current_animation, "DEATH")


func test_a_zoom_out_of_a_host_changes_a_few_figures_a_frame() -> void:
	var players: Array = []
	for i in 9:
		players.append(_man_with_a_skirt("MARCH"))
	_piece.build.anims = players
	_seen_at(20.0)
	var worn := func() -> int: return players.filter(func(a: AnimationPlayer) -> bool: return FarCloth.of(a).worn(a)).size()
	_poses.step(_cam, {"a": _piece}, FRAME)
	assert_eq(worn.call(), Map3DPoses.CHANGES)
	_play(2.0 * FRAME)
	assert_eq(worn.call(), 9)
