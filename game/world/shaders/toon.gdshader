shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Vertex-coloured cel shading shared by every environment mesh.
uniform vec3 rim_color : source_color = vec3(0.4, 0.5, 0.9);
uniform float rim_strength = 0.25;
uniform float softness = 0.04;
uniform float emission_boost = 0.0;
void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = base;
	ROUGHNESS = 1.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = rim_color * step(0.45, rim) * rim_strength * base + base * emission_boost;
}
void light() {
	float n = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.02 - softness, 0.02 + softness, n);
	float hi = smoothstep(0.62 - softness, 0.62 + softness, n) * 0.25;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (lit * 0.75 + hi) / PI;
}
