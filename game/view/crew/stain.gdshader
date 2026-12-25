shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, skip_vertex_transform;

// Blood on ledges, walls and ceilings, in one draw call. Each splash is a jagged strip along an
// edge, with a few drips that run down from it. Packed like the drops, into the instance transform:
// Origin: where it is. X: which way the surface faces, and how wide the splash is.
// Y: when it last grew, how far its drips had run by then and how far they will.
// Z: a dice roll, and how fat it is.
uniform float clock;
uniform float down = 1.0;
// When gravity last turned over: every drip starts again from there.
uniform float turned = -10.0;
uniform vec2 middle;
uniform vec2 map;
uniform float twin = 0.0;
// Past 1 is behind the fight, without moving on the screen.
uniform float share = 1.0;
uniform float edge = 1.2;
uniform vec3 lit = vec3(1.0, 0.40, 0.42);
uniform vec3 body = vec3(0.90, 0.02, 0.18);
uniform vec3 shade = vec3(0.62, 0.0, 0.22);
uniform vec3 edge_ink = vec3(0.24, 0.0, 0.20);
varying flat vec3 tone;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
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
	float skin = line * edge;
	if (upright > 0.5) {
		float hang = facing.y * down > 0.0 ? 1.0 : 0.0;
		// The splash straddles the edge. The part that runs always goes down.
		float up = mix(lip, belly * 0.6, hang) + skin;
		float low = mix(belly, lip, hang) + drip + skin;
		float along = VERTEX.x * (wide * 0.5 + skin * 1.6);
		float y = VERTEX.y < 0.5 ? -up : VERTEX.y < 1.5 ? 0.0 : low;
		off = vec2(along, 0.0) + fall * y;
	} else {
		float along = VERTEX.x * (wide * 0.5 + skin * 1.6) + max(0.0, VERTEX.x) * run * 0.8;
		float taper = mix(1.0, 0.45, max(0.0, VERTEX.x));
		float y = VERTEX.y < 0.5 ? lip * taper + skin : VERTEX.y < 1.5 ? 0.0 : -(belly * taper + skin);
		off = fall * along + facing * y;
	}
	at.xy = middle + mod(at.xy - middle + map * 0.5, map) - map * 0.5;
	at.x += twin * (at.x < middle.x ? map.x : -map.x);
	vec3 world = vec3(at.x + off.x, -(at.y + off.y), at.z - line * 0.9) / 32.0;
	world = mix(CAMERA_POSITION_WORLD, world, share);
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	POSITION = wide > 0.0 ? PROJECTION_MATRIX * vec4(VERTEX, 1.0) : vec4(2.0, 2.0, 2.0, 1.0);
	float cell = hash(COLOR.r * 57.0 + dice * 13.0);
	vec3 wet = COLOR.g > 0.5 ? mix(body, lit, step(0.62, cell)) : mix(body, shade, step(0.5, cell));
	tone = mix(wet, edge_ink, line);
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? tone : mix(tone / 12.92, pow((tone + 0.055) / 1.055, vec3(2.4)), step(0.04045, tone));
}
