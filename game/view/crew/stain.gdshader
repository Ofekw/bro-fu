shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, skip_vertex_transform;

// Blood on ledges, walls and ceilings, in one draw call. Each splash is a jagged strip folded over
// the edge of the rock, with a few drips that run down its front. It moves with the rock when the
// map turns. Packed like the drops, into the instance transform:
// Origin: where it is, and 1 if what it's on is cut straight down instead of sloping back.
// X: which way the surface faces, and how wide the splash is.
// Y: when it last grew, how far its drips had run by then and how far they will.
// Z: a dice roll, how fat it is, and which side of the map it's on, 0 or 1.
uniform float clock;
uniform float down = 1.0;
// When gravity last turned over: every drip starts again from there.
uniform float turned = -10.0;
uniform vec2 middle;
uniform vec2 map;
uniform float twin = 0.0;
// Where the rock of each side of the map stands, and from where to where across the map it shows.
uniform mat4 first = mat4(1.0);
uniform mat4 second = mat4(1.0);
uniform vec4 shown = vec4(-1000000.0, 1000000.0, 1.0, 0.0);
uniform float edge = 1.2;
uniform vec3 lit = vec3(1.0, 0.40, 0.42);
uniform vec3 body = vec3(0.90, 0.02, 0.18);
uniform vec3 shade = vec3(0.62, 0.0, 0.22);
uniform vec3 edge_ink = vec3(0.24, 0.0, 0.20);
varying flat vec3 tone;

// In pixels. terrain.gd makes tops and walls lean out by up to a sixth as they go back, the slope in
// from the edge at least nine tenths as deep as it's wide, and the front 11.5 behind the edge. Blood
// has to stay just in front of all of them.
const float LEAN = 6.0;
const float SLOPE = 0.85;
const float FRONT = -10.6;
const float SKIN = 0.9;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// How far in front of the edge a spot this far down the face of the rock is.
float face(float inset, bool sheer) {
	return sheer ? 0.7 : max(FRONT, -SLOPE * max(inset, 0.0));
}

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	vec2 facing = MODEL_MATRIX[0].xy;
	float wide = MODEL_MATRIX[0].z;
	float since = clock - max(MODEL_MATRIX[1].x, turned);
	float before = MODEL_MATRIX[1].x > turned ? MODEL_MATRIX[1].y : 0.0;
	float run = mix(before, MODEL_MATRIX[1].z, 1.0 - exp(-since * 1.5));
	float dice = MODEL_MATRIX[2].x;
	float fat = MODEL_MATRIX[2].y;
	float line = UV.x;
	// VERTEX.x runs from -1 to 1 along the edge. VERTEX.y is 0 on the lip, 1 on the waterline and 2 at
	// the bottom of the drips.
	float column = UV.y;
	float roll = hash(column * 7.3 + dice * 91.7);
	float body_wide = 1.0 - VERTEX.x * VERTEX.x;
	float lip = (0.5 + 0.9 * roll) * fat * sqrt(body_wide) * 0.55;
	float belly = (0.55 + 0.75 * roll) * fat * sqrt(body_wide);
	float drip = run * pow(hash(column * 3.1 + dice * 37.3), 5.0) * smoothstep(0.0, 0.5, body_wide);
	float upright = abs(facing.y);
	vec2 fall = vec2(0.0, down);
	vec2 tangent = vec2(-facing.y, facing.x);
	vec2 off;
	float depth;
	bool sheer = at.z > 0.5;
	float skin = line * edge;
	if (upright > 0.5) {
		float hang = facing.y * down > 0.0 ? 1.0 : 0.0;
		// The splash straddles the edge. The part that runs always goes down.
		float up = mix(lip, belly * 0.6, hang) + skin;
		float low = mix(belly, lip, hang) + drip + skin;
		float along = VERTEX.x * (wide * 0.5 + skin * 1.6);
		float y = VERTEX.y < 0.5 ? -up : VERTEX.y < 1.5 ? 0.0 : low;
		off = vec2(along, 0.0) + fall * y;
		// On a floor it lies back from the edge and runs down the face. From a ceiling it hangs.
		float above = hang > 0.5 ? face(up, sheer) : -LEAN * lip;
		depth = VERTEX.y < 0.5 ? above : VERTEX.y < 1.5 || hang > 0.5 ? 0.0 : face(low, sheer);
	} else {
		float along = VERTEX.x * (wide * 0.5 + skin * 1.6) + max(0.0, VERTEX.x) * run * 0.8;
		float taper = mix(1.0, 0.45, max(0.0, VERTEX.x));
		float y = VERTEX.y < 0.5 ? lip * taper + skin : VERTEX.y < 1.5 ? 0.0 : -(belly * taper + skin);
		off = fall * along + facing * y;
		depth = VERTEX.y < 0.5 ? -LEAN * lip * taper : VERTEX.y < 1.5 ? 0.0 : face(-y, sheer);
	}
	at.xy = middle + mod(at.xy - middle + map * 0.5, map) - map * 0.5;
	at.x += twin * (at.x < middle.x ? map.x : -map.x);
	vec4 spot = vec4(vec3(at.x + off.x, -(at.y + off.y), depth + SKIN * (1.0 - line)) / 32.0, 1.0);
	bool near = MODEL_MATRIX[2].z < 0.5;
	vec2 ends = near ? shown.xy : shown.zw;
	VERTEX = (VIEW_MATRIX * (near ? first : second) * spot).xyz;
	POSITION = wide > 0.0 && at.x > ends.x && at.x < ends.y ? PROJECTION_MATRIX * vec4(VERTEX, 1.0) : vec4(2.0, 2.0, 2.0, 1.0);
	float cell = hash(COLOR.r * 57.0 + dice * 13.0);
	vec3 wet = COLOR.g > 0.5 ? mix(body, lit, step(0.62, cell)) : mix(body, shade, step(0.5, cell));
	tone = mix(wet, edge_ink, line);
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? tone : mix(tone / 12.92, pow((tone + 0.055) / 1.055, vec3(2.4)), step(0.04045, tone));
}
