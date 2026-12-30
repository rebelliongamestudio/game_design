class_name Map3DSiegeSign
extends Node3D
## A thing that stands before a besieged town, an engine (Map3DSiegeEngine) or a tent (Map3DSiegeTent): of the figures'
## world and no place in proportion, as a camp is. Its model is one mesh, laid on the land by the camps' shader
## (Map3DLaidGround).

## Half the length of its ground, the model's metres.
@export var reach_m := 6.8
## How high it stands, the model's metres.
@export var high_m := 6.6
## What the model's parts wear, each by the name of the part's own material.
@export var materials: Array[ShaderMaterial] = []

var _mesh: MeshInstance3D
var _worn: Array[ShaderMaterial] = []
var _k := 1.0  ## world metres to one of its own


## The sign `kind` (a key of the art table) from its scene, not yet in the tree; null where the table has none.
static func of(kind: String) -> Map3DSiegeSign:
	var path := GameArt.path(GameArt.SIEGE_MODELS, kind)
	var scene := Map3DAssetCache.scene(path) if path != "" else null
	if scene == null:
		Map3DWorldLoader.warn_once("siege:" + kind, "map3d units: no siege model " + kind)
		return null
	var out := scene.instantiate() as Map3DSiegeSign
	out._mesh = Map3DUnits.meshes(out.get_node("Model"))[0]
	out._mesh.layers = Map3DCamp.LAYER
	out._worn = Map3DLaidGround.dress(out._mesh, out.materials)
	return out


## Its middle, world XZ, half the length of its ground and its height, world metres.
func at() -> Vector2: return Vector2(position.x, position.z)
func reach() -> float: return reach_m * _k
func high() -> float: return high_m * _k


## None of `signs` is drawn while a battle's block stands on its ground; true when one was hidden or shown again.
static func make_way(ctx: Map3DContext, pieces: Dictionary, signs: Array[Map3DSiegeSign]) -> bool:
	if signs.is_empty():
		return false
	var places: Array[Vector2] = []
	for piece: Map3DPiece in pieces.values():
		if piece.in_battle():
			places.append_array(Map3DUnitCamps.places_of(ctx, piece))
	var changed := false
	for sign in signs:
		var free := places.all(func(place: Vector2) -> bool: return place.distance_to(sign.at()) >= sign.reach())
		changed = changed or sign.visible != free
		sign.visible = free
	return changed


## The ground `signs` have cleared of trees, `share` of their reach each way, its ragged edge `pad_share` of their height.
static func clearings_of(signs: Array[Map3DSiegeSign], share: float, pad_share: float) -> Array[Map3DUnitGround.Box]:
	var out: Array[Map3DUnitGround.Box] = []
	for sign in signs:
		if sign.visible:
			out.append(Map3DUnitGround.Box.new(sign.at(), Vector2.ONE * sign.reach() * share, 0.0, sign.high() * pad_share, sign.position.y))
	return out


## The trodden ground of `signs`, `share` of their reach round each, as the grass takes it (Map3DSwardBare).
static func trodden_by(signs: Array[Map3DSiegeSign], share: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for sign in signs:
		out.append_array(Map3DUnitCamps.disc(sign.at(), sign.reach() * share))
	return out
