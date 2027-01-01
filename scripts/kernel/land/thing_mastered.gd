class_name ThingMastered
extends News
## The player's realm has mastered what the king chose for it to learn (Learnings.settle_day).

var thing := ""   ## a row of learning.csv


static func _of(p_thing: String) -> ThingMastered:
	var out := ThingMastered.new()
	out.thing = p_thing
	return out
