extends RefCounted
## One man of the stage in foot_review.gd: his place in his unit and his part in it.

var fig: Node3D
var anim: AnimationPlayer
var side := 1.0        ## 1 ours (he goes to -Z), -1 theirs
var way := ""          ## what his unit does: charge, flanks or turtle
var file := 0
var rank := 0
var loop := "MARCH"    ## what he walks in
var turn := 0.0        ## how far his front is turned from the unit's, degrees
var road: RefCounted = null  ## made before the first frame (foot_road.gd)


## Gives him his part in a unit of twelve that is drawn up `his_way`: what he walks in and how he looks, by his rank and
## file.
func takes_part(his_way: String, his_side: float, his_rank: int, his_file: int) -> void:
	way = his_way
	side = his_side
	rank = his_rank
	file = his_file
	var end := -1 if file == 0 else (1 if file == 3 else 0)  # the unit's left end, its right end
	if way == "flanks" and end != 0:
		loop = "SIDE_RIGHT" if end < 0 else "SIDE_LEFT"
		turn = 90.0 * -end
	if way == "turtle":
		loop = ["LOW_WALK", "ROOF_WALK", "LOW_WALK_BACK"][rank]
		if rank == 1 and end != 0:
			loop = "ROOF_RIGHT" if end < 0 else "ROOF_LEFT"
			turn = 90.0 * -end
		elif end != 0:
			loop += ("_L" if end < 0 else "_R") if rank == 0 else ("_R" if end < 0 else "_L")
		if rank == 2:
			turn = 180.0
