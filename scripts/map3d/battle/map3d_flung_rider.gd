class_name Map3DFlungRider
extends SkeletonModifier3D
## Bends the back of a mounted figure over the clip it plays: a rider flung about in the saddle by a shock
## (Map3DClashJolts), and his horse's head thrown up. The engine takes the bend off again before the next pose, so the
## clip is not touched. View-only.

## The bones it bends and each one's share of the whole, from the saddle up; the horse's neck only backward.
const BACK: Dictionary[StringName, float] = {&"spine_01.x": 0.4, &"spine_02.x": 0.35, &"neck.x": 0.15, &"head": 0.25}
const NECK: Dictionary[StringName, float] = {&"h_neck.x": 0.35, &"head_h": 0.25}

var __by := Vector2.ZERO


## Bends the figure under `anim` by `by`, radians: x to its right, y back; ZERO lets it go.
static func bend(anim: AnimationPlayer, by: Vector2) -> void:
	var skeleton := Map3DLocomotionPolicy.skeleton(anim)
	if skeleton == null:
		return
	var there: Map3DFlungRider = null
	for child in skeleton.get_children():
		if child is Map3DFlungRider:
			there = child
	if there == null:
		if by == Vector2.ZERO:
			return
		there = Map3DFlungRider.new()
		skeleton.add_child(there)  # no owner: never saved
	there.__by = by
	there.active = by != Vector2.ZERO


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	for bone: StringName in BACK:
		__turn(skeleton, bone, __by * BACK[bone])
	for bone: StringName in NECK:
		__turn(skeleton, bone, Vector2(0.0, maxf(__by.y, 0.0)) * NECK[bone])


## Turns `bone` in the figure's own space, whose front is +Z.
func __turn(skeleton: Skeleton3D, bone: StringName, by: Vector2) -> void:
	var i := skeleton.find_bone(bone)
	if i < 0:
		return
	var pose := skeleton.get_bone_global_pose(i)
	pose.basis = Basis(Vector3.BACK, by.x) * Basis(Vector3.RIGHT, -by.y) * pose.basis
	skeleton.set_bone_global_pose(i, pose)
