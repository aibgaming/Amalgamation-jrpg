shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Impact ring on a flat quad: a hair-thin bright edge that swells on two sides and fades inwards,
// with short tapered rays for hard hits. `progress` runs from 0 to 1.
uniform vec4 color : source_color = vec4(1.0);
uniform float progress = 0.0;
uniform float rays = 0.0;
uniform float turn = 0.0;
uniform bool facing = true;
varying vec2 p;
void vertex() {
	p = UV * 2.0 - 1.0;
	if (facing) {
		vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size.x, INV_VIEW_MATRIX[1] * size.y, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}
void fragment() {
	float grow = 1.0 - pow(1.0 - progress, 4.0);
	float radius = mix(0.12, 0.94, grow);
	float d = length(p);
	float angle = atan(p.y, p.x) + turn;
	float swell = 0.15 + 0.85 * pow(abs(cos(angle)), 2.0);
	float life = 1.0 - progress;
	float aa = fwidth(d) * 1.2;
	float width = 0.085 * swell * life;
	float edge = smoothstep(radius + aa, radius, d);
	float line = edge * smoothstep(radius - width - aa, radius - width * 0.5, d);
	float veil = edge * smoothstep(radius - width * 5.0 - 0.02, radius, d) * 0.45;
	// Rays: thin wedges that fly out just ahead of the ring.
	float slots = 11.0;
	float slot = angle / 6.28318 * slots;
	float id = floor(slot);
	float r1 = fract(sin(id * 91.7 + turn * 13.0) * 4375.5);
	float from = radius * (0.35 + 0.3 * r1);
	float to = min(radius * (0.8 + 0.5 * r1), 0.99);
	float along = clamp((d - from) / max(to - from, 0.001), 0.0, 1.0);
	float off = abs(fract(slot) - 0.5) / slots * 6.28318 * d;
	float thick = 0.02 * life * sin(along * 3.14159);
	float ray = rays * step(from, d) * step(d, to) * smoothstep(thick + aa, thick, off) * step(0.001, thick);
	float hot = max(line, ray);
	ALBEDO = mix(color.rgb, vec3(1.0), hot * 0.8);
	ALPHA = clamp(max(hot, veil) * smoothstep(0.0, 0.35, life), 0.0, 1.0) * color.a;
}
