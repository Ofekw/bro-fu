shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled;

// One layer of the light in somebody's hand, or the way of a slash. Only its far side is drawn, so whatever is inside
// it stays in front. VERTEX is the middle of the beam, CUSTOM0 the way to its skin and how thick it is.
uniform vec4 ink : source_color = vec4(1.0);
// How much weaker it gets towards its edge: 0 for a solid beam, 2 for a glow that fades out.
uniform float fades = 0.0;
// How wide this layer is, for a thin beam (x) and a thick one (y and z), and how much wider it always is and when it's small.
uniform vec3 wide = vec3(1.0, 1.0, 0.0);
uniform vec2 more = vec2(0.0);
// Small, a sword is drawn fatter, the same as whoever holds it. It starts below "large" pixels to a unit on a screen that's
// 720 high.
uniform float small = 50.0;
uniform float large = 110.0;
// The share of the way to the eye it's drawn nearer by, for a moment in which nothing may hide it. It stays where it is in
// the picture.
uniform float fore = 0.0;
// How far in front of the fight it's drawn, wherever whoever it belongs to stands, or less than nothing for right where it is. It
// stays where it is in the picture as well. Two pieces of it can be left out of that, each from where to where along it, so a blade
// can start in front of somebody and go on behind them.
uniform float level = -1.0;
uniform vec4 fronts = vec4(0.0);
// How bright it is while it can't cut. If that's less than usual, it's solid instead of light.
uniform float lit = 1.0;
// Solid gold has its own colours and needs no ink, and it only gets darker. And how much of it turns white for a moment.
uniform float painted = 0.0;
uniform float blank = 0.0;

varying float along;
varying float hung;

void vertex() {
	along = VERTEX.x;
	vec4 middle = PROJECTION_MATRIX * vec4(0.0, 0.0, MODELVIEW_MATRIX[3].z, 1.0);
	float unit = length(MODELVIEW_MATRIX[1].xyz) * abs(PROJECTION_MATRIX[1][1]) / middle.w * 360.0;
	float thick = max(CUSTOM0.w * wide.x, CUSTOM0.w * wide.y + wide.z);
	VERTEX += CUSTOM0.xyz * (thick + more.x + more.y * (1.0 - smoothstep(small, large, unit)));
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 front = PROJECTION_MATRIX * vec4(seen.xy, seen.z * (1.0 - fore), 1.0);
	POSITION = PROJECTION_MATRIX * seen;
	POSITION.z = front.z / front.w * POSITION.w;
	// The eye always looks straight at the fight, so that's the same distance for it.
	vec4 back = PROJECTION_MATRIX * vec4(seen.xy, seen.z - (MODEL_MATRIX * vec4(VERTEX, 1.0)).z + level, 1.0);
	hung = back.z / back.w * 0.5 + 0.5;
}

void fragment() {
	// Red is how much ink there is in it, from white to all of it, and green how bright it is.
	ALBEDO = mix(mix(vec3(1.0), ink.rgb, COLOR.r) * COLOR.g, mix(COLOR.rgb, vec3(1.0), blank), painted) * lit;
	ALPHA = COLOR.a * (lit < 1.0 ? ceil(lit) : ink.a * pow(abs(dot(normalize(NORMAL), VIEW)), fades));
	bool here = level < 0.0 || along > fronts.x && along < fronts.y || along > fronts.z && along < fronts.w;
	DEPTH = here ? FRAGCOORD.z : hung;
}
