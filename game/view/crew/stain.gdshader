shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, skip_vertex_transform;

// Blood on ledges, walls and ceilings, in one draw call. Each stain is a strip folded over the edge of
// the rock, and a few of them send a run down its front. Side by side they make one pool. It moves
// with the rock when the map turns. Packed like the drops, into the instance transform:
// Origin: where it is, and 1 if what it's on is cut straight down instead of sloping back, plus twice
// how much longer it has been drying than its run has been running, in eighths of a second.
// X: which way the surface faces, and how wide the stain is.
// Y: when it last grew, which can still be to come, how far its run had got by then and how far it will,
// below 0 if what breaks off its end is up to gore.gd.
// Z: how far along the surface it is, how fat it is, and which side of the map it's on, from 0 to 2,
// plus three times how far the rock goes on from here: down a wall, or in from anything else.
// And into the custom data: how far it hangs down the face of the rock, below 0 if it's torn into
// spikes there, half as wide as its run is, how fat it was before it last grew, and where its run comes
// out, along a floor or in from the edge of a wall.
uniform float clock;
uniform float down = 1.0;
// When gravity last turned over: every run starts again from there.
uniform float turned = -10.0;
uniform vec2 middle;
uniform vec2 map;
uniform float twin = 0.0;
// For each side of the map, where its rock stands, in three rows, and then from where to where across
// the map it shows.
uniform vec4 sides[12];
uniform float edge = 1.2;
uniform vec3 lit = vec3(1.0, 0.40, 0.42);
uniform vec3 body = vec3(0.90, 0.02, 0.18);
uniform vec3 shade = vec3(0.62, 0.0, 0.22);
uniform vec3 dried = vec3(0.50, 0.0, 0.20);
uniform vec3 edge_ink = vec3(0.24, 0.0, 0.20);
varying flat vec3 tone;

// In pixels. terrain.gd makes tops and walls lean out by up to a sixth as they go back, the slope in
// from the edge at least nine tenths as deep as it's wide, and the front 11.5 behind the edge. Blood
// has to stay in front of all of them. It hardly goes back at all, or the next step or corner, which
// slopes up again, would cover it.
const float LEAN = 6.0;
const float SLOPE = 0.85;
const float FRONT = -2.5;
const float SKIN = 0.9;
// How quickly the steps of a run get rarer. The same as in gore.gd.
const float SLOW = 2.2;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// How thick the coat is, from 0 to 1. It only depends on the place, so that neighbours run into each
// other.
float swell(float place) {
	return 0.5 + 0.30 * sin(place * 0.15 + 1.3) + 0.20 * sin(place * 0.37 + 4.1);
}

// How far in front of the edge a spot on the face of the rock is, by how far it is from any edge.
float face(float inset, bool sheer) {
	return sheer ? 0.7 : max(FRONT, -SLOPE * max(inset, 0.0));
}

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	vec2 facing = MODEL_MATRIX[0].xy;
	float wide = MODEL_MATRIX[0].z;
	float grew = max(0.0, clock - MODEL_MATRIX[1].x);
	float since = min(grew, clock - turned);
	float place = MODEL_MATRIX[2].x;
	float full = MODEL_MATRIX[2].y;
	float fat = mix(INSTANCE_CUSTOM.z, full, 1.0 - exp(-grew * 8.0));
	float thick = floor((MODEL_MATRIX[2].z + 0.5) / 3.0);
	int side = int(MODEL_MATRIX[2].z - thick * 3.0 + 0.5) * 4;
	float line = UV.x;
	float skin = line * edge;
	float aged = floor(at.z * 0.5);
	bool sheer = at.z - aged * 2.0 > 0.5;
	bool upright = abs(facing.y) > 0.5;
	bool hang = facing.y * down > 0.5;
	vec2 fall = vec2(0.0, down);
	vec2 along = vec2(-facing.y, facing.x);
	vec2 off;
	float depth;
	bool gone = wide <= 0.0 || fat < 0.3;
	// How far down the face it hangs by now.
	float low = abs(INSTANCE_CUSTOM.x) * fat / max(full, 0.01);
	if (VERTEX.z < 0.5) {
		// The coat. VERTEX.x runs from -1 to 1 along the edge. VERTEX.y is 0 on the surface itself, 1 on
		// the edge and 2 down the face of the rock.
		float far = VERTEX.x * wide * 0.5;
		float bow = sqrt(max(0.0, 1.0 - VERTEX.x * VERTEX.x));
		float deep = swell(place + far * (along.x + along.y));
		float lip = (0.45 + 0.4 * deep) * fat * bow * (hang ? 0.35 : 0.6);
		float belly = low * bow * (INSTANCE_CUSTOM.x < 0.0 ? 0.3 + 1.1 * hash(floor(place) + VERTEX.x * 3.0) : 0.7 + 0.6 * deep);
		float y = VERTEX.y < 0.5 ? lip + skin : VERTEX.y < 1.5 ? 0.0 : -(belly + skin);
		off = along * (far + VERTEX.x * skin * 1.5) + facing * y;
		depth = VERTEX.y < 0.5 ? -LEAN * lip : VERTEX.y < 1.5 ? 0.0 : face(upright ? min(-y, thick + y) : -y, sheer);
	} else {
		// The run. VERTEX.x is -1, 0 or 1 across it, and VERTEX.y counts from its root to its tip. Blood gathers
		// at the tip until that's heavy enough to slip on. So it goes in steps, a few to each run, less and less
		// often and each at a pace of its own. Once it's there, the tip breaks off at every step instead. gore.gd
		// does the same sums, in _stepped(), _steps() and _ran().
		float before = MODEL_MATRIX[1].x > turned ? MODEL_MATRIX[1].y : 0.0;
		float goal = abs(MODEL_MATRIX[1].z);
		float steps = hang || before > goal - 3.0 ? 1.0 : 2.0 + floor(fract(place * 0.071) * 3.0);
		float pace = mix(1.5, 3.5, fract(place * 0.137));
		float stepped = SLOW * log(1.0 + pace * since);
		float run = mix(before, goal, stepped < steps ? (stepped - sin(TAU * stepped) / TAU) / steps : 1.0);
		if (hang) {
			// It was on a floor before gravity turned over, or it would be short already.
			run = min(run, 8.0);
		}
		float half_wide = INSTANCE_CUSTOM.y * sqrt(fat / max(full, 0.01)) * smoothstep(0.0, 6.0, run);
		// On a floor it comes out of the lower edge of what hangs over, thins out and ends in a fat drop.
		float root = upright && !hang ? min(low, run * 0.5) : 0.0;
		float top = root + min((run - root) * 0.3, 7.0);
		// How many steps it's through and how far into the next one. Old blood runs out of drops.
		float held = min(stepped, 0.3 + max(0.0, floor(6.5 - 0.75 * (aged * 0.125 + grew - since))));
		float drops = floor(held);
		float grown = held - drops;
		bool there = drops > steps - 0.5;
		// How long ago the last drop broke off, and how long it's on its way.
		float fallen = since - (exp(drops / SLOW) - 1.0) / pace;
		float flight = min(mix(0.35, 0.55, fract(place * 0.29)), 0.6 * exp(drops / SLOW) * (exp(1.0 / SLOW) - 1.0) / pace);
		bool loose = there && fallen < flight;
		// On its way the tip swells while it's stuck and gets thin while it slips. Once it's there it fills up
		// again after each drop, pulls out its neck and breaks off.
		float tip = half_wide * (there ? mix(0.6, 1.4, smoothstep(0.1, 1.0, grown)) : 1.0 + 0.4 * cos(TAU * min(stepped, steps)) * smoothstep(0.0, 0.3, since));
		float pull = drops > steps - 1.5 ? smoothstep(0.65, 1.0, grown) : 0.0;
		float ahead = run + 3.0 * half_wide * pull * pull;
		float neck = max(ahead - 2.4 * tip, mix(top, run, 0.5));
		// More comes down behind it, in a bead that gets there when it's at its fattest. That drains the trail,
		// which has to fill up again first.
		float starts = there ? SLOW * log(1.0 + pace * (since - fallen + flight)) - drops : 0.3;
		float way = clamp((grown - starts) / (1.0 - starts), 0.0, 1.0);
		float drained = there || grown > starts ? way : 1.0 - smoothstep(0.0, starts, grown);
		float bead = mix(top, neck - 0.7 * half_wide * pull, drained);
		float trail = mix(1.0, 0.6, drained) * half_wide;
		float row = VERTEX.y;
		vec2 shape;
		if (row < 1.5) {
			shape = row < 0.5 ? vec2(2.2 * half_wide, root * 0.6) : vec2(half_wide, top);
		} else if (loose) {
			// The stump springs back, and the drop gets thinner as it runs on down the rock.
			float back = fallen / flight;
			float end = max(top, run - 1.05 * half_wide * (1.0 - back) * (1.0 - back) * (1.0 + 12.0 * back));
			float size = MODEL_MATRIX[1].z < 0.0 ? 0.0 : 1.4 * half_wide * (1.0 - smoothstep(0.5, 1.0, back));
			float heart = run + 3.0 * half_wide + 40.0 * fallen + (hang ? 950.0 : 450.0) * fallen * fallen;
			shape = row < 2.5 ? vec2(0.6 * half_wide, max(top, end - 2.4 * half_wide))
				: row < 3.5 ? vec2(1.15 * tip, end)
				: row < 4.5 ? vec2(0.0, end + 1.15 * tip)
				: row < 5.5 ? vec2(0.0, heart - (2.4 + 6.0 * fallen) * size)
				: row < 6.5 ? vec2(1.15 * size, heart)
				: row < 7.5 ? vec2(0.75 * size, heart + 0.8 * size)
				: vec2(0.0, heart + 1.15 * size);
		} else {
			shape = row < 2.5 ? vec2(trail, max(top, bead - 2.4 * half_wide))
				: row < 3.5 ? vec2(trail + 0.65 * half_wide * sin(PI * way), bead)
				: row < 4.5 ? vec2(trail * (1.0 - 0.5 * pull), min(neck, bead + 1.1 * half_wide))
				: row < 5.5 ? vec2(0.6 * half_wide * (1.0 - pull), neck)
				: row < 6.5 ? vec2(1.15 * tip, ahead)
				: row < 7.5 ? vec2(0.75 * tip, ahead + 0.8 * tip)
				: vec2(0.0, ahead + 1.15 * tip);
		}
		// Where there's nothing left of it there's no dark line either.
		float across = VERTEX.x * (shape.x + skin * smoothstep(0.0, 1.0, shape.x));
		// It winds its way down, always the same way, and what breaks off goes straight on.
		float wound = min(shape.y, run);
		across += 1.7 * sin(wound * 0.17 + place * 1.7) * smoothstep(root, root + 14.0, wound);
		float ran = shape.y + (row > 6.5 || loose && row > 3.5 && row < 4.5 ? skin : loose && row > 4.5 && row < 5.5 ? -skin : 0.0);
		if (upright) {
			off = vec2(INSTANCE_CUSTOM.w + across, 0.0) + fall * ran;
			depth = hang ? 0.0 : face(min(ran, thick - ran), sheer);
		} else {
			// Down the face, beside the edge of the wall.
			float inset = INSTANCE_CUSTOM.w + across;
			off = -facing * inset + fall * ran;
			depth = face(min(inset, thick - ran), sheer);
		}
		if (row > 4.5) {
			// What breaks off comes away from the rock.
			depth = mix(depth, 2.5, loose ? 1.0 : pull);
		}
		gone = gone || run < 0.6 || INSTANCE_CUSTOM.y <= 0.0;
	}
	at.xy = middle + mod(at.xy - middle + map * 0.5, map) - map * 0.5;
	at.x += twin * (at.x < middle.x ? map.x : -map.x);
	vec4 spot = vec4(vec3(at.x + off.x, -(at.y + off.y), depth + SKIN * (1.0 - line)) / 32.0, 1.0);
	vec2 ends = sides[side + 3].xy;
	VERTEX = (VIEW_MATRIX * vec4(dot(sides[side], spot), dot(sides[side + 1], spot), dot(sides[side + 2], spot), 1.0)).xyz;
	POSITION = !gone && at.x > ends.x && at.x < ends.y ? PROJECTION_MATRIX * vec4(VERTEX, 1.0) : vec4(2.0, 2.0, 2.0, 1.0);
	// Red is the facet, green how light it is: 0 in shade, 1 shiny, and in between it's left to luck.
	float luck = hash(COLOR.r * 57.0 + place * 13.0) - 0.5;
	float light = COLOR.g + luck * (0.5 - abs(COLOR.g - 0.5));
	vec3 wet = light > 0.8 ? lit : light > 0.3 ? body : shade;
	// It dries.
	wet = mix(wet, dried, 0.75 * smoothstep(3.0, 11.0, grew + aged * 0.125));
	tone = mix(wet, edge_ink, line);
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? tone : mix(tone / 12.92, pow((tone + 0.055) / 1.055, vec3(2.4)), step(0.04045, tone));
}
