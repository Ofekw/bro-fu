shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, skip_vertex_transform;

// All the blood in the air. A rope starts whole, stretches and pinches into beads as it flies, and
// a loose drop is a rope of one bead. Each is written once, when it's born, into its instance
// transform, in the simulation's pixels (y down, z toward the camera). It flies here, so nothing has
// to move it each frame.
// Origin: where it starts. X: the speed of its front. Y: when it was born, how long it lasts (less
// than 0 if it ends by landing, so that it doesn't shrink first) and how wide it is.
// Z: a dice roll, plus 1 to fly in front of the fighters instead of behind them; how much the air
// slows it; and how long after its front its tail sets off.
// Colour, then custom data: when each bead of a rope lands, in seconds from the rope's birth.
uniform float beads = 1.0;
// How much slower the tail is than the front. gore.gd works out the same path for the landings.
uniform float lag = 0.0;
// Roughly how long a rope holds together.
uniform float snap = 0.2;
uniform float clock;
uniform float pull;
// The middle of the picture and the size of the map. The world wraps, so draw whichever copy is
// nearest the middle, and the one on the other side in the second pass.
uniform vec2 middle;
uniform vec2 map;
uniform float twin = 0.0;
// Distance from the eye against the fight's: past 1 is behind it. It looks the same size either way.
uniform float before = 1.0;
uniform float behind = 1.0;
uniform float edge = 1.4;
uniform vec3 lit = vec3(1.0, 0.42, 0.40);
uniform vec3 body = vec3(0.96, 0.03, 0.18);
uniform vec3 shade = vec3(0.66, 0.0, 0.22);
uniform vec3 edge_ink = vec3(0.24, 0.0, 0.20);
varying flat float line;
varying flat float hue;
varying vec3 round;

float roll(float dice, float k) {
	return fract(dice * 7.13 + k * 0.618);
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

// How long the neck behind a bead holds.
float holds(float k, float dice) {
	return k < -0.5 || k > beads - 1.5 ? 0.0 : snap * mix(0.5, 1.6, roll(dice, k + 17.0));
}

// Half as wide at the tail as at the front, or less.
float girth(float s) {
	return mix(0.5, 0.17, s);
}

float neck(float k, float dice, float age) {
	float whole = holds(k, dice);
	return whole > 0.0 ? 0.8 * girth((k + 1.0) / beads) * (1.0 - smoothstep(whole * 0.25, whole, age)) : 0.0;
}

void vertex() {
	vec3 start = MODEL_MATRIX[3].xyz;
	vec3 go = MODEL_MATRIX[0].xyz;
	float age = clock - MODEL_MATRIX[1].x;
	float life = abs(MODEL_MATRIX[1].y);
	float wide = MODEL_MATRIX[1].z;
	vec3 traits = MODEL_MATRIX[2].xyz;
	float dice = fract(traits.x);
	line = UV.x;
	float k = UV.y;
	// Five rings to a bead, from its nose to its tail.
	float u = VERTEX.y;
	vec4 which = vec4(equal(vec4(0.0, 1.0, 2.0, 3.0), vec4(mod(k, 4.0))));
	float end = beads < 1.5 ? life : dot(k < 3.5 ? COLOR : INSTANCE_CUSTOM, which);
	vec3 way;
	vec3 unused;
	vec3 c = fly((k + 0.5) / beads, age, start, go, traits, way);
	float grown = clamp((age - (k + 0.5) / beads * traits.z) / 0.03, 0.0, 1.0);
	if (MODEL_MATRIX[1].y > 0.0) {
		grown *= min(1.0, (1.0 - age / life) * 3.0);
	}
	if (age < 0.0 || age >= min(life, end) || wide <= 0.0 || grown <= 0.0) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	} else {
		vec3 a = fly(k / beads, age, start, go, traits, unused);
		vec3 b = fly((k + 1.0) / beads, age, start, go, traits, unused);
		float speed = length(way);
		vec3 ahead = way / max(speed, 1.0);
		float s = (k + 0.5) / beads;
		float thick = wide * (beads < 1.5 ? 0.5 : girth(s) * (k < 0.5 ? 1.25 : mix(0.75, 1.3, roll(dice, k))));
		float front = wide * neck(k - 1.0, dice, age);
		float back = wide * neck(k, dice, age);
		// While its necks hold, a bead lies along the rope. Then it draws itself together.
		bool nose = k < 0.5 && u < 0.3;
		float loose = beads < 1.5 || nose ? 1.0 : smoothstep(0.0, 0.10, age - max(holds(k - 1.0, dice), holds(k, dice)));
		vec3 held = a * (2.0 * (u - 0.5) * (u - 1.0)) + c * (4.0 * u * (1.0 - u)) + b * (2.0 * u * (u - 0.5));
		vec3 slope = a * (3.0 - 4.0 * u) + c * (8.0 * u - 4.0) + b * (1.0 - 4.0 * u);
		// Loose, it's a round head and a thin tail that grows with speed.
		float tail = thick * (1.2 + min(speed / 260.0, 3.2));
		// How far along, how wide, and how much the surface faces forward.
		vec3 lump = u < 0.1 ? vec3(0.95 * thick, 0.0, 1.0) : u < 0.3 ? vec3(0.62 * thick, 0.74 * thick, 0.9) : u < 0.6 ? vec3(-0.1 * thick, thick, 0.0) : u < 0.9 ? vec3(-0.5 * tail, 0.40 * thick, -0.3) : vec3(-tail, 0.0, -0.3);
		float tube = u < 0.1 ? front : u < 0.3 ? mix(front, thick, 0.65) : u < 0.6 ? thick : u < 0.9 ? mix(back, thick, 0.65) : back;
		vec3 at = mix(held, c + ahead * lump.x, loose);
		vec3 along = normalize(mix(normalize(slope + ahead * 0.01), ahead, loose) + vec3(0.0001, 0.0, 0.0));
		float wider = mix(tube, lump.y, loose) * grown;
		float lean = lump.z * loose;
		// The dark line mustn't swallow a small drop.
		float skin = line * min(edge, wide * 0.24);
		// The whole bead goes to the same side of the seam.
		vec2 shift = mod(c.xy - middle + map * 0.5, map) - map * 0.5 + middle - c.xy;
		shift.x += twin * (c.x + shift.x < middle.x ? map.x : -map.x);
		vec3 up = vec3(along.x, -along.y, along.z);
		vec3 side = normalize(cross(up, vec3(0.0, 0.02, 1.0)) + vec3(0.0001));
		vec3 out_from = side * VERTEX.x + cross(side, up) * VERTEX.z;
		vec3 off = out_from * wider + (wider > 0.05 ? normalize(out_from + up * lean) : up * sign(lean + 0.0001) * 1.4) * skin;
		round = normalize(out_from + up * lean);
		hue = fract(dice * 31.7 + k * 0.37);
		vec3 world = (vec3(at.x + shift.x, -(at.y + shift.y), at.z) + off) / 32.0;
		world = mix(CAMERA_POSITION_WORLD, world, traits.x >= 1.0 ? before : behind);
		VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
		POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	}
}

void fragment() {
	// Smooth where everything else is faceted, so that it looks wet.
	float light = dot(normalize(round), normalize(vec3(0.50, 0.70, 0.51)));
	float soft = fwidth(light) * 0.7 + 0.01;
	vec3 tone = mix(shade, body * mix(0.84, 1.0, hue), smoothstep(-0.12 - soft, -0.12 + soft, light));
	tone = mix(tone, lit, smoothstep(0.90 - soft, 0.90 + soft, light));
	tone = mix(tone, edge_ink, line);
	ALBEDO = OUTPUT_IS_SRGB ? tone : mix(tone / 12.92, pow((tone + 0.055) / 1.055, vec3(2.4)), step(0.04045, tone));
}
