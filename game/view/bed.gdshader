shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Where somebody can be brought back, on a square with UV from 0 to 1: a bar with round ends that fills from the left, or with y at 1 a
// ring that closes. COLOR is theirs. INSTANCE_CUSTOM.x is how full it is, z how lit because somebody stands there, and w breathes.

// How many times its size the square is, how thick the bar is for its length, and how much of the ring is inside it.
uniform float room = 1.1;
uniform float thin = 0.26;
uniform float bore = 0.6;
// Dark round the edge, so that it stands out from bright rock as well.
uniform vec3 edge = vec3(0.03, 0.02, 0.09);

varying flat vec4 state;

void vertex() {
	state = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 at = (UV * 2.0 - 1.0) * vec2(1.0, -1.0) * room;
	bool ring = state.y > 0.5;
	float far = length(at);
	// How far outside of its shape this is, and how far along it. Inside it's less than nothing.
	float out_of = ring ? abs(far - 0.5 * (1.0 + bore)) - 0.5 * (1.0 - bore) : length(vec2(max(abs(at.x) - (1.0 - thin), 0.0), at.y)) - thin;
	float along = ring ? fract(atan(at.x, at.y) / TAU + 1.0) : 0.5 + 0.5 * at.x;
	float soft = max(fwidth(out_of), 0.001);
	float whole = 1.0 - smoothstep(-soft, 0.0, out_of);
	float inner = 1.0 - smoothstep(-soft, 0.0, out_of + 0.05);
	float line = inner * smoothstep(-soft, 0.0, out_of + (ring ? 0.085 : 0.12));
	float full = inner * (1.0 - smoothstep(state.x - 0.02, state.x + 0.001, along)) * step(0.001, state.x);
	float front = inner * smoothstep(0.07, 0.0, abs(along - state.x)) * state.z;
	float ink = max(full, line * mix(0.65 + 0.35 * state.w, 1.0, state.z));
	// On the ground an empty ring must not look like a hole, so there's a little of their colour in it.
	float within = ring ? (1.0 - smoothstep(bore - soft, bore, far)) * mix(0.16, 0.3, state.z) : 0.0;
	// What's full is light, and not a puddle of whoever is red.
	ALBEDO = within > whole ? COLOR.rgb : mix(edge, mix(COLOR.rgb, vec3(1.0), max(0.85 * front, full * mix(0.4, 0.7, state.z))), max(ink, front));
	ALPHA = COLOR.a * max(whole * max(max(ink, front), 0.8), within);
}
