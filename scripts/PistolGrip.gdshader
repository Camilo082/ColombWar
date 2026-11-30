shader_type canvas_item;

uniform vec2 atlas_origin;
uniform vec2 barrel;

void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE - atlas_origin;
	if (pixel.x >= barrel.x - 12.0 && abs(pixel.y - barrel.y) < 6.0) {
		COLOR.a = 0.0;
	}
}
