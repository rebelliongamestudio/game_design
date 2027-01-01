class_name CampBurningOver
extends News
## A regiment's errand to burn a host's camp has come to its end (CampBurning.day_step).

var said: Dictionary = {}   ## how, a message: one of CampBurning's ends


## The news that brings `p_said` to the king.
static func _of(p_said: Dictionary) -> CampBurningOver:
	var out := CampBurningOver.new()
	out.said = p_said.duplicate(true)
	return out
