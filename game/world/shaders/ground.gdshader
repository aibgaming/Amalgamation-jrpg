shader_type spatial;
render_mode diffuse_lambert;
// World-space ground: tiles, grain, and optional wet neon puddles.
uniform vec3 color_a : source_color = vec3(0.08, 0.08, 0.14);
uniform vec3 color_b : source_color = vec3(0.11, 0.1, 0.19);
uniform vec3 puddle_a : source_color = vec3(1.0, 0.15, 0.6);
uniform vec3 puddle_b : source_color = vec3(0.1, 0.8, 1.0);
uniform float tile = 2.0;
uniform float line = 0.03;
uniform float patch_scale = 0.05;
uniform float wet = 0.0;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float p = n2(wp.xz * patch_scale) * 0.65 + n2(wp.xz * patch_scale * 4.0) * 0.35;
	vec3 c = mix(color_a, color_b, smoothstep(0.48, 0.52, p));
	vec2 g = fract(wp.xz / tile);
	float l = max(step(g.x, line), step(g.y, line));
	c *= 1.0 - l * 0.35;
	c *= 0.94 + 0.12 * h(floor(wp.xz / tile));
	ALBEDO = c * pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.95;
	if (wet > 0.0) {
		float pud = smoothstep(0.55, 0.6, n2(wp.xz * 0.22 + 9.0));
		float ripple = n2(wp.xz * vec2(5.0, 1.1) + vec2(0.0, TIME * 1.5));
		float streak = smoothstep(0.45, 0.8, ripple);
		vec3 neon = mix(puddle_a, puddle_b, smoothstep(0.4, 0.6, n2(wp.xz * 0.07 + 3.0)));
		float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		EMISSION = neon * pud * streak * wet * (0.15 + fres);
		ROUGHNESS = mix(0.5, 0.08, pud);
		METALLIC = 0.0;
	}
}
