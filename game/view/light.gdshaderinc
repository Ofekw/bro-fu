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
	float gone = smoothstep(260.0, 900.0, depth) * look_air_far.a;
	gain *= 1.0 - gone;
	lift = mix(lift, look_air_far.rgb, gone);
}

void look_light(vec3 normal, float depth, out vec3 gain, out vec3 lift) {
	look_shade(look_facing(normal), depth, gain, lift);
}
