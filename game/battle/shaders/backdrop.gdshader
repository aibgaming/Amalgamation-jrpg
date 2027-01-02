shader_type spatial;
// Finisher backdrop: two worlds of cut paper sliding against each other.
render_mode unshaded, shadows_disabled, fog_disabled;
uniform vec4 accent : source_color = vec4(1.0, 0.83, 0.0, 1.0);
uniform vec4 ink : source_color = vec4(0.05, 0.047, 0.07, 1.0);
uniform vec4 paper : source_color = vec4(0.95, 0.92, 0.87, 1.0);
uniform float reveal = 1.0;
uniform float aspect = 1.78;
float tri(float x) { return abs(fract(x) - 0.5) * 2.0; }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
	float lean = p.x + p.y * -0.24;
	// Torn seam between the accent half and the ink half.
	float tear = 0.05 * tri(p.y * 3.1 + 0.2) + 0.025 * tri(p.y * 9.7 + 0.6);
	float seam = lean + tear - mix(1.4, -0.12, reveal);
	vec3 col = ink.rgb;
	if (seam > 0.0) {
		col = accent.rgb;
		float band = step(0.5, fract(lean * 2.2 - TIME * 0.11));
		col = mix(col, accent.rgb * 0.82, band);
		vec2 g = mat2(vec2(0.97, 0.24), vec2(-0.24, 0.97)) * p * 46.0;
		float dots = length(fract(g) - 0.5);
		col = mix(col, ink.rgb, step(dots, 0.42 * smoothstep(0.1, -0.55, p.y + 0.1)));
	} else {
		float line = step(0.955, fract(lean * 9.0 + TIME * 0.16)) * step(0.35, tri(p.y * 0.7 + TIME * 0.05));
		col = mix(col, accent.rgb * 0.5, line);
	}
	col = mix(col, paper.rgb, step(abs(seam), 0.012));
	ALBEDO = col;
}
