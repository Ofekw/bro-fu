shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, skip_vertex_transform;

// Blood on ledges, walls and ceilings, in one draw call. Each stain is a strip folded over the edge of
// the rock, and a few of them send a run down its front. Side by side they make one pool. It moves
// with the rock when the map turns. Packed like the drops, into the instance transform:
// Origin: where it is, and 1 if what it's on is cut straight down instead of sloping back, plus twice
// how much longer it has been drying than its run has been running, in eighths of a second.
// X: which way the surface faces, and how wide the stain is.
// Y: when it last grew, which can still be to come, how far its run had got by then and how far it will.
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
	float before = MODEL_MATRIX[1].x > turned ? MODEL_MATRIX[1].y : 0.0;
	float place = MODEL_MATRIX[2].x;
	// Blood gathers at the tip of a run until that's heavy enough to slip on. So it goes in steps, a few to
	// each run, and they all have a pace of their own. _ran() in gore.gd does the same sum.
	float beats = 2.0 + floor(fract(place * 0.071) * 3.0);
	float spent = 1.0 - exp(-since * mix(0.7, 2.4, fract(place * 0.137)));
	float beat = TAU * beats * spent;
	float run = mix(before, MODEL_MATRIX[1].z, spent - sin(beat) / (TAU * beats));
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
		// The run. VERTEX.x is -1, 0 or 1 across it, and VERTEX.y counts from its root to its tip.
		if (hang) {
			// It was on a floor before gravity turned over, or it would be short already.
			run = min(run, 8.0);
		}
		float half_wide = INSTANCE_CUSTOM.y * sqrt(fat / max(full, 0.01)) * smoothstep(0.0, 6.0, run);
		// On a floor it comes out of the lower edge of what hangs over, thins out and ends in a fat drop.
		float root = upright && !hang ? min(low, run * 0.5) : 0.0;
		float top = root + min((run - root) * 0.3, 7.0);
		// The drop swells while it's stuck and gets thin while it slips. More comes down behind it, in a bead
		// that gets there when it's at its fattest.
		float gathers = cos(beat) * smoothstep(0.0, 0.3, since);
		float tip = half_wide * (1.0 + 0.4 * gathers);
		float neck = max(run - 2.4 * tip, mix(top, run, 0.5));
		float way = clamp(fract(beats * spent) * 1.4 - 0.4, 0.0, 1.0);
		float bead = mix(top, neck, way);
		float trail = mix(1.0, 0.6, way) * half_wide;
		float row = VERTEX.y;
		vec2 shape = row < 0.5 ? vec2((2.2 + 0.5 * gathers) * half_wide, root * 0.6)
			: row < 1.5 ? vec2(half_wide, top)
			: row < 2.5 ? vec2(trail, max(top, bead - 2.4 * half_wide))
			: row < 3.5 ? vec2(trail + 0.65 * half_wide * sin(PI * way), bead)
			: row < 4.5 ? vec2(trail, min(neck, bead + 1.1 * half_wide))
			: row < 5.5 ? vec2(0.6 * half_wide, neck)
			: row < 6.5 ? vec2(1.15 * tip, run)
			: row < 7.5 ? vec2(0.75 * tip, run + 0.8 * tip)
			: vec2(0.0, run + 1.15 * tip);
		float across = VERTEX.x * (shape.x + (row < 7.5 ? skin : 0.0));
		// It winds its way down, always the same way.
		across += 1.7 * sin(shape.y * 0.17 + place * 1.7) * smoothstep(root, root + 14.0, shape.y);
		float ran = shape.y + (row > 6.5 ? skin : 0.0);
		if (upright) {
			off = vec2(INSTANCE_CUSTOM.w + across, 0.0) + fall * ran;
			depth = hang ? 0.0 : face(min(ran, thick - ran), sheer);
		} else {
			// Down the face, beside the edge of the wall.
			float inset = INSTANCE_CUSTOM.w + across;
			off = -facing * inset + fall * ran;
			depth = face(min(inset, thick - ran), sheer);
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
