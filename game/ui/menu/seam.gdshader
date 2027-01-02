shader_type canvas_item;
// Menu backdrop: ink on one side of a torn seam, the accent world on the other.
uniform vec4 accent : source_color = vec4(1.0, 0.83, 0.0, 1.0);
uniform vec4 ink : source_color = vec4(0.05, 0.047, 0.07, 1.0);
uniform vec4 paper : source_color = vec4(0.95, 0.92, 0.87, 1.0);
uniform float seam_at = 0.3;
uniform float open = 1.0;
uniform float ink_alpha = 0.93;
uniform float aspect = 1.78;
uniform float clock = 0.0;
float tri(float x) { return abs(fract(x) - 0.5) * 2.0; }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
	float lean = p.x + p.y * 0.24;
	float tear = 0.05 * tri(p.y * 2.7 + 0.2) + 0.022 * tri(p.y * 8.3 + 0.6);
	float s = lean + tear - mix(1.3, seam_at, open);
	vec4 col = vec4(ink.rgb, ink_alpha * open);
	if (s > 0.0) {
		float band = step(0.5, fract(lean * 2.2 - clock * 0.07));
		vec3 c = mix(accent.rgb, accent.rgb * 0.82, band);
		vec2 g = mat2(vec2(0.97, -0.24), vec2(0.24, 0.97)) * p * 46.0;
		float dots = length(fract(g) - 0.5);
		c = mix(c, ink.rgb, step(dots, 0.46 * smoothstep(-0.25, 0.55, p.y)));
		col = vec4(c, 1.0);
	} else {
		float line = step(0.965, fract(lean * 7.0 + clock * 0.06)) * step(0.5, tri(p.y * 0.6 + clock * 0.03));
		col.rgb = mix(col.rgb, accent.rgb * 0.45, line);
	}
	col = mix(col, paper, step(abs(s), 0.008));
	COLOR = col;
}
