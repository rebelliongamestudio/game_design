extends RefCounted
## A charge that runs into the closed formation and through it, for the stage in foot_review.gd: who is thrown down, who
## gets through and who is only shaken, and how both sides come into their formation again. The closed men stop in their
## stance before the runners are on them and go on when these are through; the runners walk to their places behind them
## and turn about there. The numbers here are the stage's, not the game's.
##
## Each man's road is made once, before the first frame (foot_road.gd): nobody is ever pushed over the ground.

const Road := preload("res://tools/map3d/foot_road.gd")
const FootMan := preload("res://tools/map3d/foot_man.gd")
const HALT := 150          ## the frame the closed formation stands
const MET := 9             ## frames into a clip a man meets the other (passing.py, MET)
const REACH := 0.95        ## metres between two men, along the road, when a runner is stopped at a shield
const FILES := 1.25        ## metres between two files of the closed formation, wide enough for a runner to go through
const RANKS := 1.2         ## and between two of its ranks: a man on his back does not lie under the next
const OPEN := Vector2(1.5, 1.4)  ## the same of the men who charge
const RUN := 5.6           ## metres of the run
const MARCHED := 3.2       ## metres they march before it
const ON := 5              ## strides the closed formation goes on after the clash
const NEW_FRONT := 3.4     ## metres behind the clash the runners' new front stands
const LOWEST := 0.02       ## metres the ball of a foot that is down is over the ground (its bone)
const WIDE := 0.95         ## metres to the side a runner still shakes a man at
const WALKS: Array[String] = ["CHARGE", "MARCH", "LOW_WALK", "LOW_WALK_L", "LOW_WALK_R", "LOW_WALK_BACK", "LOW_WALK_BACK_L", "LOW_WALK_BACK_R",
	"ROOF_WALK", "ROOF_LEFT", "ROOF_RIGHT"]
const HOLDS: Dictionary[String, String] = {"LOW_WALK": "LOW_HOLD", "LOW_WALK_L": "LOW_HOLD_L", "LOW_WALK_R": "LOW_HOLD_R",
	"LOW_WALK_BACK": "LOW_HOLD", "LOW_WALK_BACK_L": "LOW_HOLD_L", "LOW_WALK_BACK_R": "LOW_HOLD_R", "ROOF_WALK": "ROOF_HOLD",
	"ROOF_LEFT": "ROOF_HOLD_LEFT", "ROOF_RIGHT": "ROOF_HOLD_RIGHT"}
## What becomes of each man who charges, by rank and file: [the lane he takes, what he does]. Lane 0 is outside the
## formation's first file as he sees it, 4 outside its last; a lane beyond is further out. PASS: he gets through, or
## round. BACK and SIDE: he is stopped at a shield and thrown on his back or his face; the number is the rank that stops
## him. A lane holds one man on the ground in one depth, so that nobody falls on another.
const RUNNERS: Array[Array] = [
	[[1, "BACK", 0], [2, "PASS"], [3, "PASS"], [4, "BACK", 2]],
	[[0, "BACK", 2], [2, "BACK", 2], [3, "BACK", 0], [4.1, "SIDE", 0]],
	[[-0.9, "PASS"], [0, "BACK", 0], [5.2, "PASS"], [6.7, "PASS"]],
]
const DOWN: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 2)]  ## of the formation: the rank and file that go down

var __roads: Dictionary[FootMan, Road] = {}
var __runners: Array[FootMan] = []
var __block: Array[FootMan] = []
var __hits: Dictionary[FootMan, Array] = {}  ## a man of the formation -> [frame, thrown down] of what he takes, in order
var __s := 1.0       ## the side of the men who charge: 1 goes to -Z
var __met: Dictionary[FootMan, int] = {}     ## a runner -> the frame he is stopped


func _init(men: Array[FootMan]) -> void:
	var steps: Dictionary[String, Road.Steps] = {}
	for clip in WALKS:
		steps[clip] = Road.read(men[0].fig, men[0].anim, clip)
	for man in men:
		var road := Road.new()
		road.anim = man.anim
		road.fig = man.fig
		road.steps = steps
		road.phase = Map3DLocomotionPolicy.policy("infantry").phase
		__roads[man] = road
		if man.blow == "CHARGE":
			__runners.append(man)
			__s = man.side
		else:
			__block.append(man)


## Every man's road, from the first frame to the last.
func run() -> void:
	for man in __runners:
		__charge(man)
	for man in __block:
		__advance(man)
	__regroup(__close_up())
	var last := 0
	for road: Road in __roads.values():
		last = maxi(last, road.now())
	for man: FootMan in __roads:
		__roads[man].hold(last + 30)
		__roads[man].settle()
		man.road = __roads[man]
	__count()


## A lane across the front, and a depth behind the first shields, in the stage's metres.
func __lane(lane: float) -> float: return __s * (lane - 2.0) * FILES


func __rank_z(rank: float) -> float: return -__s * rank * RANKS


## Down the field to the shields, and what becomes of him there.
func __charge(man: FootMan) -> void:
	var road := __roads[man]
	var plan: Array = RUNNERS[man.rank][man.file]
	var way := Vector2(0.0, -__s)
	var unrest := Map3DMarchLag.unit("foot|%d|%d" % [man.rank, man.file])
	road.at = Vector2(__s * (man.file - 1.5) * OPEN.x, __s * (REACH + RUN + MARCHED + man.rank * OPEN.y))
	road.yaw = 0.0 if __s > 0.0 else 180.0
	road.stand("STANDBY", 14 + int(10.0 * unrest), 0, 40.0 * unrest)
	# he strikes, or is stopped, from the frame his step comes round on, and breaks into his run so many strides before it
	var thrown: bool = plan[1] != "PASS"
	var lane := __lane(plan[0])
	var pace := road.steps["CHARGE"].pace.length()
	var to := Vector2(lane, (__rank_z(plan[2]) if thrown else 0.0) + __s * REACH) - way * MET * pace
	var turns := road.meet("MARCH", "CHARGE")
	var stride := road.steps["CHARGE"].frames
	var run := absf(road.at.y - to.y) - MARCHED - (unrest - 0.5) * 1.2
	run = (roundf((run / pace + turns.y) / stride) * stride - turns.y) * pace
	road.go("MARCH", Vector2(road.at.x, to.y + __s * run), turns.x, Vector3(0.1, 1.0, 1.6), 8)
	road.go("CHARGE", to, 0.0, Vector3(0.6, 1.0, 1.0), 5, true)
	if thrown:
		__met[man] = road.now() + MET
		for foe in __block:
			if foe.rank == int(plan[2]) and absf(__place(foe).x - lane) < WIDE:
				__takes(foe, road.now(), Vector2i(foe.rank, foe.file) in DOWN)
		var tempo := 0.9 + 0.2 * unrest
		if plan[1] == "SIDE":
			road.once("CHARGE_FALL_SIDE", tempo, 0, MET, 40.0)
		else:
			road.once("CHARGE_FALL_BACK", tempo, 0, MET, 24.0 * (unrest - 0.5))
		return
	for blow in 2 if absf(float(plan[0]) - 2.0) < 2.5 else 0:
		var from := road.now()
		for i in road.frames("CHARGE_STRIKE"):
			road.put(["CHARGE_STRIKE", float(i), 0], i == 0)
			road.at += road.turned(road.steps["CHARGE"].pace)
		__shakes(lane, blow, from)
	road.go("CHARGE", Vector2(lane, __rank_z(2.0) - __s * 1.2), -1.0, Vector3(1.0, 1.0, 1.0), 0, true)


## A runner who goes by shakes the men at his sides, rank after rank.
func __shakes(lane: float, first: int, from: int) -> void:
	for foe in __block:
		var off := absf(__place(foe).x - lane)
		if off < WIDE and foe.rank == first * 2 or off < WIDE and first == 0 and foe.rank == 1:
			__takes(foe, from + foe.rank * 9 - first * 21, false)


func __takes(foe: FootMan, f: int, thrown: bool) -> void:
	if not __hits.has(foe):
		__hits[foe] = []
	__hits[foe].append([f, thrown])


## Where a man of the formation stands when it halts.
func __place(man: FootMan) -> Vector2:
	return Vector2(-__s * (man.file - 1.5) * FILES, __rank_z(man.rank))


## Up the field, all in one step at the halt, and what he takes there.
func __advance(man: FootMan) -> void:
	var road := __roads[man]
	var hold := HOLDS[man.loop]
	var own := road.steps[man.loop].pace
	road.yaw = (180.0 if __s > 0.0 else 0.0) + man.turn
	var goes := road.turned(own)
	var quick := 0.042 / own.length()
	road.at = __place(man) - goes.normalized() * 0.042 * (HALT - Road.EASE / 2.0)
	road.go(man.loop, __place(man), __stance(road, man.loop), Vector3(quick, quick, 0.1), 0)
	road.stand(hold, maxi(HALT + 2 - road.now(), 1), 4)
	var taken: Array = __hits.get(man, [])
	taken.sort_custom(func(a: Array, b: Array) -> bool: return a[1] and not b[1] or a[1] == b[1] and a[0] < b[0])
	for hit: Array in taken:
		if hit[0] < road.now() - 2:
			continue
		road.stand(hold, maxi(hit[0] - road.now(), 0), 5)
		if hit[1]:
			road.once("LOW_FALL_BACK", 1.05, 4)
			road.hold(road.now() + 14)
			road.once("BRACE_RISE_BACK", 1.0, 0)
			break
		road.once(hold + "_STRUCK", 1.0, 3)
	road.stand(hold, 1, 14)


## The frame of a walk whose legs are its hold's: he stops on it without moving a foot.
func __stance(road: Road, walk: String) -> float:
	var skeleton := Map3DLocomotionPolicy.skeleton(road.anim)
	var fig := __block[0].fig
	Map3DAnimator.pose(road.anim, Map3DAnimator.clip_named(road.anim, HOLDS[walk]), 0.0)
	var feet := [Road.toe(fig, skeleton, 0), Road.toe(fig, skeleton, 1)]
	var best := INF
	var out := 0.0
	for f in road.steps[walk].frames:
		Map3DAnimator.pose(road.anim, Map3DAnimator.clip_named(road.anim, walk), f / Road.FPS)
		var off: float = feet[0].distance_to(Road.toe(fig, skeleton, 0)) + feet[1].distance_to(Road.toe(fig, skeleton, 1))
		if off < best:
			best = off
			out = f
	return out


## The formation goes on, over whoever lies between its files, and stands again as it was: its last rank looks to the foe
## already, the middle of it turns about. Returns the frame it sets off on.
func __close_up() -> int:
	var off := 0
	for man in __block:
		off = maxi(off, __roads[man].now())
	off += 6
	var n := 0
	for man in __block:
		var road := __roads[man]
		var hold := HOLDS[man.loop]
		road.stand(hold, maxi(off - road.now(), 1), 14)
		var steps := road.steps[man.loop]
		var far := ON * road.steps["LOW_WALK"].pace.length() * road.steps["LOW_WALK"].frames
		var strides := roundf(far / (steps.pace.length() * steps.frames))
		var to := road.at + road.turned(steps.pace).normalized() * strides * steps.pace.length() * steps.frames
		var quick := 0.046 / steps.pace.length()
		road.go(man.loop, to, __stance(road, man.loop), Vector3(0.1, quick, 0.1), 3)
		n = maxi(n, road.now())
	for man in __block:
		var road := __roads[man]
		road.stand(HOLDS[man.loop], n + 4 - road.now() + 5 * man.file, 3)
		if man.loop == "ROOF_WALK":
			road.pivot(road.yaw + 180.0)
			road.stand("ROOF_HOLD", 20, 12)
	return off


## The runners in their ranks and files again beyond the formation, looking at it: who got through has the far places, who
## was down gets up when it is by and walks to a near one.
func __regroup(off: int) -> void:
	var slots: Array[Vector2] = []
	for rank in 3:
		for file in 4:
			slots.append(Vector2(__s * (file - 1.5) * OPEN.x, __rank_z(0.0) - __s * (NEW_FRONT + rank * OPEN.y)))
	var order := __runners.duplicate()
	order.sort_custom(func(a: FootMan, b: FootMan) -> bool: return __s * __roads[a].at.y < __s * __roads[b].at.y)
	var homes: Array[Vector2] = []
	homes.resize(order.size())
	for rank in 3:
		var row := range(rank * 4, rank * 4 + 4)
		row.sort_custom(func(a: int, b: int) -> bool: return __s * __roads[order[a]].at.x < __s * __roads[order[b]].at.x)
		for file in 4:
			homes[row[file]] = slots[(2 - rank) * 4 + file]
	for i in order.size():
		__home(order[i], __roads[order[i]], homes[i], off)


func __home(man: FootMan, road: Road, slot: Vector2, off: int) -> void:
	var front := 180.0 if __s > 0.0 else 0.0
	var stop := road.phase * road.steps["MARCH"].frames
	if not __met.has(man):
		var turns := road.meet("CHARGE", "MARCH")
		var far := road.at.distance_to(slot)
		if far > 2.4:
			road.go("CHARGE", road.at.lerp(slot, 1.0 - 1.9 / far), turns.x, Vector3(1.0, 1.0, 0.5), 0)
		road.go("MARCH", slot, stop, Vector3(1.4, 1.0, 0.4), 5)
	else:
		# the last rank is by him when it has gone on as far as he lies before it, and a little more
		var deep := __s * road.at.y + 1.6 + 2.0 * RANKS
		var up := off + int(maxf(deep, 0.0) / 0.046) + int(30.0 * Map3DMarchLag.unit("foot up|%d|%d" % [man.rank, man.file]))
		road.hold(maxi(up, road.now() + 10))
		road.once("STANDBY_RISE_SIDE" if road.shown[-1][0] == "CHARGE_FALL_SIDE" else "STANDBY_RISE_BACK", 0.95 + 0.15 * Map3DMarchLag.unit("foot rise|%d|%d" % [man.rank, man.file]), 0)
		var want := rad_to_deg((slot - road.at).angle_to(Vector2(0.0, -1.0)))
		if road.at.distance_to(slot) > 0.5 and absf(wrapf(want - road.yaw, -180.0, 180.0)) > Road.PIVOT_FROM:
			road.pivot(want)
		road.go("MARCH", slot, stop, Vector3(0.1, 1.0, 0.4), 8)
	road.pivot(front)
	road.stand("STANDBY", 20, 14)


## Says who went down, and how near men came to each other: on their feet, and to one on the ground.
func __count() -> void:
	var men := __roads.keys()
	var lies := func(road: Road, f: int) -> bool: return String(road.shown[f][0]).contains("_FALL_") and f - road.begins[f] > 24
	var worst: Dictionary[String, int] = {}
	for f in __roads[men[0]].now():
		for i in men.size():
			for j in range(i + 1, men.size()):
				var a := __roads[men[i]]
				var b := __roads[men[j]]
				var key := ""
				var a_lies: bool = lies.call(a, f)
				var b_lies: bool = lies.call(b, f)
				if not a_lies and not b_lies and a.track[f].distance_to(b.track[f]) < 0.5:
					key = "%s in %s" % [__name(men[i]), __name(men[j])]
				elif a_lies != b_lies:
					var down := a if a_lies else b
					var foot := (b if a_lies else a).track[f]
					var back := Vector2(0.0, 1.0).rotated(-deg_to_rad(down.looks[f]))
					var seat := down.track[f] + back * 0.45
					if Geometry2D.get_closest_point_to_segment(foot, seat, seat + back * 0.8).distance_to(foot) < 0.36:
						key = "%s over %s" % [__name(men[j] if a_lies else men[i]), __name(men[i] if a_lies else men[j])]
				if key != "":
					worst[key] = int(worst.get(key, 0)) + 1
	for man: FootMan in __runners:
		var road := __roads[man]
		print("%s ends at %.2f, %.2f looking %.0f" % [__name(man), road.at.x, road.at.y, road.yaw])
	print("%d frames; thrown down: %d runners of %d, %d of the formation; too near, frames: %s" % [__roads[men[0]].now(), __met.size(), __runners.size(),
			DOWN.size(), worst])


func __name(man: FootMan) -> String:
	return "%s%d%d" % ["runner " if man in __runners else "closed ", man.rank, man.file]
