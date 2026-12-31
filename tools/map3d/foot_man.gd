extends RefCounted
## One man of the stage in foot_review.gd: his place, his road and what he does on it.

const FPS := 30.0
const STAND_S := 1.0
const WALK := 0.0458     ## metres a frame, as the clips' own feet go (passing.py, PACE)
const RUN := 0.126
const PACE: Dictionary[String, float] = {"CHARGE": RUN, "SIDE_RIGHT": 0.03665, "ROOF_RIGHT": 0.03665, "SIDE_LEFT": 0.03291, "ROOF_LEFT": 0.03291}

var fig: Node3D
var anim: AnimationPlayer
var side := 1.0        ## 1 ours (he goes to -Z), -1 theirs
var file := 0
var rank := 0
var x := 0.0
var z := 0.0           ## where he starts
var loop := "MARCH"    ## what he walks in
var blow := ""         ## the family of blows he has: CHARGE, ADVANCE, LOW, ROOF, or none
var turn := 0.0        ## how far his front is turned from the unit's, degrees
var pace := WALK       ## metres a frame
var runs_at := -1      ## the frame he breaks into the run, -1 for never
var acts: Array[Array] = []  ## [first frame, clip] of his blows, in order
var free := 0          ## the first frame he is free for another
var clip := ""
var road: RefCounted = null  ## his road if it was made before the first frame (foot_road.gd), for the pairs that have one


## Gives him his part in a unit of twelve that is drawn up `way` (charge, flanks or turtle): what he walks in, how he
## looks and how he strikes, by his rank and file.
func takes_part(way: String, his_side: float, his_rank: int, his_file: int) -> void:
	side = his_side
	rank = his_rank
	file = his_file
	var end := -1 if file == 0 else (1 if file == 3 else 0)  # the unit's left end, its right end
	if way == "charge":
		blow = "CHARGE"
		return
	blow = "ADVANCE" if end == 0 else ""
	if way == "flanks" and end != 0:
		loop = "SIDE_RIGHT" if end < 0 else "SIDE_LEFT"
		turn = 90.0 * -end
	if way == "turtle":
		blow = "LOW" if rank == 0 and end == 0 else ("ROOF" if rank == 1 and end == 0 else "")
		loop = ["LOW_WALK", "ROOF_WALK", "LOW_WALK_BACK"][rank]
		if rank == 1 and end != 0:
			loop = "ROOF_RIGHT" if end < 0 else "ROOF_LEFT"
			turn = 90.0 * -end
		elif end != 0:
			loop += ("_L" if end < 0 else "_R") if rank == 0 else ("_R" if end < 0 else "_L")
		if rank == 2:
			turn = 180.0


func gone(f: int) -> float:
	var walked := maxi(f - int(STAND_S * FPS), 0)
	return walked * pace if runs_at < 0 or f <= runs_at else (runs_at - int(STAND_S * FPS)) * pace + (f - runs_at) * RUN


func at(f: int) -> float:
	return z - side * gone(f)


func running(f: int) -> bool:
	return runs_at >= 0 and f >= runs_at


## How fast a clip is played, so that its feet go as he does.
func speed(clip_name: String) -> float:
	return 1.0 if clip_name == "STANDBY" or clip_name.begins_with("CHARGE") else pace / float(PACE.get(clip_name, WALK))


func frames(clip_name: String) -> int:
	return int(anim.get_animation(Map3DAnimator.clip_named(anim, clip_name)).length * FPS / speed(clip_name))
