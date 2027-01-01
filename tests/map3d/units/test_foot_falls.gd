extends GutTest
## The foot's clips of falling under a horse, getting up again and kneeling on guard, as installed
## (tools/units3d/infantry_arp/falls.py). What plays them can go from one to the next without a jump: a fall
## starts in its guard, the rise takes him up where the fall left him, and leaves him in that guard again.

const GLB := "res://assets/3D/units/%s/%s.glb"
const ARMS: Array[String] = ["infantry", "heavy_infantry", "militia", "axemen", "spearman", "halberdier", "scale_infantry", "archers"]
const GUARDS: Array[String] = ["STANDBY", "DEFEND", "BRACE"]
const WAYS: Array[String] = ["BACK", "SIDE"]
## The longbowman does not kneel, and his GARRISON, the aim, is what the map plays for DEFEND.
const ARCHERS := "archers"
## The pavise arms' CROUCH_IN and CROUCH_OUT are captures of their own (tools/units3d/spearman/README.md), not of these.
const OWN_KNEEL: Array[String] = ["spearman", "halberdier"]
const JOIN_M := 0.012  ## model metres a joint may be off where two clips meet: the export sets the kneel on the ground, the falls as made

var _arm := ""
var _node: Node3D
var _player: AnimationPlayer
var _skeleton: Skeleton3D


func test_he_kneels_holds_and_gets_up() -> void:
	for arm in ARMS:
		if arm == ARCHERS or arm in OWN_KNEEL:
			continue
		_take(arm)
		assert_eq(_player.get_animation("BRACE").loop_mode, Animation.LOOP_LINEAR, arm + ": the kneeling guard is held (set in the .import)")
		for clip: String in ["CROUCH_IN", "CROUCH_OUT"]:
			assert_eq(_player.get_animation(clip).loop_mode, Animation.LOOP_NONE, clip + " plays once")
		_assert_joined("STANDBY", 0.0, "CROUCH_IN", 0.0)
		_assert_joined("CROUCH_IN", 1.0, "BRACE", 0.0)
		_assert_joined("BRACE", 0.0, "CROUCH_OUT", 0.0)
		_assert_joined("CROUCH_OUT", 1.0, "STANDBY", 0.0)


func test_he_falls_from_each_guard_and_gets_up_into_it() -> void:
	for arm in ARMS:
		_take(arm)
		for guard in GUARDS:
			if arm == ARCHERS and guard == "BRACE":
				assert_false(_player.has_animation("BRACE_FALL_BACK"), "the longbowman does not kneel")
				continue
			var held := "GARRISON" if arm == ARCHERS and guard == "DEFEND" else guard
			for way in WAYS:
				_assert_falls_and_rises(guard, held, way)


func _assert_falls_and_rises(guard: String, held: String, way: String) -> void:
	var fall := "%s_FALL_%s" % [guard, way]
	var rise := "%s_RISE_%s" % [guard, way]
	for clip: String in [fall, rise]:
		assert_true(_player.has_animation(clip), "%s: %s" % [_arm, clip])
		if not _player.has_animation(clip):
			return
		assert_eq(_player.get_animation(clip).loop_mode, Animation.LOOP_NONE, clip + " plays once")
	assert_between(_player.get_animation(fall).length, 0.6, 0.95, fall + " is as quick as a fall")
	assert_between(_player.get_animation(rise).length, 1.15, 1.8, rise + " takes the time of a man in mail")
	_assert_joined(held, 0.0, fall, 0.0)
	_assert_joined(fall, 1.0, rise, 0.0)
	_assert_joined(rise, 1.0, held, 0.0)


## An action's clip is the first whose name ends with it: none of the new names may answer for an old one.
func test_no_other_action_finds_these_clips() -> void:
	for arm in ARMS:
		_take(arm)
		for action: String in ["MARCH", "GARRISON", "STANDBY", "DEFEND", "ATTACK", "SLASH", "BLOCK", "HIT", "DEATH", "CHEER", "BRACE"]:
			if _player.has_animation(action):
				assert_eq(Map3DAnimator.clip_named(_player, action), action, "%s: %s" % [arm, action])


func _take(arm: String) -> void:
	_arm = arm
	_node = (load(GLB % [arm, arm]) as PackedScene).instantiate() as Node3D
	add_child_autofree(_node)
	_player = _node.find_child("AnimationPlayer", true, false)
	_skeleton = _node.find_child("Skeleton3D", true, false)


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
	assert_lt(worst, JOIN_M, "%s: %s at %.0f meets %s at %.0f (%s)" % [_arm, a, a_share, b, b_share, _skeleton.get_bone_name(bone)])


func _joints(clip: String, share: float) -> Array[Vector3]:
	_player.play(clip)
	_player.seek(_player.get_animation(clip).length * share, true)
	_player.pause()
	var out: Array[Vector3] = []
	for i in _skeleton.get_bone_count():
		out.append(_skeleton.get_bone_global_pose(i).origin)
	return out
