extends GutTest
## The infantry's clips for two lines of foot that go through each other, as installed
## (tools/units3d/infantry_arp/passing.py). A blow is a stride of its gait, from the gait's own pose to the same: what
## plays them can go from one to another of the gait at any footfall. The closed formation is run into as it goes on.

const GLB := "res://assets/3D/units/infantry/infantry.glb"
const LOOPS: Array[String] = ["CHARGE", "SIDE_LEFT", "SIDE_RIGHT", "LOW_WALK", "LOW_WALK_L", "LOW_WALK_R", "LOW_WALK_BACK", "LOW_WALK_BACK_L",
	"LOW_WALK_BACK_R", "ROOF_WALK", "ROOF_LEFT", "ROOF_RIGHT"]
const BLOWS: Dictionary[String, Array] = {"CHARGE": ["CHARGE_STRIKE", "CHARGE_CHOP", "CHARGE_PARRY", "CHARGE_STRUCK"],
	"MARCH": ["ADVANCE_STRIKE", "ADVANCE_STAB", "ADVANCE_PARRY", "ADVANCE_STRUCK"]}
const PRESSED: Array[String] = ["_CUT", "_STAB", "_STRUCK"]  ## what a man of the closed formation, or of the outer files, does in each of its walks
## A man of the closed formation as he stands, and the walk he stops in and goes on in.
const HOLDS: Dictionary[String, String] = {"LOW_HOLD": "LOW_WALK", "LOW_HOLD_L": "LOW_WALK_L", "LOW_HOLD_R": "LOW_WALK_R", "ROOF_HOLD": "ROOF_WALK",
	"ROOF_HOLD_RIGHT": "ROOF_RIGHT", "ROOF_HOLD_LEFT": "ROOF_LEFT"}
const FEET: Array[String] = ["foot.l", "foot.r", "toes_01.l", "toes_01.r"]
const JOIN_M := 0.012   ## model metres a joint may be off where two clips meet
const MARCH_M := 0.06   ## MARCH's feet are set on the ground by the export, these clips' in the source: a blend covers it

var _player: AnimationPlayer
var _skeleton: Skeleton3D


func before_each() -> void:
	var node := (load(GLB) as PackedScene).instantiate() as Node3D
	add_child_autofree(node)
	_player = node.find_child("AnimationPlayer", true, false)
	_skeleton = node.find_child("Skeleton3D", true, false)


func test_the_walks_and_the_run_are_loops_without_a_seam() -> void:
	for clip in LOOPS:
		assert_eq(_player.get_animation(clip).loop_mode, Animation.LOOP_LINEAR, clip + " goes on (set in the .import)")
		assert_lt(_apart(clip, 0.0, clip, 1.0), JOIN_M, clip + " ends where it starts")


func test_a_blow_starts_and_ends_in_its_gait() -> void:
	var blows := BLOWS.duplicate()
	for walk in LOOPS:
		if walk != "CHARGE":
			blows[walk] = PRESSED.map(func(does: String) -> String: return walk + does)
	for gait: String in blows:
		for clip: String in blows[gait]:
			assert_eq(_player.get_animation(clip).loop_mode, Animation.LOOP_NONE, clip + " plays once")
			assert_almost_eq(_player.get_animation(clip).length, _player.get_animation(gait).length, 0.001, clip + " takes one stride of " + gait)
			for share: float in [0.0, 1.0]:
				assert_lt(_apart(gait, 0.0, clip, share), MARCH_M if gait == "MARCH" else JOIN_M, "%s at %d and %s" % [clip, share, gait])


func test_a_man_stands_in_his_walk_without_moving_a_foot() -> void:
	for hold: String in HOLDS:
		assert_eq(_player.get_animation(hold).loop_mode, Animation.LOOP_LINEAR, hold + " goes on (set in the .import)")
		assert_lt(_apart(hold, 0.0, hold, 1.0), JOIN_M, hold + " ends where it starts")
		for i in 11:
			assert_lt(_apart(hold, 0.0, hold, i / 10.0, FEET), 0.004, "%s: his feet at %d tenths" % [hold, i])
		var stops := INF
		for i in 60:
			stops = minf(stops, _apart(hold, 0.0, HOLDS[hold], i / 60.0, FEET))
		assert_lt(stops, 0.03, "%s has a step %s stops on" % [HOLDS[hold], hold])


func test_a_runner_crashes_out_of_his_run() -> void:
	assert_eq(_player.get_animation("CHARGE_CRASH").loop_mode, Animation.LOOP_NONE, "it plays once")
	assert_lt(_apart("CHARGE", 0.0, "CHARGE_CRASH", 0.0), JOIN_M, "it starts in the run")


## An action's clip is the first whose name ends with it: none of the new names may answer for an old one.
func test_no_other_action_finds_these_clips() -> void:
	for action: String in ["MARCH", "GARRISON", "STANDBY", "DEFEND", "ATTACK", "SLASH", "BLOCK", "HIT", "DEATH", "CHEER", "BRACE"]:
		assert_eq(Map3DAnimator.clip_named(_player, action), action)


## The farthest any joint (or any of `bones`) is between two poses, model metres.
func _apart(a: String, a_share: float, b: String, b_share: float, bones: Array[String] = []) -> float:
	var first := _joints(a, a_share)
	var second := _joints(b, b_share)
	var out := 0.0
	for i in first.size():
		if bones.is_empty() or _skeleton.get_bone_name(i) in bones:
			out = maxf(out, first[i].distance_to(second[i]))
	return out


func _joints(clip: String, share: float) -> PackedVector3Array:
	Map3DAnimator.pose(_player, clip, _player.get_animation(clip).length * minf(share, 0.9999))
	var out := PackedVector3Array()
	for bone in _skeleton.get_bone_count():
		out.append(_skeleton.get_bone_global_pose(bone).origin)
	return out
