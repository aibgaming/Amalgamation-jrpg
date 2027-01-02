shader_type sky;
uniform vec3 top : source_color = vec3(0.03, 0.02, 0.12);
uniform vec3 mid : source_color = vec3(0.25, 0.05, 0.35);
uniform vec3 horizon : source_color = vec3(0.9, 0.2, 0.5);
uniform vec3 disc_color : source_color = vec3(1.0, 0.95, 0.8);
uniform vec3 disc_dir = vec3(0.3, 0.45, -1.0);
uniform float disc_size = 0.11;
uniform float stars = 1.0;
uniform vec3 cloud_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float cloud_amount = 0.3;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void sky() {
	vec3 d = normalize(EYEDIR);
	float y = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(horizon, mid, smoothstep(0.0, 0.28, y));
	c = mix(c, top, smoothstep(0.2, 0.75, y));
	vec2 uv = vec2(atan(d.x, -d.z) * 24.0, d.y * 26.0);
	// halftone dots rising from the horizon, comic style
	vec2 hv = fract(uv * 2.0) - 0.5;
	float dots = step(length(hv), 0.42 * (1.0 - smoothstep(0.0, 0.3, y)));
	c = mix(c, c * 1.22, dots * 0.5);
	vec3 dd = normalize(disc_dir);
	float a = acos(clamp(dot(d, dd), -1.0, 1.0));
	c = mix(c, disc_color * 0.6, (1.0 - smoothstep(disc_size, disc_size * 2.2, a)) * 0.35);
	c = mix(c, disc_color, 1.0 - smoothstep(disc_size - 0.002, disc_size, a));
	vec2 sg = floor(uv * 5.0);
	float s = step(0.994, h(sg)) * step(length(fract(uv * 5.0) - 0.5), 0.25);
	c += vec3(s) * stars * smoothstep(0.1, 0.5, y) * step(disc_size, a);
	if (cloud_amount > 0.0) {
		vec2 cuv = vec2(uv.x * 0.22 + TIME * 0.02, d.y * 9.0);
		float cl = n2(cuv) * 0.6 + n2(cuv * 2.3) * 0.3 + n2(cuv * 5.1) * 0.1;
		float m = smoothstep(1.0 - cloud_amount, 1.02 - cloud_amount, cl + 0.15) * smoothstep(0.02, 0.1, d.y) * (1.0 - smoothstep(0.35, 0.6, d.y));
		vec2 lo = cuv + vec2(0.05, -0.32);
		float below = n2(lo) * 0.6 + n2(lo * 2.3) * 0.3 + n2(lo * 5.1) * 0.1;
		float under = smoothstep(0.97 - cloud_amount, 0.99 - cloud_amount, below + 0.15);
		c = mix(c, mix(cloud_color * 0.82, cloud_color, under), m * 0.85);
	}
	COLOR = c;
}
