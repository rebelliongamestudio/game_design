class_name MarchDay
extends RefCounted
## A unit's day on the road as it is told ahead (ArmyMarch.day_walk_of).

var code := ""
## From where it stands to where the day leaves it, by the corners between; that point alone for one that stays.
var road := PackedVector2Array()
## The metres it walks in a whole day.
var metres := 0
## The share of the day after which it sets out.
var starts := 0.0
var __length := 0.0


func _init(p_code: String, from: Vector2i, walked: MarchWalk, budget_m: int) -> void:
	code = p_code
	var points: Array = walked.passed + [walked.at]
	road = PackedVector2Array([Vector2(from)] + points.map(func(point: Vector2i) -> Vector2: return Vector2(point)))
	__length = MarchRoute.length_from(from, points)
	metres = maxi(budget_m, ceili(__length))
	starts = walked.starts


## Where it is once `share` of the day has gone by.
func at(share: float) -> Vector2:
	return MarchRoute.along(road, minf(_walked_m(share) / __length, 1.0)) if __length > 0.0 else road[0]


## The metres it has walked by then, on a road without end.
func _walked_m(share: float) -> float:
	return metres * maxf(share - starts, 0.0) / maxf(1.0 - starts, 0.001)


## Whether the day takes it anywhere.
func moves() -> bool:
	return __length > 0.0
