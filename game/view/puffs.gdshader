shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Dust in three soft tones, from the light down into the shade. A plume is made of lumps that shrink away one after
// another. UV and UV2.x are the middle of a lump, UV2.y is the share of the plume's life when it starts to go, and
// COLOR.r is how far along the plume it is. INSTANCE_CUSTOM.x is how much of its life the plume has behind it.

#include "res://game/view/light.gdshaderinc"

uniform vec4 pale;
uniform vec4 plain;
uniform vec4 deep;
// How flat its facets are. At 0 it's all round.
uniform float facets = 0.0;

// How much of that life it takes a lump to go.
const float GOES = 0.3;

varying vec3 slant;
varying float ahead;

void vertex() {
	VERTEX = mix(VERTEX, vec3(UV, UV2.x), smoothstep(UV2.y, UV2.y + GOES, INSTANCE_CUSTOM.x));
	mat3 turn = mat3(MODEL_MATRIX);
	slant = turn * (NORMAL / vec3(dot(turn[0], turn[0]), dot(turn[1], turn[1]), dot(turn[2], turn[2])));
	ahead = COLOR.r;
}

void fragment() {
	vec3 way = normalize(slant);
	if (facets > 0.0) {
		// The camera never turns, so what's towards it here is that in the world too.
		vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		way = normalize(mix(way, facet * sign(facet.z), facets));
	}
	float lit = dot(way, look_key) + ahead * 0.3;
	ALBEDO = mix(mix(deep.rgb, plain.rgb, smoothstep(-0.25, 0.05, lit)), pale.rgb, smoothstep(0.35, 0.6, lit));
}
