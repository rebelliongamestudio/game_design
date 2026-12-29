// The ENEMY's supply road on the WAR ROOM's sheet (WarSupplyMarks): a thorned line, told from the crown's
// own lines by its pattern and not by its red alone. A core with a bar across it every `dash_m + gap_m`;
// where his wagons roll the core is whole, beyond a cut it is broken and each bar crosses a dash. The mesh
// is WarSupplyFlow.ribbon's: two vertices at each point ON the line, NORMAL the side each grows toward,
// pushed `width_m` apart (the bars' length) and lifted `lift_m` off the sheet; UV.x the metres along the
// line, NEGATIVE where it is whole, UV.y 0..1 across. Table metres, so it lies on the sheet like its ink.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, shadows_disabled, fog_disabled;

uniform vec4 colour : source_color = vec4(0.56, 0.165, 0.125, 0.95);
uniform float width_m = 0.022;
// the core's share of the width
uniform float core_share : hint_range(0.0, 1.0) = 0.4;
uniform float lift_m = 0.0009;
uniform float dash_m = 0.016;
uniform float gap_m = 0.011;
// a bar's breadth along the line
uniform float bar_m = 0.004;

void vertex() {
	VERTEX += NORMAL * (0.5 * width_m);
	VERTEX.y += lift_m;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float across = abs(UV.y * 2.0 - 1.0);
	float aa = max(fwidth(across), 0.0001);
	float phase = mod(abs(UV.x), max(dash_m + gap_m, 0.0001));
	bool bar = abs(phase - dash_m * 0.5) < bar_m * 0.5;
	if (!bar && UV.x >= 0.0 && phase >= dash_m) {
		discard;
	}
	float half_width = bar ? 1.0 : core_share;
	ALBEDO = colour.rgb;
	ALPHA = colour.a * smoothstep(half_width, half_width - aa, across);
}
