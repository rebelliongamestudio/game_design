class_name WallStands
extends News
## A town wall the crown paid for is finished (TownWalls.work_day).

var town := ""


static func _of(p_town: String) -> WallStands:
	var out := WallStands.new()
	out.town = p_town
	return out
