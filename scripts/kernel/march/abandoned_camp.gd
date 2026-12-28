class_name AbandonedCamp
extends StateRecord
## A finished camp that nobody lives in, where its regiment left it standing: an entry of
## GameState.abandoned_camps, in the order they were left (AbandonedCamps). A StateRecord
## (docs/architecture/KERNEL_INTERNALS.md §4). Its place tells it from every other: two never stand
## on one spot. It names no regiment and no side, for any army may live in it.

const ALWAYS: Array[String] = ["x_m", "y_m", "left_day"]

var x_m := 0
var y_m := 0
## The absolute day it was left.
var left_day := 0


func _init(at := Vector2i.ZERO, day := 0) -> void:
	x_m = at.x
	y_m = at.y
	left_day = day


func _always() -> Array[String]:
	return ALWAYS


func at() -> Vector2i:
	return Vector2i(x_m, y_m)
