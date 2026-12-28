shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A heap of dust in three soft tones. It's darkest at its foot, where it comes out of the ground, and pale on top, and which way
// a facet looks makes little difference. It swells up from flat and sinks down again, and its lumps get smaller one after
// another. UV and UV2.x are the middle of a lump, UV2.y is the share of the heap's life when it starts to go, COLOR.r is how high up
// this facet is, and COLOR.g is 0 while the heap is still dark with earth, and then goes to 1. INSTANCE_CUSTOM.x is how much of its life the heap has behind it, y is how much of it has come up, z how
// much paler it is, and w is where its lumps are in their heaving.

#include "res://game/view/light.gdshaderinc"

uniform vec4 pale;
uniform vec4 plain;
uniform vec4 deep;
uniform vec4 earth;

// How much of that life it takes a lump to go.
const float GOES = 0.3;

varying vec3 tone;

void vertex() {
	vec3 middle = vec3(UV, UV2.x);
	float gone = INSTANCE_CUSTOM.x;
	float up = INSTANCE_CUSTOM.y;
	float size = mix(0.75, 1.0, up) * (1.0 - 0.5 * smoothstep(UV2.y, UV2.y + GOES, gone));
	size *= 1.0 + 0.07 * sin(TAU * (UV.x * 1.7 + UV2.y * 3.0 + INSTANCE_CUSTOM.w));
	VERTEX = (VERTEX - middle) * size + middle * vec3(mix(0.8, 1.0, up), 1.0, 1.0);
	VERTEX.y *= mix(0.08, 1.0, up) * (1.0 - smoothstep(0.3, 1.0, gone));
	mat3 turn = mat3(MODEL_MATRIX);
	vec3 slant = turn * (NORMAL / vec3(dot(turn[0], turn[0]), dot(turn[1], turn[1]), dot(turn[2], turn[2])));
	float dark = 1.0 - COLOR.g;
	float lit = look_facing(normalize(slant)) * 0.35 + (COLOR.r + INSTANCE_CUSTOM.z - 0.5 * dark) * 0.9 - 0.15;
	tone = mix(mix(deep.rgb, plain.rgb, smoothstep(0.2, 0.42, lit)), pale.rgb, smoothstep(0.55, 0.8, lit));
	tone = mix(tone, earth.rgb, dark * (1.0 - smoothstep(0.03, 0.32, lit)));
}

void fragment() {
	ALBEDO = tone;
}
