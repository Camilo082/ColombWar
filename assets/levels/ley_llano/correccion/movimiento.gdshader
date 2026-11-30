shader_type canvas_item;

uniform float phase;
uniform int motion;

void fragment() {
	vec2 at = UV;
	float crest = 1.0 - smoothstep(0.2, 0.89, at.y);
	if (motion == 1) {
		float head = smoothstep(0.58, 0.90, at.x) * crest;
		at.y -= sin(phase) * 0.038 * head;
		at.x += sin(phase * 1.3) * 0.014 * crest;
	} else if (motion == 2) {
		at.y += sin(phase) * (at.x - 0.55) * crest * 0.13;
	} else {
		at.x += sin(phase + at.y * 2.3) * crest * 0.037;
	}
	COLOR = texture(TEXTURE, at) * COLOR;
}
