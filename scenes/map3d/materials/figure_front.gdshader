shader_type spatial;
// A map figure's own material (the glTF StandardMaterial3D of its scene, copied over by
// Map3DFigureFront) drawn with its depth pulled toward the camera (figure_front.gdshaderinc),
// so houses and woods never hide it. The WAR ROOM keeps reading the scene's own material.
render_mode cull_disabled;
#include "res://scenes/map3d/materials/figure_front.gdshaderinc"
#include "res://scenes/map3d/materials/steel.gdshaderinc"

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float metallic = 0.0;
uniform sampler2D metallic_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 metallic_channel = vec4(0.0, 0.0, 1.0, 0.0);
uniform float roughness = 1.0;
uniform sampler2D roughness_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 roughness_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform bool normal_enabled = false;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float normal_scale = 1.0;
// A repeating tile over part of the figure (his mail's rings), as the StandardMaterial3D's detail lays it: `detail_mask`
// on the figure's own map says where, the tile lies on the second map `detail_scale` times a unit, its colour
// multiplies the one under it.
uniform bool detail_enabled = false;
uniform sampler2D detail_mask : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D detail_albedo : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 detail_scale = vec2(1.0);
uniform bool backlight_enabled = false;
uniform vec4 backlight : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void vertex() {
	POSITION = figure_front_position((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, PROJECTION_MATRIX, 0.0);
}

// The view-space normal `n` turned by the tangent-space `bump` of a tile laid by `uv`. The mesh's own tangents
// follow its first map, so the tile's are read from how `uv` runs over the surface at `at`. Where `uv` does not run
// (a face the tile is not laid on has one point of it) `n` stays: a normal of no length draws the face black.
vec3 bumped(vec3 n, vec3 bump, vec3 at, vec2 uv) {
	vec3 px = dFdx(at);
	vec3 py = dFdy(at);
	vec2 ux = dFdx(uv);
	vec2 uy = dFdy(uv);
	vec3 a = cross(py, n);
	vec3 b = cross(n, px);
	float side = dot(cross(px, py), n) < 0.0 ? -1.0 : 1.0;
	vec3 right = (a * ux.x + b * uy.x) * side;
	vec3 up = -(a * ux.y + b * uy.y) * side;
	float size = max(length(right), length(up));
	if (size < 1e-9) {
		return n;
	}
	return normalize((right * bump.x + up * bump.y) / size + n * bump.z);
}

void fragment() {
	ALBEDO = albedo_color.rgb * texture(albedo_texture, UV).rgb;
	METALLIC = metallic * dot(texture(metallic_texture, UV), metallic_channel);
	ROUGHNESS = roughness * dot(texture(roughness_texture, UV), roughness_channel);
	SPECULAR = 0.0;  // his armour still shines: metal takes its shine from its own colour
	float steel = steel_share(METALLIC);
	float mail = 0.0;
	if (normal_enabled) {
		NORMAL_MAP = texture(normal_texture, UV).rgb;
		NORMAL_MAP_DEPTH = normal_scale;
	}
	if (detail_enabled) {
		float share = texture(detail_mask, UV).r;
		mail = share;
		vec2 at = UV2 * detail_scale;
		ALBEDO *= mix(vec3(1.0), texture(detail_albedo, at).rgb, share);
		vec3 bump = vec3(texture(detail_normal, at).rg * 2.0 - 1.0, 0.0);
		bump.z = sqrt(max(1.0 - dot(bump.xy, bump.xy), 0.01));
		NORMAL = normalize(mix(NORMAL, bumped(NORMAL, bump, VERTEX, UV2), share));
	}
	METALLIC = steel;
	ALBEDO = mix(ALBEDO, steel_colour(ALBEDO), steel);
	ROUGHNESS = mix(ROUGHNESS, steel_roughness(ROUGHNESS, mail), steel);
	// The engine lays NORMAL_MAP on after this: what the steel mirrors goes by the same normal, worked out here.
	vec3 facing = normal_enabled ? mapped_normal(NORMAL, TANGENT, BINORMAL, NORMAL_MAP, NORMAL_MAP_DEPTH) : NORMAL;
	RADIANCE = vec4(steel_mirrors(mat3(INV_VIEW_MATRIX) * reflect(-VIEW, facing), ROUGHNESS), steel);
	if (backlight_enabled) {
		BACKLIGHT = backlight.rgb;
	}
	EMISSION = figure_rim_light(VERTEX, NORMAL, VIEW_MATRIX);
}
