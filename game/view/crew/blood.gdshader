shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, skip_vertex_transform;

// All the blood in the air. A rope stretches as it flies and sheds its tail in beads until it's one
// heavy drop, and a loose drop is a rope of one bead. Each is written once, when it's born, into its
// instance transform, in the simulation's pixels (y down, z toward the camera). It flies here, so
// nothing has to move it each frame.
// Origin: where it starts. X: the speed of its front. Y: when it was born, how long it lasts (less
// than 0 if it ends by landing, so that it doesn't shrink first) and how wide it is.
// Z: a dice roll (and one more if a blade cut it loose: then it tears apart sooner, into long thin drops), how much the air
// slows it, and how long after its front its tail sets off.
// Colour: when each of a rope's first four beads lands, in seconds from its birth. The rest of the
// tail is too fine to come down.
uniform float beads = 1.0;
// How much slower the tail is than the front. gore.gd works out the same path for the landings.
uniform float lag = 0.0;
// Roughly how long a rope holds together.
uniform float snap = 0.2;
// And how much of that a hasty one does.
uniform float hasty = 0.42;
uniform float clock;
// Whatever was born before this has had its moment, because somebody else has been hit since. How far it has gone thin and dark.
uniform float hush = -10.0;
uniform float hushed = 0.0;
uniform float pull;
// The middle of the picture and the size of the map. The world wraps, so draw whichever copy is
// nearest the middle, and the one on the other side in the second pass.
uniform vec2 middle;
uniform vec2 map;
uniform float twin = 0.0;
// Distance from the eye against the fight's. It looks the same size either way.
uniform float behind = 1.0;
uniform float edge = 1.4;
uniform vec3 lit = vec3(1.0, 0.42, 0.40);
uniform vec3 body = vec3(0.96, 0.03, 0.18);
uniform vec3 shade = vec3(0.66, 0.0, 0.22);
uniform vec3 edge_ink = vec3(0.24, 0.0, 0.20);
// Who mustn't get lost in it: where they are, and how far round them the blood behind them is dark.
uniform vec3 seen[8];
uniform int watched = 0;
uniform vec3 dusk = vec3(0.36, 0.0, 0.17);
varying flat float line;
varying flat float hue;
varying flat float hewn;
varying flat float dim;
varying vec3 round;

float roll(float dice, float k) {
	return fract(dice * 7.13 + k * 0.618);
}

// How far back along the rope a bead is. No two gaps are the same.
float spot(float k, float dice) {
	return beads < 1.5 ? 0.5 : (k + 0.5 + 0.5 * (roll(dice, k + 5.0) - 0.5)) / beads;
}

// Where the point that far back along the rope is, from 0 at the front to 1 at the tail, and how
// fast it goes.
vec3 fly(float s, float age, vec3 start, vec3 go, vec3 traits, out vec3 way) {
	float own = max(0.0, age - s * traits.z);
	float bend = lag * 0.14 * sin(s * 5.0 + fract(traits.x) * 40.0);
	vec3 off = go * (1.0 - lag * s);
	off.xy = vec2(off.x * cos(bend) - off.y * sin(bend), off.x * sin(bend) + off.y * cos(bend));
	float slowed = exp(-traits.y * own);
	way = off * slowed + vec3(0.0, pull * own, 0.0);
	return start + off * (traits.y > 0.0 ? (1.0 - slowed) / traits.y : own) + vec3(0.0, 0.5 * pull * own * own, 0.0);
}

// How long the neck behind a bead holds: longest at the front, or at the wound if the air stops it.
float holds(float k, vec3 traits) {
	float back = k / max(beads - 2.0, 1.0);
	float share = traits.y > 0.0 ? mix(0.3, 0.7, back) : mix(1.0, 0.35, back);
	share *= traits.x >= 1.0 ? hasty : 1.0;
	return k < -0.5 || k > beads - 1.5 ? 0.0 : snap * share * mix(0.6, 1.3, roll(fract(traits.x), k + 17.0));
}

// A heavy front and a thin tail, or a splash with thin tips. What's part of a jet (THICK in gore.gd)
// is thick all the way.
float girth(float s, vec3 traits, float wide) {
	return traits.y > 0.0 ? mix(0.18, 0.62, s) : mix(0.5, mix(0.12, 0.36, smoothstep(12.0, 18.0, wide)), s);
}

float neck(float k, vec3 traits, float age, float wide) {
	float whole = holds(k, traits);
	return whole > 0.0 ? 0.95 * girth((k + 1.0) / beads, traits, wide) * (1.0 - smoothstep(whole * 0.6, whole, age)) : 0.0;
}

void vertex() {
	vec3 start = MODEL_MATRIX[3].xyz;
	vec3 go = MODEL_MATRIX[0].xyz;
	float age = clock - MODEL_MATRIX[1].x;
	float life = abs(MODEL_MATRIX[1].y);
	float old = MODEL_MATRIX[1].x < hush ? hushed : 0.0;
	float wide = MODEL_MATRIX[1].z * mix(1.0, 0.4, old);
	vec3 traits = MODEL_MATRIX[2].xyz;
	float dice = fract(traits.x);
	line = UV.x;
	float k = UV.y;
	// Five rings to a bead, from its nose to its tail.
	float u = VERTEX.y;
	float end = beads < 1.5 ? life : dot(COLOR, vec4(equal(vec4(0.0, 1.0, 2.0, 3.0), vec4(min(k, 3.0)))));
	vec3 way;
	vec3 unused;
	float s = spot(k, dice);
	vec3 c = fly(s, age, start, go, traits, way);
	float grown = clamp((age - s * traits.z) / 0.03, 0.0, 1.0);
	if (MODEL_MATRIX[1].y > 0.0) {
		grown *= min(1.0, (1.0 - age / life) * 3.0);
	}
	float held_for = max(holds(k - 1.0, traits), holds(k, traits));
	if (k > 3.5 && traits.y == 0.0) {
		grown *= 1.0 - smoothstep(0.0, 0.14, age - held_for);
	}
	if (age < 0.0 || age >= min(life, end) || wide <= 0.0 || grown <= 0.0) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	} else {
		vec3 a = fly(k / beads, age, start, go, traits, unused);
		vec3 b = fly((k + 1.0) / beads, age, start, go, traits, unused);
		float speed = length(way);
		vec3 ahead = way / max(speed, 1.0);
		// All of a rope is smooth at first. The nearer its beads are to parting, the more they differ.
		bool quick = traits.x >= 1.0;
		float size = quick ? mix(0.35, 1.35, pow(roll(dice, k), 1.3)) : mix(0.38, 1.3, roll(dice, k));
		float bulge = k < 0.5 ? (traits.y > 0.0 || quick ? 1.0 : 1.25) : mix(1.0, size, smoothstep(0.0, held_for, age));
		float thick = wide * (beads < 1.5 ? 0.5 : girth(s, traits, wide) * bulge);
		float front = wide * neck(k - 1.0, traits, age, wide);
		float back = wide * neck(k, traits, age, wide);
		// While its necks hold, a bead lies along the rope. Then it draws itself together.
		float loose = beads < 1.5 ? 1.0 : smoothstep(0.0, quick ? 0.05 : 0.10, age - held_for);
		// Past the top of its arc it falls back along the rope, so what was its tail goes first.
		float turned = beads > 1.5 && dot(a - b, way) < 0.0 ? -1.0 : 1.0;
		float v = turned < 0.0 ? 1.0 - u : u;
		// No two are alike once they're loose. At one end of "sort" it's a ball that quivers, at the other a head
		// with a long thin tail that grows with speed, though not much on a fat one.
		float sort = fract(dice * 91.7 + k * 0.382);
		float tail = thick * (1.0 + sort * (0.6 + 1.7 * min(speed / 260.0, mix(3.2, 0.6, smoothstep(5.0, 12.0, thick)))));
		if (quick) {
			// Out of a cut each is round and heavy in front and up to two and a half times as long as it's wide, the faster the
			// longer. None reaches back past the wound.
			tail = min(thick * mix(1.5, 2.4 + 1.8 * min(speed / 1200.0, 1.0), sort), thick + length(c - start));
		}
		// How far along, how wide, and how much the surface faces forward.
		vec3 lump = v < 0.1 ? vec3(0.95 * thick, 0.0, 1.0)
			: v < 0.3 ? vec3(0.62 * thick, 0.74 * thick, 0.9)
			: v < 0.6 ? vec3(-0.1 * thick, thick, 0.0)
			: v < 0.9 ? vec3(-mix(0.6, 0.42, sort) * tail, (quick ? mix(0.7, 0.4, sort) : mix(0.78, 0.2, sort)) * thick, mix(-0.7, -0.2, sort))
			: vec3(-tail, 0.0, mix(-1.0, -0.3, sort));
		float apart = beads < 1.5 ? age : max(0.0, age - held_for);
		float quiver = 1.0 + 0.35 * (1.0 - sort) * exp(-2.5 * apart) * cos(34.0 * apart + dice);
		lump.xy *= vec2(quiver, inversesqrt(quiver));
		vec3 held = a * (2.0 * (u - 0.5) * (u - 1.0)) + c * (4.0 * u * (1.0 - u)) + b * (2.0 * u * (u - 0.5));
		vec3 slope = a * (3.0 - 4.0 * u) + c * (8.0 * u - 4.0) + b * (1.0 - 4.0 * u);
		float tube = u < 0.1 ? front : u < 0.3 ? mix(front, thick, 0.65) : u < 0.6 ? thick : u < 0.9 ? mix(back, thick, 0.65) : back;
		float lean = u < 0.5 ? 0.001 : -0.001;
		if (k < 0.5 && u < 0.3) {
			// The rope's round front.
			slope = a - b;
			held = c + normalize(slope + vec3(0.0001, 0.0, 0.0)) * thick * (u < 0.1 ? 0.95 : 0.62);
			tube = u < 0.1 ? 0.0 : 0.74 * thick;
			lean = u < 0.1 ? 1.0 : 0.9;
		}
		vec3 at = mix(held, c + ahead * lump.x, loose);
		vec3 along = normalize(mix(normalize(slope + ahead * 0.01), ahead * turned, loose) + vec3(0.0001, 0.0, 0.0));
		float wider = mix(tube, lump.y, loose) * grown;
		lean = mix(lean, lump.z * turned, loose);
		// The dark line mustn't swallow a small drop.
		float skin = line * min(edge, wide * 0.24);
		// The whole bead goes to the same side of the seam.
		vec2 shift = mod(c.xy - middle + map * 0.5, map) - map * 0.5 + middle - c.xy;
		shift.x += twin * (c.x + shift.x < middle.x ? map.x : -map.x);
		vec3 up = vec3(along.x, -along.y, along.z);
		vec3 side = normalize(cross(up, vec3(0.0, 0.02, 1.0)) + vec3(0.0001));
		vec3 out_from = side * VERTEX.x + cross(side, up) * VERTEX.z;
		vec3 off = out_from * wider + (wider > 0.05 ? normalize(out_from + up * lean) : up * sign(lean) * 1.4) * skin;
		round = normalize(out_from + up * lean);
		hue = fract(dice * 31.7);
		hewn = quick ? 0.0 : step(9.0, wide);
		dim = old;
		for (int i = 0; i < watched; i++) {
			vec2 gap = mod(c.xy - seen[i].xy + map * 0.5, map) - map * 0.5;
			dim = max(dim, 1.0 - smoothstep(seen[i].z, seen[i].z * 1.7, length(gap)));
		}
		vec3 world = (vec3(at.x + shift.x, -(at.y + shift.y), at.z) + off) / 32.0;
		world = mix(CAMERA_POSITION_WORLD, world, behind);
		VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
		POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	}
}

void fragment() {
	vec3 sun = normalize(vec3(0.50, 0.70, 0.51));
	float light = dot(normalize(round), sun);
	float soft = fwidth(light) * 0.7 + 0.01;
	// Small ones are smooth, so that they look wet, and big ones are cut like everything else here.
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float flat_light = dot(face * sign(face.z), sun);
	float dark = mix(smoothstep(-0.12 - soft, -0.12 + soft, light), step(0.05, flat_light), hewn);
	float shine = mix(smoothstep(0.90 - soft, 0.90 + soft, light), step(0.78, flat_light), hewn);
	vec3 tone = mix(mix(shade, body * mix(0.84, 1.0, hue), dark), lit, shine);
	tone = mix(mix(tone, dusk, 0.85 * dim), edge_ink, line);
	ALBEDO = OUTPUT_IS_SRGB ? tone : mix(tone / 12.92, pow((tone + 0.055) / 1.055, vec3(2.4)), step(0.04045, tone));
}
