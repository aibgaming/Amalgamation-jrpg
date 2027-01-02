shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// A lamp's pool of light on the floor: a flat disc that breaks into dots at its edge.
// UV runs over the quad in metres, UV2.x is half its size.
uniform float strength = 0.3;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float r = length(UV - UV2.x) / UV2.x;
	float t = 1.0 - smoothstep(0.55, 1.0, r);
	vec2 q = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * wp.xz / 0.3;
	float w = fwidth(q.x) + fwidth(q.y) + 0.02;
	float d = length(fract(q) - 0.5);
	float dots = mix(smoothstep(d - w * 0.5, d + w * 0.5, t * 0.76), t, smoothstep(0.3, 0.8, w));
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * (0.75 + 0.25 * step(r, 0.5));
	ALPHA = dots * strength * smoothstep(60.0, 30.0, -VERTEX.z);
}
