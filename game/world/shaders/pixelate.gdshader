shader_type canvas_item;
// Carries the world map's big pixels into the 3D view and melts them away.
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float block = 1.0;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 b = vec2(max(block, 1.0));
	vec2 uv = (floor(SCREEN_UV * res / b) + 0.5) * b / res;
	vec3 c = texture(screen, block <= 1.0 ? SCREEN_UV : uv).rgb;
	float levels = mix(255.0, 7.0, clamp((block - 1.0) / 12.0, 0.0, 1.0));
	c = floor(c * levels + 0.5) / levels;
	COLOR = vec4(mix(c, flash.rgb, flash.a), 1.0);
}
