extends RefCounted
## One man of the stage in foot_review.gd: his place, his road and what he does on it.

const FPS := 30.0
const STAND_S := 1.0
const WALK := 0.0458     ## metres a frame, as the clips' own feet go (passing.py, PACE)
const RUN := 0.118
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
var tempo := 1.0       ## how fast he falls and gets up, so that no two do it together
var clip := ""
var track := PackedVector2Array()  ## where he is on every frame, if his road was worked out (foot_clash.gd): x, z
var spin := PackedFloat32Array()   ## and how far he is turned further, degrees
var then: Array[Array] = []  ## [first frame, loop] of what he goes over to later: `goes_on`
var up_at := -1        ## the frame he walks on after he was thrown down


func gone(f: int) -> float:
	if not track.is_empty():
		return absf(at(f) - z)
	var walked := maxi(f - int(STAND_S * FPS), 0)
	return walked * pace if runs_at < 0 or f <= runs_at else (runs_at - int(STAND_S * FPS)) * pace + (f - runs_at) * RUN


func at(f: int) -> float:
	return z - side * gone(f) if track.is_empty() else track[mini(f, track.size() - 1)].y


func across(f: int) -> float:
	return x if track.is_empty() else track[mini(f, track.size() - 1)].x


func turned(f: int) -> float:
	return turn if spin.is_empty() else turn + spin[mini(f, spin.size() - 1)]


func running(f: int) -> bool:
	return runs_at >= 0 and f >= runs_at and (up_at < 0 or f < up_at)


## How fast a clip is played, so that its feet go as he does; a fall and a rise go as they were made.
func speed(clip_name: String) -> float:
	if clip_name.contains("_FALL_") or clip_name.contains("_RISE_"):
		return tempo
	if clip_name == "STANDBY" or clip_name.begins_with("CHARGE"):
		return 1.0
	return pace / float(PACE.get(clip_name.trim_suffix("_STRUCK"), WALK))


## What he walks or stands in on frame f; at the common pace once he has left his unit's.
func goes_on(f: int) -> void:
	for change in then:
		if f >= change[0]:
			loop = change[1]
			pace = WALK


## He does `clip_name` from frame f on, and is not free before its end.
func act(f: int, clip_name: String) -> int:
	acts.append([f, clip_name])
	free = f + frames(clip_name)
	return free


func frames(clip_name: String) -> int:
	return int(anim.get_animation(Map3DAnimator.clip_named(anim, clip_name)).length * FPS / speed(clip_name))
