class_name PersonRecord
extends StateRecord
## What the crown has caught one person at: a row of PeopleData.records by their id. It is never wiped.

## Each a message, the oldest first.
var lines: Array[Dictionary] = []


func add(line: Dictionary) -> void:
	touch()
	lines.append(line)
