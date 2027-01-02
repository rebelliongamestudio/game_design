class_name UnitToll
extends StateRecord
## What a day's fighting did to a unit: men, and points of morale.

var dead := 0
var wounded := 0
var morale := 0
@export_group(_UNLESS_AT_REST)
var reason: Variant = null
