// The light everything solid in the 3D view shares, so one mood change reaches it all.
// look.gd sets these from the mood of the map.
//
// A surface colour ends up as colour * gain + lift. Both come from the way a face points
// and how far away it is, so a flat-shaded mesh can work them out per corner.

global uniform vec3 look_key; // towards the light
global uniform vec3 look_plain; // what the light does to a plain colour in full light
global uniform vec3 look_mid_gain; // a face turned partly away
global uniform vec3 look_mid_lift;
global uniform vec4 look_deep; // a face turned right away; a keeps some of its own colour
global uniform vec4 look_air_warm; // the haze over lit faces; a is how thick it gets
global uniform vec4 look_air_cool; // the haze over shaded faces
global uniform vec4 look_air_far; // what everything fades to at the horizon
global uniform vec4 look_mist; // what lies over the valley floor; a is how thick it is
global uniform vec4 look_dusk; // what's left of every colour that isn't light, right beside two bros who charge up or fire
global uniform mat4 look_lines; // the lines between them, wherever they show: both ends of each, on the plane of the fight
global uniform vec4 look_dark; // how dark it has got round each of those, from 0 to 1

// It's never black in the canyon, not even there.
const vec3 LOOK_DARKEST = vec3(0.03, 0.0, 0.08);
// How far from the line it starts to get lighter again, where it has, and how dark it still is from there on.
const vec3 LOOK_GLOOM = vec3(3.0, 13.0, 0.25);

// 0 for a face in full shade and 1 for one in full light.
float look_facing(vec3 normal) {
	return smoothstep(0.2, 0.78, dot(normal, look_key) * 0.5 + 0.5);
}

void look_shade(float facing, float depth, out vec3 gain, out vec3 lift) {
	float low = clamp(facing * 2.0, 0.0, 1.0);
	float high = clamp(facing * 2.0 - 1.0, 0.0, 1.0);
	gain = mix(mix(vec3(look_deep.a), look_mid_gain, low), vec3(1.0), high);
	lift = mix(mix(look_deep.rgb, look_mid_lift, low), vec3(0.0), high);
	// Nothing at the depth of the fight is hazed. What stands behind it is at once.
	float near = smoothstep(5.0, 11.0, depth);
	float thick = near * (0.45 + 0.55 * (1.0 - exp(-depth / 150.0)));
	vec4 air = mix(look_air_cool, look_air_warm, facing);
	float amount = thick * air.a;
	gain *= 1.0 - amount;
	lift = mix(lift, air.rgb, amount);
}

void look_light(vec3 normal, float depth, out vec3 gain, out vec3 lift) {
	look_shade(look_facing(normal), depth, gain, lift);
}

float look_beside(vec2 point, vec4 line, float dark) {
	if (dark <= 0.0) {
		return 0.0;
	}
	vec2 way = line.zw - line.xy;
	float apart = distance(point, line.xy + way * clamp(dot(point - line.xy, way) / max(dot(way, way), 0.001), 0.0, 1.0));
	return dark * mix(1.0, LOOK_GLOOM.z, smoothstep(LOOK_GLOOM.x, LOOK_GLOOM.y, apart));
}

// How dark it is at a place, from 0 to 1. That goes by where it shows, so a mesa behind a beam is as dark as the rock
// right beside it.
float look_gloom(vec3 place, vec3 eye) {
	if (dot(look_dark, vec4(1.0)) <= 0.0) {
		return 0.0;
	}
	vec2 point = eye.xy + (place.xy - eye.xy) * eye.z / max(eye.z - place.z, 0.001);
	return max(max(look_beside(point, look_lines[0], look_dark.x), look_beside(point, look_lines[1], look_dark.y)),
			max(look_beside(point, look_lines[2], look_dark.z), look_beside(point, look_lines[3], look_dark.w)));
}

// How much of a colour is left where it's that dark.
vec3 look_left(float gloom) {
	return mix(vec3(1.0), look_dusk.rgb, gloom);
}

vec3 look_dim(vec3 lit, float gloom) {
	return lit * look_left(gloom) + LOOK_DARKEST * gloom;
}
