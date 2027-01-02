shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Dungeon walls and ceilings: lit at the foot, dark at the top, with halftone dots between.
// UV is in metres. Vertex colour is the lit tone.
uniform vec3 shade : source_color = vec3(0.1, 0.09, 0.16);
uniform vec2 panel = vec2(2.0, 1.75);
uniform float seam = 0.05;
uniform float low = 1.6;
uniform float high = 5.0;
uniform float dot_size = 0.3;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec2 g = UV / panel;
	g.x += step(1.0, mod(floor(g.y), 2.0)) * 0.5;
	vec2 f = fract(g) * panel;
	float far = smoothstep(14.0, 40.0, -VERTEX.z);
	float line = max(step(f.x, seam), step(f.y, seam)) * (1.0 - far);
	base *= 0.92 + 0.16 * h(floor(g) + floor(wp.xz / 6.0));
	float t = smoothstep(low, high, wp.y);
	vec2 q = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * UV / dot_size;
	float d = length(fract(q) - 0.5);
	float w = fwidth(q.x) + 0.02;
	// Far away the dots would shimmer, so they melt into the plain blend.
	float dots = mix(smoothstep(d - w, d + w, t * 0.76), t, smoothstep(0.25, 0.6, w));
	ALBEDO = mix(base, shade, dots) * (1.0 - line * 0.4);
	ROUGHNESS = 1.0;
}
void light() {
	float n = smoothstep(-0.02, 0.06, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * n * 0.7 / PI;
}
