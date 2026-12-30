class_name Map3DWallLadders
extends MultiMeshInstance3D
## The besiegers' scaling ladders while a town is stormed over its wall: they lean on the battlements on the side the
## besiegers come from, unevenly, clear of the towers and the gates, and one lies where it was thrown down. In the wall's
## own metres (scenes/models/buildings/scaling_ladder.tscn). Map3DLayerWalls sets them and takes them away.

const KIND := "scaling_ladder"
const COUNT := 7
const LONG_M := 17.4  ## the model's
const HALF_M := 30.0  ## how far along the wall they stand on either hand of the middle
const FOOT_M := Vector2(4.2, 5.6)  ## how far from the battlements' face a ladder's foot stands, the least and the most
const OVER_M := Vector2(1.6, 3.2)  ## how far it stands over them
const TRODDEN_M := 7.0
const CLEAR_M := 2.5  ## the ground it keeps beside a tower


var places: Array[Transform3D] = []  ## each ladder's, the one on the ground last


## The ladders on the side `way` of `works`; null for a town with no wall that long.
static func against(works: Map3DTownWall.Works, way: Vector2, height_at: Callable) -> Map3DWallLadders:
	var spot := Map3DWallBreach.front(works, way, HALF_M * 0.5)
	var scene := Map3DAssetCache.scene(GameArt.path(GameArt.SIEGE_MODELS, KIND))
	if spot == null or scene == null:
		return null
	var model := scene.instantiate()
	var part: MeshInstance3D = Map3DUnits.meshes(model)[0]
	var chance := RandomNumberGenerator.new()
	chance.seed = hash(Vector2i(works.origin.x, works.origin.z))
	var places: Array[Transform3D] = []
	for i in COUNT:
		var u := spot.u + ((i + chance.randf_range(0.15, 0.85)) / COUNT * 2.0 - 1.0) * HALF_M
		if u < 2.0 or u > spot.run.length() - 2.0 or not __is_clear(works, spot.run.point(u)[0]):
			continue
		places.append(__leaning(spot.run.point(u), chance, height_at))
	if not places.is_empty():
		places.append(__thrown_down(spot.run.point(spot.u), chance, height_at))
	var out := Map3DWallLadders.new()
	out.places = places
	out.multimesh = MultiMesh.new()
	out.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	out.multimesh.mesh = part.mesh
	out.multimesh.instance_count = places.size()
	for i in places.size():
		out.multimesh.set_instance_transform(i, places[i])
	out.material_override = load("res://scenes/map3d/materials/ladder_wood.tres")
	model.free()
	return out


## The ground trodden under them, for the grass: spots of (x, z, half width).
func trodden() -> PackedVector3Array:
	var out := PackedVector3Array()
	for place in places:
		var flat := absf(place.basis.z.normalized().y) < 0.5
		for share: float in [0.0, 0.5, 1.0] if flat else [0.0]:
			var at: Vector3 = place * Vector3(0.0, 0.0, -LONG_M * share)
			out.append(Vector3(at.x, at.z, TRODDEN_M))
	return out


static func __is_clear(works: Map3DTownWall.Works, at: Vector3) -> bool:
	return works.posts.all(func(post: Map3DTownWall.Post) -> bool:
		var room := Map3DWallMasonry.TOWER_R_M if not post.gate else Map3DWallMasonry.GATE_APART_M + Map3DWallMasonry.GATE_R_M
		return Vector2(at.x, at.z).distance_to(Vector2(post.at.x, post.at.z)) > room + CLEAR_M)


## One that leans at the wall's `cut` (Map3DTownWall.Run.point).
static func __leaning(cut: Array, chance: RandomNumberGenerator, height_at: Callable) -> Transform3D:
	var at: Vector3 = cut[0]
	var out := Vector3(cut[2].x, 0.0, cut[2].y)
	var side := Vector3(out.z, 0.0, -out.x)
	var face := Map3DWallMasonry.HALF_M + Map3DWallMasonry.COURSE_OUT_M
	var rests := Vector3(at.x, at.y + Map3DWallMasonry.WALK_M + Map3DWallMasonry.SILL_M, at.z) + out * (face + 0.25)
	var foot := at + out * (face + chance.randf_range(FOOT_M.x, FOOT_M.y)) + side * chance.randf_range(-0.9, 0.9)
	foot.y = float(height_at.call(Vector2(foot.x, foot.z)))
	return __laid(foot, rests - foot, out, (foot.distance_to(rests) + chance.randf_range(OVER_M.x, OVER_M.y)) / LONG_M)


static func __thrown_down(cut: Array, chance: RandomNumberGenerator, height_at: Callable) -> Transform3D:
	var out := Vector3(cut[2].x, 0.0, cut[2].y)
	var side := Vector3(out.z, 0.0, -out.x)
	var foot: Vector3 = (cut[0] as Vector3) + out * 13.0 - side * 8.0
	var head := foot + (side + out * chance.randf_range(0.1, 0.5)).normalized() * LONG_M
	foot.y = float(height_at.call(Vector2(foot.x, foot.z))) + 0.3
	head.y = float(height_at.call(Vector2(head.x, head.z))) + 0.3
	return __laid(foot, head - foot, Vector3.UP, 1.0)


## The ladder from `foot` along `along`, its front `front`, `long` times the model's length.
static func __laid(foot: Vector3, along: Vector3, front: Vector3, long: float) -> Transform3D:
	var z := -along.normalized()  # the model lies along its -Z, its front up
	var x := front.cross(z).normalized()
	return Transform3D(Basis(x, z.cross(x), z * long), foot)
