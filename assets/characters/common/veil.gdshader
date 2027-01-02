shader_type spatial;
// Sheer cloth: fine net, denser where it folds away from the eye, with a lace hem.
// UV.x counts lace scallops, UV.y runs 0 at the top to 1 at the hem.
render_mode blend_mix, depth_draw_never, cull_disabled, ambient_light_disabled, specular_disabled, shadows_disabled;

uniform float density = 0.30;
uniform vec3 lace : source_color = vec3(0.80, 0.72, 0.95);
uniform vec3 shadow_tint : source_color = vec3(0.60, 0.53, 0.74);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;

vec3 decode(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }

void fragment() {
	vec3 a = OUTPUT_IS_SRGB ? COLOR.rgb : decode(COLOR.rgb);
	float edge = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float alpha = density + 0.45 * smoothstep(0.35, 0.95, edge);
	// Lace hem: scalloped edge, a band of holes and two threads.
	float x = fract(UV.x) - 0.5;
	float end = 0.955 + 0.045 * sqrt(max(0.0, 1.0 - 4.0 * x * x));
	if (UV.y > end) discard;
	float band = smoothstep(0.875, 0.880, UV.y);
	float hole = smoothstep(0.17, 0.14, length(vec2(x, (UV.y - 0.932) * 9.0)));
	float small = smoothstep(0.09, 0.07, length(vec2(abs(x) - 0.36, (UV.y - 0.908) * 9.0)));
	alpha = mix(alpha, 0.88 * (1.0 - 0.85 * max(hole, small)), band);
	a = mix(a, lace, band);
	float thread = smoothstep(0.006, 0.003, abs(UV.y - 0.855));
	alpha = max(alpha, thread * 0.8);
	a = mix(a, lace, thread);
	a = mix(a, tint.rgb * clamp(dot(a, vec3(0.34, 0.45, 0.21)) * 1.5, 0.0, 1.1), tint.a);
	ALBEDO = mix(a, flash.rgb, flash.a);
	ALPHA = alpha * (1.0 - smoothstep(0.0, 0.7, dissolve));
	EMISSION = ALBEDO * 0.12;
	ROUGHNESS = 1.0;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = smoothstep(-0.05, 0.05, abs(dot(NORMAL, LIGHT)) - 0.15);
		DIFFUSE_LIGHT += mix(shadow_tint, vec3(1.0), lit) * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR / PI * 0.5;
	}
}
