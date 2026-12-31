extends RefCounted
## A charge that runs into the closed formation, for the stage in foot_review.gd: frame by frame, who is thrown down,
## who gets through and who is only shaken. Most of the men who charge go down at the shields; of the formation most
## take the shock and close up again, and a few go down. The numbers here are the stage's, not the game's.

const FootMan := preload("res://tools/map3d/foot_man.gd")
const LAST := 900
const MET := 9             ## frames into its clip a man meets the other (passing.py, MET)
const REACH := 0.95        ## metres between two men, along the road, when a runner is stopped at a shield
const DRIFT := 0.045       ## metres a frame a runner gives way to the side
const WIDE := 0.95         ## metres to the side a runner still shakes a man at
const SHOVE := 0.34        ## metres a man of the formation is driven back by a runner he stops
const ROUND := 1.0        ## metres to the side a man keeps from one on the ground
const ROOM := 0.8          ## metres between two men on their feet, who give way to each other
const GIVE := 0.035        ## metres a frame they do
const ON := 3.2            ## metres a runner who got through goes on past the formation before he slows
const SLOWS := 26          ## frames he walks before he turns
const WHEEL := 44          ## frames a man takes to turn about, walking
const ABOUT_AT := 2.8      ## metres the formation goes on past the last man on the ground before it halts
const ABOUT := 22          ## frames a man of the formation takes to turn about where he stands
## What becomes of each man who charges, by rank and file: [the lane he takes, what he does]. Lane 0 is outside the
## formation's first file as he sees it, 4 outside its last; a lane beyond is further out. PASS: he gets through, or
## round. BACK and SIDE: he is stopped at a shield and thrown on his back or his face; the number is the rank that stops
## him. A lane holds one man on the ground in one depth, so that nobody falls on another.
const RUNNERS: Array[Array] = [
	[[1, "BACK", 0], [2, "PASS"], [3, "PASS"], [4, "BACK", 2]],
	[[0, "BACK", 2], [2, "BACK", 2], [3, "BACK", 0], [4, "SIDE", 0]],
	[[-0.9, "PASS"], [0, "BACK", 0], [5.2, "PASS"], [6.3, "PASS"]],
]
const DOWN: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 2)]  ## of the formation: the rank and file that go down

var __runners: Array[FootMan] = []
var __block: Array[FootMan] = []
var __plan: Dictionary[FootMan, Array] = {}  ## runner -> [where he goes across, what becomes of him]
var __met: Dictionary[String, bool] = {}     ## the pairs that have met
var __halt: Dictionary[FootMan, int] = {}    ## a man thrown down -> the frame he stops
var __rise: Dictionary[FootMan, int] = {}    ## and the frame he begins to get up
var __shoved: Dictionary[FootMan, int] = {}  ## a man of the formation -> the frame he was last run into
var __wheels: Dictionary[FootMan, int] = {}  ## a runner -> the frame he begins to turn about
var __about := -1                            ## the frame the formation halts and turns about


func _init(men: Array[FootMan]) -> void:
	for man in men:
		(__runners if man.blow == "CHARGE" else __block).append(man)
	var files := PackedFloat32Array()
	for man in __block:
		if man.rank == 0:
			files.append(man.x)
	files.sort()
	var room := files[1] - files[0]
	for man in __runners:
		var file := man.file if man.side > 0.0 else 3 - man.file
		var plan: Array = RUNNERS[man.rank][file]
		man.tempo = 0.88 + 0.24 * Map3DMarchLag.unit("foot tempo|%f|%f" % [man.x, man.z])
		__plan[man] = [files[0] + (float(plan[0]) - 0.5) * room, plan[1], plan[2] if plan.size() > 2 else -1]


## Every man's road, worked out from the first frame to the last.
func run() -> void:
	var men: Array[FootMan] = []
	men.append_array(__runners)
	men.append_array(__block)
	var roads: Dictionary[FootMan, PackedVector2Array] = {}
	var spins: Dictionary[FootMan, PackedFloat32Array] = {}
	var steps: Dictionary[FootMan, PackedFloat32Array] = {}
	for man in men:
		var step := PackedFloat32Array()
		for f in LAST:
			step.append(man.gone(f + 1) - man.gone(f))
		steps[man] = step
		roads[man] = PackedVector2Array([Vector2(man.x, man.z)])
		spins[man] = PackedFloat32Array([0.0])
	for f in LAST:
		var now: Dictionary[FootMan, Vector2] = {}
		for man in men:
			now[man] = roads[man][f]
		for man in __runners:
			__runner_meets(man, f, now)
		__get_up(f, now)
		__turn_about(f, now)
		for man in men:
			var yaw := __yaw(man, f)
			roads[man].append(__next(man, f, steps[man][f], now, yaw))
			spins[man].append(yaw)
	__count(men, roads)
	for man in men:
		man.track = roads[man]
		man.spin = spins[man]


## Says how often two men on their feet are in one another, and one on his feet in one on the ground.
func __count(men: Array[FootMan], roads: Dictionary[FootMan, PackedVector2Array]) -> void:
	var up := 0
	var over := 0
	var worst: Dictionary[String, int] = {}
	for f in 430:
		for i in men.size():
			for j in range(i + 1, men.size()):
				var a := men[i]
				var b := men[j]
				var a_lies := __halt.has(a) and f > __halt[a] + 12 and f < int(__rise.get(a, LAST)) + 25
				var b_lies := __halt.has(b) and f > __halt[b] + 12 and f < int(__rise.get(b, LAST)) + 25
				var near := roads[a][f].distance_to(roads[b][f])
				if not a_lies and not b_lies and near < 0.45:
					up += 1
					var key := "%s%d%d-%s%d%d" % ["b" if a.side > 0.0 else "r", a.rank, a.file, "b" if b.side > 0.0 else "r", b.rank, b.file]
					worst[key] = int(worst.get(key, 0)) + 1
				elif a_lies != b_lies:
					var down := a if a_lies else b
					var foot := roads[b if a_lies else a][f]
					var seat := roads[down][f] + Vector2(0.0, 0.45 * down.side)
					if Geometry2D.get_closest_point_to_segment(foot, seat, seat + Vector2(0.0, 0.8 * down.side)).distance_to(foot) < 0.38:
						over += 1
						var key := "over %s%d%d" % ["b" if down.side > 0.0 else "r", down.rank, down.file]
						worst[key] = int(worst.get(key, 0)) + 1
	print("thrown down: %d of the runners, %d of the formation" % [__halt.keys().filter(func(m: FootMan) -> bool: return m in __runners).size(),
			__halt.keys().filter(func(m: FootMan) -> bool: return m in __block).size()])
	print("in one another, man-frames: %d on their feet, %d over a man on the ground; %s" % [up, over, worst])


## Where a man is on the frame after `f`, whose own step on it would be `step`.
func __next(man: FootMan, f: int, step: float, now: Dictionary[FootMan, Vector2], yaw: float) -> Vector2:
	var here := now[man]
	if __halt.has(man) and f >= __halt[man] and (man.up_at < 0 or f < man.up_at):
		if man in __block and man.file in [0, 3] and f - __halt[man] < 16:
			here.x += signf(man.x) * GIVE * 1.4  # a man at the end of his rank is thrown out of it
		return here
	if __wheels.has(man):
		if f >= __wheels[man] + WHEEL:
			return here
		var way := Vector2(0.0, -man.side).rotated(-deg_to_rad(yaw))
		here += way * FootMan.WALK * (0.3 if __halt.has(man) else 1.0)  # who was down turns where he stands
		return here + __apart(man, here, now)
	if man in __block:
		if __about >= 0 and f >= __about:
			return here
		if __shoved.has(man) and f - __shoved[man] < 6:
			step = -SHOVE / 6.0
		elif __shoved.has(man) and f - __shoved[man] < 60:
			step += SHOVE / 54.0
		here.x += __round(man, here, now)
		here += __apart(man, here, now)
	elif man.running(f) and step > 0.0:
		here.x = move_toward(here.x, __plan[man][0], DRIFT) + 0.4 * __apart(man, here, now).x
	return here - Vector2(0.0, man.side * step)


## How far a man on his feet gives way on a frame to those who are nearer to him than ROOM.
func __apart(man: FootMan, here: Vector2, now: Dictionary[FootMan, Vector2]) -> Vector2:
	var push := Vector2.ZERO
	for other: FootMan in now:
		if other == man or __halt.has(other) and other.up_at < 0:
			continue
		var off := here - now[other]
		if off.length() < ROOM:
			push += (off.normalized() if off.length() > 0.02 else Vector2.RIGHT * man.side) * (ROOM - off.length())
	return push.limit_length(GIVE)


## What a runner comes upon nine frames from now, which is when a clip begun now has its blow.
func __runner_meets(man: FootMan, f: int, now: Dictionary[FootMan, Vector2]) -> void:
	if not man.running(f) or __halt.has(man) or __wheels.has(man):
		return
	var stopped_by: int = __plan[man][2]
	for foe in __block:
		var pair := "%d %d" % [man.get_instance_id(), foe.get_instance_id()]
		if __met.has(pair) or __halt.has(foe) or absf(now[foe].x - float(__plan[man][0])) > WIDE:
			continue
		if man.side * (now[man].y - now[foe].y) - MET * (FootMan.RUN + foe.pace) > REACH:
			continue
		__met[pair] = true
		var stops := foe.rank == stopped_by
		if stops and not __halt.has(man):
			__down(man, f, "CHARGE_FALL_" + String(__plan[man][1]))
		elif not stops and f >= man.free:
			man.act(f, "CHARGE_STRIKE")
		if stops and Vector2i(foe.rank, foe.file) in DOWN:
			__down(foe, f, "LOW_FALL_BACK" if foe.rank == 0 else "ROOF_FALL_BACK")
		elif f >= foe.free:
			foe.act(f, foe.loop + "_STRUCK")
			if stops:
				__shoved[foe] = f + MET


func __down(man: FootMan, f: int, clip: String) -> void:
	man.act(f, clip)
	__halt[man] = f + MET


## A man on the ground gets up when nobody of the other side is before him or over him any more.
func __get_up(f: int, now: Dictionary[FootMan, Vector2]) -> void:
	for man: FootMan in __halt:
		if __rise.has(man) or f < man.free + 8 + int(50.0 * Map3DMarchLag.unit("foot up|%f|%f" % [man.x, man.z])):
			continue
		var others := __block if man in __runners else __runners
		if others.any(func(o: FootMan) -> bool: return not __halt.has(o) and o.side * (now[o].y - now[man].y) > -1.6):
			continue
		var fell: String = man.acts[-1][1]
		__rise[man] = f
		man.up_at = man.act(f, "BRACE_RISE_BACK" if fell.begins_with("LOW") else ("STANDBY_RISE_SIDE" if fell.ends_with("SIDE") else "STANDBY_RISE_BACK"))
		man.then.append([man.up_at, "MARCH"])
		if man in __runners:
			__wheels[man] = man.up_at


## A runner who got through slows and wheels about to face the foe again; the formation halts past the last man on the
## ground and turns about where it stands.
func __turn_about(f: int, now: Dictionary[FootMan, Vector2]) -> void:
	for man in __runners:
		if __wheels.has(man) or __halt.has(man) or not man.running(f):
			continue
		if __block.all(func(o: FootMan) -> bool: return __halt.has(o) or man.side * (now[o].y - now[man].y) > ON):
			man.up_at = f
			man.then.append([f, "MARCH"])
			__wheels[man] = f + SLOWS
	if __about < 0 and __halt.size() > 0 and __block.all(func(o: FootMan) -> bool: return __halt.has(o) or __runners.all(
			func(r: FootMan) -> bool: return not __halt.has(r) or o.side * (now[r].y - now[o].y) > ABOUT_AT)):
		__about = f
		for man in __block:
			if not __halt.has(man):
				man.then.append([f + ABOUT, "STANDBY" if man.rank == 1 else "BRACE"])
	for man: FootMan in __wheels:
		if f == __wheels[man] + WHEEL:
			man.then.append([f, "STANDBY"])


## How far a man of the formation steps aside on a frame for whoever lies in his way.
func __round(man: FootMan, here: Vector2, now: Dictionary[FootMan, Vector2]) -> float:
	var push := 0.0
	for other: FootMan in __halt:
		if other == man or (other.up_at >= 0 and other in __block):
			continue
		# a man on his back lies behind where he stood, along the road
		var along := man.side * (here.y - now[other].y)
		var from := -1.5 if other.side != man.side else -0.5
		if along > from - 0.4 and along < from + 3.2:
			var off := here.x - now[other].x
			if absf(off) < ROUND:
				push += signf(off if absf(off) > 0.02 else man.x) * (ROUND - absf(off))
	return clampf(push, -GIVE, GIVE) if push != 0.0 else move_toward(here.x, man.x, 0.008) - here.x


## How far a man is turned from his front on frame `f`, degrees: no two fall the same way.
func __yaw(man: FootMan, f: int) -> float:
	if __wheels.has(man) and f >= __wheels[man]:
		var way := 1.0 if man.x > 0.0 else -1.0
		return way * 180.0 * smoothstep(0.0, 1.0, float(f - __wheels[man]) / WHEEL)
	if man in __block and not __halt.has(man):
		return 180.0 * smoothstep(0.0, 1.0, float(f - __about) / ABOUT) if __about >= 0 and f > __about else 0.0
	if not __halt.has(man):
		return 0.0
	var share := smoothstep(2.0, 20.0, f - __halt[man])
	if __rise.has(man):
		share *= 1.0 - smoothstep(4.0, 40.0, f - __rise[man])
	return 34.0 * (Map3DMarchLag.unit("foot fall|%f|%f" % [man.x, man.z]) - 0.5) * share
