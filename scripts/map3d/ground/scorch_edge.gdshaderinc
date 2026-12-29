// Where the fire went on land laid waste: the ONE edge the ground (Map3DGroundTint) and the blades
// on it (sward.gdshader) both ask for, so a blade is burnt where the ground under it is. Needs
// wx_noise. The uniforms are Map3DWeatherLook's, handed over by Map3DLayerWeather.ground_uniforms.

uniform highp sampler2D weather_scorch : filter_linear, repeat_disable;  // what is left of the fire, 0..1
uniform float weather_scorch_on = 0.0;
uniform float weather_scorch_grass = 0.6;
uniform float weather_scorch_patch_m = 520.0;
uniform float weather_scorch_soft = 0.16;
uniform float weather_scorch_close_m = 620.0;
uniform float weather_scorch_ragged = 0.3;
uniform vec4 weather_scorch_char = vec4(0.17, 0.15, 0.14, 1.0);
uniform vec4 weather_scorch_stubble = vec4(0.47, 0.41, 0.29, 1.0);

// How far the look of open grass close by has come in, 0..1, `far` metres from the eye.
float scorch_close(float far) {
	return 1.0 - smoothstep(weather_scorch_close_m * 0.5, weather_scorch_close_m, far);
}

// How much of the fire it takes to burn the place `p` (world metres), 0..1; `high` is the ground
// picture's own height there. Close by, the fire goes from tuft to tuft. After the edge come the waves
// it is made of, each 0..1: the fine one, the licks, the tufts. `take` is the fire there is: the tufts are
// worked out only where they can turn it, or where the place is burnt.
vec4 scorch_edge(vec2 p, float high, float take, float close) {
	// the flames' own licks: two waves turned against each other, or their grid shows up close
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	vec2 q = turn * p / (weather_scorch_patch_m * 0.045);
	float lick = wx_noise(q + vec2(2.9, 8.3)) * 0.6 + wx_noise(turn * q * 3.1 + vec2(4.1, 0.7)) * 0.4;
	float fine = wx_noise(p / (weather_scorch_patch_m * 0.12) + vec2(5.3, 1.7));
	float edge = wx_noise(p / weather_scorch_patch_m + vec2(3.7, 11.9)) * 0.42 + fine * 0.22 + lick * 0.16 + high * 0.2;
	float tuft = 0.5;
	if (close > 0.0 && take > edge - weather_scorch_ragged * 0.5 - weather_scorch_soft) {
		// the cells are counted anew every 512, or the hash runs out of digits this far from the origin
		tuft = wx_noise(mod(turn * p / 3.7, 512.0)) * 0.5 + wx_noise(mod(p / 1.3, 512.0)) * 0.5;
		edge += (tuft - 0.5) * weather_scorch_ragged * close;
	}
	return vec4(edge, fine, lick, tuft);
}

// The half-width of that edge: soft from afar, a tuft's own close by.
float scorch_soft(float close) {
	return mix(weather_scorch_soft, weather_scorch_soft * 0.25, close);
}
