class_name BuildingIdles
extends News
## A building that worked last month stands idle in the one to come: it could not be fed (IndustrySystem.settle_month).
## Told once for as long as it idles.

var cell := -1
var building := ""
var missing: Array = []   ## the goods it lacks (IndustrySystem.missing_of)


static func of(p_cell: int, p_building: String, p_missing: Array) -> BuildingIdles:
	var out := BuildingIdles.new()
	out.cell = p_cell
	out.building = p_building
	out.missing = p_missing
	return out
