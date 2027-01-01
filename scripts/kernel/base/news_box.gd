class_name NewsBox
extends StateRecord
## The inboxes of a reign: what has happened and is still to be read, for each subject that reads it when its turn in
## the day comes (NewsBus). Each news lies here as a save has it, a row with the name of its class, so that the state
## need not know who listens or what can happen. Saved with the reign; a copy of the state has its own.

@export_group(_UNLESS_AT_REST)
## Subject -> its rows, the oldest first; a subject with nothing to read has no entry.
var rows: Dictionary = {}


func put(subject: String, row: Dictionary) -> void:
	touch()
	(rows.get_or_add(subject, []) as Array).append(row)


## Everything that lies there for `subject`, which has read it now.
func empty(subject: String) -> Array:
	if not rows.has(subject):
		return []
	touch()
	var out: Array = rows[subject]
	rows.erase(subject)
	return out
