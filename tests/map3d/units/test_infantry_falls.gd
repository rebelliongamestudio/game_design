extends GutTest
## The infantryman's clips of falling under a horse, getting up again and kneeling on guard, as installed
## (tools/units3d/infantry_arp/falls.py). What plays them can go from one to the next without a jump: a fall
## starts in its guard, the rise takes him up where the fall left him, and leaves him in that guard again.

const GLB := "res://assets/3D/units/infantry/infantry.glb"
const GUARDS: Array[String] = ["STANDBY", "DEFEND", "BRACE"]
const WAYS: Array[String] = ["BACK", "SIDE"]
const JOIN_M := 0.012  ## model metres a joint may be off where two clips meet: the export sets the kneel on the ground, the falls as made

var _node: Node3D
var _player: AnimationPlayer
var _skeleton: Skeleton3D


func before_each() -> void:
	_node = (load(GLB) as PackedScene).instantiate() as Node3D
	add_child_autofree(_node)
	_player = _node.find_child("AnimationPlayer", true, false)
	_skeleton = _node.find_child("Skeleton3D", true, false)


func test_he_kneels_holds_and_gets_up() -> void:
	assert_eq(_player.get_animation("BRACE").loop_mode, Animation.LOOP_LINEAR, "the kneeling guard is held (set in the .import)")
	for clip: String in ["CROUCH_IN", "CROUCH_OUT"]:
		assert_eq(_player.get_animation(clip).loop_mode, Animation.LOOP_NONE, clip + " plays once")
	_assert_joined("STANDBY", 0.0, "CROUCH_IN", 0.0)
	_assert_joined("CROUCH_IN", 1.0, "BRACE", 0.0)
	_assert_joined("BRACE", 0.0, "CROUCH_OUT", 0.0)
	_assert_joined("CROUCH_OUT", 1.0, "STANDBY", 0.0)


func test_he_falls_from_each_guard_and_gets_up_into_it() -> void:
	for guard in GUARDS:
		for way in WAYS:
			var fall := "%s_FALL_%s" % [guard, way]
			var rise := "%s_RISE_%s" % [guard, way]
			for clip: String in [fall, rise]:
				assert_true(_player.has_animation(clip), clip)
				assert_eq(_player.get_animation(clip).loop_mode, Animation.LOOP_NONE, clip + " plays once")
			assert_between(_player.get_animation(fall).length, 0.6, 0.95, fall + " is as quick as a fall")
			assert_between(_player.get_animation(rise).length, 1.15, 1.8, rise + " takes the time of a man in mail")
			_assert_joined(guard, 0.0, fall, 0.0)
			_assert_joined(fall, 1.0, rise, 0.0)
			_assert_joined(rise, 1.0, guard, 0.0)


## An action's clip is the first whose name ends with it: none of the new names may answer for an old one.
func test_no_other_action_finds_these_clips() -> void:
	for action: String in ["MARCH", "GARRISON", "STANDBY", "DEFEND", "ATTACK", "SLASH", "BLOCK", "HIT", "DEATH", "CHEER", "BRACE"]:
		assert_eq(Map3DAnimator.clip_named(_player, action), action, action)


func _assert_joined(a: String, a_share: float, b: String, b_share: float) -> void:
	var from := _joints(a, a_share)
	var to := _joints(b, b_share)
	var worst := 0.0
	var bone := 0
	for i in from.size():
		var off := from[i].distance_to(to[i])
		if off > worst:
			worst = off
			bone = i
	assert_lt(worst, JOIN_M, "%s at %.0f meets %s at %.0f (%s)" % [a, a_share, b, b_share, _skeleton.get_bone_name(bone)])


func _joints(clip: String, share: float) -> Array[Vector3]:
	_player.play(clip)
	_player.seek(_player.get_animation(clip).length * share, true)
	_player.pause()
	var out: Array[Vector3] = []
	for i in _skeleton.get_bone_count():
		out.append(_skeleton.get_bone_global_pose(i).origin)
	return out
