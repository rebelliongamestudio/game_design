class_name Map3DSiegeEngine
extends Map3DSiegeSign
## One siege engine before a besieged town (scenes/models/buildings/trebuchet.tscn): a counterweight trebuchet, drawn
## and ready; or the trestle with the besiegers' ladders (ladders_begun.tscn, ladders_ready.tscn); or the mouth of their mine (mine_mouth.tscn). It is of the figures' world and no place in proportion, as a camp is. The model is one mesh, laid on the
## land by its shader as a camp's is (Map3DLaidGround): the engine leans with the slope under it, as far as LEAN, and
## what lies beside it lies on the ground. It throws towards its -Z, and the
## mine runs that way. Map3DSiegeEngines says which stand, and where.

const KIND := "trebuchet"  ## its key in the art table
const PATH: Texture2D = preload("res://assets/3D/buildings/siege_ground/siege_path.png")
const PATH_WIDE := 3.6  ## how wide the picture of the path to it is laid, the model's metres
const LEAN := 0.14  ## the steepest slope it leans with, rise over run

var kind := KIND
var towards := Vector2.UP  ## the way it throws
var trod := Vector2.INF  ## where the path its men have trodden to it comes from, world XZ; INF for none


## The engine, not yet in the tree; null where there is none.
static func make(what := KIND) -> Map3DSiegeEngine:
	var out := of(what) as Map3DSiegeEngine
	if out != null:
		out.kind = what
	return out


## The slope of the land under one at `at` that throws `towards` (a unit vector): across its line and along it, to its
## right and to its back, rise over run. `half` is half its length, world metres.
static func slope_at(at: Vector2, towards: Vector2, half: float, height_at: Callable) -> Vector2:
	var right := Vector2(-towards.y, towards.x)
	var rise := func(way: Vector2) -> float:
		return (float(height_at.call(at + way * half)) - float(height_at.call(at - way * half))) / (2.0 * half)
	return Vector2(rise.call(right), rise.call(-towards))


## Stands it at `place` (world XZ), `k` world metres to one of its own, throwing `towards` (a unit vector).
func lay(place: Vector2, to: Vector2, k: float, height_at: Callable) -> void:
	_k = k
	towards = to
	var level := float(height_at.call(place))
	var slope := slope_at(place, towards, reach_m * k * 0.7, height_at).clampf(-LEAN, LEAN)
	var right := Vector2(-towards.y, towards.x)
	var x := Vector3(right.x, slope.x, right.y).normalized()
	var z := Vector3(-towards.x, slope.y, -towards.y)
	var y := z.cross(x).normalized()
	transform = Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * k), Vector3(place.x, level, place.y))
	var lift_at := func(p: Vector2) -> float:
		var land := float(height_at.call(place + (right * p.x - towards * p.y) * k)) - level
		return land / k - slope.dot(p)
	var lifts := Map3DLaidGround.lay(_worn, _mesh, reach_m * 1.1, lift_at)
	var earth: Decal = $Earth
	earth.position.y = (lifts.x + lifts.y) * 0.5
	earth.size.y = lifts.y - lifts.x + 2.0


## Its men have trodden a path to it from `from` (world XZ): bare earth on the ground from there to its own.
func tread(from: Vector2, height_at: Callable) -> void:
	trod = from
	if from.distance_to(at()) <= reach():
		return
	var low := INF
	var high := -INF
	for spot in __along():
		var land := float(height_at.call(spot))
		low = minf(low, land)
		high = maxf(high, land)
	var middle := at().lerp(from, 0.5)
	var way := (from - at()).normalized()
	var path := Decal.new()
	path.texture_albedo = PATH
	path.cull_mask = ($Earth as Decal).cull_mask
	path.size = Vector3(PATH_WIDE, (high - low) / _k + 4.0, from.distance_to(at()) / _k)
	add_child(path)  # no owner: never saved into the authored scene
	path.global_transform = Transform3D(Basis(Vector3(-way.y, 0.0, way.x), Vector3.UP, Vector3(-way.x, 0.0, -way.y)).scaled(Vector3.ONE * _k), Vector3(middle.x, (low + high) * 0.5, middle.y))


## The bare ground of the path, as the grass takes it (Map3DSwardBare).
func path_trodden() -> PackedVector3Array:
	var out := PackedVector3Array()
	if trod != Vector2.INF:
		for spot in __along():
			out.append(Vector3(spot.x, spot.y, PATH_WIDE * _k * 0.2))
	return out


## Spots along the path, from its own ground to where it comes from.
func __along() -> PackedVector2Array:
	var out := PackedVector2Array()
	var steps := maxi(ceili(at().distance_to(trod) / Map3DSwardBare.STEP_M), 1)
	for i in steps + 1:
		out.append(at().lerp(trod, float(i) / steps))
	return out
