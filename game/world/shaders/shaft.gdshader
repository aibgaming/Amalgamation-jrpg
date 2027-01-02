shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A cone of light under a lamp. UV.y runs up the cone in metres, UV2.x is its height.
uniform float strength = 0.16;
void fragment() {
	float v = clamp(UV.y / UV2.x, 0.0, 1.0);
	float side = abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	// Fades out at the lens, so walking through one never whites out the view.
	ALPHA = strength * v * v * smoothstep(0.05, 0.7, side) * smoothstep(2.0, 7.0, -VERTEX.z);
}
