// What a march leaves on the ground (Map3DLayerRuts): a band as wide as the column, churned to mud
// where the land is soaked and trodden thin where it is dry, with ruts along it and water in them.
// An instance is the stretch between two rows of the band, laid on the ground (Map3DShaderGround).
// Its transform is none: the twelve numbers are the two rows' places, their sides (as long as the
// band is wide), the metres along the way and the days they were trodden on; COLOR and the custom
// data are how deep each row lies at its one side, middle and other, and how soaked it was.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

#include "res://scripts/map3d/base/terrain_ground.gdshaderinc"
#include "res://scripts/map3d/ground/mud.gdshaderinc"

uniform float today = 0.0;
uniform float lasts_days = 12.0;
uniform float lane_m = 7.5;  // the way of one file
uniform float relief = 2.2;  // how high the churned earth stands
uniform float pull_m = 2.5;  // nearer the eye than it lies, or the ground's own folds would cover it
uniform vec4 dry_earth : source_color = vec4(0.47, 0.4, 0.27, 1.0);

varying vec2 v_xz;
varying vec3 v_way;  // metres along the way, metres across it from the middle, its width
varying vec2 v_trod;  // how deep, and the day
varying float v_soaked;

void vertex() {
	vec4 m0 = MODEL_MATRIX[0];
	vec4 m1 = MODEL_MATRIX[1];
	vec4 m2 = MODEL_MATRIX[2];
	vec4 m3 = MODEL_MATRIX[3];
	float k = VERTEX.z;
	float t = VERTEX.x;
	vec2 side = mix(m1.yz, m2.xy, k);
	v_xz = mix(m0.xy, vec2(m0.z, m1.x), k) + side * (t - 0.5);
	vec4 row = mix(COLOR, INSTANCE_CUSTOM, k);
	float wide = length(side);
	v_way = vec3(mix(m2.z, m3.x, k), (t - 0.5) * wide, wide);
	v_trod = vec2(t < 0.5 ? mix(row.x, row.y, t * 2.0) : mix(row.y, row.z, t * 2.0 - 1.0), mix(m3.y, m3.z, k));
	v_soaked = row.w;
	vec3 g = ground(v_xz);
	vec4 eye = VIEW_MATRIX * vec4(v_xz.x, g.x + 0.4, v_xz.y, 1.0);
	VERTEX = eye.xyz;
	NORMAL = mat3(VIEW_MATRIX) * normalize(vec3(-g.y, 1.0, -g.z));
	POSITION = PROJECTION_MATRIX * eye;
	vec4 nearer = PROJECTION_MATRIX * vec4(eye.xyz * (1.0 - min(pull_m / length(eye.xyz), 0.5)), 1.0);
	POSITION.z = nearer.z / nearer.w * POSITION.w;
}

void fragment() {
	// the grid's own rates, asked for before any pixel leaves
	float px = max(fwidth(v_xz.x), fwidth(v_xz.y));
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float held = v_trod.x * (1.0 - clamp((today - v_trod.y) / lasts_days, 0.0, 1.0)) * mud_gain;
	float edge = 1.0 - abs(v_way.y / v_way.z) * 2.0;
	float tatters = mud_noise(v_xz / 11.0, px / 11.0) * 0.6 + mud_noise(v_xz / 29.0 + vec2(2.0, 7.0), px / 29.0) * 0.4;
	float band = smoothstep(0.0, 0.5, edge + (tatters - 0.55) * 0.5) * smoothstep(0.0, 0.1, edge);
	if (held * band < 0.02) {
		discard;  // the light of what does not show is the dearest part of it
	}
	float lanes = 1.0 - smoothstep(lane_m * 0.2, lane_m * 0.45, px);

	// Each file holds its own line, strength and gaps.
	float rut = 0.2;
	float steps = 0.5;
	if (lanes > 0.0) {
		float u = v_way.y / lane_m + (mud_noise(vec2(v_way.x / 160.0, 3.0), px / 160.0) - 0.5) * 0.5;
		float id = floor(u);
		float own = mud_hash(vec2(id, 1.7));
		float line = 0.5 + (own - 0.5) * 0.3 + (mud_noise(vec2(v_way.x / 85.0 + own * 60.0, id * 3.3), px / 85.0) - 0.5) * 0.3;
		float kept = smoothstep(0.42, 0.66, mud_noise(vec2(v_way.x / 46.0 + own * 50.0, id * 7.1), px / 46.0) * 0.6 + mud_hash(vec2(id, 9.1)) * 0.45);
		rut = mix(rut, smoothstep((0.12 + 0.16 * own) * 1.35, 0.03, abs(fract(u) - line)) * kept, lanes);
		steps = mix(steps, mud_noise(v_xz / 2.3, px / 2.3) * 0.55 + tatters * 0.45, lanes);
	}
	float high = clamp(steps * 0.55 + 0.45 - rut * 0.5, 0.0, 1.0);  // the churned earth's height

	float water = smoothstep(0.62, 0.85, rut) * v_soaked * (1.0 - smoothstep(1.2, 3.0, px));
	if (water > 0.0) {
		water *= smoothstep(0.6, 0.72, mud_noise(v_xz / 15.0 + vec2(21.0, 4.0), px / 15.0));
	}
	vec3 dry = dry_earth.rgb * (0.7 + 0.5 * high);
	ALBEDO = mix(mix(dry, mix(mud_deep.rgb, mud_ridge.rgb, high), v_soaked), mud_water.rgb, water);

	// the height's own slope on the screen leans the normal
	vec3 across_y = cross(dpdy, NORMAL);
	vec3 across_x = cross(NORMAL, dpdx);
	float turn = dot(dpdx, across_y);
	vec3 lean = sign(turn) * (dFdx(high) * across_y + dFdy(high) * across_x);
	NORMAL = normalize(abs(turn) * NORMAL - relief * lanes * (1.0 - water) * lean);
	ROUGHNESS = mix(mix(0.95, 0.6, v_soaked), 0.12, water);
	SPECULAR = mix(0.15, 0.3, water);

	// the ruts are bare; between them the grass holds but where the whole ground is churned
	float churned = smoothstep(0.46, 0.66, tatters * 0.62 + smoothstep(0.15, 0.8, edge) * 0.3 + (steps - 0.5) * 0.18 + 0.09)
		* mix(0.2, 0.85, v_soaked);
	ALPHA = min(band * max(rut, churned) * held, 0.92);
	if (ALPHA < 0.02) {
		discard;
	}
}
