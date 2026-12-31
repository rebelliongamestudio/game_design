extends RefCounted
## One man's road through the stage of foot_review.gd, frame by frame: where he is, which way he looks, which clip he is
## in and where in it. He is moved by his own steps and by nothing else: `Steps` reads off a clip how far the ground goes
## by under the foot that is down, he goes just that far the way that step goes, and he turns a little as he walks or, on
## the spot, by the pivot the map itself turns a man with. From one clip into the next a foot that is down stays where it
## is until he lifts it (`settle`, foot_legs.gd). So no foot that is down goes over the ground.

const Legs := preload("res://tools/map3d/foot_legs.gd")
const FPS := 30.0
const BENDS: Dictionary[String, float] = {"CHARGE": 2.0}  ## degrees a frame his way bends as he goes in a clip
const BEND := 2.2       ## the same of the others
const AHEAD := 1.8      ## metres ahead he looks at the line he is to go along
const EASE := 8         ## frames he takes to get into his step, and out of it
const FLUNG := Vector2i(14, 26)  ## the frames of a fall in which he is thrown back off the other
const HOP := 0.16       ## metres he is off the ground in it
const PIVOT_FROM := 14.0  ## degrees from which he turns on the spot before he sets off
const STRETCH := 0.12   ## the most his step is made longer or shorter, for him to come out on the right foot


## What a clip's own feet do.
class Steps:
	var frames := 0             ## of the clip, its last the first again
	var pace := Vector2.ZERO    ## metres a frame he goes in it, as he looks (x his right, y behind him)
	var toes: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]  ## the left's and the right's, by frame


var anim: AnimationPlayer
var fig: Node3D
var steps: Dictionary[String, Steps] = {}  ## shared by all men of one arm
var at := Vector2.ZERO
var yaw := 0.0           ## degrees; 0 looks to -Z
var track := PackedVector2Array()
var looks := PackedFloat32Array()
var shown: Array[Array] = []  ## frame -> [clip, frame in it, frames it is blended in over] or, turning, [clip, share, blend, udeg]
var begins: Array[int] = []   ## frame -> the frame its clip was begun on
var height: Dictionary[int, float] = {}  ## frame -> metres he is off the ground
var staggers: Dictionary[int, int] = {}  ## the frame a clip is begun on -> the frame he is hit and staggers from
var phase := 0.0         ## the share of MARCH a pivot is entered and left on
var feet: Dictionary[int, Array] = {}  ## frame -> where his feet are, if not where the clip has them (settle)


func at_of(f: int) -> Vector2:
	return track[mini(f, now() - 1)]


func now() -> int:
	return track.size()


func put(what: Array, new: bool) -> void:
	begins.append(now() if new or begins.is_empty() else begins[-1])
	track.append(at)
	looks.append(yaw)
	shown.append(what)


## Where his road is now, for `back` to take him back to.
func mark() -> Array:
	return [now(), at, yaw]


func back(to: Array) -> void:
	shown.resize(to[0])
	begins.resize(to[0])
	track.resize(to[0])
	looks.resize(to[0])
	at = to[1]
	yaw = to[2]


## Leaves off what he is in at frame `f`; where he has got to by the end of it stands.
func cut(f: int) -> void:
	shown.resize(f)
	begins.resize(f)
	track.resize(f)
	looks.resize(f)


func frames(clip: String) -> int:
	return int(roundf(anim.get_animation(Map3DAnimator.clip_named(anim, clip)).length * FPS))


## Stands in `clip` for `n` frames, a loop, from its frame `from`.
func stand(clip: String, n: int, blend := 8, from := 0.0) -> void:
	for i in n:
		put([clip, fmod(from + i, frames(clip)), blend], i == 0)


## Holds what he is in until frame `f`.
func hold(f: int) -> void:
	while now() < f:
		var what: Array = shown[-1].duplicate()
		if anim.get_animation(Map3DAnimator.clip_named(anim, what[0])).loop_mode != Animation.LOOP_NONE and what.size() == 3:
			what[1] = fmod(what[1] + 1.0, frames(what[0]))
		put(what, false)


## Does `clip` once at `tempo`; for a hit-stop he stands `held` frames in its frame `at_frame`.
func once(clip: String, tempo := 1.0, blend := 4, at_frame := -1, held := 0) -> void:
	var n := int(ceilf(frames(clip) / tempo))
	for i in n + 1:
		put([clip, minf(i * tempo, frames(clip)), blend], i == 0)
		if i == at_frame:
			for k in held:
				put([clip, minf(i * tempo, frames(clip)), blend], false)


## Runs into a man and is thrown off him in `clip`: he goes on as in a run up to its frame `met`, stands `held` frames in the
## blow, and between the frames FLUNG.x and FLUNG.y is thrown `far`, a little off the ground, and turned `by` degrees.
func thrown(clip: String, met: int, held: int, by: float, far: Vector2) -> void:
	var from := yaw
	var flown := 0.0
	for t in frames(clip) + 1:
		put([clip, float(t), 0], t == 0)
		if t < met:
			at += turned(steps["CHARGE"].pace)
		if t == met:
			for k in held:
				put([clip, float(t), 0], false)
		var share := clampf(float(t - FLUNG.x) / float(FLUNG.y - FLUNG.x), 0.0, 1.0)
		if share > 0.0 and share < 1.0:
			height[now()] = HOP * 4.0 * share * (1.0 - share)
		share = 1.0 - (1.0 - share) * (1.0 - share)  # fast off, spent as he lands
		yaw = from + by * share
		at += far * (share - flown)
		flown = share


## Is run into in `clip`, `held` frames in the blow on its frame `met`, and staggers `far` back from it, a foot after the
## other (Legs.stagger).
func struck(clip: String, met: int, held: int, far: Vector2) -> void:
	var from := at
	var first := now()
	once(clip, 1.0, 3, met, held)
	var hit := first + met + held
	for f in range(hit, now()):
		track[f] = from + far * smoothstep(0.0, 1.0, minf(float(f - hit) / Legs.STAGGER, 1.0))
	at = from + far
	staggers[first] = hit


## Goes his own way in `clip` once, on each frame as fast as `rate` says of the frame: what meets him slows him, his feet
## with him.
func through(clip: String, rate: Callable) -> void:
	var t := 0.0
	var i := 0
	while t < frames(clip):
		put([clip, t, 0], i == 0)
		var much := minf(rate.call(i), frames(clip) - t)
		at += turned(steps["CHARGE"].pace * much)
		t += maxf(much, 0.0)
		i += 1


func turned(v: Vector2) -> Vector2:
	return v.rotated(-deg_to_rad(yaw))


## Turns on the spot to `to` degrees, as the map turns a standing man, in `haste` of the time it gives him.
func pivot(to: float, haste := 1.0) -> void:
	var by := wrapf(to - yaw, -180.0, 180.0)
	if absf(by) < 2.0:
		return
	var clip := "PIVOT_RIGHT" if by < 0.0 else "PIVOT_LEFT"
	var from_step := phase * steps["MARCH"].frames
	var has := toes_of(shown[-1])
	var wants := toes_of(["MARCH", from_step, 0])
	if maxf(has[0].distance_to(wants[0]), has[1].distance_to(wants[1])) > 0.15:  # he takes the step the turn starts from
		for i in 2 * Legs.STEP:
			put(["MARCH", from_step, 2 * Legs.STEP], i == 0)
	var from := yaw
	var n := maxi(int(frames(clip) * clampf(absf(by) / 90.0, 0.7, 1.5) * haste), 12)
	for i in n + 1:
		yaw = from + by * i / n
		put([clip, float(i) / n, 9, Map3DUnitTurn.grid_udeg(roundi(by), 1)], i == 0)


## Walks (or runs) in `clip` to `to`, along the line that goes there straight up or down the field if `line`, and comes
## there on the frame `ends` of it (below 0: on whatever it is). He sets off on the foot that fits how he stands.
## `quick`: the share of the clip's own pace at the start, on the way and at the end, eased over EASE frames.
func go(clip: String, to: Vector2, ends := -1.0, quick := Vector3(0.0, 1.0, 0.3), blend := 6, line := false) -> void:
	var step := steps[clip]
	var total := __way(clip, to, line) / step.pace.length()
	if total < 0.5:
		return
	var n := total
	var t := 0.0
	if shown.is_empty():
		t = fposmod(ends - total, step.frames)
	else:
		var off := INF
		for from in __fits(clip):
			var strides := total if ends < 0.0 else maxf(total + wrapf(ends - from - total, -step.frames / 2.0, step.frames / 2.0), 1.0)
			var long := absf(log(total / strides))
			if long < off:
				off = long
				n = clampf(strides, total / (1.0 + STRETCH), total * (1.0 + STRETCH))
				t = from
	quick *= n / total  # a longer step does not make him faster
	var rates := PackedFloat32Array()
	var sum := 0.0
	while sum < n - 0.001:
		var slow := lerpf(quick.z, quick.y, smoothstep(0.0, 1.0, (n - sum) / (EASE * quick.y)))
		var r := minf(lerpf(quick.x, quick.y, smoothstep(0.0, 1.0, float(rates.size() + 1) / EASE)), maxf(slow, 0.08))
		r = minf(r, n - sum)
		rates.append(r)
		sum += r
	for j in rates.size():
		put([clip, t, blend], j == 0)
		__goes(clip, to, line, rates[j] * total / n)
		t = fposmod(t + rates[j], step.frames)


## One piece of his way: `much` of a frame's pace in `clip` toward `to`.
func __goes(clip: String, to: Vector2, line: bool, much: float) -> void:
	var own := steps[clip].pace
	var aim := Vector2(to.x, at.y + clampf(to.y - at.y, -AHEAD, AHEAD)) if line else to
	if line and absf(to.y - at.y) < AHEAD:
		aim.y = at.y + signf(to.y - at.y) * AHEAD
	if at.distance_to(aim) > 0.4:
		var want := rad_to_deg((aim - at).angle_to(own))
		yaw += clampf(wrapf(want - yaw, -180.0, 180.0), -1.0, 1.0) if absf(wrapf(want - yaw, -180.0, 180.0)) < 1.0 \
			else clampf(wrapf(want - yaw, -180.0, 180.0), -BENDS.get(clip, BEND) * much, BENDS.get(clip, BEND) * much)
	at += turned(own * much)


## The metres his way to `to` is long, its bends in it.
func __way(clip: String, to: Vector2, line: bool) -> float:
	var from := at
	var looked := yaw
	var own := steps[clip].pace.length()
	var out := 0.0
	var left := absf(to.y - at.y) if line else at.distance_to(to)
	while left > 0.001 and out < 60.0:
		var much := minf(1.0, left / own)
		__goes(clip, to, line, much)
		out += own * much
		var after := absf(to.y - at.y) if line else at.distance_to(to)
		if after >= left:
			break
		left = after
	at = from
	yaw = looked
	return out


## The frames of the walk `clip` whose feet are as his are now, the best of them first.
func __fits(clip: String) -> Array[float]:
	var last := toes_of(shown[-1])
	var before := toes_of(shown[maxi(now() - 2, begins[-1])])
	var walks := steps.has(shown[-1][0])
	var step := steps[clip]
	var cost: Array[Vector2] = []
	for f in step.frames:
		var sum := 0.0
		for s in 2:
			sum += last[s].distance_squared_to(step.toes[s][f])
			if walks:
				sum += 6.0 * (last[s] - before[s]).distance_squared_to(step.toes[s][f] - step.toes[s][posmod(f - 1, step.frames)])
		cost.append(Vector2(sqrt(sum), f))
	cost.sort()
	var out: Array[float] = []
	for c in cost:
		if c.x < maxf(cost[0].x * 1.2, 0.1):
			out.append(c.y)
	return out


## The frames of `a` and of `b` on which the feet are most alike: he goes from the one walk into the other there.
func meet(a: String, b: String) -> Vector2:
	var best := INF
	var out := Vector2.ZERO
	for i in steps[a].frames:
		for j in steps[b].frames:
			var sum := 0.0
			for s in 2:
				var p := steps[a].toes[s]
				var q := steps[b].toes[s]
				sum += p[i].distance_squared_to(q[j]) + 6.0 * (p[i + 1] - p[i]).distance_squared_to(q[j + 1] - q[j])
			if sum < best:
				best = sum
				out = Vector2(i, j)
	return out


## Where the balls of his feet are in what he does, as he looks.
func toes_of(what: Array) -> Array[Vector3]:
	var skeleton := Map3DLocomotionPolicy.skeleton(anim)
	__set(skeleton, what)
	var out: Array[Vector3] = [toe(fig, skeleton, 0), toe(fig, skeleton, 1)]
	return out


## Puts the figure where he is on frame `f`, in what he does there. The frames are shown in their order: a clip is eased
## into from the pose he was shown in last.
func show(f: int) -> void:
	var skeleton := Map3DLocomotionPolicy.skeleton(anim)
	var first := begins[f]
	var into := float(f - first + 1) / (float(shown[f][2]) + 1.0)
	if f == first:
		__left = range(skeleton.get_bone_count()).map(skeleton.get_bone_pose) if f > 0 else []
	__place(f)
	__set(skeleton, shown[f])
	if into < 1.0:
		for bone in __left.size():
			skeleton.set_bone_pose(bone, (__left[bone] as Transform3D).interpolate_with(skeleton.get_bone_pose(bone), smoothstep(0.0, 1.0, into)))
	var own := fig.transform * fig.global_transform.affine_inverse() * skeleton.global_transform
	for s in feet.get(f, []).size():
		if feet[f][s] != null:
			Legs.stand(skeleton, s, own.affine_inverse() * (feet[f][s] as Transform3D))


var __left: Array = []


func __place(f: int) -> void:
	fig.position = Vector3(track[f].x, height.get(f, 0.0), track[f].y)
	fig.rotation.y = deg_to_rad(looks[f])


func __set(skeleton: Skeleton3D, what: Array) -> void:
	var clip := Map3DAnimator.clip_named(anim, what[0])
	var length := anim.get_animation(clip).length
	if what.size() == 3:
		Map3DAnimator.pose(anim, clip, minf(float(what[1]) / FPS, length - 0.0001))
		return
	var solve := Map3DLocomotionPolicy.policy("infantry").solve
	var made: Map3DPivotPose = solve.call(anim, skeleton, clip, int(what[3]), float(what[1]))
	Map3DPivotProvider.seek(anim, skeleton, clip, float(what[1]) * length)
	if made.ok:
		Map3DPivotProvider.set_pose(skeleton, made.pose)


## Once the whole road is known: wherever he goes from one clip into another, where each foot is till it is as that has it.
func settle() -> void:
	feet = Legs.settle(self)


## One foot in what he does on frame `f`, before `settle`, on the ground of the stage.
func foot_of(f: int, side: int) -> Transform3D:
	var skeleton := Map3DLocomotionPolicy.skeleton(anim)
	__place(f)
	__set(skeleton, shown[f])
	var own := fig.transform * fig.global_transform.affine_inverse() * skeleton.global_transform
	return own * skeleton.get_bone_global_pose(skeleton.find_bone(Legs.FOOT[side]))


## Reads the steps of `clip` off the figure `man`: how far the ground goes by, frame for frame, under a foot that is down.
static func read(man: Node3D, player: AnimationPlayer, clip: String) -> Steps:
	var out := Steps.new()
	var skeleton := Map3DLocomotionPolicy.skeleton(player)
	var name := Map3DAnimator.clip_named(player, clip)
	out.frames = int(roundf(player.get_animation(name).length * FPS))
	for f in out.frames + 1:
		Map3DAnimator.pose(player, name, minf(f / FPS, player.get_animation(name).length - 0.0001))
		for s in 2:
			out.toes[s].append(toe(man, skeleton, s))
	var low := INF
	for s in 2:
		for p in out.toes[s]:
			low = minf(low, p.y)
	var seen: Array[Vector2] = []
	for f in out.frames:
		for s in 2:
			var a := out.toes[s][f]
			var b := out.toes[s][f + 1]
			if maxf(a.y, b.y) - low < 0.015:
				seen.append(Vector2(a.x - b.x, a.z - b.z))
	seen.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length() < b.length())
	@warning_ignore("integer_division")
	out.pace = seen[seen.size() / 2]
	return out


## Where the ball of his foot is (0 the left, 1 the right), as he looks.
static func toe(man: Node3D, skeleton: Skeleton3D, side: int) -> Vector3:
	return man.global_transform.affine_inverse() * (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(Legs.TOE[side])).origin)
