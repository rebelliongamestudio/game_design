extends RefCounted
## Two units of foot that go through each other, there and back, for the stage in foot_review.gd: any two of the three
## ways a unit goes (foot_side.gd). Men who charge set off together, run, and cut at every stride of the way through; a few
## of their first rank are stopped by a shield, fight on beside it and go down where they stand. Men who press on in their
## formation never stop: they go on through the foe, slower while he is among them, and each of them strikes as long as a
## foe is before him or beside him, and is shaken when one runs into him. Once through, each side turns about and forms
## up, goes for the other again the other way, and both stand where they began.
##
## Each man's road is made once, before the first frame (foot_road.gd): nobody is ever pushed over the ground.

const Road := preload("res://tools/map3d/foot_road.gd")
const FootMan := preload("res://tools/map3d/foot_man.gd")
const FootSide := preload("res://tools/map3d/foot_side.gd")
const MET := 9             ## frames into a clip a man meets the other (passing.py, MET)
const SHIELDS := 0.85      ## metres between two men, along the road, when one runs shield to shield into the one before him
const OPEN := Vector2(1.0, 1.1)   ## the same of the men who charge
const RUN := 5.3           ## metres of the run, two strides
const MARCHED: Array[float] = [1.8, 0.9]  ## metres they march before it, in the first charge and in the second
const BACK: Dictionary[String, float] = {"turtle": 1.6, "flanks": 3.2}  ## metres a formation goes to meet a charge the second time; from there it goes home
const SPEED := 0.068       ## metres a frame it goes
const PRESS := 0.042       ## the same with the foe among them
const PRESSED := 62        ## frames for which it is slowed so
const AFTER := 12          ## frames between two runners in one lane
const RISES := 1.0         ## how fast a man gets up
const LEFT := 1.0          ## metres the last of the foe has gone on from a man on the ground before he gets up
const LEANS := 50.0        ## degrees up to which a man sets off at the run and bends his way, rather than turn first
const HELD := 4            ## frames of the hit-stop, as in the map's own blows (map3d_melee_hitstop_s)
const NEAR := 2.1          ## metres within which a foe is struck at
const LOOKS := 110.0       ## degrees to either side of the way a man looks in which he strikes at one
const BRUSHES := 1.05      ## metres within which a runner who goes by shakes him
const LANDS := 1.5         ## metres to the nearest foe within which a blow is seen and heard to land
const TURNS := 60.0        ## degrees a runner who was stopped turns to the men who go by him
const RECOILS := Vector2(1.1, 0.15)  ## metres he is driven off the shield: out to the side, and back
const BESIDE := Vector3(0.45, 0.3, 65.0)  ## the same, and the turn, beside the end man of those who guard their flanks
const FIGHTS := 66         ## frames from the shock till he is cut down
const LIES := 70           ## frames from there for which he lies at the least
const FALLS := 0.8         ## how fast, to a man whom a horse throws
const SHOCK := 10          ## frames into a clip in which a closed man is run into (passing.py)
const LANDS_ON: Dictionary[String, float] = {"_CUT": 16.0, "_STAB": 12.0}  ## the same of the blows he gives
const TREADS := 0.03       ## metres over the ground under which the ball of a foot has come down
const WALKS: Array[String] = ["CHARGE", "MARCH", "LOW_WALK", "LOW_WALK_L", "LOW_WALK_R", "LOW_WALK_BACK", "LOW_WALK_BACK_L", "LOW_WALK_BACK_R",
	"ROOF_WALK", "ROOF_LEFT", "ROOF_RIGHT", "SIDE_RIGHT", "SIDE_LEFT"]
const HOLDS: Dictionary[String, String] = {"LOW_WALK": "LOW_HOLD", "LOW_WALK_L": "LOW_HOLD_L", "LOW_WALK_R": "LOW_HOLD_R",
	"LOW_WALK_BACK": "LOW_HOLD", "LOW_WALK_BACK_L": "LOW_HOLD_L", "LOW_WALK_BACK_R": "LOW_HOLD_R", "ROOF_WALK": "ROOF_HOLD",
	"ROOF_LEFT": "ROOF_HOLD_LEFT", "ROOF_RIGHT": "ROOF_HOLD_RIGHT",
	"MARCH": "STANDBY", "SIDE_RIGHT": "STANDBY", "SIDE_LEFT": "STANDBY"}
## What a man walks in when the formation goes the other way. Those who look that way already, or out to the side, do not
## turn: of the closed formation only the middle does (ABOUT).
const OTHER_WAY: Dictionary[String, String] = {"LOW_WALK": "LOW_WALK_BACK", "LOW_WALK_L": "LOW_WALK_BACK_L", "LOW_WALK_R": "LOW_WALK_BACK_R",
	"LOW_WALK_BACK": "LOW_WALK", "LOW_WALK_BACK_L": "LOW_WALK_L", "LOW_WALK_BACK_R": "LOW_WALK_R", "ROOF_WALK": "ROOF_WALK",
	"ROOF_LEFT": "ROOF_RIGHT", "ROOF_RIGHT": "ROOF_LEFT", "MARCH": "MARCH", "SIDE_RIGHT": "SIDE_LEFT", "SIDE_LEFT": "SIDE_RIGHT"}
const ABOUT: Array[String] = ["ROOF_WALK", "MARCH"]
const SLOW := 0.75  ## the slowest a man marches up, to his own pace
const NEXT := 4  ## frames the first through a gap is behind the first who runs into a shield
const LANE := 1.3  ## metres between two files of a charge that runs through another; the foe comes halfway between them
const DUEL := 2.2  ## metres from the middle at which the end men of two charges run into each other
const OUTSIDE := 0.65  ## metres outside the end man of those who guard their flanks at which a runner runs into him
## Metres and degrees two runners who ran into each other are driven apart: out to the side, back, and the turn; the one who
## goes down in the end, and the other.
const APART: Array[Vector3] = [Vector3(0.9, 0.2, 26.0), Vector3(0.3, 0.2, -26.0)]
const SHARE := 0.8  ## of the run's own pace, at which a charge goes through another
const CATCHES := 1.35  ## metres the formations have gone on from the line when the last man of an outer file is caught
const TURNED := 48  ## frames from there till he is cut down
const JARS := 0.24  ## how often a man who presses on through others who do is shaken, stride for stride

## What a man at the guarded walk does with it; the other walks have their own clips by these endings.
const ADVANCES: Dictionary[String, String] = {"": "MARCH", "_CUT": "ADVANCE_STRIKE", "_STAB": "ADVANCE_STAB", "_STRUCK": "ADVANCE_STRUCK", "_PARRY": "ADVANCE_PARRY"}


## What a man of either side is in the charge that is being made.
class Part:
	var place := Vector2i.ZERO   ## his rank and file, from the front as his side goes now
	var loop := ""               ## what a man of the formation walks in
	var through := 0             ## the frame a runner is through
	var fell := ""               ## the fall he lies in
	var spot := Vector2.ZERO     ## where a man of a formation comes to stand after the clash


var __roads: Dictionary[FootMan, Road] = {}
var __parts: Dictionary[FootMan, Part] = {}
var __sides: Array[FootSide] = []
var __c := 0.0       ## the line of the clash: the first rank of a formation that is charged stands there as it is met
var __stopped := 0
var __met := 0       ## the frame on which the two meet there
var __blows: Array[Array] = []  ## [who, the frame his blow lands on]
var events: Array[Array] = []  ## [frame, where (x, height, z in the stage's metres), burst, its size in figures, sound or ""]
var middle := 0.0    ## metres the clash is best set off the middle of a picture, for both sides to stand in it at the end


## `men`: the twelve of the one side, then the twelve of the other.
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
	__sides = [FootSide.new(men.slice(0, 12)), FootSide.new(men.slice(12))]
	__sides[0].meets(__sides[1])
	__sides[1].meets(__sides[0])
	middle = 2.6 if __sides[0].runs != __sides[1].runs else 1.2


## Every man's road, from the first frame to the last.
func run() -> void:
	for one in __sides:
		for man in one.men:
			var road := __roads[man]
			road.at = __slot(one, __parts[man].place, 0) if one.runs else __stand_of(one, man) + Vector2(0.0, one.s * one.goes)
			road.yaw = __front(one) + man.turn
			if one.runs:
				road.stand("STANDBY", 10 + int(8.0 * __unrest(one, man)), 0, 40.0 * __unrest(one, man))
			else:
				road.stand(HOLDS[man.loop], 4, 0, 40.0 * __unrest(one, man))
	__clash(0, __sides.map(func(one: FootSide) -> float: return __c - one.s * one.goes))
	# the other way: the last rank is the first, the men on the right are those on the left
	var next := 0.0
	for one in __sides:
		if not one.runs and one.foe.runs:
			next = -one.s * one.goes + one.s * (one.deep[2] + BACK[one.way])
	__about(next, 1)
	__clash(1, __sides.map(func(one: FootSide) -> float: return -one.s * (one.goes + one.off + one.deep[2]) if not one.runs else 0.0))
	__about(0.0, 0)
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


## Both sides go the other way from now on, for a clash at `line`, the `charge`th from the first.
func __about(line: float, charge: int) -> void:
	__c = line
	for one in __sides:
		one.s = -one.s
	for one in __sides:
		if not one.runs:
			for man in one.men:
				__turned(one, man)
	for one in __sides:
		if one.runs:
			__take_places(one)
	# he who lies gets up when the foe has gone on from him, so he comes last
	for down: bool in [false, true]:
		for one in __sides:
			for man in one.men:
				if one.runs and (__parts[man].fell != "") == down:
					__form_up(one, man, charge)


## The frames each man has come to: ours, then theirs, by rank and file.
func __ready() -> Array:
	return __roads.keys().map(func(man: FootMan) -> int: return __roads[man].now())


func __unrest(one: FootSide, man: FootMan) -> float: return __chance(one, man, "foot")


## A number from 0 to 1 that is the man's own in the matter `what`, and on `n` of it.
func __chance(one: FootSide, man: FootMan, what: String, n := -1) -> float:
	return Map3DMarchLag.unit("%s|%d|%d%s%s" % [what, man.rank, man.file, "|%d" % n if n >= 0 else "", one.salt])


## The way a side looks, degrees.
func __front(one: FootSide) -> float: return 0.0 if one.s > 0.0 else 180.0


## The place of a rank and file of those who charge, before the first charge or the second.
func __slot(one: FootSide, place: Vector2i, charge: int) -> Vector2:
	return Vector2(one.s * (place.y - 1.5) * OPEN.x, __c + one.s * (one.off + RUN + MARCHED[charge] + place.x * OPEN.y))


## Where a man of a formation stands at the clash.
func __stand_of(one: FootSide, man: FootMan) -> Vector2:
	var place := __parts[man].place
	return Vector2(one.s * (place.y - 1.5) * one.room, __c + one.s * (one.off + one.deep[place.x]))


## The two sides meet. The runners of a side set off together and come through one after another; a formation goes on to
## its `goals`, where its first rank stops.
func __clash(charge: int, goals: Array) -> void:
	var takes: Dictionary[FootMan, int] = {}
	var ready := 0
	var first := 0
	for one in __sides:
		for man in one.men:
			if one.runs:
				takes[man] = __long(__roads[man], __run_in.bind(one, man, charge, 1.2))
				ready = maxi(ready, __roads[man].now())
	for one in __sides:
		for man in one.men:
			if one.runs:
				first = maxi(first, ready + 4 + takes[man] - __turn_of(one, man, charge))
			else:
				first = maxi(first, __roads[man].now() + 8 + __long(__roads[man], __walk_to.bind(man, __stand_of(one, man))) - MET)
	__met = first + MET
	print("clash %d: the two meet on frame %d; ready %s" % [charge + 1, __met, __ready()])
	for one in __sides:
		if one.runs:
			__charges(one, charge, first, takes)
	for i in 2:
		var one := __sides[i]
		if one.runs:
			continue
		for man in one.men:
			var place := __parts[man].place
			var goal := Vector2(__stand_of(one, man).x, goals[i] + one.s * (one.deep[2] - one.deep[2 - place.x]))
			__parts[man].fell = ""
			__parts[man].spot = goal
			__presses(one, man)
			if __parts[man].fell == "":
				__walk_to(man, goal)
	for one in __sides:
		for man in one.men:
			if __parts[man].fell != "":
				__parts[man].through = __rises(one, man, one.s)


## The frame on which a man who lies gets up: when the last of the foe has gone on from him; `s` is the way his side went.
func __rises(one: FootSide, man: FootMan, s: float) -> int:
	return maxi(__clear_of(one, s, __roads[man].at.y), __roads[man].begins[-1] + LIES) + int(10.0 * __unrest(one, man))


## The charge of a side: the first of it meets the foe on frame `first` + MET.
func __charges(one: FootSide, charge: int, first: int, takes: Dictionary[FootMan, int]) -> void:
	var off := 1 << 20
	for man in one.men:
		off = mini(off, first + __turn_of(one, man, charge) - takes[man])
	var shout := 1 << 20
	for man in one.men:
		# the first rank sets off as one; who is to come later marches slower, and behind it he waits for room before he goes
		__roads[man].hold(off - int(4.0 * __unrest(one, man)))
		var comes := first + __turn_of(one, man, charge)
		var pace := 1.2
		while pace > SLOW and __roads[man].now() + __long(__roads[man], __run_in.bind(one, man, charge, pace)) < comes:
			pace -= 0.03
		__roads[man].hold(comes - __long(__roads[man], __run_in.bind(one, man, charge, pace)))
		__run_in(one, man, charge, pace)
		shout = mini(shout, __roads[man].begins[-1])
		__meets(one, man, charge)
	events.append([shout, Vector3.ZERO, "", 0.0, "ROAR"])


## The frame from which all of the foe of `one` have gone on from `z`, where a man of it lies.
func __clear_of(one: FootSide, s: float, z: float) -> int:
	var out := 0
	for man in one.foe.men:
		var road := __roads[man]
		var f := road.now() - 1
		while f > 0 and s * (road.track[f].y - z) > 1.0 + LEFT:
			f -= 1
		out = maxi(out, f)
	return out


## Metres the first rank of a formation has gone on from where it met the foe by frame `f`.
func __on(f: int) -> float:
	var n := f - __met
	return SPEED * n if n < 0 else PRESS * mini(n, PRESSED) + SPEED * maxi(n - PRESSED, 0)


## Metres beyond the line of the clash, as `one` goes, at which the last of its foe is on frame `f`.
func __last_foe(one: FootSide, f: int) -> float:
	if not one.foe.runs:
		return one.foe.deep[2] - __on(f)
	return (__met + NEXT + 3 * AFTER - f) * __roads[one.men[0]].steps["CHARGE"].pace.length() * SHARE


## Where a man of a formation has his place on frame `f` of the clash; `open`: the files part for the foe.
func __place_of(one: FootSide, man: FootMan, f: int, open: bool) -> Vector2:
	var out := __stand_of(one, man)
	if open:
		out.x += signf(out.x) * one.aside[0 if __parts[man].place.y in [0, 3] else 1]
	return out + Vector2(one.s * one.shift, -one.s * __on(f))


## The frames that `act` would take a man, of whom nothing is changed.
func __long(road: Road, act: Callable) -> int:
	var was := road.mark()
	act.call()
	var out: int = road.now() - was[0]
	road.back(was)
	return out


## The frames after the first of them that he is before the man he meets.
func __turn_of(one: FootSide, man: FootMan, charge: int) -> int:
	var place := __parts[man].place
	return one.stopped[charge][place][1] if one.stopped[charge].has(place) else NEXT + FootSide.LANES[place].y * AFTER


## The line up and down the field along which a runner comes to the foe.
func __lane(one: FootSide, place: Vector2i, stops: bool) -> float:
	var foe: FootSide = one.foe
	if foe.runs:
		return signf(place.y - 1.5) * one.s * DUEL if stops else one.s * ((FootSide.LANES[place].x - 2.0) * LANE + LANE / 4.0)
	if not stops:
		return one.s * (FootSide.LANES[place].x - 2.0) * (foe.room + 0.5 * (foe.aside[0] + foe.aside[1]))
	# on to the shield of the end man: before him, or outside him if he looks out
	return one.s * (place.y - 1.5) * foe.room + (signf(place.y - 1.5) * one.s * (OUTSIDE + foe.aside[0] / 2.0) if foe.way == "flanks" else 0.0)


## Up to the men he meets, at `pace` before he runs: he comes there on the frame his stride begins, and breaks into his run
## whole strides before.
func __run_in(one: FootSide, man: FootMan, charge: int, pace: float) -> void:
	var road := __roads[man]
	var place := __parts[man].place
	var own := road.steps["CHARGE"].pace.length()
	var stride := road.steps["CHARGE"].frames
	var stops: bool = one.stopped[charge].has(place)
	var gap := SHIELDS if stops else FootSide.REACH
	var to := Vector2(__lane(one, place, stops), __c + one.s * ((gap / 2.0 if one.foe.runs else PRESS * __turn_of(one, man, charge) + gap) + MET * own))
	var turns := road.meet("MARCH", "CHARGE")
	var far := absf(road.at.y - to.y)
	var strides := roundf(((far - MARCHED[charge]) / own + turns.y) / stride)
	while (strides * stride - turns.y) * own > far - 0.4:
		strides -= 1.0
	road.go("MARCH", Vector2(road.at.x, to.y + one.s * (strides * stride - turns.y) * own), turns.x, Vector3(0.1, pace, 1.5 * pace), 8)
	road.go("CHARGE", to, 0.0, Vector3(0.6, 1.0, 1.0), 5, true)


## Through them, slowed by the press and cutting at every stride, or stopped by the shield before him.
func __meets(one: FootSide, man: FootMan, charge: int) -> void:
	var road := __roads[man]
	var part := __parts[man]
	var x := road.at.x
	var stops: bool = one.stopped[charge].has(part.place)
	part.fell = one.stopped[charge][part.place][0] if stops else ""
	if stops:
		__fights(one, man, charge)
		part.through = road.now()
		return
	var ahead := func(_f: int) -> Vector2: return Vector2(x, road.at.y - one.s * 4.0)
	# he is all but stopped by the shields, then breaks through them
	var breaks := func(t: float) -> float:
		return 1.0 if t < MET else (0.25 if t < MET + 1 else lerpf(0.35, 0.8, smoothstep(MET + 3, MET + 11, t)))
	var strides := 0
	while strides == 0 or -one.s * (road.at.y - __c) < __last_foe(one, road.now()) + 0.9:
		var pace := 0.72 + 0.16 * __chance(one, man, "pace", strides)
		var does := __runs_with(one, man, strides)
		var rate := breaks if strides == 0 else func(_t: float) -> float: return pace
		var lands: Array[float] = []
		if does in ["CHARGE_STRIKE", "CHARGE_CHOP"]:
			lands.append(MET)
		for f in road.stride(does, "CHARGE", ahead, rate, lands, 0):
			__blows.append([man, f])
		strides += 1
	part.through = road.now()


## A runner who is stopped: he runs into a shield, is driven off it, fights on, and one of the two goes down.
func __fights(one: FootSide, man: FootMan, charge: int) -> void:
	var road := __roads[man]
	var part := __parts[man]
	var from := road.now()
	var x := road.at.x
	var side := signf(x)
	var duel: bool = one.foe.runs
	var on := __c if duel else __c + one.s * (__on(from + MET) + SHIELDS * 0.6)
	var falls := part.fell != ""
	road.crash("CHARGE_CRASH", MET, HELD)
	if falls:
		__stopped += 1
		__event(from + MET, Vector3(x, 1.25, on), "BLOCK", 1.0, "SHOCK")
		__event(from + MET + 1, Vector3(x, 0.05, on), "HIT", 0.7, "")
	var driven := Vector3(RECOILS.x, RECOILS.y, TURNS)
	if duel:
		driven = APART[0 if falls else 1]
	elif one.foe.way == "flanks":
		driven = BESIDE
	road.reel("HIT_3", Vector2(side * driven.x, one.s * driven.y), side * one.s * driven.z)
	road.cut(road.now() - 6)
	var ends := from + FIGHTS - (0 if falls else 11)  # the other's last blow lands as he is cut down
	var blow := 0 if falls else 1
	while road.now() < ends:
		__blows.append([man, road.now() + 11])
		road.once(["ATTACK", "SLASH"][(blow + charge + int(side > 0.0)) % 2], 1.4, 5)
		blow += 1
	road.cut(ends)
	if falls:
		__cut_down(man, side)
	else:
		__blows.append([man, road.now() + 11])
		road.once("SLASH", 1.4, 5)


## A man is cut down where he stands.
func __cut_down(man: FootMan, side: float) -> void:
	var road := __roads[man]
	__event(road.now() + 3, Vector3(road.at.x - side * 0.3, 1.2, road.at.y), "BLOCK", 0.6, "HIT")
	__event(road.now() + 26, Vector3(road.at.x, 0.05, road.at.y), "HIT", 0.8, "TRAMPLE")
	road.once(__parts[man].fell, FALLS, 5)


## The blow a runner gives on his `n`th stride among them, or takes from those who strike back at him.
func __runs_with(one: FootSide, man: FootMan, n: int) -> String:
	if one.foe.way != "turtle" and n > 0:
		var takes := __chance(one, man, "takes", n)
		if takes < 0.3:
			return "CHARGE_PARRY" if takes < 0.2 else "CHARGE_STRUCK"
	return "CHARGE_STRIKE" if __chance(one, man, "run", n) < 0.5 else "CHARGE_CHOP"


## A man of a formation from where he stands through the press: stride by stride he strikes at whom he can reach, or is
## shaken by whoever runs into him, and keeps his place in it. He comes to it so that the first shock finds him where his
## clip has it.
func __presses(one: FootSide, man: FootMan) -> void:
	var road := __roads[man]
	var part := __parts[man]
	var hits: Array[Array] = []
	if one.foe.runs:
		hits = __shaken(one, man)
	var pace := road.steps[part.loop].pace.length()
	var long := road.steps[part.loop].frames * pace
	var begins: int = (hits[0][0] if not hits.is_empty() else __met) - int(SHOCK * pace / lerpf(PRESS, SPEED, 0.5))
	while begins > road.now() + 90 and __foe_near(one, __place_of(one, man, begins, false), road.yaw, begins - 6):
		begins -= int(long / SPEED)
	var goes := func() -> void: road.go(part.loop, __place_of(one, man, begins, false), 0.0, Vector3(0.1, SPEED / pace, SPEED / pace), 6, false, true)
	road.hold(begins - __long(road, goes))
	goes.call()
	var to := func(f: int) -> Vector2:
		return Vector2(road.at.x + 2.5 * (__place_of(one, man, f, true).x - road.at.x), road.at.y - one.s * 4.0)
	var was := ""
	var quiet := 0
	var caught: bool = not one.foe.runs and one.way == "flanks" and part.place == FootSide.CAUGHT
	while quiet < 2 or road.now() < __met + 20:
		var f := road.now()
		if caught and __on(f) > CATCHES:
			while __on(f) > CATCHES:
				f -= 1
			road.back([f, road.track[f], road.looks[f]])  # in the middle of his stride
			__blows = __blows.filter(func(blow: Array) -> bool: return blow[0] != man or blow[1] < f)
			__caught(one, man)
			return
		var due := hits.filter(func(hit: Array) -> bool: return hit[0] >= f + 5 and hit[0] < f + 19)
		var hard: bool = not due.is_empty() and due[0][1]
		var near := __foe_near(one, road.at, road.yaw, f)
		var does := ""
		if hard or not due.is_empty() and was != "_STRUCK":
			does = "_STRUCK"
		elif near and not one.foe.runs and was != "_STRUCK" and __chance(one, man, "jar", f) < JARS:
			does = "_STRUCK"
		elif near:
			does = "_CUT" if __chance(one, man, "blow", f) < 0.55 else "_STAB"
		quiet = quiet + 1 if does == "" and not __more_come(one, man, f) else 0
		if quiet > (1 if one.foe.runs else 0):
			break
		var own := 0.85 + 0.3 * __chance(one, man, "own", f)
		var stood := [0]
		var rate := func(t: float) -> float:
			if does == "_STRUCK" and t >= SHOCK + 1 and stood[0] < (HELD if hard else 1):
				stood[0] += 1
				return 0.0
			var behind := -one.s * (__place_of(one, man, road.now(), true).y - road.at.y)
			return (__on(road.now() + 1) - __on(road.now())) / pace * own * clampf(1.0 + 2.5 * behind, 0.5, 1.7)
		var lands: Array[float] = []
		if does in LANDS_ON:
			lands.append(LANDS_ON[does])
		for at in road.stride(__clip(part.loop, "_PARRY" if part.loop == "MARCH" and does == "_STRUCK" and not hard else does), part.loop, to, rate, lands):
			__blows.append([man, at])
		was = does


## Whether the last of a foe who presses on as well is still to come by a man on frame `f`.
func __more_come(one: FootSide, man: FootMan, f: int) -> bool:
	return not one.foe.runs and 2.0 * __on(f) < one.off + one.deep[__parts[man].place.x] + one.foe.off + one.foe.deep[2]


## The clip in which a man does `does` in his walk.
func __clip(loop: String, does: String) -> String:
	return ADVANCES[does] if loop == "MARCH" else loop + does


## The last man of an outer file whom the foe has come behind: he is struck, turns on them as they go by and fights, and is
## cut down there.
func __caught(one: FootSide, man: FootMan) -> void:
	var road := __roads[man]
	var from := road.now()
	var side := signf(road.at.x)
	__parts[man].fell = "STANDBY_FALL_BACK"
	__stopped += 1
	__event(from + 1, Vector3(road.at.x - side * 0.3, 1.2, road.at.y - one.s * 0.2), "BLOCK", 0.8, "SHOCK")
	road.reel("HIT_3", Vector2(side * 0.5, one.s * 0.15), side * one.s * 55.0)
	road.cut(road.now() - 6)
	road.pivot(road.yaw + side * one.s * 70.0, one.haste)
	var blow := 0
	while road.now() < from + TURNED:
		__blows.append([man, road.now() + 11])
		road.once(["SLASH", "ATTACK"][blow % 2], 1.4, 5)
		blow += 1
	road.cut(from + TURNED)
	__cut_down(man, side)


## When runners run into a man of the formation or brush by him: [the frame, whether it is head on], in their order.
func __shaken(one: FootSide, man: FootMan) -> Array[Array]:
	var out: Array[Array] = []
	for foe: FootMan in one.foe.men:
		var road := __roads[foe]
		var near := BRUSHES
		var when := -1
		for f in range(__met - 4, road.now()):
			if String(road.shown[f][0]).begins_with("CHARGE") and road.track[f].distance_to(__place_of(one, man, f, true)) < near:
				near = road.track[f].distance_to(__place_of(one, man, f, true))
				when = f
		if when < 0:
			continue
		var stopped: bool = __parts[foe].fell != "" and __parts[man].place.x == 0
		if stopped:
			when = road.shown.find_custom(func(what: Array) -> bool: return what[0] == "CHARGE_CRASH", __met - MET - 4) + MET
		out.append([when, stopped])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out


## Whether a foe on his feet is in reach of a man at `at` who looks `yaw`, before him or beside him, in the dozen
## frames from `f`.
func __foe_near(one: FootSide, at: Vector2, yaw: float, f: int) -> bool:
	var look := Vector2(0.0, -1.0).rotated(-deg_to_rad(yaw))
	for foe: FootMan in one.foe.men:
		var road := __roads[foe]
		for g in [f, f + 6, f + 12]:
			if g >= road.now() and one.foe.runs or g < road.now() and String(road.shown[g][0]).contains("_FALL_"):
				continue
			var his := road.track[g] if g < road.now() else __place_of(one.foe, foe, g, true)
			var to := his - at - Vector2(0.0, -one.s * (__on(g) - __on(f)))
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
		for foe: FootMan in __side_of(man).foe.men:
			var other := __roads[foe].track[f]
			if other.distance_to(at) < near and not String(__roads[foe].shown[f][0]).contains("_FALL_"):
				near = other.distance_to(at)
				where = other
		if near < LANDS:
			var rings := Map3DMarchLag.unit("ring|%d|%d|%d" % [man.rank, man.file, f]) < 0.5
			__event(f, Vector3(lerpf(at.x, where.x, 0.55), 1.15, lerpf(at.y, where.y, 0.55)), "BLOCK" if rings else "", 0.5, "BLOCK" if rings else "HIT")
		else:
			__event(f, Vector3.ZERO, "", 0.0, "SWING")


func __side_of(man: FootMan) -> FootSide: return __sides[0] if man in __sides[0].men else __sides[1]


## The footfalls, each as the foot comes down. A closed formation is not heard under the feet of a charge.
func __tread() -> void:
	for man: FootMan in __roads:
		var one := __side_of(man)
		if one.way == "turtle" and one.foe.runs:
			continue
		var road := __roads[man]
		for f in range(1, road.now()):
			var gait := __gait(road.shown[f][0])
			if gait == "" or road.begins[f] == f and road.shown[f][1] == road.shown[f - 1][1]:
				continue
			var step := road.steps[gait]
			for s in 2:
				var now := step.toes[s][int(road.shown[f][1]) % step.frames].y
				var was := step.toes[s][int(road.shown[f - 1][1]) % step.frames].y
				if now < TREADS and was >= TREADS and __gait(road.shown[f - 1][0]) == gait:
					events.append([f, Vector3.ZERO, "", 0.0, "RUN" if gait == "CHARGE" else "WALK"])


## The walk or the run a clip is a stride of, or "".
func __gait(clip: String) -> String:
	if clip.begins_with("CHARGE"):
		return "CHARGE"
	if clip.begins_with("ADVANCE"):
		return "MARCH"
	for does: String in ["_CUT", "_STAB", "_STRUCK"]:
		clip = clip.trim_suffix(does)
	return clip if clip in WALKS else ""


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


## A man of a formation when it is to go the other way.
func __turned(one: FootSide, man: FootMan) -> void:
	var road := __roads[man]
	var part := __parts[man]
	if part.fell != "":
		var looked := __front(one) + 180.0 + man.turn
		__gets_up(one, man)
		__hurry(road, part.spot, one)
		road.pivot(looked, one.haste)
		road.stand("STANDBY", 16, 14)
	part.place = Vector2i(2 - part.place.x, 3 - part.place.y)
	part.loop = OTHER_WAY[part.loop]
	if part.loop in ABOUT:
		if part.loop == "MARCH":
			road.hold(road.now() + int(9.0 * __unrest(one, man)))
		road.pivot(road.yaw + 180.0, one.haste)
		road.stand(HOLDS[part.loop], 16, 14)
	else:
		man.turn = wrapf(man.turn + 180.0, -180.0, 180.0)


func __gets_up(one: FootSide, man: FootMan) -> void:
	var road := __roads[man]
	var part := __parts[man]
	var rises := __rises(one, man, -one.s) if one.foe.runs else part.through  # the runners have gone on since
	road.hold(maxi(rises, road.now() + 4))
	road.once("STANDBY_RISE_SIDE" if part.fell.ends_with("SIDE") else "STANDBY_RISE_BACK", RISES, 0)


## The ranks and files of the runners when they look the other way: the first who came through run on to the last rank, the
## next are the first of it, and who was down comes to the middle, so that others meet the shields the next time.
func __take_places(one: FootSide) -> void:
	var order := one.men.duplicate()
	order.sort_custom(func(a: FootMan, b: FootMan) -> bool: return __parts[a].through < __parts[b].through)
	for i in 3:
		var row := order.slice(i * 4, i * 4 + 4)
		row.sort_custom(func(a: FootMan, b: FootMan) -> bool: return one.s * __roads[a].at.x < one.s * __roads[b].at.x)
		for file in 4:
			__parts[row[file]].place = Vector2i([2, 0, 1][i], file)


## A runner goes to his place and looks the other way.
func __form_up(one: FootSide, man: FootMan, charge: int) -> void:
	var road := __roads[man]
	var part := __parts[man]
	if part.fell != "":
		__gets_up(one, man)
	__hurry(road, __slot(one, part.place, charge), one)
	road.pivot(__front(one), one.haste)
	road.stand("STANDBY", 16, 14)


## To `to` at the run, the last of it at a quick walk; he turns to it first if he looks elsewhere.
func __hurry(road: Road, to: Vector2, one: FootSide) -> void:
	var far := road.at.distance_to(to)
	var want := rad_to_deg((to - road.at).angle_to(Vector2(0.0, -1.0)))
	var runs: bool = String(road.shown[-1][0]).begins_with("CHARGE")
	if not runs and far > 0.4 and absf(wrapf(want - road.yaw, -180.0, 180.0)) > (LEANS if far > 2.4 else Road.PIVOT_FROM):
		road.pivot(want, one.haste)
	if far > 2.4:
		road.go("CHARGE", road.at.lerp(to, 1.0 - 1.4 / far), road.meet("CHARGE", "MARCH").x, Vector3(1.0 if runs else 0.4, 1.0, 0.6), 0 if runs else 6)
	road.go("MARCH", to, road.phase * road.steps["MARCH"].frames, Vector3(1.7 if far > 2.4 else 0.2, one.trots, 0.5), 5)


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
	for man: FootMan in __roads:
		var road := __roads[man]
		print("%s ends at %.2f, %.2f looking %.0f" % [__name(man), road.at.x, road.at.y, road.yaw])
	print("%d frames, all stand on %d; %d thrown down" % [__roads[men[0]].now(), __roads[men[0]].now() - 45, __stopped])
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
	return "%s %s %d%d" % ["our" if man.side > 0.0 else "their", man.way, man.rank, man.file]
