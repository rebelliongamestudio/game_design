class_name FarCloth
extends Resource
## What a figure whose cloth hangs on bones of its own wears while it is small on the screen: his clips without the
## channels of those bones, and how the cloth hangs in each of them. Working the channels out costs about as
## much as the rest of his pose, and on a small figure nobody sees the cloth swing. Made when his model is imported
## (tools/units3d/scale_soldier/clip_import.gd) and kept on his player; Map3DPoses says when it is worn, and
## Map3DAnimator.wear_far changes the clips. It names no other class, for a first import knows none.

const META := &"far_cloth"

@export var clips: AnimationLibrary  ## his clips by their own names, without the cloth's channels
@export var own: AnimationLibrary  ## and with them, as he wears them near by
@export var skeleton: NodePath  ## from the player's root
@export var bones: PackedInt32Array = []  ## the cloth's
@export var hangs: Dictionary[StringName, Array] = {}  ## clip -> the pose of each of `bones` (Transform3D), their mean over it


## `anim`'s, null for a figure without cloth bones.
static func of(anim: AnimationPlayer) -> FarCloth:
	return anim.get_meta(META) if anim.has_meta(META) else null


## Whether `anim` wears these clips now.
func worn(anim: AnimationPlayer) -> bool:
	return anim.has_animation_library(&"") and anim.get_animation_library(&"") == clips


## Hangs the cloth as it does in `clip`, where it stays until it is hung again; a clip it does not know changes nothing.
func hang(anim: AnimationPlayer, clip: StringName) -> void:
	if not hangs.has(clip):
		return
	var on: Skeleton3D = anim.get_node(anim.root_node).get_node(skeleton)
	var poses: Array = hangs[clip]
	for i in bones.size():
		on.set_bone_pose(bones[i], poses[i])
