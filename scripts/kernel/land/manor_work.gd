class_name ManorWork
extends StateRecord
## One building going up on a manor (Manor.works; ManorBuildings begins, hurries and ends them). A StateRecord
## (docs/architecture/KERNEL_INTERNALS.md §4); the save keeps them by manor.

const NOT_STEPPED := -1
const DAY := 1000  ## a day's progress at the plain pace

var cell := 0
var building := ""  ## a row of data/economy/manor_buildings.csv
var start := 0  ## the day it was begun
var days := 0  ## what it takes at the plain pace
@export_group(_UNLESS_AT_REST)
## Its progress at the artisans' pace, DAY a day at the plain one; NOT_STEPPED until its first day
## was settled, when the days since `start` stand for it.
var done := NOT_STEPPED


func _init(p_cell := 0, p_building := "", p_start := 0, p_days := 0) -> void:
	cell = p_cell
	building = p_building
	start = p_start
	days = p_days


## How far along it is on absolute day `today`, 0..1.
func progress(today: int) -> float:
	if days <= 0:
		return 1.0
	if done != NOT_STEPPED:
		return clampf(float(done) / (float(days) * DAY), 0.0, 1.0)
	return clampf(float(today - start) / float(days), 0.0, 1.0)


## Its progress on absolute day `today`: until its first day was settled, the days since `start` at the plain pace.
func progress_on(today: int) -> int:
	return maxi(today - start, 0) * DAY if done == NOT_STEPPED else done


## The days it still needs from absolute day `today`, at `speed` a day.
func days_left(today: int, speed: int) -> int:
	return maxi(ceili(float(days * DAY - progress_on(today)) / float(maxi(speed, 1))), 0)


## As the save keeps it under its manor's cell: {building, start, days, done once it was stepped}.
func saved_on_its_manor() -> Dictionary:
	var row := to_dict()
	row.erase("cell")
	return row
