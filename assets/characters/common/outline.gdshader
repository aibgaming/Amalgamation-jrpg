shader_type spatial;
// Inverted hull ink line. Drawn as next_pass of cel.gdshader.
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;
uniform float width = 0.0042;
uniform vec3 ink : source_color = vec3(0.05, 0.03, 0.09);
uniform float ink_mix = 0.80;
uniform float dissolve = 0.0;
uniform bool use_palette = false;
varying vec3 base;
void vertex() {
	base = COLOR.rgb;
	float dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float fov = 1.0 / PROJECTION_MATRIX[1][1];
	float w = width * clamp(dist * fov * 0.62, 0.35, 3.5) * COLOR.a * 2.0;
	VERTEX += NORMAL * w;
}
void fragment() {
	if (dissolve > 0.02) discard;
	vec3 b = OUTPUT_IS_SRGB ? base : pow(base, vec3(2.2));
	if (use_palette) {
		b = vec3(0.3);
	}
	ALBEDO = mix(b * 0.35, ink, ink_mix);
}
