shader_type canvas_item;
render_mode unshaded;

uniform float material_depth = 0.0;
uniform float passage_mix = 0.0;
uniform bool station_floor = false;
uniform sampler2D setts : source_color, repeat_enable, filter_nearest;
uniform sampler2D railbed : source_color, repeat_enable, filter_nearest;
varying vec2 world_pixel;

void vertex() {
	world_pixel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float lantern(vec2 center) {
	vec2 reach = (floor(world_pixel) - center) / vec2(84.0, 96.0);
	return 1.0 - smoothstep(0.1, 1.0, length(reach));
}

void fragment() {
	vec4 source = COLOR;
	if (station_floor) {
		vec2 pixel = floor(world_pixel);
		float industrial = smoothstep(5320.0, 6150.0, pixel.x);
		industrial *= 1.0 - smoothstep(11300.0, 12100.0, pixel.x);
		industrial = max(industrial, smoothstep(15300.0, 16400.0, pixel.x));
		vec2 grain_uv = vec2(pixel.x / 830.0, clamp((pixel.y - 444.0) / 149.0, 0.0, 0.998));
		source.rgb = mix(texture(setts, grain_uv).rgb, texture(railbed, grain_uv).rgb, industrial);
	}
	float lightness = dot(source.rgb, vec3(0.2126, 0.7152, 0.0722));
	float zone = smoothstep(1780.0, 2130.0, world_pixel.x)
		* (1.0 - smoothstep(3740.0, 4230.0, world_pixel.x));
	zone = max(zone, smoothstep(6500.0, 7080.0, world_pixel.x) * 0.66);
	float market = smoothstep(11070.0, 11680.0, world_pixel.x)
		* (1.0 - smoothstep(15020.0, 15560.0, world_pixel.x));
	zone *= 1.0 - market * 0.55 * (1.0 - material_depth);
	zone = mix(zone, passage_mix, material_depth);
	vec3 stone = mix(vec3(0.11, 0.13, 0.17), vec3(0.66, 0.60, 0.48), lightness);
	vec3 night = mix(source.rgb * 0.65, stone, 0.52);
	float flame = max(lantern(vec2(2412.0, 407.0)), lantern(vec2(3027.0, 407.0)));
	flame = max(flame, lantern(vec2(3637.0, 407.0))) * (1.0 - material_depth);
	night = mix(night, source.rgb * vec3(0.98, 0.85, 0.67), flame * 0.75);
		vec3 lit = mix(source.rgb, night, zone);
	lit = mix(vec3(dot(lit, vec3(0.2126, 0.7152, 0.0722))), lit, 0.75);
	COLOR = vec4(lit, source.a);
}

