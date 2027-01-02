shader_type spatial;
render_mode diffuse_toon, specular_disabled;
// Training hall floor. Thin lines every metre, bold ones every five, and rings at 3, 6 and 9 m
// from the middle, so distances can be judged by eye.
uniform vec3 base : source_color = vec3(0.17, 0.15, 0.29);
uniform vec3 ink : source_color = vec3(0.075, 0.065, 0.13);
uniform vec3 accent : source_color = vec3(1.0, 0.83, 0.0);
uniform float half_size = 21.5;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float stroke(float d, float half_width, float aa) { return 1.0 - smoothstep(half_width - aa * 0.5, half_width + aa, d); }
void fragment() {
	vec2 p = world.xz;
	float aa = max(fwidth(p.x), fwidth(p.y));
	float far = smoothstep(0.02, 0.12, aa);
	vec2 tile = floor(p / 5.0);
	float checker = mod(tile.x + tile.y, 2.0);
	vec3 col = base * (0.93 + 0.14 * checker);
	vec2 m = abs(fract(p + 0.5) - 0.5);
	col = mix(col, base * 1.35, stroke(min(m.x, m.y), 0.012, aa) * 0.7 * (1.0 - far));
	vec2 b = abs(fract(p / 5.0 + 0.5) - 0.5) * 5.0;
	col = mix(col, ink, stroke(min(b.x, b.y), 0.035, aa) * 0.85);
	// Dots thicken towards the walls.
	float edge = max(abs(p.x), abs(p.y));
	vec2 g = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.6;
	float shade = smoothstep(11.0, half_size, edge);
	float dots = stroke(length(fract(g) - 0.5), 0.62 * shade, aa * 2.6) * step(0.02, shade);
	col = mix(col, mix(base, ink, 0.55), dots * (1.0 - far * 0.5));
	// Middle ring, torn in two like the game's seam.
	float r = length(p);
	float lean = p.x + p.y * -0.24;
	float inside = stroke(r, 3.0, aa);
	col = mix(col, lean > 0.0 ? base * 1.25 : ink * 2.2, inside * 0.55);
	col = mix(col, accent, stroke(abs(r - 3.0), 0.045, aa));
	col = mix(col, accent, inside * stroke(abs(lean), 0.03, aa));
	float ticks = step(0.5, fract(atan(p.y, p.x) * 36.0 / 6.28318));
	col = mix(col, accent, stroke(abs(r - 6.0), 0.045, aa) * ticks * 0.8);
	col = mix(col, accent, stroke(abs(r - 9.0), 0.045, aa) * ticks * 0.55);
	// Warning band along the walls.
	float band = smoothstep(half_size - 1.0 - aa, half_size - 1.0, edge);
	col = mix(col, mix(ink, accent, step(0.5, fract((p.x + p.y) * 0.5))), band);
	ALBEDO = col;
}
