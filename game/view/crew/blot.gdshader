shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, skip_vertex_transform;

// Blood on the ground of the canyon once that lies on its back, in one draw call. Each one is as flat as paint, a little darker
// round the edge, with a gleam like the river's for as long as it's wet, and three drops that got a little further. It's dark and
// has drawn in before the next blow falls, and after a few seconds it has soaked in. Packed like the drops, into the instance
// transform, in pixels:
// Origin: where its middle shows, and how near.
// X and Y: its two axes on the ground, the way they show.
// Z: when it landed or last grew, how large it was before that against now, and a number of its own.
// VERTEX is which corner it is, how far out, and 1 for its edge. UV is what it's part of (0 the middle, 2 the edge, 3 the gleam,
// 4 to 6 the drops).
uniform float clock;
// Whatever came down before this has had its moment, because somebody else has been hit since. How far that has dried it.
uniform float hush = -10.0;
uniform float hushed = 0.0;
uniform vec2 middle;
uniform vec2 map;
uniform float twin = 0.0;
uniform float edge = 1.6;
// Down to 0 as the ground starts to move.
uniform float left = 1.0;
uniform vec3 body = vec3(0.86, 0.03, 0.16);
uniform vec3 shade = vec3(0.62, 0.0, 0.17);
uniform vec3 dried = vec3(0.50, 0.04, 0.17);
uniform vec3 gleam = vec3(1.0, 0.72, 0.64);
varying flat vec3 tone;

const float CORNERS = 12.0;
// When it starts to soak in, in seconds, and for how long it does. The same as in gore.gd.
const float SOAKS = 5.5;
const float SOAKING = 1.5;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 along = MODEL_MATRIX[0].xyz;
	vec3 across = MODEL_MATRIX[1].xyz;
	vec3 own = MODEL_MATRIX[2].xyz;
	float grew = clock - own.x;
	float dice = own.z * 97.0;
	float dull = max(smoothstep(0.12, 0.9, grew), own.x < hush ? hushed : 0.0);
	float size = mix(own.y, 1.0, 1.0 - exp(-max(grew, 0.0) * 16.0)) * left * (1.0 - smoothstep(SOAKS, SOAKS + SOAKING, grew)) * (1.0 - 0.18 * dull);
	bool gone = grew < 0.0 || size < 0.04 || dot(along, along) <= 0.0;
	float kind = UV.x;
	float line = VERTEX.z;
	vec2 p;
	float depth = 0.6;
	if (kind > 3.5) {
		// They were faster, so they came down ahead of it.
		float own_dice = dice + kind * 31.0;
		float angle = TAU * VERTEX.x / 5.0 + own_dice;
		vec2 to = vec2(1.25 + 0.75 * hash(own_dice), 0.95 * (hash(own_dice + 5.0) - 0.5)) * (kind > 5.5 ? vec2(-0.75, 1.3) : vec2(1.0));
		p = to + VERTEX.y * mix(0.10, 0.24, hash(own_dice + 9.0)) * vec2(1.25 * cos(angle), sin(angle));
	} else {
		float corner = mod(VERTEX.x, CORNERS);
		float angle = TAU * (corner + 0.4 * (hash(dice + corner * 3.0) - 0.5)) / CORNERS;
		float out_to = 0.98 + 0.10 * sin(2.0 * angle + dice) + 0.09 * sin(3.0 * angle + dice * 1.7) + 0.10 * (hash(dice + corner * 7.0) - 0.5);
		p = VERTEX.y * out_to * vec2(cos(angle), sin(angle));
		// The faster it came the longer it is, and that draws its front out to a point.
		float drawn = smoothstep(1.3, 2.6, length(along.xy) / max(length(across.xy), 0.01));
		p.y *= 1.0 - 0.8 * drawn * smoothstep(-0.6, 1.0, p.x);
		p.x *= 1.0 - 0.3 * drawn * dull;
		if (kind > 2.5) {
			p = vec2(0.0);
			depth = 1.8;
		}
	}
	vec3 off = (along * p.x + across * p.y) * size;
	if (kind > 2.5 && kind < 3.5) {
		float wide = 0.5 * (length(along.xy) + length(across.xy)) * size;
		float shine = smoothstep(6.0, 10.0, wide) * (1.0 - smoothstep(0.4, 1.2, grew)) * (own.x < hush ? 1.0 - hushed : 1.0);
		off = vec3(vec2(0.22, -0.34) * wide + vec2(0.36 * wide, 1.1) * VERTEX.xy, 0.0) * shine;
	}
	off.xy += normalize(off.xy + 0.0001) * edge * 1.4 * line;
	at.xy = middle + mod(at.xy - middle + map * 0.5, map) - map * 0.5;
	at.x += twin * (at.x < middle.x ? map.x : -map.x);
	VERTEX = (VIEW_MATRIX * vec4(vec3(at.x + off.x, -(at.y + off.y), at.z + off.z + depth * (1.0 - line)) / 32.0, 1.0)).xyz;
	POSITION = gone ? vec4(2.0, 2.0, 2.0, 1.0) : PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	vec3 wet = kind > 2.5 && kind < 3.5 ? gleam : mix(body, shade, line);
	tone = mix(wet, dried, 0.9 * dull);
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? tone : mix(tone / 12.92, pow((tone + 0.055) / 1.055, vec3(2.4)), step(0.04045, tone));
}
