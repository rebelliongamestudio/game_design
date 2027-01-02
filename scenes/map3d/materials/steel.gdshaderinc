// A map soldier's steel: plate, mail, helm and blade are one metal on every man, whatever his own
// maps say. Most maps hold the metal at about 0.45 and its colour near black, which alone reads as grey
// paint: it takes the sun as cloth does and mirrors almost nothing.
//
// Steel is seen by what it mirrors, and the engine's picture of the sky holds only the light that fills
// the shadows, one flat tone above and one below (map_sky.gdshader). So a soldier's steel mirrors a sky
// of its own, drawn here in the same colours and by the same hour (`sky_above`, `sky_below`, whose alpha is
// its strength; Map3DSky.mirrored_above): deep overhead, bright toward the horizon, then the dark land. Nothing
// else on the map is lit by it.
global uniform vec4 sky_above : source_color;
global uniform vec4 sky_below : source_color;

group_uniforms steel;
// The painted metal at which a texel is bare steel, and under which it is none.
uniform vec2 steel_from_to = vec2(0.14, 0.38);
// The painted colour times this is the steel's own; no part of it over `steel_brightest`.
uniform float steel_gain = 2.5;
uniform float steel_brightest : hint_range(0.0, 1.0) = 0.46;
// Plate has this share of its painted roughness, and is never smoother than `plate_smoothest`: a soldier's plate is
// hammered and worn, not chromed. Rings are at least as rough as `mail_roughness`.
uniform float plate_smoothest : hint_range(0.0, 1.0) = 0.36;
uniform float plate_roughness = 0.85;
uniform float mail_roughness : hint_range(0.0, 1.0) = 0.5;
// What the steel mirrors, in shares of the sky's and the ground's light.
uniform float sky_overhead = 0.55;
uniform float sky_horizon = 2.2;
uniform float land_mirrored = 0.45;
// How unlike one side of the sky is the other, so that a turning man's plates change.
uniform float sky_uneven = 0.25;
group_uniforms;

float steel_share(float painted) {
	return smoothstep(steel_from_to.x, steel_from_to.y, painted);
}

vec3 steel_colour(vec3 painted) {
	vec3 lifted = painted * steel_gain;
	return lifted * min(1.0, steel_brightest / max(max(lifted.r, lifted.g), max(lifted.b, 1e-4)));
}

float steel_roughness(float painted, float mail) {
	return mix(max(painted * plate_roughness, plate_smoothest), max(painted, mail_roughness), mail);
}

// The engine's own reading of a normal map.
vec3 mapped_normal(vec3 normal, vec3 tangent, vec3 binormal, vec3 map, float depth) {
	vec3 bump = vec3(map.rg * 2.0 - 1.0, 0.0);
	bump.z = sqrt(max(1.0 - dot(bump.xy, bump.xy), 0.0));
	return normalize(mix(normal, tangent * bump.x + binormal * bump.y + normal * bump.z, depth));
}

// The light that steel of `roughness` throws back from `toward` (in the world): the rougher, the softer
// the line between sky and land.
vec3 steel_mirrors(vec3 toward, float roughness) {
	float soft = mix(0.05, 1.1, roughness);
	float high = clamp(toward.y, 0.0, 1.0);
	float glow = mix(sky_overhead, sky_horizon, pow(1.0 - high, 2.5));
	glow *= 1.0 + sky_uneven * sin(atan(toward.x, toward.z) * 2.0 + 0.8) * (1.0 - high);
	vec3 sky = sky_above.rgb * sky_above.a * glow;
	vec3 land = sky_below.rgb * sky_below.a * land_mirrored;
	return mix(land, sky, smoothstep(-soft, soft * 0.5, toward.y));
}
