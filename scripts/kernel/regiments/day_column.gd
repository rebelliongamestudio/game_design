class_name DayColumn
extends Regiment
## A regiment on the march today, as the day's movement phase found it: a courier or a change of
## route later in the day does not replace the order it walks by (ArmyMarch.march_columns). A
## part of the day under way (DayResolution.march_entries).

const TODAY: Array[String] = ["finish_today", "day_budget_m"]
const WALKED: Array[String] = ["day_walked_m", "day_detoured", "march_step", "sets_out_at"]

var finish_today := false  ## its budget reaches the end of its road
var day_budget_m := 0  ## what it may walk today
var day_walked_m := 0
var day_detoured := false  ## it went round somebody
var sets_out_at := 0  ## the tactical step it sets out at: later than the first while its camp comes down
var march_step: Array[int] = []  ## the last it walked, [absolute day, substep]; [] before the first


func _always() -> Array[String]:
	return super() + TODAY


func _sometimes() -> Array[String]:
	return super() + WALKED


## A camp is the regiment's and not the column's: whoever is on the road has none.
static func of_unit(unit: Regiment, budget_m: int, sets_out := 0) -> DayColumn:
	var column := DayColumn.new()
	column.read(unit.to_dict())
	column.unset("camp_state")
	column.day_budget_m = budget_m
	column.sets_out_at = sets_out
	if sets_out > 0:
		column.march.departure = null   # what waited for the camp is the march it is on
	return column
