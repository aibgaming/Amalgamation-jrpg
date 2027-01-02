shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// A ripple where a drop lands.
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * smoothstep(0.72, 0.8, r) * smoothstep(1.0, 0.94, r);
}
