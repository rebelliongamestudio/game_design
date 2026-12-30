class_name SiegeData
extends SubjectData
## What the sieges keep. Only the sieges' own files name it; everybody else asks Siege, SiegeGround and the rest.

## The record of each besieged town, by its id "s<n>".
var sieges: Dictionary[String, Siege] = {}
## The last number given.
var siege_next_id := 0


## Keeps the new `siege`; its id.
func open(siege: Siege) -> String:
	touch()
	siege_next_id += 1
	put("s%d" % siege_next_id, siege)
	return "s%d" % siege_next_id


## Keeps `siege` under `id`.
func put(id: String, siege: Siege) -> void:
	_put(sieges, id, siege)


## Record `id`, to be written; null for none.
func siege_to_write(id: String) -> Siege:
	return _edit(sieges, id) as Siege


## Record `id` is closed.
func end(id: String) -> void:
	_drop(sieges, id)
