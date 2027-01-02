shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
// Full-screen depth outline. Lives on a quad under the camera.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 ink : source_color = vec3(0.02, 0.01, 0.05);
uniform float thickness = 1.2;
uniform float strength = 0.85;
uniform float fade_distance = 90.0;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
float lin(vec2 uv, mat4 ip) {
	float d = texture(depth_tex, uv).x;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 v = ip * vec4(vec3(uv, d) * 2.0 - 1.0, 1.0);
	#else
	vec4 v = ip * vec4(uv * 2.0 - 1.0, d, 1.0);
	#endif
	return -v.z / v.w;
}
void fragment() {
	vec2 px = thickness / VIEWPORT_SIZE;
	float c = lin(SCREEN_UV, INV_PROJECTION_MATRIX);
	float l = lin(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float r = lin(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float u = lin(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float d = lin(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	// second derivative of inverse depth is zero across flat surfaces
	float e = abs(1.0 / l + 1.0 / r - 2.0 / c) + abs(1.0 / u + 1.0 / d - 2.0 / c);
	float edge = smoothstep(0.02, 0.06, e * c);
	ALBEDO = ink;
	ALPHA = edge * strength * (1.0 - smoothstep(fade_distance * 0.4, fade_distance, c));
}
