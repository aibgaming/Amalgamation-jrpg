shader_type canvas_item;
// Flat coloured silhouette for the running heroes' afterimages.
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
void fragment() {
	COLOR = vec4(tint.rgb, tint.a * step(0.5, texture(TEXTURE, UV).a));
}
