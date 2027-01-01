class_name NoRoomForCamp
extends News
## A camp could not go up where its regiment came to stand (CampSystem.work_substep).

var regiment := ""
var why: Dictionary = {}   ## a message


static func _of(p_regiment: String, p_why: Dictionary) -> NoRoomForCamp:
	var out := NoRoomForCamp.new()
	out.regiment = p_regiment
	out.why = p_why.duplicate(true)
	return out
