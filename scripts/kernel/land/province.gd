class_name Province
extends Place
## A province as the reign has it: its realm is its parent. `children` are its towns, and the manors that lie in it and
## in no town's country. The map's own row of it is MapProvince.

@export_group(_SAVED_BY_HAND)
var manors: Array[int] = []   ## every manor in it, through its towns too, by cell; Land.move keeps it
var rural := -1               ## people on its land, -1 where the map does not say; Land.set_people writes it
var urban := -1               ## people in its towns, the same
var road := NONE              ## the tick its road was built (ProvinceRoads), NONE without one; it stays when the province changes hands
var stripped := 0             ## how bare the hosts that fed there left its land, per mille (Forage)
var wealth := NONE            ## 0 poor, 1 middling, 2 rich, as the last month's settlement had it (Intel); NONE for one with no people


func clone() -> StateRecord:
	var out := super() as Province
	out.manors = manors.duplicate()
	out.rural = rural
	out.urban = urban
	out.road = road
	out.stripped = stripped
	out.wealth = wealth
	return out


func fingerprint() -> int:
	return hash([super(), rural, urban, road, stripped, wealth])
