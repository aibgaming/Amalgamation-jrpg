shader_type canvas_item;
// Tears the picture along a jagged seam, and closes it again leaving a bright join.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float gap = 0.0;          // width of the tear, in screen widths
uniform float join = 0.0;         // brightness of the mended line
uniform float clock = 0.0;
uniform float shape = 0.0;        // a different tear for each city
uniform vec3 accent : source_color = vec3(1.0);
uniform vec3 gold : source_color = vec3(1.0, 0.86, 0.45);

float hash(float n) { return fract(sin(n * 91.7 + shape * 13.1) * 4375.5); }

float path(float y) {
	float k = y * 7.0;
	float a = mix(hash(floor(k)), hash(floor(k) + 1.0), fract(k));
	float k2 = y * 23.0;
	float b = mix(hash(floor(k2) + 50.0), hash(floor(k2) + 51.0), fract(k2));
	return 0.5 + (0.5 - y) * 0.34 + (a - 0.5) * 0.12 + (b - 0.5) * 0.025;
}

void fragment() {
	float d = SCREEN_UV.x - path(SCREEN_UV.y);
	float side = d < 0.0 ? -1.0 : 1.0;
	float w = gap * (0.75 + 0.5 * hash(floor(SCREEN_UV.y * 9.0) + 80.0));
	vec2 uv = SCREEN_UV - side * vec2(gap * 0.5, gap * 0.22);
	vec3 c = texture(screen, uv).rgb;
	float torn = clamp(gap * 9.0, 0.0, 1.0);
	// The far side still belongs to another world: pale and violet.
	vec3 other = mix(vec3(0.10, 0.04, 0.26), vec3(0.93, 0.87, 1.0), dot(c, vec3(0.3, 0.5, 0.2)));
	c = mix(c, other, torn * (side > 0.0 ? 0.85 : 0.0));
	float e = abs(d);
	if (e < w * 0.5) {
		float deep = e / max(w * 0.5, 0.0001);
		float star = step(0.985, fract(sin(dot(floor(SCREEN_UV * vec2(160.0, 90.0)), vec2(12.9, 78.2))) * 43758.5));
		c = mix(vec3(0.05, 0.02, 0.14), vec3(0.45, 0.28, 1.0), pow(deep, 5.0)) + star * (0.5 + 0.5 * sin(clock * 3.0 + SCREEN_UV.y * 40.0));
		c = mix(c, vec3(1.0), smoothstep(0.9, 1.0, deep));
	}
	float shine = 0.7 + 0.3 * sin(SCREEN_UV.y * 30.0 - clock * 4.0);
	c = mix(c, gold, join * smoothstep(0.0036, 0.0018, e) * shine);
	c += gold * join * 0.35 * smoothstep(0.03, 0.0, e) * shine;
	COLOR = vec4(c, 1.0);
}
