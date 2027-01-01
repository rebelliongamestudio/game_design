@tool
extends "res://tools/units3d/archer_arp/pivot_import.gd"
## The post-import script of the scale infantry: the PIVOT pair re-keyed exactly, then what he wears while he is small
## on the screen (FarCloth) made of his clips and kept on his player.

const FarClothScript := preload("res://scripts/map3d/figures/far_cloth.gd")
const CLOTH := "skirt_"  ## the bones of his skirt begin so (drape.py)
const SAMPLES := 16  ## a clip's mean hang is taken over so many moments of it


func _post_import(scene: Node) -> Object:
	if super(scene) == null:
		return null
	var player := scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	player.set_meta(FarClothScript.META, far_cloth(scene, player))
	return scene


static func far_cloth(scene: Node, player: AnimationPlayer) -> FarClothScript:
	var skeleton := scene.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var made := FarClothScript.new()
	made.own = player.get_animation_library(&"")
	made.skeleton = player.get_node(player.root_node).get_path_to(skeleton)
	made.clips = AnimationLibrary.new()
	for bone in skeleton.get_bone_count():
		if skeleton.get_bone_name(bone).begins_with(CLOTH):
			made.bones.append(bone)
	for clip in made.own.get_animation_list():
		var whole := made.own.get_animation(clip)
		var poses: Array[Transform3D] = []
		for bone in made.bones:
			poses.append(__mean(whole, NodePath("%s:%s" % [made.skeleton, skeleton.get_bone_name(bone)]), skeleton.get_bone_rest(bone)))
		made.hangs[clip] = poses
		var bare := whole.duplicate(true) as Animation
		for track in range(bare.get_track_count() - 1, -1, -1):
			if bare.track_get_path(track).get_concatenated_subnames().begins_with(CLOTH):
				bare.remove_track(track)
		made.clips.add_animation(clip, bare)
	return made


## Where the bone at `path` is in `clip` in the mean; at `rest` in what the clip does not key.
static func __mean(clip: Animation, path: NodePath, rest: Transform3D) -> Transform3D:
	var place := clip.find_track(path, Animation.TYPE_POSITION_3D)
	var turn := clip.find_track(path, Animation.TYPE_ROTATION_3D)
	var at := Vector3.ZERO
	var turned := Vector4.ZERO
	var first := rest.basis.get_rotation_quaternion()
	for i in SAMPLES:
		var time := clip.length * i / SAMPLES
		at += (rest.origin if place < 0 else clip.position_track_interpolate(place, time)) / SAMPLES
		var q := rest.basis.get_rotation_quaternion() if turn < 0 else clip.rotation_track_interpolate(turn, time)
		if i == 0:
			first = q
		if first.dot(q) < 0.0:  # the same turn, written the other way round
			q = -q
		turned += Vector4(q.x, q.y, q.z, q.w)
	turned = turned.normalized()
	return Transform3D(Basis(Quaternion(turned.x, turned.y, turned.z, turned.w)).scaled_local(rest.basis.get_scale()), at)
