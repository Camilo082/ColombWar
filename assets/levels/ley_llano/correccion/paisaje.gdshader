shader_type canvas_item;
render_mode unshaded;

uniform sampler2D origin : filter_nearest, repeat_disable;
uniform sampler2D next : filter_nearest, repeat_disable;
uniform vec2 pan;
uniform float blend;
uniform float plate_scale = 0.60;
uniform float sea_motion = 0.0;
uniform float tide_time = 0.0;

void fragment() {
		vec2 uv = vec2(UV.x * plate_scale, UV.y);
	float bay = smoothstep(0.55, 0.66, UV.y) * (1.0 - smoothstep(0.81, 0.87, UV.y));
	uv.x += sin(190.0 * UV.y + tide_time * 1.6 + UV.x * 4.0) * bay * sea_motion * 0.0017;
	vec3 a = texture(origin, uv + vec2(pan.x, 0.0)).rgb;
	vec3 b = texture(next, uv + vec2(pan.y, 0.0)).rgb;
	vec3 scene = mix(a, b, blend);
	float gray = dot(scene, vec3(0.2126, 0.7152, 0.0722));
	COLOR = vec4(mix(scene, vec3(gray), 0.19) * vec3(0.83, 0.86, 0.91), 1.0);
}

