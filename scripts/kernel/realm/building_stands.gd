class_name BuildingStands
extends News
## The artisans have finished a building of a manor (Artisans.advance_works).

var cell := -1
var building := ""


static func _of(p_cell: int, p_building: String) -> BuildingStands:
	var out := BuildingStands.new()
	out.cell = p_cell
	out.building = p_building
	return out
