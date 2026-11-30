shader_type canvas_item;
render_mode unshaded;

uniform sampler2D landscape : filter_nearest, repeat_disable;
uniform float offset_x;
uniform float clock;
uniform float flow = 1.0;

void fragment() {
	float y = UV.y;
	float wave = sin(UV.y * 181.0 + clock * 2.6) * (0.002 + 0.013 * y);
	float x = fract(offset_x + UV.x * flow + wave + clock * 0.008);
	vec3 reflected = texture(landscape, vec2(x, mix(0.88, 0.35, y))).rgb;
	vec3 bed = mix(vec3(0.22, 0.28, 0.27), vec3(0.045, 0.072, 0.082), y);
	float ripple = step(0.81, sin(y * 214.0 + sin(x * 32.0) * 1.8 + clock * 2.3));
	COLOR = vec4(bed + reflected * (0.32 - y * 0.23) + ripple * 0.027, smoothstep(0.0, 0.12, y));
}

