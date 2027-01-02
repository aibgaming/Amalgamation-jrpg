shader_type spatial;
render_mode diffuse_toon, specular_disabled;
// Leaning cut-paper panels with halftone. Works on any box, in world metres.
uniform vec3 base : source_color = vec3(0.17, 0.14, 0.30);
uniform vec3 second : source_color = vec3(0.24, 0.19, 0.42);
uniform vec3 ink : source_color = vec3(0.055, 0.047, 0.10);
uniform vec3 accent : source_color = vec3(1.0, 0.18, 0.30);
uniform float panel = 4.4;
uniform float top = 5.0;
uniform float bottom = 0.0;
varying vec3 world;
varying vec3 side;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = abs((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float along = side.x > 0.5 ? world.z : world.x;
	vec2 p = side.y > 0.5 ? world.xz : vec2(along, world.y);
	float h = side.y > 0.5 ? 1.0 : clamp((world.y - bottom) / (top - bottom), 0.0, 1.0);
	float lean = (p.x + p.y * 0.24) / panel;
	float aa = fwidth(lean);
	float odd = step(0.5, fract(lean * 0.5));
	vec3 col = mix(base, second, odd);
	vec2 g = mat2(vec2(0.97, 0.24), vec2(-0.24, 0.97)) * p * 3.2;
	float size = 0.66 * smoothstep(0.75, 0.0, h);
	float ga = max(fwidth(g.x), fwidth(g.y));
	col = mix(col, ink, (1.0 - smoothstep(size - ga, size + ga, length(fract(g) - 0.5))) * step(0.01, size));
	float seam = abs(fract(lean) - 0.5);
	col = mix(col, ink, smoothstep(0.5 - 0.02 - aa, 0.5 - 0.02, seam));
	// A slash of accent on every fourth panel.
	float slot = fract(lean * 0.25) * 4.0;
	float slash = step(0.12, slot) * step(slot, 0.26);
	col = mix(col, accent, slash * step(side.y, 0.5));
	ALBEDO = col;
	EMISSION = accent * slash * step(side.y, 0.5) * 0.35;
}
