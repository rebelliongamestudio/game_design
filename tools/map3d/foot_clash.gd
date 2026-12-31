extends RefCounted
## A charge that runs into the closed formation and through it, and back, for the stage in foot_review.gd. The closed men
## stop in their stance before the runners are on them and go on when these are through; the runners turn about behind
## them and form up at once; then each side goes for the other again, the other way, and both stand where they began. The
## numbers here are the stage's, not the game's.
##
## Each man's road is made once, before the first frame (foot_road.gd): nobody is ever pushed over the ground.

const Road := preload("res://tools/map3d/foot_road.gd")
const FootMan := preload("res://tools/map3d/foot_man.gd")
const MET := 9             ## frames into a clip a man meets the other (passing.py, MET)
const REACH := 0.95        ## metres between two men, along the road, when a runner strikes or is stopped
const ROOM := Vector2(1.0, 0.95)  ## metres between two files and two ranks of the closed formation: a runner just gets through
const OPEN := Vector2(1.0, 1.1)   ## the same of the men who charge
const RUN := 5.3           ## metres of the run, two strides
const MARCHED: Array[float] = [1.8, 0.9]  ## metres they march before it, in the first charge and in the second
const ON := 4.7            ## metres the closed formation goes to the first clash, and on from it
const BACK := 1.6          ## metres it goes to the second; from there it goes home
const SPEED := 0.06       ## metres a frame it goes
const AFTER := 9           ## frames between two runners in one lane
const HASTE := 0.32         ## the share of its own time a turn on the spot takes a man in a hurry
const RISES := 1.7         ## how fast a man is up again
const LEANS := 50.0        ## degrees up to which a man sets off at the run and bends his way, rather than turn first
const SHAKEN := 24         ## frames from the first blow in which a man of the formation takes one: then it is to go on
const THROWN := 0.75       ## metres a man of it is thrown out of its side
const WIDE := 0.75         ## metres to the side a runner strikes or shakes a man at
const LOWEST := 0.02       ## metres the ball of a foot that is down is over the ground (its bone)
const WALKS: Array[String] = ["CHARGE", "MARCH", "LOW_WALK", "LOW_WALK_L", "LOW_WALK_R", "LOW_WALK_BACK", "LOW_WALK_BACK_L", "LOW_WALK_BACK_R",
	"ROOF_WALK", "ROOF_LEFT", "ROOF_RIGHT"]
const HOLDS: Dictionary[String, String] = {"LOW_WALK": "LOW_HOLD", "LOW_WALK_L": "LOW_HOLD_L", "LOW_WALK_R": "LOW_HOLD_R",
	"LOW_WALK_BACK": "LOW_HOLD", "LOW_WALK_BACK_L": "LOW_HOLD_L", "LOW_WALK_BACK_R": "LOW_HOLD_R", "ROOF_WALK": "ROOF_HOLD",
	"ROOF_LEFT": "ROOF_HOLD_LEFT", "ROOF_RIGHT": "ROOF_HOLD_RIGHT"}
## What a man walks in when the formation goes the other way: only its middle turns about, for its last rank looks there
## already.
const OTHER_WAY: Dictionary[String, String] = {"LOW_WALK": "LOW_WALK_BACK", "LOW_WALK_L": "LOW_WALK_BACK_L", "LOW_WALK_R": "LOW_WALK_BACK_R",
	"LOW_WALK_BACK": "LOW_WALK", "LOW_WALK_BACK_L": "LOW_WALK_L", "LOW_WALK_BACK_R": "LOW_WALK_R", "ROOF_WALK": "ROOF_WALK",
	"ROOF_LEFT": "ROOF_RIGHT", "ROOF_RIGHT": "ROOF_LEFT"}
## The gap between two files each man runs for, by his rank and file, and how many are before him in it: 1 to 3, as he
## sees them. All go through the formation, none round it.
const LANES: Array[Array] = [
	[Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(3, 1)],
	[Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2), Vector2i(3, 2)],
	[Vector2i(1, 2), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)],
]
## The runners who do not get through, for the first charge and the second: rank and file -> [the fall, the rank that
## stops him]. Each is the last of his lane, so that nobody runs over him.
const STOPPED: Array[Dictionary] = [
	{Vector2i(2, 1): ["CHARGE_FALL_BACK", 2], Vector2i(2, 3): ["CHARGE_FALL_SIDE", 1]},
	{Vector2i(2, 2): ["CHARGE_FALL_BACK", 1], Vector2i(2, 1): ["CHARGE_FALL_SIDE", 2]},
]
## The men of the formation who are thrown down, out of its side. The number is what they are turned by.
const FELLED: Array[Dictionary] = [{Vector2i(0, 0): -90.0}, {}]


## What a man of either side is in the charge that is being made.
class Part:
	var place := Vector2i.ZERO   ## his rank and file, from the front as his side goes now
	var loop := ""               ## what a man of the formation walks in
	var hits: Array[Array] = []  ## [frame, thrown down] of what he takes
	var through := 0             ## the frame a runner is through
	var fell := ""               ## the fall he lies in


var __roads: Dictionary[FootMan, Road] = {}
var __parts: Dictionary[FootMan, Part] = {}
var __runners: Array[FootMan] = []
var __block: Array[FootMan] = []
var __s := 1.0       ## the way the men who charge go now: 1 to -Z
var __c := 0.0       ## where the first rank of the formation stands at the clash
var __stopped := 0
var __fell := 0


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
		var part := Part.new()
		part.place = Vector2i(man.rank, man.file)
		part.loop = man.loop
		__parts[man] = part
		if man.blow == "CHARGE":
			__runners.append(man)
			__s = man.side
		else:
			__block.append(man)


## Every man's road, from the first frame to the last.
func run() -> void:
	for man in __runners:
		var road := __roads[man]
		road.at = __slot(__parts[man].place, 0)
		road.yaw = __front()
		road.stand("STANDBY", 10 + int(8.0 * __unrest(man)), 0, 40.0 * __unrest(man))
	for man in __block:
		var road := __roads[man]
		road.at = __stand_of(man) - Vector2(0.0, __s * ON)
		road.yaw = __front() + 180.0 + man.turn
		road.stand(HOLDS[man.loop], 4, 0, 40.0 * __unrest(man))
	__clash(0)
	var c := __c + __s * ON
	__go_on(c)
	# the other way: the last rank is the first, the men on the right are those on the left
	__s = -__s
	__c = c + __s * (2.0 * ROOM.y + BACK)
	for man in __block:
		__turned(man)
	__form_up(1)
	__clash(1)
	c = __s * (ON + 2.0 * ROOM.y)
	__go_on(c)
	__s = -__s
	__c = 0.0
	for man in __block:
		__turned(man)
	__form_up(0)
	var last := 0
	for road: Road in __roads.values():
		last = maxi(last, road.now())
	for man: FootMan in __roads:
		__roads[man].hold(last + 45)
		__roads[man].settle()
		man.road = __roads[man]
	__count()


## The frames each man has come to: the runners, then the formation, by rank and file.
func __ready() -> Array:
	return (__runners + __block).map(func(man: FootMan) -> int: return __roads[man].now())


func __unrest(man: FootMan) -> float: return Map3DMarchLag.unit("foot|%d|%d" % [man.rank, man.file])


## The way the men who charge look, degrees.
func __front() -> float: return 0.0 if __s > 0.0 else 180.0


## The place of a rank and file of those who charge, before the first charge or the second.
func __slot(place: Vector2i, charge: int) -> Vector2:
	return Vector2(__s * (place.y - 1.5) * OPEN.x, __c + __s * (REACH + RUN + MARCHED[charge] + place.x * OPEN.y))


## Where a man of the formation stands at the clash.
func __stand_of(man: FootMan) -> Vector2:
	var place := __parts[man].place
	return Vector2(-__s * (place.y - 1.5) * ROOM.x, __c - __s * place.x * ROOM.y)


## The two sides meet: the runners set off so that they come through one after another, the formation so that it stands.
func __clash(charge: int) -> void:
	var takes: Dictionary[FootMan, int] = {}
	var first := 0
	for man in __runners:
		takes[man] = __long(__roads[man], __run_in.bind(man, charge))
		first = maxi(first, __roads[man].now() + takes[man] - __turn_of(man, charge))
	for man in __block:
		takes[man] = __long(__roads[man], __walk_to.bind(man, __stand_of(man)))
		first = maxi(first, __roads[man].now() + takes[man])
	print("clash %d: the first is before the shields on frame %d; ready %s" % [charge + 1, first, __ready()])
	for man in __runners:
		__roads[man].hold(first + __turn_of(man, charge) - takes[man])
		__run_in(man, charge)
		__meets(man, charge)
	for man in __block:
		__roads[man].hold(first - takes[man] + int(4.0 * __unrest(man)) - 4)
		__walk_to(man, __stand_of(man))
		__suffers(man, first + SHAKEN)


## The frames that `act` would take a man, of whom nothing is changed.
func __long(road: Road, act: Callable) -> int:
	var was := road.mark()
	act.call()
	var out: int = road.now() - was[0]
	road.back(was)
	return out


## The rank a runner strikes at or is stopped by.
func __rank_of(man: FootMan, charge: int) -> int:
	var place := __parts[man].place
	return STOPPED[charge][place][1] if STOPPED[charge].has(place) else (LANES[place.x][place.y] as Vector2i).y % 3


## The frames after the first of them that he is before the man he meets.
func __turn_of(man: FootMan, charge: int) -> int:
	var place := __parts[man].place
	return (LANES[place.x][place.y] as Vector2i).y * AFTER + int(__rank_of(man, charge) * ROOM.y / __roads[man].steps["CHARGE"].pace.length())


func __lane_of(man: FootMan) -> float:
	var place := __parts[man].place
	return __s * ((LANES[place.x][place.y] as Vector2i).x - 2.0) * ROOM.x


## Up to the men he meets: he comes there on the frame his stride begins, and breaks into his run whole strides before.
func __run_in(man: FootMan, charge: int) -> void:
	var road := __roads[man]
	var pace := road.steps["CHARGE"].pace.length()
	var stride := road.steps["CHARGE"].frames
	var to := Vector2(__lane_of(man), __c + __s * (REACH + MET * pace - __rank_of(man, charge) * ROOM.y))
	var turns := road.meet("MARCH", "CHARGE")
	var far := absf(road.at.y - to.y)
	var strides := roundf(((far - MARCHED[charge]) / pace + turns.y) / stride)
	while (strides * stride - turns.y) * pace > far - 0.4:
		strides -= 1.0
	road.go("MARCH", Vector2(road.at.x, to.y + __s * (strides * stride - turns.y) * pace), turns.x, Vector3(0.1, 1.2, 1.8), 8)
	road.go("CHARGE", to, 0.0, Vector3(0.6, 1.0, 1.0), 5, true)


## Through them with a blow, or down before their shields.
func __meets(man: FootMan, charge: int) -> void:
	var road := __roads[man]
	var part := __parts[man]
	var rank := __rank_of(man, charge)
	var lane := __lane_of(man)
	part.fell = STOPPED[charge][part.place][0] if STOPPED[charge].has(part.place) else ""
	for foe in __block:
		var place := __parts[foe].place
		if place.x == rank and absf(__stand_of(foe).x - lane) < WIDE:
			__parts[foe].hits.append([road.now(), FELLED[charge].has(place)])
	if part.fell != "":
		__stopped += 1
		road.once(part.fell, 1.0 + 0.2 * __unrest(man), 0, MET, 12.0 if part.fell.ends_with("SIDE") else 16.0 * (__unrest(man) - 0.5))
		return
	for i in road.frames("CHARGE_STRIKE"):
		road.put(["CHARGE_STRIKE", float(i), 0], i == 0)
		road.at += road.turned(road.steps["CHARGE"].pace)
	var out := __c - __s * (2.0 * ROOM.y + 0.6)
	if __s * (road.at.y - out) > 0.2:
		road.go("CHARGE", Vector2(lane, out), -1.0, Vector3(1.0, 1.0, 1.0), 0, true)
	part.through = road.now()


## A man of the formation goes to `to` in his walk and stands.
func __walk_to(man: FootMan, to: Vector2) -> void:
	var road := __roads[man]
	var loop := __parts[man].loop
	var quick := SPEED / road.steps[loop].pace.length()
	road.go(loop, to, __stance(road, loop), Vector3(0.1, quick, 0.1), 4)
	road.stand(HOLDS[loop], 2, 8)


## What he takes as he stands, up to the frame `until`.
func __suffers(man: FootMan, until: int) -> void:
	var road := __roads[man]
	var part := __parts[man]
	var hold := HOLDS[part.loop]
	part.fell = ""
	part.hits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for hit in part.hits:
		if hit[0] < road.now() - 2 or hit[0] > until:
			continue
		road.hold(hit[0])
		if hit[1]:
			__fell += 1
			part.fell = "LOW_FALL_BACK"
			road.once(part.fell, 1.15, 4, 0, FELLED[0].get(part.place, 0.0), Vector2(signf(road.at.x) * THROWN, 0.0))
			break
		road.once(hold + "_STRUCK", 1.0, 3)
		road.stand(hold, 1, 6)
	part.hits.clear()


## The frame of a walk whose legs are its hold's: he stops on it without moving a foot.
func __stance(road: Road, walk: String) -> float:
	var skeleton := Map3DLocomotionPolicy.skeleton(road.anim)
	Map3DAnimator.pose(road.anim, Map3DAnimator.clip_named(road.anim, HOLDS[walk]), 0.0)
	var feet := [Road.toe(road.fig, skeleton, 0), Road.toe(road.fig, skeleton, 1)]
	var best := INF
	var out := 0.0
	for f in road.steps[walk].frames:
		Map3DAnimator.pose(road.anim, Map3DAnimator.clip_named(road.anim, walk), f / Road.FPS)
		var off: float = feet[0].distance_to(Road.toe(road.fig, skeleton, 0)) + feet[1].distance_to(Road.toe(road.fig, skeleton, 1))
		if off < best:
			best = off
			out = f
	return out


## The formation goes on till its first rank is at `c`, over whoever lies between its files, as soon as the runners are
## through; who was thrown out of it runs after it.
func __go_on(c: float) -> void:
	var off := 0
	for man in __runners:
		off = maxi(off, __parts[man].through if __parts[man].fell == "" else 0)
	for man in __block:
		off = maxi(off, __roads[man].now() if __parts[man].fell == "" else 0)
	for man in __block:
		var road := __roads[man]
		var part := __parts[man]
		var to := Vector2(__stand_of(man).x, c - __s * part.place.x * ROOM.y)
		if part.fell == "":
			road.hold(off + int(6.0 * __unrest(man)))
			__walk_to(man, to)
			continue
		var looks := __front() + 180.0 + man.turn
		road.hold(road.now() + 4)
		road.once("BRACE_RISE_BACK", RISES, 0)
		__hurry(road, Vector2(signf(to.x) * (absf(to.x) + 1.0), to.y - __s * 0.2))
		__hurry(road, to)
		road.pivot(looks, HASTE)
		road.stand(HOLDS[part.loop], 16, 14)
	# he who lies is up when the last rank is by him
	for man in __runners:
		var part := __parts[man]
		if part.fell != "":
			part.through = off + Road.EASE + int((__s * (__roads[man].at.y - __c) + 0.6 + 2.0 * ROOM.y) / SPEED)


## A man of the formation when it is to go the other way.
func __turned(man: FootMan) -> void:
	var road := __roads[man]
	var part := __parts[man]
	part.place = Vector2i(2 - part.place.x, 3 - part.place.y)
	part.loop = OTHER_WAY[part.loop]
	if part.loop == "ROOF_WALK":
		road.pivot(road.yaw + 180.0, HASTE)
		road.stand("ROOF_HOLD", 16, 14)
	man.turn = wrapf(man.turn + 180.0, -180.0, 180.0) if part.loop != "ROOF_WALK" else man.turn


## The runners in their ranks and files again, looking the other way: the first who came through run on to the last rank,
## who was down comes to the first.
func __form_up(charge: int) -> void:
	var order := __runners.duplicate()
	order.sort_custom(func(a: FootMan, b: FootMan) -> bool: return __parts[a].through < __parts[b].through)
	for i in 3:
		var row := order.slice(i * 4, i * 4 + 4)
		row.sort_custom(func(a: FootMan, b: FootMan) -> bool: return __s * __roads[a].at.x < __s * __roads[b].at.x)
		for file in 4:
			__parts[row[file]].place = Vector2i(2 - i, file)
	for man in __runners:
		var road := __roads[man]
		var part := __parts[man]
		if part.fell != "":
			road.hold(maxi(part.through, road.now() + 4))
			road.once("STANDBY_RISE_SIDE" if part.fell.ends_with("SIDE") else "STANDBY_RISE_BACK", RISES, 0)
		__hurry(road, __slot(part.place, charge))
		road.pivot(__front(), HASTE)
		road.stand("STANDBY", 16, 14)


## To `to` at the run, the last of it at a quick walk; he turns to it first if he looks elsewhere.
func __hurry(road: Road, to: Vector2) -> void:
	var far := road.at.distance_to(to)
	var want := rad_to_deg((to - road.at).angle_to(Vector2(0.0, -1.0)))
	var runs: bool = road.shown[-1][0] in ["CHARGE", "CHARGE_STRIKE"]
	if not runs and far > 0.4 and absf(wrapf(want - road.yaw, -180.0, 180.0)) > (LEANS if far > 2.4 else Road.PIVOT_FROM):
		road.pivot(want, HASTE)
	if far > 2.4:
		road.go("CHARGE", road.at.lerp(to, 1.0 - 1.4 / far), road.meet("CHARGE", "MARCH").x, Vector3(1.0 if runs else 0.4, 1.0, 0.6), 0 if runs else 6)
	road.go("MARCH", to, road.phase * road.steps["MARCH"].frames, Vector3(1.7 if far > 2.4 else 0.2, 1.6, 0.5), 5)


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
	print("%d frames, all stand on %d; thrown down in the two: %d of the %d runners, %d of the formation; too near, frames: %s" % [__roads[men[0]].now(), __roads[men[0]].now() - 45, __stopped, __runners.size(),
			__fell, worst])


func __name(man: FootMan) -> String:
	return "%s%d%d" % ["runner " if man in __runners else "closed ", man.rank, man.file]
