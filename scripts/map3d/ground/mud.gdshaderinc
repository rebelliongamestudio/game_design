// Wet ground up close: where mud gathers and where water stands in it. Shared by the ground, the
// roads and the ruts of a march, so that one puddle runs through all three. The values are
// Map3DWeatherLook's, handed over by Map3DLayerWeather.mud_uniforms. The noise is read from one
// tiling picture, which costs a fraction of working it out, and its mipmaps calm it far off.
uniform float mud_gain = 0.0;  // 0 none .. 1 whole
uniform sampler2D mud_waves : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform vec4 mud_deep : source_color = vec4(0.17, 0.125, 0.085, 1.0);
uniform vec4 mud_ridge : source_color = vec4(0.31, 0.245, 0.165, 1.0);
uniform vec4 mud_water : source_color = vec4(0.125, 0.12, 0.105, 1.0);
const float MUD_CELLS = 64.0;  // the picture's waves a side (scenes/map3d/materials/mud_waves.tres)
const float MUD_TEXELS = 8.0;  // and its texels a wave

// A chance 0..1 of a whole-number place.
float mud_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Smooth waves in 0..1, one a unit of `p`; `px` is how many units a screen pixel covers. The level
// is asked for outright, so that it may be read inside a branch.
float mud_noise(vec2 p, float px) {
	return textureLod(mud_waves, p / MUD_CELLS, log2(max(px * MUD_TEXELS, 1.0))).r;
}

// How wet the ground is, 0..1, by the weather lying on it (wet, mud, snow, overcast).
float mud_soaked(vec4 wx) {
	return max(wx.g, wx.r * 0.7) * (1.0 - wx.b);
}

// x: how far the ground at `xz` is mud, y: how far water stands on it. `bare` is how little grows
// there, `level` how flat it lies, `px` the metres a screen pixel covers.
vec2 mud_gather(vec2 xz, float soaked, float bare, float level, float px) {
	float lies = smoothstep(0.85, 0.97, level);
	float need = mix(0.95, 0.56, soaked) - bare * 0.2;
	float n = mud_noise(xz / 140.0, px / 140.0) * 0.5 + mud_noise(xz / 47.0 + vec2(3.7, 9.2), px / 47.0) * 0.32;
	if (lies <= 0.0 || n + 0.18 < need - 0.05) {
		return vec2(0.0);  // no finer wave lifts it over the edge
	}
	n += mud_noise(xz / 13.0 + vec2(8.1, 1.3), px / 13.0) * 0.18;
	float mud = smoothstep(need - 0.05, need + 0.1, n) * lies;
	float seen = 1.0 - smoothstep(1.0, 2.5, px);  // from high up a puddle is a grey patch
	float pool = 0.0;
	if (seen > 0.0 && mud > 0.45) {
		float low = mud_noise(xz / 34.0 + vec2(21.0, 4.0), px / 34.0) * 0.62 + mud_noise(xz / 9.0, px / 9.0) * 0.38;
		pool = smoothstep(0.7, 0.8, low + 0.1 * mud) * smoothstep(0.45, 0.9, mud) * smoothstep(0.985, 0.997, level) * soaked * seen;
	}
	return vec2(mud, pool) * mud_gain;
}
