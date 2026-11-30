shader_type canvas_item;

uniform float phase;

void fragment() {
	vec2 hub = vec2(0.790, 0.456);
	vec2 radii = vec2(0.145, 0.262);
	vec2 p = (UV - hub) / radii;
	float radius = length(p);
	float rotation = phase * 0.65 * (1.0 - smoothstep(0.82, 0.98, radius));
	mat2 axle = mat2(vec2(cos(rotation), sin(rotation)), vec2(-sin(rotation), cos(rotation)));
	vec2 uv = hub + (axle * p) * radii;
	COLOR = texture(TEXTURE, uv) * COLOR;
}
