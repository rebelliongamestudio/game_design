class_name Province
extends Place
## A province as the reign has it: its realm is its parent. `children` are its towns, and the manors that lie in it and
## in no town's country. The map's own row of it is MapProvince.

@export_group(SAVED_BY_HAND)
var manors: Array[int] = []   ## every manor in it, through its towns too, by cell; Land.move keeps it
var rural := -1                ## people on its land, -1 where the map does not say; Land.set_people writes it
var urban := -1                ## people in its towns, the same


func clone() -> StateRecord:
	var out := super() as Province
	out.manors = manors.duplicate()
	out.rural = rural
	out.urban = urban
	return out


func fingerprint() -> int:
	return hash([super(), rural, urban])
