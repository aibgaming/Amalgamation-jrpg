shader_type sky;
uniform vec4 top : source_color = vec4(0.05, 0.04, 0.12, 1.0);
uniform vec4 horizon : source_color = vec4(0.5, 0.1, 0.4, 1.0);
uniform vec4 accent : source_color = vec4(0.0, 0.8, 0.9, 1.0);
void sky() {
	float y = EYEDIR.y;
	// Flat printed bands instead of a smooth gradient.
	float t = floor(pow(clamp(y * 1.5, 0.0, 1.0), 0.6) * 7.0) / 7.0;
	vec3 col = mix(horizon.rgb, top.rgb, t);
	float a = atan(EYEDIR.x, -EYEDIR.z);
	float skew = a + y * 0.5;
	col = mix(col, accent.rgb, 0.16 * step(0.84, fract(skew * 2.4)) * step(0.06, y) * step(y, 0.5));
	COLOR = col;
}
