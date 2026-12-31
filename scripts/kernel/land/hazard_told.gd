class_name HazardTold
extends News
## What a hazard has cost a regiment in a month (ArmySystem.settle_hazards), or that one the crown knows is over
## (Hazards.settle_month).

var said: Dictionary = {}   ## a message


static func of(p_said: Dictionary) -> HazardTold:
	var out := HazardTold.new()
	out.said = p_said.duplicate(true)
	return out
