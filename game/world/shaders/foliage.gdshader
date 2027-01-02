shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform vec3 root_color : source_color = vec3(0.1, 0.35, 0.12);
uniform vec3 tip_color : source_color = vec3(0.6, 0.85, 0.3);
uniform float sway = 0.35;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float gust = sin(w.x * 0.18 + w.z * 0.11 + TIME * 1.6) * 0.6 + sin(w.x * 0.7 + TIME * 3.1) * 0.25;
	VERTEX.x += gust * sway * UV.y * UV.y;
	VERTEX.z += gust * sway * 0.5 * UV.y * UV.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = mix(root_color, tip_color, UV.y) * pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
}
