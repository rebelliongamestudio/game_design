class_name LearningOpens
extends News
## The king may choose what his realm learns at a tier it stands on (Learnings.tell_open). Told once for each tier.

var thing := ""   ## one of those he may choose from, a row of learning.csv: it says the axis and the tier


static func _of(p_thing: String) -> LearningOpens:
	var out := LearningOpens.new()
	out.thing = p_thing
	return out
