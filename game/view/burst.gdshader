shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
// The two crowns of dust that shoot up behind the far edge of the canyon as it lands. VERTEX is where they get to. COLOR.r is
// how pale a facet is among the others, COLOR.g how high up it is, and COLOR.b 1 for the taller crown at the back.
// INSTANCE_CUSTOM is how much of them has settled, and how many seconds ago the canyon landed.

#include "res://game/view/light.gdshaderinc"

// From the light down into the shade, for the crown in front and then for the one behind it.
uniform vec4 inks[6];

// How long they take to shoot up, and how long they go on growing from there.
const float SHOOTS = 0.11;
const float GROWS = 0.4;
// How long they stand there before they go down and out, how long that takes, and how high they are then. The middle goes
// first and the far ends this much later, so what still stands runs out to both sides.
const float STANDS = 0.05;
const float FALLS = 0.13;
const float LOW = 0.16;
const float LATER = 0.16;
// How much further out they are by then, and how flat every point leans.
const float RUNS = 1.1;
const float LEANS = 0.3;
// How far below the line that point is where all of the dust comes from, as in blow_models.gd.
const float HUB = 1.1;

varying vec3 place;
varying vec3 tone;
varying float fresh;

void vertex() {
	float since = INSTANCE_CUSTOM.y;
	float foot = VERTEX.x / (1.0 + VERTEX.y / HUB);
	float age = max(since - 0.018 * (abs(foot) + COLOR.b) + 0.008 * sin(foot * 23.0), 0.0);
	VERTEX.y *= 1.0 - pow(1.0 - min(age / SHOOTS, 1.0), 3.0) + 0.2 * smoothstep(0.0, GROWS, age);
	float down = smoothstep(STANDS, STANDS + FALLS, age - LATER * min(abs(foot), 0.9));
	VERTEX.y *= (1.0 - INSTANCE_CUSTOM.x) * mix(1.0, LOW, down);
	VERTEX.x = foot * (1.0 + RUNS * down) * (1.0 + VERTEX.y / mix(HUB, LEANS, down));
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tone = COLOR.rgb;
	fresh = 1.0 - smoothstep(0.015, 0.075, since);
}

void fragment() {
	vec3 slant = normalize(cross(dFdx(place), dFdy(place)));
	slant *= sign(slant.z);
	float lit = look_facing(slant) * 0.72 + tone.g * 0.3 + tone.r * 0.12 - 0.1;
	int first = tone.b > 0.5 ? 3 : 0;
	vec3 dust = mix(mix(inks[first + 2].rgb, inks[first + 1].rgb, smoothstep(0.2, 0.42, lit)), inks[first].rgb, smoothstep(0.52, 0.76, lit));
	// It's all one bright shape at first.
	ALBEDO = mix(dust, inks[0].rgb, fresh);
}
