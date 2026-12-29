class_name Map3DCamp
extends Node3D
## One soldiers' camp on the map, small, medium or large (scenes/models/buildings/camp_<size>.tscn): a sign for
## its regiment and no place in proportion. The model is one mesh, laid on the land point by point by its shader
## (scenes/map3d/materials/camp.gdshader), so it stands on any ground. Its scene holds the trodden earth and the
## two marks, its model the places of its men (`Man_<clip>_<n>`) and of its hearth (`Fire`). Map3DUnitCamps says
## which camps stand, where, how much of each and whose; this class draws one.

## The camp's own render layer: the trodden earth is painted on everything else that lies in it.
const LAYER := 1 << 10
const TEXELS := 33  ## a side of the square of heights the shader reads
const REACH := 1.25  ## half that square, over the ring: what leans on the stakes outside stands on it too
const FIGURE := "infantry"  ## who lives in every camp, whatever its regiment's arm
const MAN_M := 1.96  ## how high he stands in the model
const TURN_S := 4.0  ## the two at sword practice change parts as often as this
const BLEND_S := 0.25
const PRACTICE: Dictionary[String, String] = {"SLASH": "BLOCK", "BLOCK": "SLASH"}
const SWING_S := 0.9  ## a stroke of the mark's tool
const SWING := Vector2(-0.35, 0.95)  ## how far it swings, radians, raised and struck
const PENNON := "camp_pennon"  ## the material that is in the realm's colour
const FACES: Array[String] = ["Building", "Packing"]  ## the marks' nodes, by what the camp is doing

## The radius of its ground, the model's metres: the ring with its towers.
@export var ring_m := 9.8
## How high its towers stand, the model's metres.
@export var high_m := 6.5
## What the model's parts wear, each by the name of the part's own material.
@export var materials: Array[ShaderMaterial] = []
## What the two marks wear: brighter than the camp, to be read over a wood.
@export var mark_material: ShaderMaterial

var size := ""  ## which of the three it is
var anims: Array[AnimationPlayer] = []  ## its men's, posed by Map3DPoses
var __mesh: MeshInstance3D
var __worn: Array[ShaderMaterial] = []  ## the mesh's materials, this camp's own copies
var __men: Array[Man] = []
var __hearth: Node3D
var __at := Vector2.INF
var __k := 0.0
var __cloth := Color.TRANSPARENT
var __stands := -1.0
var __clock := 0.0
var __beat := -1
var __height_at: Callable
var __glow: MeshInstance3D


## A place of one of its men.
class Man:
	var spot: Node3D
	var up := 0.0  ## how high over the ground he stands: a tower's floor
	var clip := ""
	var player: AnimationPlayer


## The camp of `size` from its scene, not yet in the tree; null where the table has none.
static func of(p_size: String) -> Map3DCamp:
	var path := GameArt.path(GameArt.CAMP_MODELS, p_size)
	var scene := Map3DAssetCache.scene(path) if path != "" else null
	if scene == null:
		Map3DWorldLoader.warn_once("camp:" + p_size, "map3d units: no camp model " + p_size)
		return null
	var out := scene.instantiate() as Map3DCamp
	out.size = p_size
	out.__find()
	return out


func __find() -> void:
	__mesh = find_children("camp_*", "MeshInstance3D", true, false)[0]
	__mesh.layers = LAYER
	for i in __mesh.mesh.get_surface_count():
		var part := __mesh.mesh.surface_get_material(i).resource_name
		__worn.append(materials[materials.find_custom(func(m: ShaderMaterial) -> bool: return m.resource_name == part)].duplicate())
		__mesh.set_surface_override_material(i, __worn[i])
	for spot: Node3D in find_children("Man_*", "Node3D", true, false):
		var man := Man.new()
		man.spot = spot
		man.up = spot.position.y
		man.clip = spot.name.get_slice("_", 1)
		__men.append(man)
	__hearth = find_child("Fire", true, false)
	for face in FACES:
		for part: MeshInstance3D in Map3DUnits.meshes(get_node(face)):
			part.material_override = mark_material
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # it hangs in the air


# --- Where it stands ------------------------------------------------------------------

## Stands it at `at` (world XZ), `k` world metres to one of its own, on the land as `height_at` has it.
func lay(at: Vector2, k: float, height_at: Callable) -> void:
	if at == __at and is_equal_approx(k, __k):
		return
	__at = at
	__k = k
	__height_at = height_at
	if __glow != null:
		__glow.queue_free()
		__glow = null
	var level := float(height_at.call(at))
	transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * k), Vector3(at.x, level, at.y))
	var lift_at := func(p: Vector2) -> float: return (float(height_at.call(at + p * k)) - level) / k
	var half := ring_m * REACH
	var heights := PackedFloat32Array()
	var low := 0.0
	var high := 0.0
	for z in TEXELS:
		for x in TEXELS:
			var lift: float = lift_at.call(Vector2(x, z) / (TEXELS - 1.0) * 2.0 * half - Vector2.ONE * half)
			heights.append(lift)
			low = minf(low, lift)
			high = maxf(high, lift)
	var image := Image.create_from_data(TEXELS, TEXELS, false, Image.FORMAT_RF, heights.to_byte_array())
	image.convert(Image.FORMAT_RH)
	var ground := ImageTexture.create_from_image(image)
	for worn in __worn:
		worn.set_shader_parameter("ground", ground)
		worn.set_shader_parameter("ground_half", half)
	var box := __mesh.mesh.get_aabb()
	__mesh.custom_aabb = AABB(box.position + Vector3.UP * low, box.size + Vector3.UP * (high - low))
	var earth: Decal = $Earth
	earth.position.y = (low + high) * 0.5
	earth.size.y = high - low + 2.0
	for man in __men:
		man.spot.position.y = man.up + float(lift_at.call(Vector2(man.spot.position.x, man.spot.position.z)))
	if __hearth != null:
		__hearth.position.y = float(lift_at.call(Vector2(__hearth.position.x, __hearth.position.z)))


## Its middle, world XZ.
func at() -> Vector2: return __at
## Its middle on the ground, world.
func ground() -> Vector3: return Vector3(__at.x, transform.origin.y, __at.y)
## The radius of its ground, its height and its scale, world metres.
func reach() -> float: return ring_m * __k
func high() -> float: return high_m * __k
## How high its men stand, world metres.
func man_m() -> float: return MAN_M * __k
func scale_k() -> float: return __k
## Its hearth, world.
func hearth() -> Vector3: return __hearth.global_position if __hearth != null else ground()


# --- What is seen of it ---------------------------------------------------------------

## Shows the share `share` of it, 0 to 1.
func stand(share: float) -> void:
	if share != __stands:
		__stands = share
		__wear()


func standing() -> float: return __stands


## What stands of each part: the pennon flies only over a camp somebody owns.
func __wear() -> void:
	for i in __worn.size():
		var flies := __mesh.mesh.surface_get_material(i).resource_name != PENNON or __cloth != Color.TRANSPARENT
		__worn[i].set_shader_parameter("stands", __stands if flies else 0.0)


## Whose it is, by the colour of their cloth (Color.TRANSPARENT: nobody's), and whether they are in it.
func settle(cloth: Color, at_home: bool) -> void:
	if cloth != __cloth:
		__cloth = cloth
		for i in __worn.size():
			if __mesh.mesh.surface_get_material(i).resource_name == PENNON:
				__worn[i].set_shader_parameter("tint", cloth)
		__wear()
		__empty()
	if at_home == anims.is_empty():
		if at_home:
			__people()
		else:
			__empty()


func __empty() -> void:
	for man in __men:
		if man.player != null:
			man.spot.get_child(0).queue_free()
			man.player = null
	anims.clear()


func __people() -> void:
	var scene := Map3DAssetCache.scene(GameArt.path(GameArt.ARMY_MODELS, FIGURE))
	if scene == null:
		return
	var dressed := Map3DPiece.new()
	dressed.build.model = FIGURE
	for man in __men:
		var figure := scene.instantiate() as Node3D
		man.spot.add_child(figure)
		for mesh: MeshInstance3D in Map3DUnits.meshes(figure):
			mesh.layers = LAYER
		man.player = Map3DUnits.find_anim(figure)
		anims.append(man.player)
		__begin(man, anims.size())
		dressed.build.figs.append(figure)
	Map3DUnitDress.paint(dressed, __cloth, GameArt.table(GameArt.UNIT_REALM_TINT))
	__beat = -1


## The ring on the ground round a selected camp.
func light(repo: DataRepository, on: bool) -> void:
	if __glow == null and not on:
		return
	if __glow == null:
		__glow = Map3DUnitGlow.round_camp(repo, __height_at, transform, ring_m)
		add_child(__glow)
	__glow.visible = on


func men() -> int: return anims.size()


## The tool swinging over it while it goes up ("building") or comes down ("packing"); "" none.
func mark(phase: String) -> void:
	for face in FACES:
		(get_node(face) as Node3D).visible = face.to_lower() == phase


## One frame: the two at practice take turns, and the mark's tool is swung.
func step(delta: float) -> void:
	__clock += delta
	var beat := int(__clock / TURN_S)
	if beat != __beat and not anims.is_empty():
		__beat = beat
		for man in __men:
			if PRACTICE.has(man.clip):
				__strike(man, man.clip if beat % 2 == 0 else PRACTICE[man.clip])
	for face in FACES:
		var tool: Node3D = get_node(face)
		if tool.visible:
			var eye := get_viewport().get_camera_3d()
			tool.rotation = Vector3(0.0, eye.global_rotation.y if eye != null else 0.0,
				-lerpf(SWING.x, SWING.y, swing(fmod(__clock / SWING_S, 1.0))))


## How far the tool is through its stroke at the share `t` of it: slow up, quick down, a rest on the blow.
static func swing(t: float) -> float:
	if t < 0.55:
		return 1.0 - smoothstep(0.0, 0.55, t)
	return minf(pow((t - 0.55) / 0.2, 2.0), 1.0)


func __begin(man: Man, index: int) -> void:
	Map3DAnimator.by_hand(man.player, true)
	var clip := Map3DAnimator.clip_named(man.player, "STANDBY" if PRACTICE.has(man.clip) else man.clip)
	if clip != "":
		Map3DAnimator.play_from(man.player, clip, 0.0, fmod(index * 0.618034, 1.0))


func __strike(man: Man, action: String) -> void:
	var clip := Map3DAnimator.clip_named(man.player, action)
	var rest := Map3DAnimator.clip_named(man.player, "STANDBY")
	if clip == "" or rest == "":
		return
	Map3DAnimator.play_at(man.player, clip, BLEND_S, 0.0)
	Map3DAnimator.queue(man.player, rest)
