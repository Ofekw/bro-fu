// Whatever burns in a fight lights up everything solid around it. lamps.gd keeps the list, brightest first.
// It's worked out at the corners, so big faces cost no more than small ones.

const int LAMPS = 24;
// How far in front of the fight a lamp hangs, so that faces turned to the eye catch it too.
const float LAMP_LIFT = 2.0;
// How much further away something is for every unit it lies behind the fight.
const float LAMP_SINK = 0.6;
// How far a wave of light reaches ahead of its crest, and how far it trails behind.
const vec2 LAMP_WAVE = vec2(0.8, 5.0);

uniform int lamps = 0;
uniform vec4 lamp_at[LAMPS]; // where it is, how far it reaches, and how far out its crest is if it's a wave
uniform vec4 lamp_ink[LAMPS]; // its colour, and how bright it is
uniform vec2 lamp_lap = vec2(1000.0); // how far it is until the map repeats
uniform vec3 lamp_does; // how much it brings out of a surface's own colours, how much of its own it adds where that's dark, and how far neon takes it on

// The light on a face that looks this way: its colour times how much there is, and how much there is.
vec4 lamp_light(vec3 place, vec3 normal) {
	vec3 ink = vec3(0.0);
	float sum = 0.000001;
	float most = 0.0;
	for (int i = 0; i < lamps; i++) {
		vec2 away = lamp_at[i].xy - place.xy;
		away -= lamp_lap * round(away / lamp_lap);
		float gap = length(vec3(away, place.z * LAMP_SINK));
		float share = gap / lamp_at[i].z;
		if (share >= 1.0) {
			continue;
		}
		float amount = 1.0 - share * share;
		amount *= amount * lamp_ink[i].a;
		amount *= clamp(dot(normal, normalize(vec3(away, LAMP_LIFT - place.z))) * 0.8 + 0.2, 0.0, 1.0);
		if (lamp_at[i].w > 0.0) {
			float past = gap - lamp_at[i].w;
			amount *= clamp(1.0 - (past > 0.0 ? past / LAMP_WAVE.x : -past / LAMP_WAVE.y), 0.0, 1.0);
		}
		// Where two colours meet, the brighter one wins, or they'd turn to mud.
		float weight = amount * amount * amount;
		ink += lamp_ink[i].rgb * weight;
		sum += weight;
		most = max(most, amount);
	}
	return vec4(ink / sum, 1.0) * most;
}

// Light brings out what a surface is already painted in, and shows its own colour only where that's dark.
// Any other mix of two strong colours is grey, and looks like a stain rather than light.
vec3 lamp_mix(vec3 lit, vec4 lamp) {
	float dim = 1.0 - dot(lit, vec3(0.3, 0.55, 0.15));
	return lit + lit * lamp.a * lamp_does.x + lamp.rgb * dim * dim * lamp_does.y;
}

// Neon takes on the colour of the light itself, which runs along it.
vec3 lamp_run(vec3 lit, vec4 lamp) {
	return mix(lit, lamp.rgb / max(lamp.a, 0.0001), min(lamp.a * lamp_does.z, 1.0));
}
