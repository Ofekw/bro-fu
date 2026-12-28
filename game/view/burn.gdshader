shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// What burns, in layers from the outside in: an ink outline, its owner's colour and a white-hot core. By night there's no
// outline round it. That layer is light too then, only darker.
//
// UV.x is the layer, 1 to 3 in that order, and UV.y the kind, as forms.gd counts them:
// 0 is an ordinary mesh.
// 1 is a trail. A corner is how far down it, 0 at the front and 1 at the tip, and how far off its
//   middle. INSTANCE_CUSTOM is two points on the way back: halfway and at the end.
//
// COLOR is the owner's. Its alpha is how hot it is.

#include "res://game/view/light.gdshaderinc"

uniform vec4 hot;
uniform vec4 ink;
// 0 by day and 1 by night.
uniform float neon = 0.0;
// How much of their depth they keep. Lying nearly flat, they stay lined up at the edges of the screen.
uniform float depth = 1.0;

varying vec3 tone;

void vertex() {
	vec3 normal = NORMAL;
	float spent = 0.0;
	if (UV.y > 0.5) {
		float t = VERTEX.x;
		spent = t;
		vec2 halfway = INSTANCE_CUSTOM.xy;
		vec2 end = INSTANCE_CUSTOM.zw;
		vec2 along = halfway * (4.0 - 8.0 * t) + end * (4.0 * t - 1.0);
		along /= max(length(along), 0.001);
		vec2 side = vec2(-along.y, along.x);
		VERTEX.xy = halfway * 4.0 * t * (1.0 - t) + end * t * (2.0 * t - 1.0) + side * VERTEX.y;
		normal = vec3(side * NORMAL.y, NORMAL.z);
	}
	normal = mat3(MODEL_MATRIX) * normal;
	normal.z /= depth;
	normal = normalize(normal);
	// Outlines are shells seen from the inside.
	normal.z = abs(normal.z);
	float lit = dot(normal, look_key);
	if (UV.x < 1.5) {
		tone = mix(ink.rgb, COLOR.rgb * COLOR.rgb * 0.9, COLOR.a * neon);
	} else if (UV.y > 0.5) {
		// A trail is light, so it has no facets. Its core is as white as what left it, and the rest cools down on the way.
		tone = UV.x > 2.5 ? mix(COLOR.rgb, hot.rgb, COLOR.a)
				: mix(COLOR.rgb, COLOR.rgb * COLOR.rgb * 0.8, smoothstep(0.1, 0.9, spent));
	} else {
		vec3 band = mix(COLOR.rgb * vec3(0.78, 0.68, 0.86), mix(COLOR.rgb, hot.rgb, 0.18), smoothstep(0.1, 0.8, lit));
		tone = UV.x < 2.5 ? band : mix(mix(band, hot.rgb, 0.3), mix(COLOR.rgb, hot.rgb, 0.78 + 0.22 * smoothstep(0.1, 0.45, lit)), COLOR.a);
	}
}

void fragment() {
	ALBEDO = tone;
}
