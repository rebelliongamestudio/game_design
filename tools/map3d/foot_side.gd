extends RefCounted
## One of the two sides in the clash of foot_clash.gd: how its twelve are drawn up and what they do in it. A side either
## charges (`runs`) or presses on in its formation at the walk, never charging: the men who guard the flanks, and the
## closed formation. The numbers are the stage's, not the game's.

const FootMan := preload("res://tools/map3d/foot_man.gd")

## Of the two that press on: metres between two files, metres its ranks stand behind the first, and how far a man of the
## outer files and of the inner goes out to the side for the foe to come through. The closed formation's last rank looks
## back and leans away, so it stands closer.
const ROOM: Dictionary[String, float] = {"turtle": 1.0, "flanks": 1.1}
const DEEP: Dictionary[String, Array] = {"turtle": [0.0, 0.95, 1.55], "flanks": [0.0, 1.1, 2.2]}
const ASIDE: Dictionary[String, Array] = {"turtle": [0.32, 0.12], "flanks": [0.3, 0.1]}
const SHIFT := 0.31        ## metres it goes to its own right for a foe who presses on as well: file goes between file
const BETWEEN := 0.5       ## metres its front is off the line then, as the two meet
const REACH := 0.95        ## metres between two men, along the road, when a runner strikes as he goes by

## The gap between two files each runner makes for, by his rank and file: 1 to 3, as he sees them; the second number is how
## many go before him there. Nobody overtakes the man before him.
const LANES: Dictionary[Vector2i, Vector2i] = {
	Vector2i(0, 1): Vector2i(1, 0), Vector2i(1, 0): Vector2i(1, 1), Vector2i(2, 0): Vector2i(1, 2),
	Vector2i(1, 1): Vector2i(2, 0), Vector2i(1, 2): Vector2i(2, 1), Vector2i(2, 1): Vector2i(2, 2), Vector2i(2, 2): Vector2i(2, 3),
	Vector2i(0, 2): Vector2i(3, 0), Vector2i(1, 3): Vector2i(3, 1), Vector2i(2, 3): Vector2i(3, 2),
}
## The two of the first rank of a charge who are stopped, in the first clash and the second: [how he goes down in the end,
## "" if he does not, the frames he is behind the other]. By a formation: both go down.
const STOPPED: Array[Dictionary] = [
	{Vector2i(0, 3): ["STANDBY_FALL_BACK", 0], Vector2i(0, 0): ["STANDBY_FALL_SIDE", 4]},
	{Vector2i(0, 0): ["STANDBY_FALL_BACK", 0], Vector2i(0, 3): ["STANDBY_FALL_BACK", 4]},
]
## By another charge: the end men of the two first ranks run into each other, and of each two one goes down; ours, theirs.
const DUELS: Array[Array] = [
	[{Vector2i(0, 0): ["STANDBY_FALL_BACK", 4], Vector2i(0, 3): ["", 0]}, {Vector2i(0, 3): ["STANDBY_FALL_BACK", 0], Vector2i(0, 0): ["", 4]}],
	[{Vector2i(0, 3): ["", 4], Vector2i(0, 0): ["STANDBY_FALL_BACK", 0]}, {Vector2i(0, 0): ["", 0], Vector2i(0, 3): ["STANDBY_FALL_BACK", 4]}],
]
## Of the men who guard the flanks, when both sides press on: the last of the file the foe has on its outside.
const CAUGHT := Vector2i(2, 3)

var men: Array[FootMan] = []
var way := ""              ## charge, flanks or turtle
var runs := false
var s := 1.0               ## the way it goes now: 1 to -Z
var room := 0.0
var deep: Array = []
var aside: Array = []
var shift := 0.0
var off := 0.0             ## metres its front is off the line of the clash as the two meet
var goes := 0.0            ## metres its front goes to the first clash, and on from it (of those who press on)
var haste := 0.32          ## the share of its own time a turn on the spot takes a man of it
var trots := 1.6           ## how fast he marches the last steps to his place, to the clip's own pace
var stopped: Array = STOPPED
var foe: RefCounted = null
var salt := ""             ## for the chances of its men, where the two sides would else have the same


func _init(his_men: Array[FootMan]) -> void:
	men = his_men
	way = men[0].way
	s = men[0].side
	runs = way == "charge"


func meets(other: RefCounted) -> void:
	foe = other
	if runs:
		off = REACH if not other.runs else REACH / 2.0
		if other.runs:
			stopped = DUELS[0 if men[0].side > 0.0 else 1]
		elif other.way == "flanks":  # they are round at once, he is slow to turn and to form up
			haste = 0.75
			trots = 1.1
	else:
		room = ROOM[way]
		deep = DEEP[way]
		aside = ASIDE[way]
		goes = 6.2
		shift = 0.0 if other.runs else SHIFT
		off = 0.0 if other.runs else BETWEEN
	if runs == other.runs and men[0].side < 0.0:
		salt = "|theirs"
