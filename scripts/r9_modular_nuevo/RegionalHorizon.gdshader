shader_type canvas_item;
render_mode unshaded;

uniform sampler2D sky : filter_nearest, repeat_disable;
uniform sampler2D mountains : filter_nearest, repeat_disable;
uniform sampler2D horizon : filter_nearest, repeat_disable;
uniform vec2 view_size = vec2(960.0, 540.0);
uniform vec2 view_center = vec2(480.0, 270.0);
uniform vec4 zenith : source_color;
uniform vec4 haze : source_color;
uniform bool mask_sheet_edges = false;

float mirrored(float x) {
	return 1.0 - abs(mod(x, 2.0) - 1.0);
}

vec3 strip(sampler2D art, vec2 at, float parallax, float height, float scale_px, vec2 trim) {
	vec2 span = vec2(textureSize(art, 0)) * scale_px;
	float x = (at.x - view_size.x * 0.5 + view_center.x * parallax) / span.x;
	float u = mirrored(x) * (1.0 - trim.x);
	float v = clamp((at.y - height) / span.y, 0.0, 1.0);
	return texture(art, vec2(u, mix(trim.y, 1.0, v))).rgb;
}

float coverage(float y, float top, float bottom, float edge) {
	return smoothstep(top, top + edge, y) * (1.0 - smoothstep(bottom - edge, bottom, y));
}

float artwork_mask(vec3 ink) {
	float neutral = min(ink.r, min(ink.g, ink.b));
	return mask_sheet_edges ? 1.0 - smoothstep(0.65, 0.91, neutral) : 1.0;
}

void fragment() {
	vec2 at = UV * view_size;
	float drift = clamp((view_center.y - 280.0) * 0.22, -48.0, 55.0);
	float far_top = view_size.y * 0.22 - drift;
	float near_top = far_top + float(textureSize(mountains, 0).y) * 2.4 - 9.0;
	float sky_top = min(-24.0, far_top - float(textureSize(sky, 0).y) * 3.25 + 34.0);
	vec3 image = mix(zenith.rgb, haze.rgb, smoothstep(0.0, view_size.y * 0.78, at.y));
	image = mix(image, strip(sky, at, 0.075, sky_top, 3.25, vec2(0.0)),
		coverage(at.y, sky_top, sky_top + float(textureSize(sky, 0).y) * 3.25, 31.0));
	vec2 trim = mask_sheet_edges ? vec2(0.032, 0.18) : vec2(0.0);
	vec3 range = strip(mountains, at, 0.16, far_top, 2.65, trim);
	vec3 skyline = strip(horizon, at, 0.30, near_top, 2.8, trim);
	image = mix(image, range, artwork_mask(range) *
		coverage(at.y, far_top, far_top + float(textureSize(mountains, 0).y) * 2.65, 31.0));
	image = mix(image, skyline, artwork_mask(skyline) *
		coverage(at.y, near_top, near_top + float(textureSize(horizon, 0).y) * 2.8, 28.0));
	COLOR = vec4(image, 1.0);
}
