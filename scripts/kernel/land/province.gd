class_name Province
extends Place
## A province as the reign has it: its realm is its parent. `children` are its towns, and the manors that lie in it and
## in no town's country. The map's own row of it is MapProvince.

@export_group(SAVED_BY_HAND)
var manors: Array[int] = []   ## every manor in it, through its towns too, by cell; Land.move keeps it


func clone() -> StateRecord:
	var out := super() as Province
	out.manors = manors.duplicate()
	return out
