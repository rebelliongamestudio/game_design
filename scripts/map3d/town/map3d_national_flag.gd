@tool
class_name Map3DNationalFlag
extends Node3D
## One physical standard. Geometry, wind and materials belong to its scene.
@export var cloth: MeshInstance3D
var _texture: Texture2D
static var _cloth_materials: Dictionary = {}
static var __plain: Dictionary[Color, Texture2D] = {}  ## the plain cloth of each colour

func set_texture(value: Texture2D) -> void:
	if cloth == null or value == _texture: return
	_texture = value
	var base := cloth.material_override as ShaderMaterial
	var key := [value, base.shader]
	for uniform: String in ["wave_amplitude", "wave_speed", "wave_frequency", "sag", "cloth_width"]:
		key.append(base.get_shader_parameter(uniform))
	if not _cloth_materials.has(key):
		var material := base.duplicate() as ShaderMaterial
		material.set_shader_parameter("flag_texture", value)
		_cloth_materials[key] = material
	cloth.material_override = _cloth_materials[key]

## How high the cloth is, before the node's scale: the flag's height for its shadow, since the
## pole is far too thin to show one where the cloth's no longer does.
func cloth_m() -> float:
	return cloth.mesh.get_aabb().size.y

## What `realm` flies, on its towns and on its commanders' banners: its painted flag, or plain cloth
## in the colour its soldiers wear when none is painted, since a bare white banner reads as surrender.
## Null for a code that is no realm.
static func texture_for(repo: DataRepository, table: ArtTable, realm: String) -> Texture2D:
	if table == null or realm.is_empty(): return null
	for slot: String in table.art:
		if repo.resolve_realm(slot) == realm:
			return table.of(slot) as Texture2D
	if repo.kingdoms.has(realm) or MapPalette.slot_of(repo, realm) != "":
		return __plain_cloth(Map3DUnitDress.tint_of(repo, realm))
	return null

static func __plain_cloth(colour: Color) -> Texture2D:
	if not __plain.has(colour):
		var image := Image.create_empty(1, 1, false, Image.FORMAT_RGB8)
		image.fill(colour)
		__plain[colour] = ImageTexture.create_from_image(image)
	return __plain[colour]

static func city_realm(repo: DataRepository, state: GameState, town: String) -> String:
	return MapOwnership.owner_of(repo, state, repo.province_of_burg(town))
