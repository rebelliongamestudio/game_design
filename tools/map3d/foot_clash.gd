extends RefCounted
## A charge that runs into the closed formation and through it, and back, for the stage in foot_review.gd. The closed men
## never stop: they press on through the runners, slower while these are among them, and each of them strikes as long as a
## foe is before him or beside him and is shaken when one runs into him. The runners cut at every stride of the way
## through, turn about behind them and form up at once; two of the first rank are stopped by a shield, fight on beside the
## formation and go down where they stand. Then each side goes for the other again, the other way, and both stand where
## they began. The numbers here are the stage's, not the game's.
##
## Each man's road is made once, before the first frame (foot_road.gd): nobody is ever pushed over the ground.

const Road := preload("res://tools/map3d/foot_road.gd")
const FootMan := preload("res://tools/map3d/foot_man.gd")
const MET := 9             ## frames into a clip a man meets the other (passing.py, MET)
const REACH := 0.95        ## metres between two men, along the road, when a runner strikes as he goes by
const SHIELDS := 0.85      ## the same when he runs shield to shield into the one before him
const ROOM := 1.0          ## metres between two files of the closed formation: a runner just gets through
const DEEP: Array[float] = [0.0, 0.95, 1.55]  ## metres its ranks stand behind the first; the last looks back and leans away, so it stands closer
const OPEN := Vector2(1.0, 1.1)   ## the same of the men who charge
const RUN := 5.3           ## metres of the run, two strides
const MARCHED: Array[float] = [1.8, 0.9]  ## metres they march before it, in the first charge and in the second
const ON := 6.2            ## metres the closed formation goes to the first clash, and on from it
const BACK := 1.6          ## metres it goes to the second; from there it goes home
const SPEED := 0.068       ## metres a frame it goes
const PRESS := 0.042       ## the same with the foe among them
const PRESSED := 62        ## frames for which it is slowed so
const AFTER := 12          ## frames between two runners in one lane
const HASTE := 0.32        ## the share of its own time a turn on the spot takes a man in a hurry
const RISES := 1.0         ## how fast a man gets up
const LEFT := 1.0          ## metres the last of the foe has gone on from a man on the ground before he gets up
const LEANS := 50.0        ## degrees up to which a man sets off at the run and bends his way, rather than turn first
const HELD := 4            ## frames of the hit-stop, as in the map's own blows (map3d_melee_hitstop_s)
const ASIDE: Array[float] = [0.32, 0.12]  ## and out to the side, he of the outer files and of the inner: the gaps come open
const NEAR := 2.1          ## metres within which a foe is struck at
const LOOKS := 110.0       ## degrees to either side of the way a man looks in which he strikes at one
const BRUSHES := 1.05      ## metres within which a runner who goes by shakes him
const LANDS := 1.5         ## metres to the nearest foe within which a blow is seen and heard to land
const TURNS := 60.0        ## degrees a runner who was stopped turns to the men who go by him
const RECOILS := Vector2(1.1, 0.15)  ## metres he is driven off the shield: out to the side, and back
const FIGHTS := 66         ## frames from the shock till he is cut down
const LIES := 70           ## frames from there for which he lies at the least
const FALLS := 0.8         ## how fast, to a man whom a horse throws
const SHOCK := 10          ## frames into a clip in which a closed man is run into (passing.py)
const LANDS_ON: Dictionary[String, float] = {"_CUT": 16.0, "_STAB": 12.0}  ## the same of the blows he gives
const TREADS := 0.03       ## metres over the ground under which the ball of a foot has come down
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
## The gap between two files each man runs for, by his rank and file: 1 to 3, as he sees them; the second number is how many
## go before him there. All go through the formation, none round it, and nobody overtakes the man before him.
const LANES: Dictionary[Vector2i, Vector2i] = {
	Vector2i(0, 1): Vector2i(1, 0), Vector2i(1, 0): Vector2i(1, 1), Vector2i(2, 0): Vector2i(1, 2),
	Vector2i(1, 1): Vector2i(2, 0), Vector2i(1, 2): Vector2i(2, 1), Vector2i(2, 1): Vector2i(2, 2), Vector2i(2, 2): Vector2i(2, 3),
	Vector2i(0, 2): Vector2i(3, 0), Vector2i(1, 3): Vector2i(3, 1), Vector2i(2, 3): Vector2i(3, 2),
}
const SLOW := 0.75  ## the slowest a man marches up, to his own pace
const NEXT := 4  ## frames the first through a gap is behind the first who runs into a shield
## The two of the first rank who are stopped by the shield before them, in the first charge and the second: [how he goes
## down in the end, the frames he is behind the other].
const STOPPED: Array[Dictionary] = [
	{Vector2i(0, 3): ["STANDBY_FALL_BACK", 0], Vector2i(0, 0): ["STANDBY_FALL_SIDE", 4]},
	{Vector2i(0, 0): ["STANDBY_FALL_BACK", 0], Vector2i(0, 3): ["STANDBY_FALL_BACK", 4]},
]


## What a man of either side is in the charge that is being made.
class Part:
	var place := Vector2i.ZERO   ## his rank and file, from the front as his side goes now
	var loop := ""               ## what a man of the formation walks in
	var through := 0             ## the frame a runner is through
	var fell := ""               ## the fall he lies in


var __roads: Dictionary[FootMan, Road] = {}
var __parts: Dictionary[FootMan, Part] = {}
var __runners: Array[FootMan] = []
var __block: Array[FootMan] = []
var __s := 1.0       ## the way the men who charge go now: 1 to -Z
var __c := 0.0       ## where the first rank of the formation stands at the clash
var __stopped := 0
var __met := 0       ## the frame on which the first rank of the formation is at __c
var __blows: Array[Array] = []  ## [who, the frame his blow lands on]
var events: Array[Array] = []  ## [frame, where (x, height, z in the stage's metres), burst, its size in figures, sound or ""]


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
	__clash(0, __c + __s * ON)
	# the other way: the last rank is the first, the men on the right are those on the left
	__s = -__s
	__c = -__s * ON + __s * (DEEP[2] + BACK)
	for man in __block:
		__turned(man)
	__form_up(1)
	__clash(1, __s * (ON + DEEP[2]))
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
	__land()
	__tread()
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
	return Vector2(-__s * (place.y - 1.5) * ROOM, __c - __s * DEEP[place.x])


## The two sides meet. The runners set off together and come through one after another; the formation goes on to `goal`, where
## its first rank stops.
func __clash(charge: int, goal: float) -> void:
	var takes: Dictionary[FootMan, int] = {}
	var ready := 0
	var first := 0
	for man in __runners:
		takes[man] = __long(__roads[man], __run_in.bind(man, charge, 1.2))
		ready = maxi(ready, __roads[man].now())
	for man in __runners:
		first = maxi(first, ready + 4 + takes[man] - __turn_of(man, charge))
	for man in __block:
		first = maxi(first, __roads[man].now() + 8 + __long(__roads[man], __walk_to.bind(man, __stand_of(man))) - MET)
	__met = first + MET
	print("clash %d: the first is on the shields on frame %d; ready %s" % [charge + 1, __met, __ready()])
	var off := 1 << 20
	for man in __runners:
		off = mini(off, first + __turn_of(man, charge) - takes[man])
	var shout := 1 << 20
	for man in __runners:
		# the first rank sets off as one; who is to come later marches slower, and behind it he waits for room before he goes
		__roads[man].hold(off - int(4.0 * __unrest(man)))
		var comes := first + __turn_of(man, charge)
		var pace := 1.2
		while pace > SLOW and __roads[man].now() + __long(__roads[man], __run_in.bind(man, charge, pace)) < comes:
			pace -= 0.03
		__roads[man].hold(comes - __long(__roads[man], __run_in.bind(man, charge, pace)))
		__run_in(man, charge, pace)
		shout = mini(shout, __roads[man].begins[-1])
		__meets(man, charge)
	events.append([shout, Vector3.ZERO, "", 0.0, "ROAR"])
	for man in __block:
		__presses(man)
		__walk_to(man, Vector2(__stand_of(man).x, goal - __s * (DEEP[2] - DEEP[2 - __parts[man].place.x])))
	# he who lies gets up when the last of them has gone on from him
	for man in __runners:
		if __parts[man].fell != "":
			__parts[man].through = maxi(__clear_of(__roads[man].at.y), __roads[man].begins[-1] + LIES) + int(10.0 * __unrest(man))


## The frame from which all of the formation have gone on from `z`, where a man lies.
func __clear_of(z: float) -> int:
	var out := 0
	for man in __block:
		var road := __roads[man]
		var f := road.now() - 1
		while f > 0 and __s * (road.track[f].y - z) > 1.0 + LEFT:
			f -= 1
		out = maxi(out, f)
	return out


## Metres the first rank of the formation has gone on from __c by frame `f`.
func __on(f: int) -> float:
	var n := f - __met
	return SPEED * n if n < 0 else PRESS * mini(n, PRESSED) + SPEED * maxi(n - PRESSED, 0)


## Where a man of the formation has his place on frame `f` of the clash; `open`: the files part for the runners.
func __place_of(man: FootMan, f: int, open: bool) -> Vector2:
	var out := __stand_of(man)
	if open:
		out.x += signf(out.x) * ASIDE[0 if __parts[man].place.y in [0, 3] else 1]
	return out + Vector2(0.0, __s * __on(f))


## The frames that `act` would take a man, of whom nothing is changed.
func __long(road: Road, act: Callable) -> int:
	var was := road.mark()
	act.call()
	var out: int = road.now() - was[0]
	road.back(was)
	return out


## The frames after the first of them that he is before the man he meets.
func __turn_of(man: FootMan, charge: int) -> int:
	var place := __parts[man].place
	return STOPPED[charge][place][1] if STOPPED[charge].has(place) else NEXT + LANES[place].y * AFTER


## Up to the men he meets, at `pace` before he runs: he comes there on the frame his stride begins, and breaks into his run
## whole strides before.
func __run_in(man: FootMan, charge: int, pace: float) -> void:
	var road := __roads[man]
	var place := __parts[man].place
	var own := road.steps["CHARGE"].pace.length()
	var stride := road.steps["CHARGE"].frames
	var stops := STOPPED[charge].has(place)
	var x := __s * (place.y - 1.5) * ROOM
	if not stops:
		x = __s * (LANES[place].x - 2.0) * (ROOM + 0.5 * (ASIDE[0] + ASIDE[1]))
	var to := Vector2(x, __c + __s * (PRESS * __turn_of(man, charge) + (SHIELDS if stops else REACH) + MET * own))
	var turns := road.meet("MARCH", "CHARGE")
	var far := absf(road.at.y - to.y)
	var strides := roundf(((far - MARCHED[charge]) / own + turns.y) / stride)
	while (strides * stride - turns.y) * own > far - 0.4:
		strides -= 1.0
	road.go("MARCH", Vector2(road.at.x, to.y + __s * (strides * stride - turns.y) * own), turns.x, Vector3(0.1, pace, 1.5 * pace), 8)
	road.go("CHARGE", to, 0.0, Vector3(0.6, 1.0, 1.0), 5, true)


## Through them, slowed by the press and cutting at every stride, or stopped by the shield before him.
func __meets(man: FootMan, charge: int) -> void:
	var road := __roads[man]
	var part := __parts[man]
	var from := road.now()
	var x := road.at.x
	var stops := STOPPED[charge].has(part.place)
	part.fell = STOPPED[charge][part.place][0] if stops else ""
	if stops:
		__stopped += 1
		var side := signf(x)
		var on := __c + __s * (__on(from + MET) + SHIELDS * 0.6)
		road.crash("CHARGE_CRASH", MET, HELD)
		__event(from + MET, Vector3(x, 1.25, on), "BLOCK", 1.0, "SHOCK")
		__event(from + MET + 1, Vector3(x, 0.05, on), "HIT", 0.7, "")
		road.reel("HIT_3", Vector2(side * RECOILS.x, __s * RECOILS.y), side * __s * TURNS)
		road.cut(road.now() - 6)
		var blow := 0
		while road.now() < from + FIGHTS:
			__blows.append([man, road.now() + 11])
			road.once(["ATTACK", "SLASH"][(blow + charge + int(side > 0.0)) % 2], 1.4, 5)
			blow += 1
		road.cut(from + FIGHTS)
		__event(road.now() + 3, Vector3(road.at.x - side * 0.3, 1.2, road.at.y), "BLOCK", 0.6, "HIT")
		__event(road.now() + 26, Vector3(road.at.x, 0.05, road.at.y), "HIT", 0.8, "TRAMPLE")
		road.once(part.fell, FALLS, 5)
		return
	var ahead := func(_f: int) -> Vector2: return Vector2(x, road.at.y - __s * 4.0)
	# he is all but stopped by the shields, then breaks through them
	var breaks := func(t: float) -> float:
		return 1.0 if t < MET else (0.25 if t < MET + 1 else lerpf(0.35, 0.8, smoothstep(MET + 3, MET + 11, t)))
	var clip := __runs_with(man, 0)
	for f in road.stride(clip, "CHARGE", ahead, breaks, [float(MET)], 0):
		__blows.append([man, f])
	var strides := 1
	while __on(road.now()) - __s * (road.at.y - __c) < DEEP[2] + 0.9:
		var pace := 0.72 + 0.16 * Map3DMarchLag.unit("pace|%d|%d|%d" % [man.rank, man.file, strides])
		for f in road.stride(__runs_with(man, strides), "CHARGE", ahead, func(_t: float) -> float: return pace, [float(MET)], 0):
			__blows.append([man, f])
		strides += 1
	part.through = road.now()


## The blow a runner gives on his `n`th stride among them.
func __runs_with(man: FootMan, n: int) -> String:
	return "CHARGE_STRIKE" if Map3DMarchLag.unit("run|%d|%d|%d" % [man.rank, man.file, n]) < 0.5 else "CHARGE_CHOP"


## A man of the formation from where he stands through the press: stride by stride he strikes at whom he can reach, or is
## shaken by whoever runs into him, and keeps his place in it. He comes to it so that the first shock finds him where his
## clip has it.
func __presses(man: FootMan) -> void:
	var road := __roads[man]
	var part := __parts[man]
	var hits := __shaken(man)
	var pace := road.steps[part.loop].pace.length()
	var long := road.steps[part.loop].frames * pace
	var begins: int = (hits[0][0] if not hits.is_empty() else __met) - int(SHOCK * pace / lerpf(PRESS, SPEED, 0.5))
	while begins > road.now() + 90 and __foe_near(man, __place_of(man, begins, false), road.yaw, begins - 6):
		begins -= int(long / SPEED)
	var goes := func() -> void: road.go(part.loop, __place_of(man, begins, false), 0.0, Vector3(0.1, SPEED / pace, SPEED / pace), 6, false, true)
	road.hold(begins - __long(road, goes))
	goes.call()
	var to := func(f: int) -> Vector2:
		return Vector2(road.at.x + 2.5 * (__place_of(man, f, true).x - road.at.x), road.at.y + __s * 4.0)
	var was := ""
	var quiet := 0
	while quiet < 2 or road.now() < __met + 20:
		var f := road.now()
		var due := hits.filter(func(hit: Array) -> bool: return hit[0] >= f + 5 and hit[0] < f + 19)
		var hard: bool = not due.is_empty() and due[0][1]
		var does := ""
		if hard or not due.is_empty() and was != "_STRUCK":
			does = "_STRUCK"
		elif __foe_near(man, road.at, road.yaw, f):
			does = "_CUT" if Map3DMarchLag.unit("blow|%d|%d|%d" % [man.rank, man.file, f]) < 0.55 else "_STAB"
		quiet = quiet + 1 if does == "" else 0
		if quiet > 1:
			break
		var own := 0.85 + 0.3 * Map3DMarchLag.unit("own|%d|%d|%d" % [man.rank, man.file, f])
		var stood := [0]
		var rate := func(t: float) -> float:
			if does == "_STRUCK" and t >= SHOCK + 1 and stood[0] < (HELD if hard else 1):
				stood[0] += 1
				return 0.0
			var behind := __s * (__place_of(man, road.now(), true).y - road.at.y)
			return (__on(road.now() + 1) - __on(road.now())) / pace * own * clampf(1.0 + 2.5 * behind, 0.5, 1.7)
		var lands: Array[float] = []
		if does in LANDS_ON:
			lands.append(LANDS_ON[does])
		for at in road.stride(part.loop + does, part.loop, to, rate, lands):
			__blows.append([man, at])
		was = does


## When runners run into a man of the formation or brush by him: [the frame, whether it is head on], in their order.
func __shaken(man: FootMan) -> Array[Array]:
	var out: Array[Array] = []
	for foe in __runners:
		var road := __roads[foe]
		var near := BRUSHES
		var when := -1
		for f in range(__met - 4, road.now()):
			if String(road.shown[f][0]).begins_with("CHARGE") and road.track[f].distance_to(__place_of(man, f, true)) < near:
				near = road.track[f].distance_to(__place_of(man, f, true))
				when = f
		if when < 0:
			continue
		var stopped: bool = __parts[foe].fell != "" and __parts[man].place.x == 0
		if stopped:
			when = road.shown.find_custom(func(what: Array) -> bool: return what[0] == "CHARGE_CRASH", __met - MET - 4) + MET
		out.append([when, stopped])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out


## Whether a runner on his feet is in reach of a man at `at` who looks `yaw`, before him or beside him, in the dozen
## frames from `f`.
func __foe_near(man: FootMan, at: Vector2, yaw: float, f: int) -> bool:
	var look := Vector2(0.0, -1.0).rotated(-deg_to_rad(yaw))
	for foe in __runners:
		var road := __roads[foe]
		for g in [f, f + 6, f + 12]:
			if g >= road.now() or String(road.shown[g][0]).contains("_FALL_"):
				continue
			var to := road.track[g] - at - Vector2(0.0, __s * (__on(g) - __on(f)))
			if to.length() < NEAR and absf(rad_to_deg(look.angle_to(to))) < LOOKS:
				return true
	return false


func __event(f: int, at: Vector3, burst: String, size: float, sound: String) -> void:
	events.append([f, at, burst, size, sound])


## What is seen and heard of the blows that find a man before them: some ring on a shield and spark, the rest thud.
func __land() -> void:
	for blow in __blows:
		var man: FootMan = blow[0]
		var f: int = mini(blow[1], __roads[man].now() - 1)
		var at := __roads[man].track[f]
		var near := LANDS
		var where := Vector2.ZERO
		for foe in __block if man in __runners else __runners:
			var other := __roads[foe].track[f]
			if other.distance_to(at) < near and not String(__roads[foe].shown[f][0]).contains("_FALL_"):
				near = other.distance_to(at)
				where = other
		if near < LANDS:
			var rings := Map3DMarchLag.unit("ring|%d|%d|%d" % [man.rank, man.file, f]) < 0.5
			__event(f, Vector3(lerpf(at.x, where.x, 0.55), 1.15, lerpf(at.y, where.y, 0.55)), "BLOCK" if rings else "", 0.5, "BLOCK" if rings else "HIT")
		else:
			__event(f, Vector3.ZERO, "", 0.0, "SWING")


## The footfalls of the runners, each as his foot comes down: at the run and at the march.
func __tread() -> void:
	for man in __runners:
		var road := __roads[man]
		for f in range(1, road.now()):
			var gait := "CHARGE" if String(road.shown[f][0]).begins_with("CHARGE") else String(road.shown[f][0])
			if gait not in ["CHARGE", "MARCH"] or road.begins[f] == f and road.shown[f][1] == road.shown[f - 1][1]:
				continue
			var step := road.steps[gait]
			for s in 2:
				var now := step.toes[s][int(road.shown[f][1]) % step.frames].y
				var was := step.toes[s][int(road.shown[f - 1][1]) % step.frames].y
				if now < TREADS and was >= TREADS and road.shown[f - 1][0].begins_with(gait):
					events.append([f, Vector3.ZERO, "", 0.0, "RUN" if gait == "CHARGE" else "WALK"])


## A man of the formation goes to `to` in his walk and stands.
func __walk_to(man: FootMan, to: Vector2) -> void:
	var road := __roads[man]
	var loop := __parts[man].loop
	var quick := SPEED / road.steps[loop].pace.length()
	road.go(loop, to, __stance(road, loop), Vector3(0.1, quick, 0.1), 4)
	road.stand(HOLDS[loop], 2, 8)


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
## the next are the first of it, and who was down comes to the middle, so that others meet the shields the next time.
func __form_up(charge: int) -> void:
	var order := __runners.duplicate()
	order.sort_custom(func(a: FootMan, b: FootMan) -> bool: return __parts[a].through < __parts[b].through)
	for i in 3:
		var row := order.slice(i * 4, i * 4 + 4)
		row.sort_custom(func(a: FootMan, b: FootMan) -> bool: return __s * __roads[a].at.x < __s * __roads[b].at.x)
		for file in 4:
			__parts[row[file]].place = Vector2i([2, 0, 1][i], file)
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
	var runs: bool = String(road.shown[-1][0]).begins_with("CHARGE")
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
	var spans: Dictionary[String, String] = {}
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
					spans[key] = __span(spans.get(key, ""), f)
	for man: FootMan in __runners:
		var road := __roads[man]
		print("%s ends at %.2f, %.2f looking %.0f" % [__name(man), road.at.x, road.at.y, road.yaw])
	print("%d frames, all stand on %d; %d of the %d runners thrown down" % [__roads[men[0]].now(), __roads[men[0]].now() - 45, __stopped, __runners.size()])
	for key in worst:
		if worst[key] > 6:
			print("too near: %s, %d frames: %s" % [key, worst[key], spans[key]])


## `text` with frame `f` said in it, the first and the last of those that follow each other.
func __span(text: String, f: int) -> String:
	var last := int(text.get_slice("-", text.get_slice_count("-") - 1))
	if text == "" or last != f - 1:
		return "%s %d-%d" % [text, f, f]
	return "%s-%d" % [text.left(text.rfind("-")), f]


func __name(man: FootMan) -> String:
	return "%s%d%d" % ["runner " if man in __runners else "closed ", man.rank, man.file]
