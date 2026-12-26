shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// What a blow leaves in the air, in the shades of whoever it's about: COLOR is the main one and
// INSTANCE_CUSTOM the next one down, for facets turned away. The edge is a step darker again, and that
// alpha is how much ink is in it. UV.x is a layer of a shot: 1 is the edge, 2 a facet, 3 a paler one and 4 a pale one,
// which gets white-hot as the alpha of COLOR goes down.

#include "res://game/view/light.gdshaderinc"

uniform vec4 hot;
uniform vec4 ink;
// 0 by day and 1 by night, when they stay lighter in the shade.
uniform float neon = 0.0;
// How much of their depth they keep, lying nearly flat on the rock.
uniform float depth = 1.0;

varying vec3 tone;

void vertex() {
	vec3 normal = mat3(MODEL_MATRIX) * NORMAL;
	normal.z /= depth;
	float lit = smoothstep(0.0, 0.85, dot(normalize(normal), look_key));
	vec3 dark = INSTANCE_CUSTOM.rgb;
	tone = mix(mix(COLOR.rgb, dark, 0.95 - 0.3 * neon), mix(COLOR.rgb, hot.rgb, 0.16), lit);
	tone = mix(tone, hot.rgb, UV.x > 3.5 ? 1.0 - 0.45 * COLOR.a : UV.x > 2.5 ? 0.22 : 0.0);
	tone = UV.x < 1.5 ? mix(0.8 * dark * dark / max(COLOR.rgb, 0.02), ink.rgb, INSTANCE_CUSTOM.a) : tone;
}

void fragment() {
	ALBEDO = tone;
}
