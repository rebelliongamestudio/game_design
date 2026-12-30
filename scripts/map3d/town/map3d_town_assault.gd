class_name Map3DTownAssault
extends RefCounted
## What the besiegers of a town have done to its wall, for the layer that draws it (Map3DLayerWalls):
## the side they come from, whether the wall is breached there, and whether they are on ladders.

## The way from the town's middle to that side, a unit vector.
var way := Vector2.ZERO
var breached := false
var scaled := false


func _init(p_way: Vector2, p_breached: bool, p_scaled: bool) -> void:
	way = p_way
	breached = p_breached
	scaled = p_scaled


func same(other: Map3DTownAssault) -> bool:
	return other != null and way == other.way and breached == other.breached and scaled == other.scaled
