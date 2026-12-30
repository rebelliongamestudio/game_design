class_name MarchData
extends SubjectData
## The regiments' supply lines and the camps they left standing. What is done with them: SupplyLines,
## AbandonedCamps. A regiment's own march, camp and stores are on its record (Regiment).

## Regiment code -> its line.
var supply_lines: Dictionary[String, SupplyLine] = {}
## The finished camps nobody lives in, in the order they were left.
var abandoned_camps: Array[AbandonedCamp] = []


## `line` in the place of the one regiment `code` has, or as its first.
func set_line(code: String, line: SupplyLine) -> void:
	_put(supply_lines, code, line)


## The line of regiment `code` to write, or null when it has none. Its change key has moved already, so a plain
## assignment to a field after it is seen by every cache.
func line_to_write(code: String) -> SupplyLine:
	if not supply_lines.has(code):
		return null
	var line := _edit(supply_lines, code) as SupplyLine
	line.touch()
	return line


func drop_line(code: String) -> void:
	if supply_lines.has(code):
		touch()
		supply_lines.erase(code)


func leave_camp(camp: AbandonedCamp) -> void:
	_add(abandoned_camps, camp)


## Drops the camps for which `gone` says so.
func forget_camps(gone: Callable) -> void:
	var kept := abandoned_camps.filter(func(camp: AbandonedCamp) -> bool: return not gone.call(camp))
	if kept.size() < abandoned_camps.size():
		touch()
		abandoned_camps.assign(kept)
