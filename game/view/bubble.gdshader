shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A shell of light round somebody, on a square with UV from 0 to 1. COLOR is its owner's. INSTANCE_CUSTOM.x is 0 while it's whole and
// how far it's gone once it has been hit, up to 1. y is how far the light on it has gone round, and z where it was hit, as an angle.

// How many times the size of the shell the square is.
uniform float room = 1.1;
// Dark round the edge, so that it stands out from a bright sky as well.
uniform vec3 edge = vec3(0.03, 0.02, 0.09);

varying flat vec4 state;

float chance(float n) {
	return fract(sin(n * 91.3458) * 47453.5453);
}

void vertex() {
	state = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 at = (UV * 2.0 - 1.0) * vec2(1.0, -1.0) * room;
	float far = length(at);
	float soft = max(fwidth(far), 0.001);
	float inside = 1.0 - smoothstep(0.94 - soft, 0.94, far);
	float dark = (1.0 - smoothstep(1.0 - soft, 1.0, far)) * (1.0 - inside);
	float line = smoothstep(0.81 - soft, 0.81, far) * inside;
	// Clear in the middle, where somebody stands, and denser towards the edge, as a ball of glass is.
	float body = 0.12 + 0.36 * pow(min(far, 1.0), 4.0);
	if (state.x <= 0.0) {
		float angle = atan(at.y, at.x);
		// The window it mirrors, at the upper left, and a small one across from it.
		float shine = smoothstep(0.13, 0.05, abs(far - 0.64)) * smoothstep(0.62, 0.42, abs(angle - 2.25));
		shine = max(shine, smoothstep(0.08, 0.03, abs(far - 0.66)) * smoothstep(0.24, 0.12, abs(angle + 0.75)));
		// Its edge is hottest in the middle, and a light runs round it.
		float core = smoothstep(0.05, 0.01, abs(far - 0.875));
		float run = pow(0.5 + 0.5 * cos(angle + state.y), 6.0) * line;
		ALBEDO = mix(mix(COLOR.rgb, vec3(1.0), max(max(run * 0.9, core * 0.55), shine)), edge, dark);
		ALPHA = COLOR.a * max(max(inside * body, line * 0.95), max(shine * 0.9, dark * 0.8));
	} else {
		// It cracks from where it was hit. That's what shows for as long as everything stands still. Then the pieces fly.
		vec2 off = at - 0.88 * vec2(cos(state.z), sin(state.z));
		float away = length(off);
		float turned = atan(off.y, off.x) / TAU * 13.0 + 0.22 * sin(away * 11.0 + state.y);
		float ray = floor(turned + 0.5);
		float beside = abs(turned - ray + 0.5 * (chance(ray + state.y) - 0.5)) * TAU / 13.0 * away;
		float crack = smoothstep(0.055, 0.02, beside + 0.012 * away);
		float across = abs(fract(away * 2.3 + 0.45 * chance(floor(turned) + 3.0)) - 0.5) / 2.3;
		crack = max(crack, smoothstep(0.045, 0.015, across) * smoothstep(0.25, 0.4, away));
		float flash = smoothstep(0.75, 0.1, away);
		float lasts = 1.0 - smoothstep(0.02, 0.2, state.x);
		ALBEDO = mix(mix(COLOR.rgb, vec3(1.0), max(crack, flash)), edge, dark * (1.0 - flash));
		ALPHA = COLOR.a * lasts * max(max(inside * max(body, crack), line * 0.95), max(flash * inside, dark * 0.8));
	}
}
