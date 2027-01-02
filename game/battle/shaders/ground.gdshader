shader_type spatial;
render_mode diffuse_toon, specular_disabled;
uniform vec4 base : source_color = vec4(0.1, 0.1, 0.15, 1.0);
uniform vec4 line : source_color = vec4(1.0, 0.2, 0.6, 1.0);
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float r = length(world.xz);
	vec2 q = vec2(world.x + world.z * 0.24, world.z) * 0.5;
	vec2 f = abs(fract(q) - 0.5);
	vec2 w = fwidth(q);
	float grid = max(smoothstep(0.5 - w.x * 1.5 - 0.008, 0.5 - 0.004, f.x), smoothstep(0.5 - w.y * 1.5 - 0.008, 0.5 - 0.004, f.y));
	float slab = fract(sin(dot(floor(q), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 col = base.rgb * (0.82 + 0.3 * slab);
	col = mix(col, line.rgb * 0.7, grid * 0.35);
	float ring = 1.0 - smoothstep(0.0, 0.05 + fwidth(r), abs(r - 7.4));
	col = mix(col, line.rgb, ring);
	ALBEDO = col;
	EMISSION = line.rgb * ring * 0.8;
	ALPHA = smoothstep(30.0, 14.0, r);
}
