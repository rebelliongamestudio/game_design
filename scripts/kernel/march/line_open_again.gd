class_name LineOpenAgain
extends News
## A line that was barred (LineBarred) brings food again: the regiment has passed the town.

var regiment := ""
var town := ""


static func _of(p_regiment: String, p_town: String) -> LineOpenAgain:
	var out := LineOpenAgain.new()
	out.regiment = p_regiment
	out.town = p_town
	return out
