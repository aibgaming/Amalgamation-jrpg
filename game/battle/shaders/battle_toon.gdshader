shader_type spatial;
// Two-tone cel shading with an accent rim. Used by stand-in figures and the arena.
render_mode diffuse_toon, specular_disabled;
uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 rim : source_color = vec4(1.0);
uniform float rim_strength = 0.6;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash = 0.0;
uniform float dissolve = 0.0;
varying vec3 local;
float hash(vec3 p) { return fract(sin(dot(floor(p * 26.0), vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void vertex() { local = VERTEX; }
void fragment() {
	if (dissolve > 0.0) {
		float n = hash(local);
		if (n < dissolve) { discard; }
		EMISSION += rim.rgb * 3.0 * step(n, dissolve + 0.12);
	}
	ALBEDO = mix(albedo.rgb, flash_color.rgb, flash);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION += rim.rgb * step(0.45, f) * rim_strength + flash_color.rgb * flash;
}
void light() {
	float d = step(0.05, dot(NORMAL, LIGHT)) * step(0.4, ATTENUATION);
	DIFFUSE_LIGHT += mix(vec3(0.28, 0.26, 0.38), vec3(1.0), d) * LIGHT_COLOR / PI * 1.2;
}
