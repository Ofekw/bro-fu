shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Every shot, its trail, and the marks that show where one will land. All have the same layers, from
// the outside in: a rim, an ink outline, their owner's colour and a core. Only what's going to hurt
// someone burns, which means a white-hot core and, by day, a white rim. By night there's no outline
// round it. Those two layers are light too, darker further out.
//
// UV.x is the layer, 0 to 3 in that order, and UV.y the kind:
// -1 is a thrown gun, an ordinary mesh whose core has its own colours. INSTANCE_CUSTOM is its owner's.
// 0 is a round, which is an ordinary mesh.
// 1 is a ring or a piece of one. A corner is a direction, and UV2 how far it stands off the line,
//   outwards and along it. INSTANCE_CUSTOM is the radius, how thick the line is and whose zone it goes
//   round (counting from 1, or 0 if it's none).
// 2 is a trail. A corner is how far down it, 0 at the shot and 1 at the tip, and how far off its
//   middle. INSTANCE_CUSTOM is two points on the way back: halfway and at the end.
// 4 is a cord, which winds round a line that x runs along from 0 to 1 and starts out from its middle.
//   INSTANCE_CUSTOM is how wide it winds, the angle it starts at and how far it turns on the way, then
//   half its thickness. The rest of a corner is a direction, and UV2 how much further out it is.
// 5 is an arm of light. A corner is how far along it, from 0 to 1, how far off its middle and how far the
//   waves that run along it throw that, both in half thicknesses. UV2 is how much further out it is, and how
//   much nearer. INSTANCE_CUSTOM is where the waves have got to, how far they turn on the way and, last,
//   half its thickness.
//
// COLOR is the owner's. Its alpha is 1 for what hurts and 0 for what doesn't.

#include "res://game/view/light.gdshaderinc"

uniform vec4 hot;
uniform vec4 ink;
// 0 by day and 1 by night.
uniform float neon = 0.0;
// How much of their depth they keep. Lying nearly flat, they stay lined up at the edges of the screen.
uniform float depth = 1.0;
// Boxes the marks stay out of: a middle and half a size each, in world units.
uniform int kept = 0;
uniform vec4 keep[8];
// The zones on screen: a middle, a radius and whose it is. Those of one player that overlap share a
// single outline.
uniform int zoned = 0;
uniform vec4 zones[24];

varying vec3 tone;

// One of the two outer layers. In the dark that two bros make it's always night.
vec3 edge(float layer, vec4 owner, float dark) {
	vec3 outline = mix(ink.rgb, hot.rgb, owner.a * (1.0 - layer));
	return mix(outline, owner.rgb * owner.rgb * (0.6 + 0.3 * layer), owner.a * max(neon, smoothstep(0.3, 0.9, dark)));
}

void vertex() {
	vec3 normal = NORMAL;
	float spent = 0.0;
	if (UV.y > 4.5) {
		float side = sign(VERTEX.y);
		float turn = INSTANCE_CUSTOM.x + INSTANCE_CUSTOM.y * VERTEX.x + side * 1.3;
		float wave = 0.6 * sin(turn) + 0.4 * sin(2.0 * turn + 1.7);
		VERTEX.yz = vec2((VERTEX.y + side * VERTEX.z * wave) * INSTANCE_CUSTOM.w, 0.0) + UV2;
	} else if (UV.y > 3.5) {
		float start = 1.0 - VERTEX.x;
		start *= start;
		start *= start;
		start *= start;
		float turn = INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.z * VERTEX.x;
		VERTEX.yz = vec2(cos(turn), sin(turn)) * INSTANCE_CUSTOM.x * (1.0 - start)
				+ VERTEX.yz * INSTANCE_CUSTOM.w + UV2;
	} else if (UV.y > 1.5) {
		float t = VERTEX.x;
		spent = t;
		vec2 halfway = INSTANCE_CUSTOM.xy;
		vec2 end = INSTANCE_CUSTOM.zw;
		vec2 along = halfway * (4.0 - 8.0 * t) + end * (4.0 * t - 1.0);
		along /= max(length(along), 0.001);
		vec2 side = vec2(-along.y, along.x);
		VERTEX.xy = halfway * 4.0 * t * (1.0 - t) + end * t * (2.0 * t - 1.0) + side * VERTEX.y;
		normal = vec3(side * NORMAL.y, NORMAL.z);
	} else if (UV.y > 0.5) {
		vec2 way = VERTEX.xy;
		vec2 side = vec2(-way.y, way.x);
		float thick = INSTANCE_CUSTOM.y;
		// How much of the line is left where it has to make way.
		float room = 1.0;
		vec2 middle = (MODEL_MATRIX * vec4(way * INSTANCE_CUSTOM.x, 0.0, 1.0)).xy;
		for (int i = 0; i < kept; i++) {
			vec2 gap = abs(middle - keep[i].xy) - keep[i].zw;
			room *= smoothstep(0.0, 0.2, max(gap.x, gap.y));
		}
		for (int i = 0; i < zoned; i++) {
			if (zones[i].w == INSTANCE_CUSTOM.z) {
				float within = zones[i].z - distance(middle, zones[i].xy);
				room *= 1.0 - smoothstep(0.03, 0.22, within);
			}
		}
		float off = UV2.x * thick * room;
		VERTEX.xy = way * max(0.0, INSTANCE_CUSTOM.x + off) + side * UV2.y * thick * room;
		normal = vec3(way * NORMAL.x + side * NORMAL.y, NORMAL.z);
	}
	normal = mat3(MODEL_MATRIX) * normal;
	normal.z /= depth;
	normal = normalize(normal);
	// Outlines are shells seen from the inside.
	normal.z = abs(normal.z);
	float lit = dot(normal, look_key);
	vec4 owner = UV.y < -0.5 && UV.x < 2.5 ? INSTANCE_CUSTOM : COLOR;
	vec3 band = mix(owner.rgb * vec3(0.78, 0.68, 0.86), mix(owner.rgb, hot.rgb, 0.18), smoothstep(0.1, 0.8, lit));
	if (UV.x < 1.5) {
		tone = edge(UV.x, owner, look_gloom((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD));
	} else if (abs(UV.y - 2.0) < 0.5) {
		// A trail is light, so it has no facets. Its core is as white as the shot, and the rest cools down on the way.
		tone = UV.x > 2.5 ? mix(COLOR.rgb, hot.rgb, COLOR.a)
				: mix(COLOR.rgb, COLOR.rgb * COLOR.rgb * 0.8, smoothstep(0.1, 0.9, spent));
	} else if (UV.x > 2.5) {
		// The core of what doesn't burn is a little paler than the rest of it, but a line has none and a gun is
		// what it is.
		vec3 cold = mix(band, hot.rgb, abs(UV.y) < 0.5 ? 0.3 : 0.0);
		tone = mix(cold, mix(COLOR.rgb, hot.rgb, 0.78 + 0.22 * smoothstep(0.1, 0.45, lit)), COLOR.a);
	} else {
		tone = band;
	}
}

void fragment() {
	ALBEDO = tone;
}
