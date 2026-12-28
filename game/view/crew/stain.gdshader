shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, skip_vertex_transform;

// Blood on ledges, walls and ceilings, in one draw call. Each stain is a strip folded over the edge of
// the rock, and a few of them send a run down its front. Side by side they make one pool. It moves
// with the rock when the map turns. Packed like the drops, into the instance transform:
// Origin: where it is, and 1 if what it's on is cut straight down instead of sloping back, plus twice
// how much longer it has been drying than its run has been running, in eighths of a second.
// X: which way the surface faces, and how wide the stain is.
// Y: when it last grew, which can still be to come, how far its run had got by then, below 0 if that had run
// dry, and how far it will, below 0 if what breaks off its end is up to gore.gd.
// Z: how far along the surface it is, how fat it is, and which side of the map it's on, from 0 to 2,
// plus three times how far the rock goes on from here: down a wall, or in from anything else.
// And into the custom data: how far it hangs down the face of the rock, below 0 if it's torn into
// spikes there, half as wide as its run is, how fat it was before it last grew, and where its run comes
// out, along a floor or in from the edge of a wall.
uniform float clock;
// Whatever came down before this has had its moment, because somebody else has been hit since. How far that has dried it.
uniform float hush = -10.0;
uniform float hushed = 0.0;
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
uniform vec3 gleam = vec3(1.0, 0.70, 0.62);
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
// How quickly the steps of a run get rarer, and how late each of them can be. The same as in gore.gd.
const float SLOW = 2.2;
const float LATE = 0.6;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// How thick the coat is, from 0 to 1. It only depends on the place, so that neighbours run into each
// other.
float swell(float place) {
	return 0.5 + 0.26 * sin(place * 0.13 + 1.3) + 0.16 * sin(place * 0.31 + 4.1) + 0.08 * sin(place * 0.67 + 0.6);
}

// How far in front of the edge a spot on the face of the rock is, by how far it is from any edge.
float face(float inset, bool sheer) {
	return sheer ? 0.7 : max(FRONT, -SLOPE * max(inset, 0.0));
}

// Luck from 0 to 1, always the same for a place and a number. From here on gore.gd does the same sums, and
// these are in whole numbers so that they come out the same.
float chance(float place, float n) {
	uint h = uint(int(floor(place * 8.0))) * 374761393u + uint(int(n)) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65536.0;
}

// When step n of a run is over, on what would be an even beat.
float beat(float place, float n) {
	return n < 0.5 ? 0.0 : n + LATE * chance(place, n);
}

// The same in seconds, which get longer and longer.
float due(float place, float pace, float n) {
	return (exp(beat(place, n) / SLOW) - 1.0) / pace;
}

// How many steps are over after so many seconds, and how far into the next one it is.
float steps_in(float place, float pace, float since) {
	float even = SLOW * log(1.0 + pace * since);
	float n = floor(even);
	if (even < beat(place, n)) {
		n -= 1.0;
	}
	float from = beat(place, n);
	return n + (even - from) / (beat(place, n + 1.0) - from);
}

// What breaks off at the end of step n: half as wide, how far it stretches first, and how plump it is. The
// longer it has gathered the fatter it gets. Past the edge of the rock it draws out into a string.
vec3 drop(float place, float pace, float n, float half_wide, bool free) {
	float gathered = (beat(place, n + 1.0) - beat(place, n)) * mix(0.5, 1.4, chance(place, n + 20.0)) * 2.4 / pace;
	float size = min((0.5 + 1.3 * half_wide) * clamp(sqrt(gathered) * (1.25 - 0.07 * n), 0.7, 1.5), 7.0);
	float luck = chance(place, n + 40.0);
	float reach = free ? min(size * mix(2.5, 9.0, luck * luck), 45.0) : size * mix(1.8, 3.4, luck);
	return vec3(size, reach, mix(0.8, 1.2, chance(place, n + 70.0)));
}

// How many seconds it takes to do that.
float strung(float place, float pace, float n) {
	return min(mix(0.35, 0.8, chance(place, n + 60.0)), 0.6 * (due(place, pace, n + 1.0) - due(place, pace, n)));
}

// How far to one side a run has wound its way by there. It always goes the same way.
float wind(float place, float girth, float ran) {
	return (0.9 + 0.3 * girth) * (sin(ran * 0.13 + place * 1.7) + 0.25 * sin(ran * 0.27 + place * 0.9));
}

// No two swellings are alike. For the left (-1) or right side of one, or the ridge down its middle: how far
// out that is, as a share of its width, and how much further down than usual.
vec2 flank(float place, float n, float x, float least, float most) {
	float luck = chance(place, 100.0 + 3.0 * n + x);
	return vec2(x == 0.0 ? 0.6 * luck - 0.3 : x * mix(least, most, luck), 0.7 * fract(luck * 7.0) - 0.35);
}

// The lower half of a drop, from where it's widest to its blunt end: half as wide, and how far down.
vec2 bowl(float part, float x) {
	return part < 0.5 ? vec2(1.15, 0.0) : part < 1.5 ? vec2(0.88, 0.72) : vec2(0.42, x == 0.0 ? 1.2 : 1.05);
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
	vec2 off = vec2(0.0);
	float depth = 0.0;
	bool gone = wide <= 0.0 || fat < 0.3;
	bool glint = false;
	// How far down the face it hangs by now.
	float low = abs(INSTANCE_CUSTOM.x) * fat / max(full, 0.01);
	if (VERTEX.z < 0.5) {
		// The coat. VERTEX.x runs from -1 to 1 along the edge. VERTEX.y is 0 on the surface itself, 1 on
		// the edge and 2 down the face of the rock.
		float far = VERTEX.x * wide * 0.5;
		float bow = sqrt(max(0.0, 1.0 - VERTEX.x * VERTEX.x));
		float deep = swell(place + far * (along.x + along.y));
		float lip = (0.25 + 0.8 * deep) * fat * bow * (hang ? 0.35 : 0.6);
		float belly = low * bow * (INSTANCE_CUSTOM.x < 0.0 ? 0.3 + 1.1 * hash(floor(place) + VERTEX.x * 3.0) : 0.35 + 1.3 * deep);
		float y = VERTEX.y < 0.5 ? lip + skin : VERTEX.y < 1.5 ? 0.0 : -(belly + skin);
		off = along * (far + VERTEX.x * skin * 1.5) + facing * y;
		depth = VERTEX.y < 0.5 ? -LEAN * lip : VERTEX.y < 1.5 ? 0.0 : face(upright ? min(-y, thick + y) : -y, sheer);
	} else if (INSTANCE_CUSTOM.y > 0.0) {
		// The run. VERTEX.x is -1, 0 or 1 across it, with the light always on the right, and VERTEX.y counts from
		// its root to its tip. Blood gathers at the tip until that's heavy enough to slip on. So it goes in steps,
		// a few to each run, less and less often and never in time. Once it's there, the tip breaks off at every
		// step instead. gore.gd does the same sums, in _stepped(), _steps() and _ran().
		glint = VERTEX.z > 1.5;
		float right = upright ? 1.0 : -facing.x;
		float x = right * (glint ? 1.0 : VERTEX.x);
		float before = MODEL_MATRIX[1].x > turned ? abs(MODEL_MATRIX[1].y) : 0.0;
		float goal = abs(MODEL_MATRIX[1].z);
		float steps = hang || before > goal - 3.0 ? 1.0 : 2.0 + floor(fract(place * 0.071) * 3.0);
		float pace = mix(1.5, 3.5, fract(place * 0.137));
		float stepped = steps_in(place, pace, since);
		float run = goal;
		if (stepped < steps) {
			float n = floor(stepped);
			float part = stepped - n;
			run = mix(before, goal, mix(beat(place, n), beat(place, n + 1.0), part - sin(TAU * part) / TAU) / beat(place, steps));
		}
		if (hang) {
			// It was on a floor before gravity turned over, or it would be short already.
			run = min(run, 8.0);
		}
		// Once it has run dry it gets thin and straight, and its end creeps back up. More blood soon fills it again.
		float dry = mix(2.5, 6.0, chance(place, 90.0));
		float spent = max(smoothstep(0.0, 2.2, aged * 0.125 + grew - dry), MODEL_MATRIX[1].y < 0.0 ? exp(-9.0 * grew) : 0.0);
		run *= mix(1.0, 0.65, spent * smoothstep(6.0, 16.0, run));
		float half_wide = INSTANCE_CUSTOM.y * sqrt(fat / max(full, 0.01)) * smoothstep(0.0, 6.0, run) * mix(1.0, 0.45, spent);
		// On a floor it comes out of the lower edge of what hangs over, thins out and ends in a fat drop.
		float root = upright && !hang ? min(low, run * 0.5) : 0.0;
		float top = root + min((run - root) * 0.3, 7.0);
		// How many steps it's through and how far into the next one, until then.
		float last = floor(steps_in(place, pace, max(0.0, dry - (aged * 0.125 + grew - since))));
		float held = min(stepped, last + mix(0.15, 0.55, chance(place, 91.0)));
		float drops = floor(held);
		float grown = held - drops;
		bool there = drops > steps - 0.5;
		// Whether it hangs over the edge of the rock, so that what breaks off is up to gore.gd.
		bool free = MODEL_MATRIX[1].z < 0.0;
		float row = VERTEX.y;
		// Half as wide as it is here, how far out this side of it is, and how far down.
		float girth = 0.0;
		float out_to = 0.0;
		float ran = run;
		// Which way the dark line goes on past the end of a shape, how much of the winding is left, and how far
		// it has come away from the rock.
		float tail = 0.0;
		float straight = 1.0;
		float lifted = 1.0;
		if (row > 15.5) {
			// The last two drops that broke off. They take turns, so that one can still be on its way when the next
			// follows. A small one crawls on by fits and starts and dries up, a fat one falls.
			float other = row > 20.5 ? 1.0 : 0.0;
			row -= 16.0 + 5.0 * other;
			float n = drops - mod(drops + other, 2.0);
			if (there && n > steps - 0.5 && !free) {
				vec3 one = drop(place, pace, n - 1.0, half_wide, false);
				float freed = due(place, pace, n);
				float heavy = hang ? 1.0 : smoothstep(1.4, 4.2, one.x);
				float life = min(mix(1.3, 0.55, heavy), 0.95 * (due(place, pace, n + 2.0) - freed));
				float t = min(since - freed, life);
				float left = one.x * (1.0 - smoothstep(0.55, 1.0, t / life));
				// Past the lower edge nothing holds it any more.
				float over = hang ? 0.0 : max(0.0, t - max(0.0, thick - run - one.y) / 30.0);
				float heart = run + one.y + mix(26.0 * t - 2.6 * sin(10.0 * t), 40.0 * t + (hang ? 950.0 : 450.0) * t * t, heavy * heavy) + 600.0 * over * over;
				// It wobbles when its thread snaps, and that shrinks into it until it's all round. A few drag it along,
				// and stay hollow where it starts.
				float jelly = 0.3 * exp(-9.0 * t) * sin(38.0 * t);
				float plump = one.z * (1.0 + jelly);
				float snapped = chance(place, n + 240.0) < 0.3 ? 0.0 : 1.0 - exp(-8.0 * t);
				vec2 own = mix(flank(place, n - 1.0, x, 0.75, 1.3), vec2(x, 0.0), 0.6 * snapped);
				if (row < 0.5) {
					girth = mix(0.12, 0.3, snapped) * left * smoothstep(0.0, 0.06, t);
					ran = heart - mix(2.4 + 8.0 * t, 1.15 / plump, snapped) * left;
				} else {
					vec2 part = row < 1.5 ? mix(vec2(0.5, -1.1), vec2(0.88, -0.7), snapped)
						: mix(bowl(row - 2.0, x), row < 2.5 ? vec2(1.05, -0.1) : row < 3.5 ? vec2(0.85, 0.6) : vec2(0.32, 1.1), snapped);
					girth = part.x * left * plump;
					ran = heart + (part.y / plump + (row > 1.5 && row < 2.5 ? own.y : 0.0)) * left;
				}
				out_to = girth * own.x;
				straight = heavy;
			}
			tail = row < 0.5 ? -1.0 : row > 2.5 ? 1.0 : 0.0;
		} else {
			// On its way the tip swells while it's stuck and gets thin while it slips. In between it stops being the
			// drop it was, and turns into the next.
			float at_step = min(stepped, steps);
			float stop = floor(at_step + 0.5);
			float which = there ? drops : max(stop - 1.0, 0.0);
			vec3 next = drop(place, pace, which, half_wide, free);
			// It pulls out its neck before it breaks off. A string runs away faster and faster.
			float pull = 0.0;
			if (free && drops > steps - 1.5 && drops < last - 0.5) {
				pull = max(0.0, 1.0 - (due(place, pace, drops + 1.0) - since) / strung(place, pace, drops));
			} else if (!free && drops > steps - 1.5) {
				pull = smoothstep(mix(0.5, 0.85, chance(place, drops + 60.0)), 1.0, grown);
			}
			float ahead = run + next.y * pull * pull;
			float taut = pull;
			float slack = 0.0;
			float tip;
			if (there) {
				// What's left of the thread springs back, the harder the longer it was, and the tip fills up again.
				vec3 old = drop(place, pace, drops - 1.0, half_wide, free);
				float freed = due(place, pace, drops);
				float back = clamp((since - freed) / min(0.4, 0.8 * (due(place, pace, drops + 1.0) - freed)), 0.0, 1.0);
				slack = (1.0 - back) * (1.0 - back);
				ahead += slack * (old.y - 2.4 * old.x - 4.5 * min(old.y, 20.0) * back);
				taut = free ? max(pull, slack) : pull;
				tip = mix(0.6 * min(half_wide, next.x), next.x, smoothstep(0.1, 1.0, grown)) * mix(0.4, 1.0, smoothstep(0.0, 0.6, back));
			} else {
				float swollen = stop < steps - 0.5 ? max(next.x, 0.8 * half_wide) : next.x;
				tip = mix(half_wide, mix(0.6 * half_wide, swollen, 0.5 + 0.5 * cos(TAU * at_step)), smoothstep(0.0, 0.3, since));
			}
			// The trail fills up, and then more comes down it in a bead that gets there when the tip is at its fattest.
			// That drains it again.
			float way = clamp((grown - 0.3) / 0.7, 0.0, 1.0);
			float trail = mix(1.0, 0.6, grown > 0.3 ? way : 1.0 - smoothstep(0.0, 0.3, grown)) * half_wide;
			float bulges = sin(PI * way);
			float halfway = mix(top, run, 0.5);
			ahead = max(ahead, halfway);
			float neck = max(ahead - 2.4 * tip, halfway);
			// It waits at the edge until the rest of a string is back. There's nothing to see of it yet by then.
			float bead = mix(top, min(neck, run) - 0.7 * half_wide * pull, free && slack > 0.3 ? 1.0 : way);
			float above = max(top, bead - 1.7 * half_wide);
			float below = min(neck, bead + 1.2 * half_wide);
			// How long the string is from the edge of the rock to there. It stays in one piece for as long as it's long.
			float string = free ? max(0.0, neck - max(below, run)) : 0.0;
			float thread = mix(0.6 * half_wide, 0.8 * smoothstep(4.0, 14.0, string), taut);
			if (row > 11.5) {
				vec2 own = flank(place, which, x, 0.75, 1.3);
				if (row < 12.5) {
					// Its shoulder is round while it fills up, and hollow while it pulls out its neck.
					girth = mix(max(thread, 0.85 * tip), 0.5 * tip, taut);
					ran = max(ahead - 1.15 * tip, neck);
				} else {
					vec2 part = bowl(row - 13.0, x);
					girth = part.x * tip * next.z;
					ran = ahead + (part.y / next.z + (row < 13.5 ? own.y : 0.0)) * tip;
				}
				out_to = girth * own.x;
			} else if (row > 1.5 && row < 4.5 || row > 7.5 && row < 10.5) {
				// It's lumpy, always in the same places. The bead goes by them.
				float k = row - (row < 5.0 ? 2.0 : 8.0);
				float spot = top + (goal - top) * (k + 0.6 + 0.6 * chance(place, k + 230.0)) / 4.0;
				float lump = trail * flank(place, k + 30.0, x, 0.5, 1.45).x;
				girth = trail;
				if (row < 5.0) {
					out_to = mix(x * trail, lump, smoothstep(0.0, 8.0, above - spot));
					ran = min(spot, above);
				} else {
					out_to = mix(x * trail * (1.0 - 0.5 * pull), lump, smoothstep(0.0, 8.0, spot - below));
					out_to = mix(x * thread, out_to, smoothstep(0.0, 8.0, neck - spot));
					ran = clamp(spot, below, neck);
					// On a string they're beads.
					float hung = smoothstep(0.0, 6.0, string);
					out_to = mix(out_to, x * thread * mix(0.7, 2.4, chance(place, k + 260.0)), hung);
					ran = mix(ran, neck - string * (2.6 - k) / 3.0, hung);
				}
			} else {
				girth = row < 0.5 ? 2.2 * half_wide
					: row < 1.5 ? half_wide
					: row < 5.5 ? trail
					: row < 6.5 ? trail + 0.8 * half_wide * bulges
					: row < 7.5 ? trail * (1.0 - 0.5 * pull)
					: thread;
				ran = row < 0.5 ? root * 0.6 : row < 1.5 ? top : row < 5.5 ? above : row < 6.5 ? bead : row < 7.5 ? below : neck;
				out_to = girth * (row > 5.5 && row < 6.5 ? mix(x, flank(place, drops + 40.0, x, 0.7, 1.3).x, bulges) : x);
			}
			tail = row > 13.5 ? 1.0 : 0.0;
			lifted = row > 10.5 ? pull : 0.0;
		}
		// It winds its way down. A small drop keeps to that, a fat one goes straight on. Where there's nothing left
		// of it there's no dark line either.
		float wound = mix(ran, min(ran, run), straight);
		float across = (glint ? 0.45 * out_to : out_to + x * skin * smoothstep(0.0, 1.0, girth))
			+ wind(place, INSTANCE_CUSTOM.y, wound) * smoothstep(root, root + 14.0, wound) * mix(1.0, 0.45, spent);
		ran += skin * tail;
		if (glint) {
			// What's fat and fresh shines, on the side the light comes from.
			float shine = girth * smoothstep(1.8, 3.2, girth) * (1.0 - smoothstep(0.8, 2.4, grew + aged * 0.125));
			across += 0.2 * shine * right * VERTEX.x;
			ran += 0.42 * shine * UV.y - 0.3 * girth * down;
		}
		if (upright) {
			off = vec2(INSTANCE_CUSTOM.w + across, 0.0) + fall * ran;
			depth = hang ? 0.0 : face(min(ran, thick - ran), sheer);
		} else {
			// Down the face, beside the edge of the wall.
			float inset = INSTANCE_CUSTOM.w + across;
			off = -facing * inset + fall * ran;
			depth = face(min(inset, thick - ran), sheer);
		}
		depth = mix(depth, 2.5, lifted);
		gone = gone || run < 0.6;
	} else {
		gone = true;
	}
	at.xy = middle + mod(at.xy - middle + map * 0.5, map) - map * 0.5;
	at.x += twin * (at.x < middle.x ? map.x : -map.x);
	vec4 spot = vec4(vec3(at.x + off.x, -(at.y + off.y), depth + SKIN * (glint ? 2.0 : 1.0 - line)) / 32.0, 1.0);
	vec2 ends = sides[side + 3].xy;
	VERTEX = (VIEW_MATRIX * vec4(dot(sides[side], spot), dot(sides[side + 1], spot), dot(sides[side + 2], spot), 1.0)).xyz;
	POSITION = !gone && at.x > ends.x && at.x < ends.y ? PROJECTION_MATRIX * vec4(VERTEX, 1.0) : vec4(2.0, 2.0, 2.0, 1.0);
	// Red is the facet, green how light it is: 0 in shade, 1 shiny, and in between it's left to luck.
	float luck = hash(COLOR.r * 57.0 + place * 13.0) - 0.5;
	float light = COLOR.g + luck * (0.5 - abs(COLOR.g - 0.5));
	vec3 wet = glint ? gleam : light > 0.8 ? lit : light > 0.3 ? body : shade;
	// It dries.
	float dull = max(smoothstep(0.3, 1.5, grew + aged * 0.125), MODEL_MATRIX[1].x < hush ? hushed : 0.0);
	wet = mix(wet, dried, 0.9 * dull);
	tone = mix(wet, mix(edge_ink, dried, 0.8 * dull), line);
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? tone : mix(tone / 12.92, pow((tone + 0.055) / 1.055, vec3(2.4)), step(0.04045, tone));
}
