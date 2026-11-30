shader_type canvas_item;
render_mode unshaded;

uniform bool joins_left = true;
uniform bool joins_right = true;

void fragment() {
	vec4 wall = COLOR;
	float edge_distance = 1.0;
	if (joins_left) {
		edge_distance = UV.x;
	}
	if (joins_right) {
		edge_distance = min(edge_distance, 1.0 - UV.x);
	}
	float edge = 1.0 - smoothstep(0.0, 0.093, edge_distance);
	float luminance = dot(wall.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 aged_stone = vec3(0.054, 0.040, 0.037) + luminance * vec3(1.05, 0.94, 0.86);
	// A low reflected light joins the jambs. Bright lamps and stained glass keep their color.
	float bounced_light = edge * (1.0 - smoothstep(0.24, 0.66, luminance)) * 0.63;
	vec3 room = mix(wall.rgb, aged_stone, bounced_light);
	float stone_shadow = 1.0 - smoothstep(0.20, 0.52, luminance);
	float saturation = 0.74 + smoothstep(0.42, 0.72, luminance) * 0.18;
	room = mix(vec3(luminance), room, saturation);
	room *= mix(vec3(1.0), vec3(0.76, 0.82, 0.91), stone_shadow);
	COLOR = vec4(room, wall.a);
}

