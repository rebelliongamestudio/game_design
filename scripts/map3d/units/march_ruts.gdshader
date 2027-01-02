// What a march leaves on the ground (Map3DLayerRuts): a band as wide as the column, churned to mud
// where the land is soaked and trodden thin where it is dry, with ruts along it and water in them.
// A grid laid on the ground (Map3DShaderGround); UV.x metres along the way, UV.y 0..1 across it;
// UV2 the band's width and the day it was trodden; COLOR.r how deep, COLOR.g how soaked.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://scripts/map3d/base/terrain_ground.gdshaderinc"
#include "res://scripts/map3d/ground/mud.gdshaderinc"

uniform float today = 0.0;
uniform float lasts_days = 12.0;
uniform float lane_m = 7.5;
uniform float pull_m = 2.5;
uniform vec4 dry_earth : source_color = vec4(0.47, 0.4, 0.27, 1.0);

varying vec2 v_xz;
varying vec3 v_up;
varying vec2 v_side;  // the way across the band, world xz

void vertex() {
	vec3 g = ground(VERTEX.xz);
	VERTEX.y = g.x + 0.4;
	v_xz = VERTEX.xz;
	v_side = NORMAL.xz;
	v_up = normalize(vec3(-g.y, 1.0, -g.z));
	NORMAL = v_up;
	TANGENT = normalize(cross(vec3(0.0, 0.0, 1.0), v_up)) ;
	BINORMAL = normalize(cross(v_up, TANGENT));
	vec4 eye = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * eye;
	vec4 nearer = PROJECTION_MATRIX * vec4(eye.xyz * (1.0 - min(pull_m / length(eye.xyz), 0.5)), 1.0);
	POSITION.z = nearer.z / nearer.w * POSITION.w;
}

float heavy() { return smoothstep(0.5, 1.0, mud_gain); }

// What the column did to one spot: x how deep a rut runs there, y the churned earth's height 0..1.
// A lane is the way of one file: each holds its own line, strength and gaps.
vec2 trodden(vec2 way, vec2 xz, float lanes) {
	float u = way.y / lane_m + (mud_noise(vec2(way.x / 160.0, 3.0)) - 0.5) * 0.5;
	float id = floor(u);
	float own = mud_hash(vec2(id, 1.7));
	float line = 0.5 + (own - 0.5) * 0.3 + (mud_noise(vec2(way.x / 85.0 + own * 90.0, id * 3.3)) - 0.5) * 0.3;
	float off = abs(fract(u) - line);
	float kept = smoothstep(0.42, 0.66, mud_noise(vec2(way.x / 46.0 + own * 50.0, id * 7.1)) * 0.6 + mud_hash(vec2(id, 9.1)) * 0.45);
	float rut = smoothstep((0.12 + 0.16 * own) * mix(0.8, 1.35, heavy()), 0.03, off) * kept;
	float steps = mud_noise(xz / 2.3) * 0.5 + mud_noise(xz / 5.5 + vec2(4.0)) * 0.5;
	rut = mix(0.35 * kept, rut, lanes);
	return vec2(rut, clamp(steps * 0.55 + 0.45 - rut * 0.5, 0.0, 1.0));
}

void fragment() {
	float px = max(fwidth(v_xz.x), fwidth(v_xz.y));
	float lanes = 1.0 - smoothstep(lane_m * 0.2, lane_m * 0.45, px);
	float wide = UV2.x;
	vec2 way = vec2(UV.x, (UV.y - 0.5) * wide);
	float age = clamp((today - UV2.y) / lasts_days, 0.0, 1.0);
	float soaked = COLOR.g;
	float edge = 1.0 - abs(UV.y * 2.0 - 1.0);
	float tatters = mud_noise(v_xz / 11.0) * 0.6 + mud_noise(v_xz / 29.0 + vec2(2.0, 7.0)) * 0.4;
	float band = smoothstep(0.0, 0.5, edge + (tatters - 0.55) * 0.5) * smoothstep(0.0, 0.1, edge);
	vec2 t = trodden(way, v_xz, lanes);
	float e = max(px, 0.6);
	vec2 rise = vec2(trodden(way + vec2(-v_side.y, v_side.x) * e, v_xz + vec2(e, 0.0), lanes).y - t.y,
		trodden(way + v_side * e, v_xz + vec2(0.0, e), lanes).y - t.y);
	vec3 wet_earth = mix(mud_deep.rgb, mud_ridge.rgb, t.y);
	vec3 dry = dry_earth.rgb * (0.7 + 0.5 * t.y);
	float water = smoothstep(0.62, 0.85, t.x) * smoothstep(0.6, 0.72, mud_noise(v_xz / 15.0 + vec2(21.0, 4.0))) * soaked * lanes;
	ALBEDO = mix(mix(dry, wet_earth, soaked), mud_water.rgb, water);
	vec2 lean = -rise * 2.2 / e * lanes * (1.0 - water);
	NORMAL = normalize(mat3(VIEW_MATRIX) * normalize(v_up + vec3(lean.x, 0.0, lean.y)));
	ROUGHNESS = mix(mix(0.95, 0.6, soaked), 0.12, water);
	SPECULAR = mix(0.15, 0.3, water);
	// the ruts are bare; between them the grass holds but where the whole ground is churned
	float middle = smoothstep(0.15, 0.8, edge);
	float churned = smoothstep(mix(0.66, 0.46, heavy()), mix(0.84, 0.66, heavy()), tatters * 0.62 + middle * 0.3 + mud_noise(v_xz / 4.5) * 0.18 * lanes)
		* mix(0.2, 0.85, soaked) * mix(0.6, 1.0, heavy());
	float held = band * max(t.x, churned) * COLOR.r * (1.0 - age);
	ALPHA = clamp(held, 0.0, 0.92) * mix(0.8, 1.0, heavy()) * step(0.01, mud_gain);
}
