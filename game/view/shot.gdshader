shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Every shot, its trail, and the marks that show where one will land. All have the same layers, from
// the outside in: a rim, an ink outline, their owner's colour and a core. Only what's going to hurt
// someone burns, which means a white-hot core and, by day, a white rim. By night there's no outline
// round it. Those two layers are light too, darker further out.
//
// UV.x is the layer, 0 to 3 in that order, and UV.y the kind:
// 0 is a round, which is an ordinary mesh.
// 1 is a ring or a piece of one. A corner is a direction, and UV2 how far it stands off the line,
//   outwards and along it. INSTANCE_CUSTOM is the radius, how thick the line is, whose zone it goes
//   round (counting from 1, or 0 if it's none) and how much of its fuse has burnt (0 if it has none).
// 2 is a trail. A corner is how far down it, 0 at the shot and 1 at the tip, and how far off its
//   middle. INSTANCE_CUSTOM is two points on the way back: halfway and at the end.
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

// One of the two outer layers.
vec3 edge(float layer, vec4 owner) {
	vec3 outline = mix(ink.rgb, hot.rgb, owner.a * (1.0 - layer));
	return mix(outline, owner.rgb * owner.rgb * (0.6 + 0.3 * layer), owner.a * neon);
}

void vertex() {
	vec3 normal = NORMAL;
	float spent = 0.0;
	if (UV.y > 1.5) {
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
		// How far the line bulges, and how much of it is left where it has to make way.
		float bulge = 0.0;
		float room = 1.0;
		if (INSTANCE_CUSTOM.w > 0.0) {
			// It burns from the top, both ways round, with dashes ahead and a solid line behind.
			float past = INSTANCE_CUSTOM.w * PI - acos(clamp(way.y, -1.0, 1.0));
			float burnt = smoothstep(-0.05, 0.05, past);
			float dash = step(0.5, abs(mod(round(atan(way.y, way.x) / TAU * 64.0) + 64.0, 4.0) - 2.0));
			thick *= mix(dash, 1.6, burnt);
			bulge = 1.6 * (1.0 - smoothstep(0.0, 0.2, abs(past))) * step(INSTANCE_CUSTOM.w, 0.99);
		}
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
		float off = (UV2.x * thick + sign(UV2.x) * bulge) * room;
		VERTEX.xy = way * max(0.0, INSTANCE_CUSTOM.x + off) + side * UV2.y * thick * room;
		normal = vec3(way * NORMAL.x + side * NORMAL.y, NORMAL.z);
	}
	normal = mat3(MODEL_MATRIX) * normal;
	normal.z /= depth;
	normal = normalize(normal);
	// Outlines are shells seen from the inside.
	normal.z = abs(normal.z);
	float lit = dot(normal, look_key);
	vec3 band = mix(COLOR.rgb * vec3(0.78, 0.68, 0.86), mix(COLOR.rgb, hot.rgb, 0.18), smoothstep(0.1, 0.8, lit));
	if (UV.x < 1.5) {
		tone = edge(UV.x, COLOR);
	} else if (UV.y > 1.5) {
		// A trail is light, so it has no facets. It cools down on the way.
		tone = UV.x > 2.5 ? mix(COLOR.rgb, hot.rgb, (0.25 + 0.75 * COLOR.a) * (1.0 - smoothstep(0.0, 0.7, spent)))
				: COLOR.rgb * mix(1.0, 0.86, spent);
	} else if (UV.x > 2.5) {
		// The core of what doesn't burn is a little paler than the rest of it, but a line has none.
		vec3 cold = mix(band, hot.rgb, UV.y < 0.5 ? 0.3 : 0.0);
		tone = mix(cold, mix(COLOR.rgb, hot.rgb, 0.78 + 0.22 * smoothstep(0.1, 0.45, lit)), COLOR.a);
	} else {
		tone = band;
	}
}

void fragment() {
	ALBEDO = tone;
}
