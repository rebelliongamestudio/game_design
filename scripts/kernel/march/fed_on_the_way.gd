class_name FedOnTheWay
extends News
## A town of the crown's fed a column that passes it (TownsOnTheWay). Only the map shows it: no letter tells it.

var regiment := ""
var town := ""
var units := 0


static func _of(p_regiment: String, p_town: String, p_units: int) -> FedOnTheWay:
	var out := FedOnTheWay.new()
	out.regiment = p_regiment
	out.town = p_town
	out.units = p_units
	return out
