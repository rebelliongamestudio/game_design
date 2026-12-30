class_name Map3DRideTrack
extends RefCounted
## One rider's way through a clash of horse (Map3DBattleBout), by the second: the roads he rides, each a curve with the
## times at which he is at points of it, and between two of them he stands. Where he is, which way he looks and how fast
## he goes are a function of the second alone, so a stopped clock stops him and a day joined part-way finds him there.
## His speed runs smoothly through the times given (a monotone cubic), so a walk grows into a gallop. Positions are in
## the plane his road is laid in; Map3DBattleBout lays it in the world. View-only.


class Road:
	var way := Curve2D.new()
	var times := PackedFloat32Array()  ## of the points he is told to pass, the first and the last included
	var dists := PackedFloat32Array()  ## how far along they lie
	var slopes := PackedFloat32Array()  ## his speed at each
	var look := NAN  ## the yaw he keeps while he sidles into a place; NAN: he looks along the road
	var stays := false  ## at its end he stands as he came, and does not turn to the way he looks when he stands


	func metres(t: float) -> float:
		var i := __at(t)
		var h := times[i + 1] - times[i]
		var u := clampf((t - times[i]) / h, 0.0, 1.0)
		var a := (1.0 + 2.0 * u) * (1.0 - u) * (1.0 - u) * dists[i] + u * (1.0 - u) * (1.0 - u) * h * slopes[i]
		return a + u * u * (3.0 - 2.0 * u) * dists[i + 1] + u * u * (u - 1.0) * h * slopes[i + 1]


	func speed(t: float) -> float:
		var i := __at(t)
		var h := times[i + 1] - times[i]
		var u := clampf((t - times[i]) / h, 0.0, 1.0)
		var rise := (dists[i + 1] - dists[i]) / h
		return 6.0 * u * (1.0 - u) * rise + (1.0 - 4.0 * u + 3.0 * u * u) * slopes[i] + (3.0 * u * u - 2.0 * u) * slopes[i + 1]


	func __at(t: float) -> int:
		for i in range(1, times.size() - 1):
			if t < times[i]:
				return i - 1
		return times.size() - 2


	## The speeds at the points: none at either end, and between two of them no faster than the road bears.
	func settle() -> void:
		slopes.resize(times.size())
		for i in range(1, times.size() - 1):
			var before := (dists[i] - dists[i - 1]) / (times[i] - times[i - 1])
			var after := (dists[i + 1] - dists[i]) / (times[i + 1] - times[i])
			slopes[i] = 2.0 * before * after / maxf(before + after, 0.001)


var roads: Array[Road] = []
var yaw := 0.0  ## the way he looks when he stands, but between two roads of which the next says
var rears := PackedFloat32Array()  ## the seconds at which his horse goes up on its hind legs
var lances: Array[Vector2] = []  ## from when to when his lance is down


## Stands `at` where he is at the second `t`; his speed, world metres a second, 0 when he stands.
func stand(t: float, turn_s: float, at: Map3DPiece.Stand) -> float:
	var last: Road = null
	for road in roads:
		if t < road.times[0]:
			break
		last = road
	if last == null:
		at.be(roads[0].way.get_point_position(0), yaw)
		return 0.0
	var done := t - last.times[-1]
	if done < 0.0:
		var along := last.metres(t)
		var there := last.way.sample_baked_with_rotation(clampf(along, 0.01, last.way.get_baked_length() - 0.01))
		var look := last.look if not is_nan(last.look) else Map3DUnits.facing_yaw(there.x)
		at.be(there.origin, look)
		return last.speed(t)
	var end := last.way.get_baked_length()
	var came := last.look if not is_nan(last.look) else Map3DUnits.facing_yaw(last.way.sample_baked_with_rotation(maxf(end - 1.0, 0.0)).x)
	var share := clampf(done / turn_s, 0.0, 1.0)
	at.be(last.way.get_point_position(last.way.point_count - 1), came if last.stays else lerp_angle(came, yaw, smoothstep(0.0, 1.0, share)))
	return 0.0


## The seconds into the going up of his horse at `t`, NAN when it stands on four; it lasts `lasts` seconds.
func rearing(t: float, lasts: float) -> float:
	for from in rears:
		if t >= from and t < from + lasts:
			return t - from
	return NAN


## The seconds since his lance began to come down at `t`, NAN when it is up.
func couched(t: float) -> float:
	for lance in lances:
		if t >= lance.x and t < lance.y:
			return t - lance.x
	return NAN


## The second at which the last of his blows is over.
func last_blow() -> float:
	var last := 0.0
	for lance in lances:
		last = maxf(last, lance.y)
	return last
