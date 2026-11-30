shader_type canvas_item;
render_mode unshaded;

uniform float skirting_seam = -1.0;
uniform bool wall_base = false;
varying vec2 world_pixel;

void vertex() {
	world_pixel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float x = floor(world_pixel.x);
	float y = floor(world_pixel.y) - 444.0;
	float depth = sqrt(clamp(y / 76.0, 0.0, 1.0)) * 5.0;
	float row = floor(depth);
	float width = mix(42.0, 72.0, row / 5.0);
	float course = x / width + row * 0.5;
	float variation = hash(vec2(floor(course), row));
	vec3 stone = mix(vec3(0.28, 0.23, 0.23), vec3(0.48, 0.41, 0.38), variation);
	if (mod(floor(course) + row, 5.0) == 0.0) {
		stone = mix(stone, vec3(0.25, 0.34, 0.34), 0.68);
	}
	float flow = x * 0.035 + y * 0.14 + sin(x * 0.047 + y * 0.15) * 0.56;
	flow += variation * 6.28 + sin(x * 0.16 - y * 0.09) * 0.19;
	float vein = smoothstep(0.88, 0.99, sin(flow)) * 0.08;
	stone += vein * vec3(1.0, 0.86, 0.70);
	stone += (hash(vec2(x, y)) - 0.5) * 0.025;
	float joint = step(fract(course), 0.018) + step(fract(depth), 0.025);
	stone *= 1.0 - min(joint, 1.0) * 0.31;
	float reflection = pow(max(0.0, sin(x * 0.014 + 1.2)), 8.0);
	stone += vec3(0.16, 0.10, 0.055) * reflection * exp(-y / 38.0);
	if (y < 7.0 || y >= 69.0) {
		stone = mix(vec3(0.29, 0.20, 0.20), vec3(0.09, 0.09, 0.12), smoothstep(72.0, 112.0, y));
		if (y < 1.0 || y == 4.0 || y == 69.0 || y == 74.0) {
			stone = vec3(0.48, 0.35, 0.23);
		}
		if (y > 76.0) {
			stone += vein * vec3(0.65, 0.42, 0.33);
		}
	}
	float opacity = 1.0;
	if (wall_base) {
		float block = hash(vec2(floor(x / 96.0), 13.0));
		stone = mix(vec3(0.12, 0.104, 0.11), vec3(0.22, 0.171, 0.16), block);
		stone += vein * vec3(0.65, 0.54, 0.47);
		if (y == -13.0 || y == -3.0) {
			stone += vec3(0.15, 0.11, 0.08);
		}
		if (mod(x, 96.0) < 1.0 || y == -11.0) {
			stone *= 0.58;
		}
	}
	if (skirting_seam >= 0.0) {
		stone = vec3(0.15, 0.12, 0.13) + vein * vec3(0.52, 0.43, 0.41);
		if (y == -20.0 || y == -17.0 || y == -4.0) {
			stone = vec3(0.44, 0.33, 0.28);
		}
		opacity = 1.0 - smoothstep(125.0, 205.0, abs(x - skirting_seam));
	}
	COLOR = vec4(stone, opacity);
}
