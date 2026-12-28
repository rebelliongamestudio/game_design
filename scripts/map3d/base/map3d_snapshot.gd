class_name Map3DSnapshot
extends RefCounted
## What a day of the camps is on the map (CampMapBridge makes it, Map3DView.apply_snapshot
## hands it on): copies, so no view holds a live record.

## A regiment's camp, and whether the regiment fights.
class Camp:
	extends RefCounted
	var stands := Regiment.Camp.new()
	var under_attack := false

	func _init(p_stands: Regiment.Camp = null, p_under_attack := false) -> void:
		if p_stands != null:
			stands = p_stands
		under_attack = p_under_attack


var camps: Dictionary[String, Camp] = {}  ## by regiment, those the crown sees
var abandoned_camps: Array[Vector2i] = []  ## where a camp stands that nobody lives in, whole metres, as the crown knows
var absolute_day := 0
var day_committed := false  ## the day's columns march already (DayResolution.has_marched)


func _init(p_day := 0) -> void:
	absolute_day = p_day
