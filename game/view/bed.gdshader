shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Where somebody can be brought back: a bar with round ends that fills from the left, on a square with UV from 0 to 1. COLOR is theirs.
// INSTANCE_CUSTOM.x is how full it is, y how lit because somebody stands there, and z breathes.

// How many times its size the square is, and how thick the bar is for its length.
uniform float room = 1.1;
uniform float thin = 0.26;
// Dark round the edge, so that it stands out from bright rock as well.
uniform vec3 edge = vec3(0.03, 0.02, 0.09);

varying flat vec4 state;

void vertex() {
	state = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 at = (UV * 2.0 - 1.0) * room;
	// How far outside of the bar this is. Inside it's less than nothing.
	float out_of = length(vec2(max(abs(at.x) - (1.0 - thin), 0.0), at.y)) - thin;
	float along = 0.5 + 0.5 * at.x;
	float soft = max(fwidth(out_of), 0.001);
	float whole = 1.0 - smoothstep(-soft, 0.0, out_of);
	float inner = 1.0 - smoothstep(-soft, 0.0, out_of + 0.05);
	float line = inner * smoothstep(-soft, 0.0, out_of + 0.12);
	float full = inner * (1.0 - smoothstep(state.x - 0.02, state.x + 0.001, along)) * step(0.001, state.x);
	float front = inner * smoothstep(0.07, 0.0, abs(along - state.x)) * state.y;
	float ink = max(full, line * mix(0.65 + 0.35 * state.z, 1.0, state.y));
	// What's full is light, and not a puddle of whoever is red.
	ALBEDO = mix(edge, mix(COLOR.rgb, vec3(1.0), max(0.85 * front, full * mix(0.4, 0.7, state.y))), max(ink, front));
	ALPHA = COLOR.a * whole * max(max(ink, front), 0.85);
}
