class_name Map3DFootFilm
extends Resource
## The roads of one clash of two units of foot, baked from the staging Samuel has approved (tools/map3d/foot_bake.gd):
## for each of the MEN road `r` = side × SIDE + rank × FILES + file of its man, and for each frame, where he is (model
## metres of the staging, x the right of side 0 and z behind it), which way he looks, what he does and where a foot of
## his is held; and what is seen and heard of the blows. The map plays it (Map3DBattleFoot); it computes no road.
## View-only.

const SIDE := 12
const FILES := 4
const MEN := SIDE * 2
const PLAIN := -(1 << 62)  ## udeg of a frame that is no turn on the spot

@export var frames := 0  ## a man's road is this long
@export var roads_hash := ""  ## foot_check.gd's hashes of the staging it was baked from
@export var events_hash := ""
@export var clips := PackedStringArray()
@export var pos := PackedVector2Array()  ## man × frames + f, as are the next six
@export var yaw := PackedFloat32Array()  ## degrees; 0 looks to -z
@export var clip := PackedByteArray()  ## an index of `clips`
@export var at := PackedFloat32Array()  ## the frame in the clip; the share of it, in a turn on the spot
@export var blend := PackedByteArray()
@export var udeg := PackedInt64Array()
@export var begins := PackedInt32Array()
@export var feet := PackedInt32Array()  ## (man × frames + f) × 2 + side of the foot, in order
@export var feet_at := PackedFloat32Array()  ## twelve to a `feet`: the foot in the man's own frame
@export var next := PackedInt32Array()  ## road `r` ends where road `next[r]` of its side begins
@export var event_frame := PackedInt32Array()
@export var event_at := PackedVector3Array()  ## x, height, z as `pos`
@export var event_burst := PackedStringArray()  ## "" none
@export var event_size := PackedFloat32Array()  ## of a man's height
@export var event_sound := PackedStringArray()  ## "" none

var __feet: Dictionary = {}  ## a key of `feet` -> its place there; built on the first look


## The road of the man of `rank` and `file` of side `side`.
static func road_of(side: int, rank: int, file: int) -> int:
	return side * SIDE + rank * FILES + file


## The road `cycles` clashes on for the man who began on `road`.
func after(road: int, cycles: int) -> int:
	for i in cycles % __period(road):
		road = next[road]
	return road


## How many clashes until the man of `road` is on it again.
func __period(road: int) -> int:
	var at_road := next[road]
	var out := 1
	while at_road != road and out < MEN:
		at_road = next[at_road]
		out += 1
	return out


## Where the man of `road` is on frame `f`, stage metres.
func place(road: int, f: int) -> Vector2:
	return pos[road * frames + f]


func looks(road: int, f: int) -> float:
	return yaw[road * frames + f]


## What he does on frame `f`, as Map3DFootFrame.pose takes it.
func what(road: int, f: int) -> Array:
	var i := road * frames + f
	if udeg[i] == PLAIN:
		return [clips[clip[i]], at[i], int(blend[i])]
	return [clips[clip[i]], at[i], int(blend[i]), udeg[i]]


## The frame the clip he is in on frame `f` was begun on.
func begun(road: int, f: int) -> int:
	return begins[road * frames + f]


## Where the foot `side` is held on frame `f` in his own frame; null where his clip has it.
func foot(road: int, f: int, side: int) -> Variant:
	if __feet.is_empty():
		for k in feet.size():
			__feet[feet[k]] = k
	var k: int = __feet.get((road * frames + f) * 2 + side, -1)
	if k < 0:
		return null
	var v := feet_at.slice(k * 12, k * 12 + 12)
	return Transform3D(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), Vector3(v[6], v[7], v[8]), Vector3(v[9], v[10], v[11]))
