shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// The fire of a blast and the smoke it turns into. Every facet of its lumps is one flat colour: white where it's
// hottest, then the shades of whoever lit it, and dark at the rim. Once it's smoke it only shows the light.
//
// COLOR.xy is the middle of a lump seen from the middle of the blast, with y up and the ring at 1. COLOR.z is how
// hot the fire is: 1 at the bang, 0 when it stops hurting and -1 by the time it's gone. INSTANCE_CUSTOM.x is whose it is.

#include "res://game/view/light.gdshaderinc"

// Three shades for each of them, the lightest first.
uniform vec3 crew[12];
uniform vec3 hot;
uniform vec3 plum;
uniform vec3 ink;
// How much of its depth it keeps, and how far it is to the ring.
uniform float depth = 1.0;
uniform float reach = 1.0;

varying vec3 tone;

vec3 step_up(vec3 low, vec3 high, float from, float to, float heat) {
	return mix(low, high, clamp((heat - from) / (to - from), 0.0, 1.0));
}

void vertex() {
	vec3 normal = mat3(MODEL_MATRIX) * NORMAL;
	normal.z /= depth;
	// The middle of a facet lies along its normal, just inside the ball.
	vec2 at = COLOR.xy + 0.93 * normal.xy / reach;
	normal = normalize(normal);
	float lit = dot(normal, look_key);
	int first = 3 * int(INSTANCE_CUSTOM.x + 0.5);
	vec3 pale = crew[first];
	vec3 mid = crew[first + 1];
	vec3 deep = crew[first + 2];
	if (COLOR.z > 0.0) {
		// Hottest in the middle and in the creases between the lumps. The white draws back as it burns down.
		float spent = 1.0 - COLOR.z;
		float rim = length(at);
		float away = dot(at, normal.xy) / max(rim, 0.001) * min(1.0, 2.0 * rim);
		float heat = 1.5 - 0.25 * spent - 0.62 * (1.0 + spent) * pow(rim, 1.5) - 0.42 * away + 0.42 * (lit - 0.45);
		tone = mix(plum, ink, 0.7);
		tone = step_up(tone, mix(deep, plum, 0.65), -0.55, -0.15, heat);
		tone = step_up(tone, mix(mid, deep, 0.55), -0.15, 0.12, heat);
		tone = step_up(tone, mid, 0.12, 0.36, heat);
		tone = step_up(tone, pale, 0.36, 0.6, heat);
		tone = step_up(tone, mix(pale, hot, 0.62), 0.6, 0.86, heat);
		tone = step_up(tone, hot, 0.86, 1.0, heat);
	} else {
		// It ends up violet for everyone, with a hint of whose it was. Yellow would turn brown, like a rock.
		float dark = min(1.0, -4.5 * COLOR.z);
		vec3 high = mix(mid, mix(mix(deep, plum, 0.75), hot, 0.16), dark);
		vec3 low = mix(deep, mix(plum, ink, 0.6), dark);
		tone = mix(low, high, smoothstep(0.05, 0.9, lit));
	}
}

void fragment() {
	ALBEDO = tone;
}
