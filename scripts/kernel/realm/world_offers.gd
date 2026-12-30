class_name WorldOffers
extends RefCounted
## What the model may move as it stands now, as figures and codes (WorldLedger.offered_fields): the order
## prompt words them (PromptBuilder).

var fields: Array[Field] = []
var own_provinces: Array[String] = []
## The rest of the realm's provinces, not the crown's to change.
var other_provinces: Array[String] = []
## The realm's largest towns, the largest first.
var towns: Array[String] = []


## One field of world_schema.csv that one answer may move, in the kernel's units.
class Field:
	## "<code>" stands where the model names the place.
	var path := ""
	## What it holds now; null where the path names no one place.
	var value: Variant = null
	## How far one answer may move it.
	var cap := 0.0


	func _init(p_path: String, p_value: Variant, p_cap: float) -> void:
		path = p_path
		value = p_value
		cap = p_cap
