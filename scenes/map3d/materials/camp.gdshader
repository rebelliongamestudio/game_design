shader_type spatial;
// A soldiers' camp (Map3DCamp), or a siege engine (Map3DSiegeEngine). It is one mesh laid on whatever land it stands on: UV2 names, for each point, the
// spot of the camp's ground whose height lifts it, so a stake and a tent stand plumb on the ground under them and a
// tower, all of it lifted by its middle, stays level. `ground` holds those heights, in the model's own metres.
render_mode cull_back;

uniform sampler2D albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normals : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform float normal_strength = 1.0;
uniform float rough : hint_range(0.0, 1.0) = 0.9;
uniform sampler2D ground : hint_default_black, repeat_disable, filter_linear;
uniform float ground_half = 1.0;  // half the side of the square `ground` covers
uniform float ground_texels = 33.0;
// How much of the camp stands, 0 to 1. It goes up round the ring from the gate on: a point's turn comes with its
// spot's bearing, and each thing rises out of the ground over RISE of the whole.
uniform float stands : hint_range(0.0, 1.0) = 1.0;
const float RISE = 0.35;

void vertex() {
	vec2 at = UV2 / (2.0 * ground_half) + 0.5;
	at = (at * (ground_texels - 1.0) + 0.5) / ground_texels;
	float turn = abs(atan(UV2.x, UV2.y)) / PI;
	float up = clamp((stands - turn * (1.0 - RISE)) / RISE, 0.0, 1.0);
	VERTEX.y = mix(-0.8, VERTEX.y, up) + textureLod(ground, at, 0.0).r;
}

void fragment() {
	ALBEDO = texture(albedo, UV).rgb * COLOR.rgb * tint.rgb;
	NORMAL_MAP = texture(normals, UV).rgb;
	NORMAL_MAP_DEPTH = normal_strength;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
