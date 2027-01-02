shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float energy = 1.8;
uniform float flicker = 0.0;
varying flat float seed;
void vertex() { seed = UV2.x; }
void fragment() {
	float f = 1.0;
	if (flicker > 0.0) {
		float id = floor(seed * 97.0);
		float t = floor(TIME * 9.0);
		float r = fract(sin(dot(vec2(id, t), vec2(12.9898, 78.233))) * 43758.5453);
		f = (fract(id * 0.37) > 0.8 && r > 0.75) ? 1.0 - flicker : 1.0;
	}
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * energy * f;
}
