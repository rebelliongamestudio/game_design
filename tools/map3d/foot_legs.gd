extends RefCounted
## The feet of a man of the stage (foot_road.gd) from one clip into the next. A foot that is down stays on its place, the
## heel free to rise over the ball, until the new clip lifts it, and comes down where that has it; if the new clip
## stands, he takes a small step with the one and then with the other.

const FOOT: Array[String] = ["foot.l", "foot.r"]
const TOE: Array[String] = ["toes_01.l", "toes_01.r"]
const THIGH: Array[String] = ["thigh_stretch.l", "thigh_stretch.r"]
const SHIN: Array[String] = ["leg_stretch.l", "leg_stretch.r"]
const TWIST: Array[String] = ["thigh_twist.l", "thigh_twist.r"]
const BALL := Vector3(0.0, 0.144, 0.0)  ## the ball of the foot, from its ankle
const DOWN := 0.045   ## metres over the ground within which the ball's bone is of a foot that is down
const HEEL := 0.105    ## the same of its ankle: a foot set down on its heel is down too
const NEAR := 0.025   ## metres a foot may be off its new place and need no step to it
const STEP := 7       ## frames of a small step
const LIFT := 0.06    ## metres it is lifted
const STAGGER := 7    ## frames in which a man is driven back, before his feet have followed
const LONG := 45      ## frames he may wait for the clip to lift a foot
const LAND := 4       ## frames in which a foot in the air comes into the new clip


## Frame -> [the left foot, the right foot] of `road` where they are not as its clips have them (null: they are).
static func settle(road: RefCounted) -> Dictionary[int, Array]:
	var out: Dictionary[int, Array] = {}
	var starts: Array[int] = []
	for f: int in road.now():
		if f > 0 and road.begins[f] == f:
			starts.append(f)
	for i in starts.size():
		var first := starts[i]
		var clip: String = road.shown[first][0]
		if clip.contains("_FALL_") or clip.contains("_RISE_"):
			continue
		var end: int = starts[i + 1] if i + 1 < starts.size() else road.now()
		var was: Array[Transform3D] = []
		var off := PackedFloat32Array()
		for s in 2:
			var had: Variant = out[first - 1][s] if out.has(first - 1) else null
			was.append(had if had != null else road.foot_of(first - 1, s))
			var gap: Vector3 = was[s] * BALL - road.foot_of(first, s) * BALL
			off.append(Vector2(gap.x, gap.z).length())
		var stepped := 0
		var left_first := off[0] >= off[1]
		if __down(road.foot_of(first, 0)) != __down(road.foot_of(first, 1)):
			left_first = __down(road.foot_of(first, 0))  # the one that comes to stand goes before the one that is to be lifted
		if road.staggers.has(first):
			var first_foot := __behind(road, first)
			__stagger(road, out, first_foot, was[first_foot], first, road.staggers[first] + 1, end)
			__stagger(road, out, 1 - first_foot, was[1 - first_foot], first, road.staggers[first] + STEP, end)
			continue
		for s in [0, 1] if left_first else [1, 0]:
			stepped += __foot(road, out, s, was[s], off[s], first, end, stepped)
	return out


## The foot that stands farther back: it goes first when he is driven back.
static func __behind(road: RefCounted, f: int) -> int:
	var way: Vector2 = road.track[f] - road.at_of(road.staggers[f] + STAGGER)
	var gap: Vector3 = road.foot_of(f, 0) * BALL - road.foot_of(f, 1) * BALL
	return 0 if Vector2(gap.x, gap.z).dot(way) < 0.0 else 1


## One foot of a man driven back: it stays till frame `up`, and is then set down where he has gone.
static func __stagger(road: RefCounted, out: Dictionary[int, Array], s: int, was: Transform3D, first: int, up: int, end: int) -> void:
	for f in range(first, mini(up + STEP, end)):
		var to: Transform3D = road.foot_of(f, s)
		var share := smoothstep(0.0, 1.0, clampf(float(f - up) / STEP, 0.0, 1.0))
		var foot := was.interpolate_with(to, share)
		foot.origin = (was * BALL).lerp(to * BALL, share) + Vector3.UP * LIFT * sin(PI * share) - foot.basis * BALL
		if not out.has(f):
			out[f] = [null, null]
		out[f][s] = foot


## One foot from `was` into the clip that is begun on `first`. Returns 1 if he had to step for it.
static func __foot(road: RefCounted, out: Dictionary[int, Array], s: int, was: Transform3D, off: float, first: int, end: int, stepped: int) -> int:
	var ball := was * BALL
	var up := -1
	var land := -1
	if not __down(was):
		up = first - 1
		land = first + LAND
	else:
		for f in range(first, mini(end, first + LONG)):
			var is_down := __down(road.foot_of(f, s))
			if up < 0 and not is_down:
				up = f - 1
			elif up >= 0 and is_down:
				land = f
				break
	var steps := up < 0 or up == first - 1 and land < 0 and __down(was)
	if steps:
		up = first + stepped * STEP if off > NEAR else first
		land = up + STEP
	elif land < 0:
		land = mini(end, up + 12)
	var eased := first + int(road.shown[first][2]) + 1  # till then the pose is still between the two clips
	for f in range(first, mini(maxi(land, eased), end)):
		var to: Transform3D = road.foot_of(f, s)
		var goal := to * BALL
		var share := smoothstep(0.0, 1.0, clampf(float(f - up) / float(land - up), 0.0, 1.0))
		var roll := share if steps else maxf(share, smoothstep(0.0, 1.0, minf(float(f - first + 1) / 8.0, 1.0)))
		var at := ball.lerp(goal, share)
		if steps and off > NEAR:
			at.y += LIFT * sin(PI * share)
		var foot := was.interpolate_with(to, roll)
		foot.origin = at - foot.basis * BALL
		if not out.has(f):
			out[f] = [null, null]
		out[f][s] = foot
	return 1 if steps and off > NEAR else 0


static func __down(foot: Transform3D) -> bool:
	return (foot * BALL).y < DOWN or foot.origin.y < HEEL


## Bends the leg of side `s` so that its foot is at `foot`, in the skeleton's own space; a leg that is too short for it
## is stretched out toward it.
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
