extends GutTest
## The infantry's clips for two lines of foot that go through each other, as installed
## (tools/units3d/infantry_arp/passing.py). Every one is a stride of its gait, from the gait's own pose to the same: what
## plays them can go from one to another of the gait at any footfall.

const GLB := "res://assets/3D/units/infantry/infantry.glb"
const LOOPS: Array[String] = ["CHARGE", "SIDE_LEFT", "SIDE_RIGHT", "LOW_WALK", "LOW_WALK_L", "LOW_WALK_R", "LOW_WALK_BACK", "LOW_WALK_BACK_L",
	"LOW_WALK_BACK_R", "ROOF_WALK", "ROOF_LEFT", "ROOF_RIGHT"]
const BLOWS: Dictionary[String, Array] = {"CHARGE": ["CHARGE_STRIKE", "CHARGE_PARRY", "CHARGE_STRUCK"], "LOW_WALK": ["LOW_STRIKE", "LOW_PARRY", "LOW_WALK_STRUCK"],
	"LOW_WALK_L": ["LOW_WALK_L_STRUCK"], "LOW_WALK_R": ["LOW_WALK_R_STRUCK"], "LOW_WALK_BACK": ["LOW_WALK_BACK_STRUCK"],
	"LOW_WALK_BACK_L": ["LOW_WALK_BACK_L_STRUCK"], "LOW_WALK_BACK_R": ["LOW_WALK_BACK_R_STRUCK"], "ROOF_RIGHT": ["ROOF_RIGHT_STRUCK"],
	"ROOF_LEFT": ["ROOF_LEFT_STRUCK"], "ROOF_WALK": ["ROOF_STRIKE", "ROOF_WALK_STRUCK"], "MARCH": ["ADVANCE_STRIKE", "ADVANCE_PARRY", "ADVANCE_STRUCK"]}
## A fall out of a gait: the gait it starts in, and the rise that takes him up from where it leaves him.
const FALLS: Dictionary[String, Array] = {"CHARGE_FALL_BACK": ["CHARGE", "STANDBY_RISE_BACK"], "CHARGE_FALL_SIDE": ["CHARGE", "STANDBY_RISE_SIDE"],
	"LOW_FALL_BACK": ["LOW_WALK", "BRACE_RISE_BACK"], "ROOF_FALL_BACK": ["ROOF_WALK", "STANDBY_RISE_BACK"]}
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
	for gait: String in BLOWS:
		for clip: String in BLOWS[gait]:
			assert_eq(_player.get_animation(clip).loop_mode, Animation.LOOP_NONE, clip + " plays once")
			assert_almost_eq(_player.get_animation(clip).length, _player.get_animation(gait).length, 0.001, clip + " takes one stride of " + gait)
			for share: float in [0.0, 1.0]:
				assert_lt(_apart(gait, 0.0, clip, share), MARCH_M if gait == "MARCH" else JOIN_M, "%s at %d and %s" % [clip, share, gait])


func test_a_man_run_into_falls_out_of_his_gait_and_can_rise() -> void:
	for clip: String in FALLS:
		assert_eq(_player.get_animation(clip).loop_mode, Animation.LOOP_NONE, clip + " plays once")
		assert_lt(_apart(FALLS[clip][0], 0.0, clip, 0.0), JOIN_M, clip + " starts in " + FALLS[clip][0])
		assert_lt(_apart(clip, 1.0, FALLS[clip][1], 0.0), JOIN_M, clip + " ends where the rise starts")


## An action's clip is the first whose name ends with it: none of the new names may answer for an old one.
func test_no_other_action_finds_these_clips() -> void:
	for action: String in ["MARCH", "GARRISON", "STANDBY", "DEFEND", "ATTACK", "SLASH", "BLOCK", "HIT", "DEATH", "CHEER", "BRACE"]:
		assert_eq(Map3DAnimator.clip_named(_player, action), action)


## The farthest any joint is between two poses, model metres.
func _apart(a: String, a_share: float, b: String, b_share: float) -> float:
	var first := _joints(a, a_share)
	var second := _joints(b, b_share)
	var out := 0.0
	for i in first.size():
		out = maxf(out, first[i].distance_to(second[i]))
	return out


func _joints(clip: String, share: float) -> PackedVector3Array:
	Map3DAnimator.pose(_player, clip, _player.get_animation(clip).length * minf(share, 0.9999))
	var out := PackedVector3Array()
	for bone in _skeleton.get_bone_count():
		out.append(_skeleton.get_bone_global_pose(bone).origin)
	return out
