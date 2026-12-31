class_name SkimBook
extends StateRecord
## What one man has skimmed on each flow he governed (RealmData.skims) and has not been caught at: the truth, which the
## king learns by an audit alone. The save has it as the bare table.

## Flow -> whole gold.
var by_flow: Dictionary[String, int] = {}


func to_dict() -> Dictionary:
	return by_flow.duplicate()


func read(d: Dictionary) -> void:
	for flow: String in d:
		by_flow[flow] = int(d[flow])
