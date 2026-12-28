// The 3D map's sky, two pictures in one. The engine draws it once into a small picture all round
// (AT_CUBEMAP_PASS), which every surface takes its ambient light from, and metal what it mirrors: there it
// is only the light that fills the shadows, the sky's from above and the ground's from below, by the
// hour (Map3DSky.stand). For the camera it is the sky itself.
shader_type sky;

uniform vec3 light_above : source_color = vec3(0.79, 0.88, 1.0);
uniform vec3 light_below : source_color = vec3(0.78, 0.75, 0.66);
uniform float light_energy = 0.41;

uniform vec3 top_color : source_color = vec3(0.184, 0.345, 0.471);
uniform vec3 horizon_color : source_color = vec3(0.663, 0.749, 0.8);
uniform vec3 bottom_color : source_color = vec3(0.180, 0.290, 0.361);
// How much of its own colour the sky keeps, 1 by day.
uniform float shine = 1.0;

void sky() {
	if (AT_CUBEMAP_PASS) {
		COLOR = mix(light_below, light_above, smoothstep(-0.1, 0.1, EYEDIR.y)) * light_energy;
	} else {
		float off_horizon = abs(asin(clamp(EYEDIR.y, -1.0, 1.0))) / (0.5 * PI);
		bool up = EYEDIR.y > 0.0;
		float turned = 1.0 - pow(1.0 - off_horizon, up ? 6.7 : 50.0);
		COLOR = mix(horizon_color, up ? top_color : bottom_color, turned) * shine;
	}
}
