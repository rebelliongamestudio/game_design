class_name Map3DFootFrame
extends RefCounted
## One frame of a man of a foot clash on his figure: the clip and where in it, and a foot held where it is (the knee
## bent for it). A frame's `what` is [clip, frame in it, frames it is blended in over], or for a turn on the spot
## [clip, share of it, blend, udeg of the turn]. The staging that makes the roads (tools/map3d/foot_road.gd) and the map
## that plays them (Map3DBattleFoot) pose a figure by this. View-only.

const FPS := 30.0  ## frames a second the roads are made at
const FOOT: Array[String] = ["foot.l", "foot.r"]
const THIGH: Array[String] = ["thigh_stretch.l", "thigh_stretch.r"]
const SHIN: Array[String] = ["leg_stretch.l", "leg_stretch.r"]
const TWIST: Array[String] = ["thigh_twist.l", "thigh_twist.r"]


## Puts `skeleton`, of the figure `anim` plays, in the pose of `what`.
static func pose(anim: AnimationPlayer, skeleton: Skeleton3D, what: Array) -> void:
	var clip := Map3DAnimator.clip_named(anim, what[0])
	var length := anim.get_animation(clip).length
	if what.size() == 3:
		# held paused and only sought: started and stopped again each frame, as Map3DAnimator.pose does, it costs twenty times as much
		if anim.is_playing() or anim.assigned_animation != clip:
			anim.stop(true)  # drops what it was blending from, which a paused player would seek too
			anim.play(clip, 0.0)
			anim.pause()
		anim.seek(minf(float(what[1]) / FPS, length - 0.0001), true)
		return
	var solve := Map3DLocomotionPolicy.policy("infantry").solve
	var made: Map3DPivotPose = solve.call(anim, skeleton, clip, int(what[3]), float(what[1]))
	Map3DPivotProvider.seek(anim, skeleton, clip, float(what[1]) * length)
	if made.ok:
		Map3DPivotProvider.set_pose(skeleton, made.pose)


## Bends the leg of side `s` (0 the left) so that its foot is at `foot`, in the skeleton's own space; a leg that is too
## short for it is stretched out toward it.
static func stand(skeleton: Skeleton3D, s: int, foot: Transform3D) -> void:
	var bones: Array[int] = []
	for name: String in [THIGH[s], SHIN[s], FOOT[s], TWIST[s]]:
		bones.append(skeleton.find_bone(name))
	var had: Array[Transform3D] = []
	for bone in bones:
		had.append(skeleton.get_bone_global_pose(bone))
	var hip := had[0].origin
	var upper := had[1].origin - hip
	var lower := had[2].origin - had[1].origin
	var way := foot.origin - hip
	var far := clampf(way.length(), absf(upper.length() - lower.length()) + 0.01, (upper.length() + lower.length()) * 0.998)
	way = way.normalized()
	foot.origin = hip + way * far
	var axis := had[2].origin - hip
	var bend := upper - axis * upper.dot(axis) / axis.length_squared()
	var plane := Quaternion(axis.normalized(), way) * (bend if bend.length() > 0.002 else Vector3(0.0, 0.0, 1.0))  # the knee keeps its side
	plane = (plane - way * plane.dot(way)).normalized()
	var along := (upper.length_squared() - lower.length_squared() + far * far) / (2.0 * far)
	var knee := hip + way * along + plane * sqrt(maxf(upper.length_squared() - along * along, 0.0))
	var thigh := Transform3D(Basis(Quaternion(upper.normalized(), (knee - hip).normalized())) * had[0].basis, hip)
	var shin := Transform3D(Basis(Quaternion(lower.normalized(), (foot.origin - knee).normalized())) * had[1].basis, knee)
	for made: Array in [[bones[0], thigh], [bones[1], shin], [bones[2], foot], [bones[3], thigh * had[0].affine_inverse() * had[3]]]:
		var parent := skeleton.get_bone_parent(made[0])
		var over := skeleton.get_bone_global_pose(parent) if parent >= 0 else Transform3D.IDENTITY
		skeleton.set_bone_pose(made[0], over.affine_inverse() * (made[1] as Transform3D))
