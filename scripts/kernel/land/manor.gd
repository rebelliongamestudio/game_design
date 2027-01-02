class_name Manor
extends Place
## A manor as the reign has it: whose it is, what stands and rises on it, what it works at. Land alone writes it. The
## map's own row of it is ManorPlace.

@export_group(_SAVED_BY_HAND)   # Land saves of each manor what is not as the map has it
var house := ""                    ## the family that was given it; "" while it is its province's house's (MapManors.owner_of)
var buildings: Array[String] = []  ## what stands (data/economy/manor_buildings.csv), in the order raised
var works: Array[ManorWork] = []   ## what goes up, in the order begun; its own, shared with no other state
var focus := ""                    ## the chief good it was set to work at (manor_focus.csv); "" for its land's own
var focus_since := 0               ## the tick that was set on
var rate := _IN_FULL                ## what its war workshop runs at, per mille
var idle: Array[String] = []       ## of its buildings those that stand idle this month: their inputs went unpaid

const _IN_FULL := 1000


func clone() -> StateRecord:
	var out := super() as Manor
	out.house = house
	out.buildings = buildings.duplicate()
	for work in works:
		out.works.append(work.clone() as ManorWork)
	out.focus = focus
	out.focus_since = focus_since
	out.rate = rate
	out.idle = idle.duplicate()
	return out


func fingerprint() -> int:
	return hash([super(), house, buildings, works.map(func(work: ManorWork) -> int: return work.fingerprint()), focus, focus_since, rate, idle])


## The work it was set to, as the save keeps it under its cell.
func _saved_focus() -> Dictionary:
	return {"focus": focus, "since": focus_since}


## Where its work on `building` stands in `works`, or -1.
func work_at(building: String) -> int:
	return works.find_custom(func(work: ManorWork) -> bool: return work.building == building)
