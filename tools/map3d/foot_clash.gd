extends RefCounted
## A charge that runs into the closed formation, for the stage in foot_review.gd: frame by frame, who is thrown down,
## who gets through and who is only shaken. Most of the men who charge go down at the shields; of the formation most
## take the shock and close up again, and a few go down. The numbers here are the stage's, not the game's.

const FootMan := preload("res://tools/map3d/foot_man.gd")
const LAST := 900
const MET := 9             ## frames into its clip a man meets the other (passing.py, MET)
const REACH := 0.95        ## metres between two men, along the road, when a runner is stopped at a shield
const OVER := 1.7          ## and from a man on the ground, when the next one goes down over him
const DRIFT := 0.045       ## metres a frame a runner gives way to the side
const WIDE := 0.95         ## metres to the side a runner still shakes a man at
## What becomes of each man who charges, by rank and file: [the lane he takes, what he does]. Lane 0 is outside the
## formation's first file as he sees it, 4 outside its last; a lane beyond is further out. BACK: stopped at the shields
## and thrown on his back; DEEP: the same at the second rank; SIDE: thrown on his face; OVER: he goes down over the man
## before him; PASS: he gets through.
const RUNNERS: Array[Array] = [
	[[1, "BACK"], [2, "PASS"], [3, "BACK"], [4, "SIDE"]],
	[[0, "PASS"], [2, "DEEP"], [3, "OVER"], [4, "OVER"]],
	[[-0.6, "PASS"], [0, "PASS"], [1, "OVER"], [5.3, "PASS"]],
]
const DOWN: Array[Vector2i] = [Vector2i(0, 2), Vector2i(1, 1)]  ## of the formation: the rank and file that go down

var __runners: Array[FootMan] = []
var __block: Array[FootMan] = []
var __plan: Dictionary[FootMan, Array] = {}  ## runner -> [where he goes across, what becomes of him]
var __met: Dictionary[String, bool] = {}     ## the pairs that have met
var __halt: Dictionary[FootMan, int] = {}    ## a man thrown down -> the frame he stops
var __rise: Dictionary[FootMan, int] = {}    ## and the frame he begins to get up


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
		__plan[man] = [files[0] + (float(plan[0]) - 0.5) * room, plan[1]]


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
		for man in men:
			var step := steps[man][f]
			if __halt.has(man) and f >= __halt[man]:
				step = FootMan.WALK if man.up_at >= 0 and f >= man.up_at else 0.0
			var here := now[man]
			if __plan.has(man) and man.running(f) and step > 0.0:
				here.x = move_toward(here.x, __plan[man][0], DRIFT)
			roads[man].append(Vector2(here.x + __aside(man, here, now), here.y - man.side * step))
			spins[man].append(__spun(man, f))
	for man in men:
		man.track = roads[man]
		man.spin = spins[man]


## What a runner comes upon nine frames from now, which is when a clip begun now has its blow.
func __runner_meets(man: FootMan, f: int, now: Dictionary[FootMan, Vector2]) -> void:
	if not man.running(f) or __halt.has(man):
		return
	var way: String = __plan[man][1]
	if way == "OVER":
		for other in __runners:
			if __halt.has(other) and absf(now[other].x - now[man].x) < 0.6 and __ahead(man, other, now, 0.0) < OVER and other.rank < man.rank:
				__down(man, f, "CHARGE_FALL_SIDE")
				return
	for foe in __block:
		var pair := "%d %d" % [man.get_instance_id(), foe.get_instance_id()]
		if __met.has(pair) or __halt.has(foe) or absf(now[foe].x - float(__plan[man][0])) > WIDE:
			continue
		if __ahead(man, foe, now, foe.pace) > REACH:
			continue
		__met[pair] = true
		var stops := way in ["BACK", "SIDE", "OVER"] or (way == "DEEP" and foe.rank == 1)
		if stops and not __halt.has(man):
			__down(man, f, "CHARGE_FALL_SIDE" if way in ["SIDE", "OVER"] else "CHARGE_FALL_BACK")
		elif not stops and f >= man.free:
			man.act(f, "CHARGE_STRIKE")
		var file := foe.file
		if stops and Vector2i(foe.rank, file) in DOWN and f >= foe.free:
			__down(foe, f, "LOW_FALL_BACK" if foe.rank == 0 else "ROOF_FALL_BACK")
		elif f >= foe.free:
			foe.act(f, foe.loop + "_STRUCK")


## How far before `man` the other is along his road when the blow of a clip begun now lands.
func __ahead(man: FootMan, other: FootMan, now: Dictionary[FootMan, Vector2], pace: float) -> float:
	return man.side * (now[man].y - now[other].y) - MET * (FootMan.RUN + pace)


func __down(man: FootMan, f: int, clip: String) -> void:
	man.act(f, clip)
	__halt[man] = f + MET


## A man on the ground gets up when nobody of the other side is before him or over him any more.
func __get_up(f: int, now: Dictionary[FootMan, Vector2]) -> void:
	for man: FootMan in __halt:
		if __rise.has(man) or f < man.free + 8:
			continue
		var others := __block if man in __runners else __runners
		if others.any(func(o: FootMan) -> bool: return not __halt.has(o) and o.side * (now[o].y - now[man].y) > -1.6):
			continue
		var fell: String = man.acts[-1][1]
		__rise[man] = f
		man.up_at = man.act(f, "BRACE_RISE_BACK" if fell.begins_with("LOW") else ("STANDBY_RISE_SIDE" if fell.ends_with("SIDE") else "STANDBY_RISE_BACK"))
		man.loop = "MARCH"
		man.turn = 0.0
		man.pace = FootMan.WALK


## A man of the formation steps round one of his own who lies in his way.
func __aside(man: FootMan, here: Vector2, now: Dictionary[FootMan, Vector2]) -> float:
	if man not in __block or __halt.has(man):
		return 0.0
	for other in __block:
		var before := man.side * (here.y - now[other].y)
		if __halt.has(other) and other.file == man.file and before > -0.6 and before < 1.6:
			return 0.02 * signf(man.x - other.x + 0.01 * man.side) if absf(here.x - now[other].x) < 0.5 else 0.0
	return move_toward(here.x, man.x, 0.012) - here.x


## A man thrown on his face among the files lies along the road and not across it: he is turned back as he falls.
func __spun(man: FootMan, f: int) -> float:
	if man.acts.is_empty() or not __halt.has(man) or __plan.get(man, [0.0, ""])[1] != "OVER":
		return 0.0
	var share := smoothstep(0.0, 14.0, f - __halt[man])
	if __rise.has(man):
		share *= 1.0 - smoothstep(0.0, 30.0, f - __rise[man])
	return 55.0 * share
