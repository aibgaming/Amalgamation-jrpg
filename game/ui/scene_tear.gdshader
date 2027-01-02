shader_type canvas_item;
// The last frame as a sheet of paper that rips down the middle and falls away.
uniform sampler2D page : filter_linear;
uniform vec4 edge : source_color = vec4(0.95, 0.92, 0.87, 1.0);
uniform vec4 glow : source_color = vec4(1.0);
uniform float aspect = 1.78;
// 0 to 1: the rip runs down the page. 1 to 2: the halves part.
uniform float amount = 0.0;
float tri(float x) { return abs(fract(x) - 0.5) * 2.0; }
float seam(vec2 uv) {
	vec2 p = (uv - 0.5) * vec2(aspect, 1.0);
	return p.x + p.y * 0.24 + 0.05 * tri(p.y * 2.7 + 0.2) + 0.022 * tri(p.y * 8.3 + 0.6) - 0.05;
}
// One half, moved by off and turned by a around the bottom of the page.
vec4 half_page(vec2 uv, float side, float gap, float turn) {
	vec2 p = (uv - vec2(0.5, 1.0)) * vec2(aspect, 1.0);
	p.x -= side * gap;
	float c = cos(turn * side);
	float s = sin(turn * side);
	p = mat2(vec2(c, -s), vec2(s, c)) * p;
	vec2 q = p / vec2(aspect, 1.0) + vec2(0.5, 1.0);
	float d = seam(q) * side;
	if (d < 0.0 || q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) {
		return vec4(0.0);
	}
	float torn = step(q.y, amount * 1.05) * step(d, 0.006 + 0.012 * min(amount, 1.0) * tri(q.y * 23.0));
	return vec4(mix(textureLod(page, q, 0.0).rgb, edge.rgb, torn), 1.0);
}
void fragment() {
	float part = clamp(amount - 1.0, 0.0, 1.0);
	float gap = part * part * (aspect * 0.5 + 0.35) + 0.012 * smoothstep(0.0, 1.0, amount);
	float turn = part * 0.16;
	vec4 col = half_page(UV, -1.0, gap, turn);
	vec4 right = half_page(UV, 1.0, gap, turn);
	col = mix(col, right, right.a);
	if (col.a < 0.5) {
		// Light spills through the rip, then clears to the new scene.
		col = vec4(glow.rgb, 1.0 - smoothstep(0.05, 0.5, part));
	}
	COLOR = col;
}
