shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec3 deep : source_color = vec3(0.02, 0.25, 0.4);
uniform vec3 shallow : source_color = vec3(0.1, 0.75, 0.75);
uniform vec3 foam : source_color = vec3(0.9, 1.0, 0.97);
uniform float speed = 0.6;
uniform float scale = 0.14;
uniform float emissive = 0.15;
uniform float swell = 0.12;
varying vec3 wp;
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float vor(vec2 p, float t) {
	vec2 i = floor(p); vec2 f = fract(p); float a = 8.0; float b = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = h2(i + vec2(float(x), float(y)));
		o = 0.5 + 0.45 * sin(t + 6.2831 * o);
		float d = length(vec2(float(x), float(y)) + o - f);
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	}
	return b - a;
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wp.x * 0.3 + TIME * speed * 1.7) * swell + cos(wp.z * 0.23 + TIME * speed) * swell;
}
void fragment() {
	float t = TIME * speed;
	float e = vor(wp.xz * scale + vec2(t * 0.05), t);
	float e2 = vor(wp.xz * scale * 2.3 - vec2(t * 0.08), t * 1.3);
	vec3 c = mix(shallow, deep, smoothstep(0.05, 0.4, e));
	float line = 1.0 - smoothstep(0.02, 0.06, e);
	float spark = 1.0 - smoothstep(0.01, 0.03, e2);
	c = mix(c, foam, clamp(line * 0.8 + spark * 0.25, 0.0, 1.0));
	ALBEDO = c;
	EMISSION = c * emissive;
	ROUGHNESS = 0.6;
}
