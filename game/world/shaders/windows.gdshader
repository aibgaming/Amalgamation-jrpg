shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Building walls. UV is in metres along the wall, UV2 = (seed, lit ratio).
uniform vec3 lit_a : source_color = vec3(1.0, 0.82, 0.45);
uniform vec3 lit_b : source_color = vec3(0.35, 0.9, 1.0);
uniform vec3 lit_c : source_color = vec3(1.0, 0.3, 0.7);
uniform vec3 dark : source_color = vec3(0.03, 0.03, 0.08);
uniform vec2 cell = vec2(2.0, 3.0);
uniform vec2 pane = vec2(0.66, 0.58);
uniform float energy = 1.1;
varying flat vec2 info;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { info = UV2; }
void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec2 g = UV / cell;
	vec2 id = floor(g + 0.001);
	vec2 f = g - id - 0.5;
	float inside = step(abs(f.x), pane.x * 0.5) * step(abs(f.y), pane.y * 0.5);
	float r = h(id + info.x * 53.0);
	float on = step(1.0 - info.y, r);
	float pick = h(id.yx + info.x * 11.0);
	vec3 c = pick < 0.6 ? lit_a : (pick < 0.85 ? lit_b : lit_c);
	float blind = step(f.y + 0.5, 0.35 + h(id * 3.1) * 0.9);
	float band = step(0.94, fract(g.y));
	ALBEDO = mix(base * (1.0 - band * 0.35), dark, inside);
	EMISSION = c * inside * on * energy * (0.35 + 0.65 * blind) * (0.5 + 0.5 * h(id + 7.0));
	ROUGHNESS = 1.0;
}
void light() {
	float n = smoothstep(-0.02, 0.06, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * n * 0.8 / PI;
}
