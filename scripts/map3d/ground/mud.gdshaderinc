// Wet ground up close: where mud gathers and where water stands in it. Shared by the ground, the
// roads and the ruts of a march, so that one puddle runs through all three.
uniform float mud_gain = 1.0;  // 0 none .. 1 whole
uniform vec4 mud_deep : source_color = vec4(0.17, 0.125, 0.085, 1.0);
uniform vec4 mud_ridge : source_color = vec4(0.31, 0.245, 0.165, 1.0);
uniform vec4 mud_water : source_color = vec4(0.22, 0.22, 0.2, 1.0);

float mud_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Value noise in 0..1, smooth between whole-number lattice points.
float mud_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(mud_hash(i), mud_hash(i + vec2(1.0, 0.0)), u.x),
		mix(mud_hash(i + vec2(0.0, 1.0)), mud_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// x: how far the ground at `xz` is mud, y: how far water stands on it. `soaked` 0..1 is the
// weather's, `bare` how little grows there, `level` how flat it lies. Each wave of the noise
// fades as it comes down to two screen pixels.
vec2 mud_gather(vec2 xz, float soaked, float bare, float level) {
	float px = max(fwidth(xz.x), fwidth(xz.y));
	float fine = 1.0 - smoothstep(3.0, 7.0, px);
	float broad = mud_noise(xz / 140.0) * 0.5 + mud_noise(xz / 47.0 + vec2(3.7, 9.2)) * 0.32;
	float n = broad + mix(0.09, mud_noise(xz / 13.0 + vec2(8.1, 1.3)) * 0.18, fine);
	float need = mix(0.95, 0.56, soaked) - bare * 0.2;
	float mud = smoothstep(need - 0.05, need + 0.1, n) * smoothstep(0.85, 0.97, level) * step(0.01, soaked);
	float low = mud_noise(xz / 34.0 + vec2(21.0, 4.0)) * 0.62 + mix(0.19, mud_noise(xz / 9.0) * 0.38, fine);
	float pool = smoothstep(0.7, 0.8, low + 0.1 * mud) * smoothstep(0.45, 0.9, mud)
		* smoothstep(0.985, 0.997, level) * soaked;
	return vec2(mud, pool * (1.0 - smoothstep(5.0, 12.0, px))) * mud_gain;
}
