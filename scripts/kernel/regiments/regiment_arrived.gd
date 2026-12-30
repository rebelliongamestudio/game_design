class_name RegimentArrived
extends News
## A regiment has come to rest where the king was not yet told of it (ArmyMarch.untold_arrivals).

var regiment := ""


static func of(p_regiment: String) -> RegimentArrived:
	var out := RegimentArrived.new()
	out.regiment = p_regiment
	return out
