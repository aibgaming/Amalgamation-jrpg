shader_type canvas_item;
// Keeps the map art intact and makes the blue parts shimmer.
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float sea = step(c.r + 0.12, c.b) * step(c.r, c.g);
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE);
	float w = sin(p.y * 0.9 + sin(p.x * 0.11 + TIME * 0.8) * 2.0 + floor(TIME * 3.0) * 0.5);
	vec2 o = vec2(step(0.3, w), 0.0) * TEXTURE_PIXEL_SIZE;
	COLOR = mix(c, texture(TEXTURE, UV + o), sea);
	COLOR.rgb += vec3(0.05, 0.08, 0.08) * sea * step(0.93, w);
}
