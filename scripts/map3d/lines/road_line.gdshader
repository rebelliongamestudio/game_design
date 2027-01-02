// The 3D map's roads and trails (a packed earth-and-stone
// road, Poly Haven rocky_trail_02). A Map3DBorders ribbon — both vertices
// of a pair on the centreline, NORMAL the side — widened to the road's REAL
// width in metres, or to `width_px` on screen when that is wider (far away a
// road still reads as a track). The surface is the texture laid in metres
// along the road (UV.x, arc length) and across it, lit like the ground; it
// fades to the flat palette colour as a screen px grows past `near_mpp` ..
// `far_mpp` metres, where the stones are smaller than a pixel, `far_gain` of it, for it is
// lit there too: a road lies in the same sun, shadow and night as its ground. The sides
// fray by the texture's own height so a road's edge is worn, not ruled
// (read by width and fade). Past the road's own edge the ribbon runs
// on `shoulder` times as wide as a worn verge: trodden earth
// (`shoulder_colour`) from `shoulder_alpha` at the road's edge down to
// nothing, so the ground grades into the road instead of meeting it at a
// line. Each side of it lies on its own ground (Map3DShaderGround), so a road along a slope
// is not half buried by it; on a bridge, over the ground, it is level across. Its depth is
// `pull_m` nearer the eye than it lies, or the crest of a rise between two of its points
// would stand over it. It wears the weather of the land it crosses: soaked, it turns to mud with
// two cart ruts and water in them (mud.gdshaderinc).
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;

uniform vec4 colour : source_color = vec4(0.61, 0.5, 0.35, 0.9);
uniform sampler2D surface : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_surface = false;
// the texture's multiplier toward the palette's tone, so near and far agree
uniform vec3 surface_tint = vec3(1.0);
uniform float width_px = 4.0;
uniform float width_m = 7.0;
uniform float lift_px = 2.0;
uniform float edge_soft = 0.5;
uniform float fray = 0.35;
// the ribbon's width over the road's own (1 = no verge)
uniform float shoulder = 1.0;
uniform float shoulder_alpha = 0.0;
uniform vec4 shoulder_colour : source_color = vec4(0.45, 0.4, 0.27, 1.0);
uniform float tile_m = 6.0;
uniform float near_mpp = 0.4;
uniform float far_mpp = 1.6;
uniform float far_gain = 0.5;
// Far-zoom denoise: a line fades out
// between hide_from_m and hide_to_m from the camera (trails; the roads keep
// the defaults, which never hide).
uniform float hide_from_m = 1.0e9;
uniform float hide_to_m = 2.0e9;
varying float v_hide;
uniform float px_per_dist = 0.001;
uniform float pull_m = 2.5;
#include "res://scripts/map3d/base/terrain_ground.gdshaderinc"
#include "res://scripts/map3d/ground/mud.gdshaderinc"
// the weather, as the houses wear it (Map3DLayerWeather)
uniform sampler2D weather_now : filter_linear, repeat_disable;
uniform sampler2D weather_next : filter_linear, repeat_disable;
uniform float weather_on = 0.0;
uniform float weather_blend = 0.0;
uniform vec2 weather_origin = vec2(0.0);
uniform float weather_m_per_px = 50.0;
uniform float weather_step_px = 8.0;
varying vec2 v_xz;

varying float v_arc;
varying float v_across;
varying float v_far;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float m_per_px = length(world - CAMERA_POSITION_WORLD) * px_per_dist;
	float half_w = max(0.5 * width_px * m_per_px, 0.5 * width_m) * max(shoulder, 1.0);
	VERTEX += NORMAL * half_w;
	v_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float over = world.y - ground(world.xz).x;
	float side = ground(world.xz + (MODEL_MATRIX * vec4(NORMAL, 0.0)).xz * half_w).x;
	VERTEX.y += (mix(side, max(world.y, side), smoothstep(0.3, 2.0, over)) - world.y) + lift_px * m_per_px;
	vec4 eye = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * eye;
	float dist = length(eye.xyz);
	vec4 nearer = PROJECTION_MATRIX * vec4(eye.xyz * (1.0 - min((pull_m + 3.0 * m_per_px) / dist, 0.5)), 1.0);
	POSITION.z = nearer.z / nearer.w * POSITION.w;
	// UV.y runs from the + side (0) to the - side (1); UV.x along the road
	vec3 side_plus = NORMAL * (UV.y < 0.5 ? 1.0 : -1.0);
	BINORMAL = -side_plus;
	TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), side_plus));
	NORMAL = vec3(0.0, 1.0, 0.0);
	v_arc = UV.x;
	v_across = (UV.y - 0.5) * 2.0 * half_w;
	v_far = has_surface ? smoothstep(near_mpp, far_mpp, m_per_px) : 1.0;
	v_hide = 1.0 - smoothstep(hide_from_m, hide_to_m, length(world - CAMERA_POSITION_WORLD));
}

void fragment() {
	vec2 uv = vec2(v_arc, v_across) / tile_m;
	vec4 alb = has_surface ? texture(surface, uv) : vec4(colour.rgb, 0.5);
	vec4 nrm = has_surface ? texture(surface_nrm, uv) : vec4(0.5, 0.5, 1.0, 0.85);
	// t: 0 on the centreline, 1 at the ribbon's side; the road ends at r
	float r = 1.0 / max(shoulder, 1.0);
	float t = abs(UV.y * 2.0 - 1.0);
	float edge = max(1.0 - t / r, 0.0);
	edge += (alb.a - 0.5) * fray * (1.0 - v_far);
	float core = smoothstep(0.0, edge_soft, edge);
	float verge = r < 1.0 ? smoothstep(0.0, 1.0, (1.0 - t) / (1.0 - r)) : 0.0;
	verge = min(verge, 1.0) * shoulder_alpha * shoulder_colour.a * (1.0 - 0.8 * v_far);
	ALBEDO = mix(shoulder_colour.rgb, mix(alb.rgb * surface_tint, colour.rgb * far_gain, v_far), core);
	NORMAL_MAP = nrm.rgb;
	NORMAL_MAP_DEPTH = core * (1.0 - v_far);
	ROUGHNESS = mix(nrm.a, 0.9, v_far);
	SPECULAR = 0.0;
	ALPHA = max(colour.a * core, verge) * v_hide;
	float px = max(fwidth(v_xz.x), fwidth(v_xz.y));
	if (weather_on > 0.0 && mud_gain > 0.0) {
		vec2 wuv = (v_xz - weather_origin) / (weather_m_per_px * weather_step_px * vec2(textureSize(weather_now, 0)));
		float soaked = mud_soaked(mix(textureLod(weather_now, wuv, 0.0), textureLod(weather_next, wuv, 0.0), weather_blend)) * mud_gain;
		if (soaked > 0.01) {
			// two cart ruts, worn lower than the crown between them
			float seen = 1.0 - smoothstep(1.2, 3.0, px);
			float rut = 0.0;
			float water = 0.0;
			if (seen > 0.0) {
				rut = smoothstep(0.17, 0.04, abs(t / r - 0.5 + (mud_noise(vec2(v_arc / 40.0, 2.0), px / 40.0) - 0.5) * 0.2)) * seen;
				water = smoothstep(0.5, 0.58, mud_noise(vec2(v_arc / 26.0, 7.0), px / 26.0) * 0.7
					+ mud_noise(v_xz / 7.0, px / 7.0) * 0.3) * rut * soaked;
			}
			vec3 muddy = mix(mud_deep.rgb, mud_ridge.rgb, clamp(alb.a * 1.2 - 0.1, 0.0, 1.0) * (1.0 - 0.6 * rut));
			ALBEDO = mix(mix(ALBEDO, muddy, soaked * mix(0.4, 0.5 + 0.4 * rut, core)), mud_water.rgb, water);
			NORMAL_MAP_DEPTH *= 1.0 - water;
			ROUGHNESS = mix(mix(ROUGHNESS, 0.5, soaked), 0.07, water);
			SPECULAR = mix(0.25 * soaked, 0.5, water);
		}
	}
}
