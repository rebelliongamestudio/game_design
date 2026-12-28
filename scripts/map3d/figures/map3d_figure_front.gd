class_name Map3DFigureFront
extends RefCounted
## A map figure is drawn over the houses and woods it stands among. Each figure surface drawn by a
## StandardMaterial3D (the scene's glTF material, a commander's dyed copy, his banner cloth) wears
## instead a copy of FRONT — the same look in figure_front.gdshader, its depth pulled toward the
## camera (figure_front.gdshaderinc, project shader global `figure_pull`) — keeping the material's
## next passes (the tint overlays, pulled alike). One copy per source material, shared by every
## figure. Only the map's figures: the WAR ROOM keeps the scene's own material.

const FRONT := preload("res://scenes/map3d/materials/figure_front.tres")
const _SOURCE := &"figure_front_source"

## How much nearer or farther than `nearest_m` a figure must come before it goes or is back, metres:
## one on the line does not flicker while the camera moves.
const HOLD_M := 2.0

static var _fronts: Dictionary = {}


## Every mesh under `node` (a flag's own cloth, drawn by material_override, keeps its material).
## `nearest_m`: a mesh whose middle is nearer the camera than this is not drawn at all (0: always
## drawn). At the closest zoom the camera stands among the men, and one right before it would fill
## the view. Whole, and not faded: a half clear man shows his own inside.
static func apply(node: Node, nearest_m := 0.0) -> void:
	if node is MeshInstance3D:
		_apply_mesh(node as MeshInstance3D)
		(node as MeshInstance3D).visibility_range_begin = nearest_m
		(node as MeshInstance3D).visibility_range_begin_margin = HOLD_M if nearest_m > 0.0 else 0.0
	for c in node.get_children():
		apply(c, nearest_m)


static func _apply_mesh(m: MeshInstance3D) -> void:
	if m.mesh == null or m.material_override != null:
		return
	for i in m.mesh.get_surface_count():
		var own := m.get_active_material(i) as StandardMaterial3D
		if own != null:
			m.set_surface_override_material(i, front_of(own))


## The pulled copy of `own` (cached).
static func front_of(own: StandardMaterial3D) -> ShaderMaterial:
	if _fronts.has(own):
		return _fronts[own]
	var f := FRONT.duplicate() as ShaderMaterial
	f.set_meta(_SOURCE, own)
	f.render_priority = own.render_priority
	f.next_pass = own.next_pass
	f.set_shader_parameter("albedo_color", own.albedo_color)
	f.set_shader_parameter("albedo_texture", own.albedo_texture)
	f.set_shader_parameter("metallic", own.metallic)
	f.set_shader_parameter("metallic_texture", own.metallic_texture)
	f.set_shader_parameter("metallic_channel", _channel(own.metallic_texture_channel))
	f.set_shader_parameter("roughness", own.roughness)
	f.set_shader_parameter("roughness_texture", own.roughness_texture)
	f.set_shader_parameter("roughness_channel", _channel(own.roughness_texture_channel))
	f.set_shader_parameter("normal_enabled", own.normal_enabled)
	f.set_shader_parameter("normal_texture", own.normal_texture)
	f.set_shader_parameter("normal_scale", own.normal_scale)
	f.set_shader_parameter("detail_enabled", own.detail_enabled)
	if own.detail_enabled:
		f.set_shader_parameter("detail_mask", own.detail_mask)
		f.set_shader_parameter("detail_albedo", own.detail_albedo)
		f.set_shader_parameter("detail_normal", own.detail_normal)
		f.set_shader_parameter("detail_scale", Vector2(own.uv2_scale.x, own.uv2_scale.y))
	f.set_shader_parameter("backlight_enabled", own.backlight_enabled)
	f.set_shader_parameter("backlight", own.backlight)
	_fronts[own] = f
	return f


## The scene's own material behind `mat` (itself when it is not a pulled copy).
static func source_of(mat: Material) -> Material:
	return mat.get_meta(_SOURCE) if mat != null and mat.has_meta(_SOURCE) else mat


static func _channel(ch: int) -> Vector4:
	var v := Vector4.ZERO
	v[ch] = 1.0
	return v
