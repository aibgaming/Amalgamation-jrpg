shader_type spatial;
// Cel shading for every character. COLOR.rgb albedo, COLOR.a outline width (used by outline.gdshader),
// UV2.x surface: 0 cloth/skin, 0.5 hair, 1 metal. UV2.y glow.
render_mode blend_mix, depth_draw_opaque, cull_back, ambient_light_disabled, specular_disabled;

uniform sampler2D face_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform bool use_face = false;
uniform bool use_palette = false;          // townsfolk: COLOR.r is a slot, COLOR.g a shade
uniform vec3 palette[8] : source_color;
uniform float eyes = 0.0;                  // tile index in the 4x3 face sheet for eyes and brows
uniform float mouth = 0.0;                 // and for the mouth
uniform vec3 shadow_tint : source_color = vec3(0.60, 0.53, 0.74);
uniform float shadow_edge = 0.06;
uniform float ambient = 0.10;
uniform vec3 rim_color : source_color = vec3(1.0, 0.97, 0.92);
uniform float rim = 0.35;
uniform vec4 backlight : source_color = vec4(0.0);   // additive rim for dark places, a is its strength; never on faces
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float glow_boost = 1.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec3 dissolve_color : source_color = vec3(0.55, 0.35, 1.0);

varying vec3 rest_pos;
varying float surf;

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.55); }
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

vec3 decode(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }

void vertex() { rest_pos = VERTEX; surf = UV2.x; }

void fragment() {
	vec3 a = OUTPUT_IS_SRGB ? COLOR.rgb : decode(COLOR.rgb);
	if (use_palette) {
		a = palette[clamp(int(COLOR.r * 10.0), 0, 7)] * COLOR.g * 2.0;
	}
	if (use_face && UV.y > 0.002) {
		float index = UV.y < 0.678 ? eyes : mouth;
		vec2 grid = vec2(4.0, 3.0);
		vec2 tile = vec2(mod(index, 4.0), floor(index / 4.0));
		vec4 t = textureGrad(face_tex, (clamp(UV, 0.004, 0.996) + tile) / grid, dFdx(UV) / grid, dFdy(UV) / grid);
		a = mix(a, t.rgb, t.a);
	}
	float glow = UV2.y * glow_boost;
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (surf > 0.4 && surf < 0.6) {          // hair: a broken shine band
		float band = NORMAL.y - 0.42 + 0.05 * sin(rest_pos.x * 190.0) + 0.04 * sin(rest_pos.z * 150.0);
		a += smoothstep(0.075, 0.055, abs(band)) * smoothstep(0.35, 0.6, nv) * (a * 0.9 + 0.13);
	} else if (surf > 0.9) {                 // metal: two hard reflections
		vec3 r = reflect(-VIEW, NORMAL);
		float m = r.y * 0.7 + r.x * 0.35;
		a *= mix(0.62, 1.0, smoothstep(-0.18, -0.12, m));
		a += smoothstep(0.52, 0.58, m) * 0.55 * smoothstep(0.98, 0.90, m);
	}
	a = mix(a, tint.rgb * clamp(dot(a, vec3(0.34, 0.45, 0.21)) * 1.5, 0.0, 1.1), tint.a);   // recolour, keep light and dark
	if (dissolve > 0.0) {
		float n = noise(rest_pos * 22.0) * 0.6 + noise(rest_pos * 60.0) * 0.4;
		float cut = dissolve * 1.15 - 0.05;
		if (n < cut) discard;
		glow = max(glow, smoothstep(cut + 0.08, cut, n) * 2.0);
		a = mix(a, dissolve_color, smoothstep(cut + 0.10, cut, n));
	}
	ALBEDO = mix(a, flash.rgb, flash.a);
	EMISSION = ALBEDO * (ambient + glow) + flash.rgb * flash.a * 0.8;
	if (!use_face && backlight.a > 0.0) {
		float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;    // top edges brighter than the underside
		EMISSION += backlight.rgb * backlight.a * smoothstep(0.44, 0.56, 1.0 - nv) * (0.55 + 0.45 * up);
	}
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.02 - shadow_edge * 0.5, 0.02 + shadow_edge * 0.5, ndl);
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = smoothstep(0.66, 0.74, 1.0 - nv) * smoothstep(-0.25, 0.25, ndl) * rim;
	if (LIGHT_IS_DIRECTIONAL) {
		float s = lit * (use_face ? 1.0 : smoothstep(0.35, 0.65, ATTENUATION));   // faces stay clean of hair shadows
		vec3 sh = shadow_tint * mix(vec3(1.0), ALBEDO / max(max(ALBEDO.r, max(ALBEDO.g, ALBEDO.b)), 0.02), 0.35);
		DIFFUSE_LIGHT += (mix(sh, vec3(1.0), s) + rim_color * edge * s) * LIGHT_COLOR / PI;
		SPECULAR_LIGHT += rim_color * edge * s * 0.05 * LIGHT_COLOR;
	} else {
		float att = smoothstep(0.0, 0.25, ATTENUATION) * 0.5 + ATTENUATION * 0.5;
		DIFFUSE_LIGHT += lit * att * ATTENUATION * LIGHT_COLOR / PI;
	}
}
