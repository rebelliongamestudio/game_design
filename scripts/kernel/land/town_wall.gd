class_name TownWall
extends StateRecord
## The wall the crown has paid for round one town: Town.wall (TownWalls begins it,
## works on it a day at a time and says what it is worth). A StateRecord (docs/architecture/
## KERNEL_INTERNALS.md §4): read its fields, write it only through its methods, on the record
## Land.wall_to_write hands out. It stays with the town, whoever holds it.

var town := ""  ## its code
var begun := 0  ## the absolute day it was ordered
var days := 0  ## the days of work it takes, as they were when it was ordered
@export_group(_UNLESS_AT_REST)
var done := 0  ## the days of work done
var built := 0  ## the absolute day it stood; 0 while it is in building


func _init(p_town := "", p_begun := 0, p_days := 0) -> void:
	town = p_town
	begun = p_begun
	days = p_days


func stands() -> bool:
	return built > 0


func days_left() -> int:
	return maxi(days - done, 0)


## A day's work, on absolute day `today`; true when the wall stands with it.
func work(today: int) -> bool:
	touch()
	done += 1
	if done < days:
		return false
	built = today
	return true
