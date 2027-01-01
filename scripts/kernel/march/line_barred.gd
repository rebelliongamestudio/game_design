class_name LineBarred
extends News
## The town that supplies a regiment lies ahead of its march now, and nothing comes from it (SupplyLines.FRONT).

var regiment := ""
var town := ""


static func _of(p_regiment: String, p_town: String) -> LineBarred:
	var out := LineBarred.new()
	out.regiment = p_regiment
	out.town = p_town
	return out
