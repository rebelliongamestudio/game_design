class_name Map3DSiegeEngine
extends Node3D
## One siege engine before a besieged town (scenes/models/buildings/trebuchet.tscn): a counterweight trebuchet, drawn
## and ready. It is of the figures' world and no place in proportion, as a camp is. The model is one mesh, laid on the
## land by its shader as a camp's is (Map3DLaidGround): the engine leans with the slope under it, as far as LEAN, and
## what lies beside it lies on the ground. It throws towards its -Z. Map3DSiegeEngines says which stand, and where.

const KIND := "trebuchet"  ## its key in the art table
const LEAN := 0.14  ## the steepest slope it leans with, rise over run

## Half the length of its ground, the model's metres.
@export var reach_m := 6.8
## How high it stands, the model's metres.
@export var high_m := 6.6
## What the model's parts wear, each by the name of the part's own material.
@export var materials: Array[ShaderMaterial] = []

var __mesh: MeshInstance3D
var __worn: Array[ShaderMaterial] = []
var __k := 1.0


## The engine from its scene, not yet in the tree; null where the table has none.
static func make() -> Map3DSiegeEngine:
	var path := GameArt.path(GameArt.SIEGE_MODELS, KIND)
	var scene := Map3DAssetCache.scene(path) if path != "" else null
	if scene == null:
		Map3DWorldLoader.warn_once("siege:" + KIND, "map3d units: no siege engine model")
		return null
	var out := scene.instantiate() as Map3DSiegeEngine
	out.__mesh = Map3DUnits.meshes(out.get_node("Model"))[0]
	out.__mesh.layers = Map3DCamp.LAYER
	out.__worn = Map3DLaidGround.dress(out.__mesh, out.materials)
	return out


## The slope of the land under one at `at` that throws `towards` (a unit vector): across its line and along it, to its
## right and to its back, rise over run. `half` is half its length, world metres.
static func slope_at(at: Vector2, towards: Vector2, half: float, height_at: Callable) -> Vector2:
	var right := Vector2(-towards.y, towards.x)
	var rise := func(way: Vector2) -> float:
		return (float(height_at.call(at + way * half)) - float(height_at.call(at - way * half))) / (2.0 * half)
	return Vector2(rise.call(right), rise.call(-towards))


## Stands it at `at` (world XZ), `k` world metres to one of its own, throwing `towards` (a unit vector).
func lay(at: Vector2, towards: Vector2, k: float, height_at: Callable) -> void:
	__k = k
	var level := float(height_at.call(at))
	var slope := slope_at(at, towards, reach_m * k * 0.7, height_at).clampf(-LEAN, LEAN)
	var right := Vector2(-towards.y, towards.x)
	var x := Vector3(right.x, slope.x, right.y).normalized()
	var z := Vector3(-towards.x, slope.y, -towards.y)
	var y := z.cross(x).normalized()
	transform = Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * k), Vector3(at.x, level, at.y))
	var lift_at := func(p: Vector2) -> float:
		var land := float(height_at.call(at + (right * p.x - towards * p.y) * k)) - level
		return land / k - slope.dot(p)
	var lifts := Map3DLaidGround.lay(__worn, __mesh, reach_m * 1.1, lift_at)
	var earth: Decal = $Earth
	earth.position.y = (lifts.x + lifts.y) * 0.5
	earth.size.y = lifts.y - lifts.x + 2.0


## Its middle, world XZ, half the length of its ground and its height, world metres.
func at() -> Vector2: return Vector2(position.x, position.z)
func reach() -> float: return reach_m * __k
func high() -> float: return high_m * __k
