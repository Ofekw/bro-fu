shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A shell of light round somebody, on a square with UV from 0 to 1. COLOR is its owner's. INSTANCE_CUSTOM.x is 0 while it's whole and
// how far it's gone once it has been hit, up to 1. y is how far the light on it has gone round, and z where it was hit, as an angle.

// How many times the size of the shell the square is.
uniform float room = 1.6;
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
	float inside = 1.0 - smoothstep(0.89 - soft, 0.89, far);
	float dark = (1.0 - smoothstep(1.0 - soft, 1.0, far)) * (1.0 - inside);
	float line = smoothstep(0.77 - soft, 0.77, far) * inside;
	// Clear in the middle, where somebody stands, and denser towards the edge, as a ball of glass is.
	float body = 0.12 + 0.36 * pow(min(far, 1.0), 4.0);
	if (state.x <= 0.0) {
		float angle = atan(at.y, at.x);
		// The window it mirrors, at the upper left, and a small one across from it.
		float shine = smoothstep(0.09, 0.03, abs(far - 0.67)) * smoothstep(0.55, 0.38, abs(angle - 2.45));
		shine = max(shine, smoothstep(0.06, 0.02, abs(far - 0.68)) * smoothstep(0.22, 0.12, abs(angle + 0.6)));
		// Its edge is hottest in the middle, and a light runs round it.
		float core = smoothstep(0.05, 0.01, abs(far - 0.845));
		float run = pow(0.5 + 0.5 * cos(angle + state.y), 6.0) * line;
		ALBEDO = mix(mix(COLOR.rgb, vec3(1.0), max(max(run * 0.9, core * 0.55), shine)), edge, dark);
		ALPHA = COLOR.a * max(max(inside * body, line * 0.95), max(shine * 0.9, dark * 0.9));
	} else {
		// It cracks from where it was hit. That's what shows for as long as everything stands still. Then it tears open from there.
		vec2 from = vec2(cos(state.z), sin(state.z));
		vec2 off = at - 0.88 * from;
		float away = length(off);
		float turned = atan(off.y, off.x) / TAU * 13.0 + 0.22 * sin(away * 11.0 + state.y);
		float ray = floor(turned + 0.5);
		float beside = abs(turned - ray + 0.5 * (chance(ray + state.y) - 0.5)) * TAU / 13.0 * away;
		float crack = smoothstep(0.055, 0.02, beside + 0.012 * away);
		float across = abs(fract(away * 2.3 + 0.45 * chance(floor(turned) + 3.0)) - 0.5) / 2.3;
		crack = max(crack, smoothstep(0.045, 0.015, across) * smoothstep(0.25, 0.4, away));
		float flash = smoothstep(0.75, 0.1, away);
		// The tear runs right across it, and behind that nothing is left. What's still there is white hot, but whoever is inside shows.
		float torn = 2.5 * smoothstep(0.0, 0.3, state.x);
		float lasts = smoothstep(torn - 0.5, torn, away + 0.001);
		float shell = 1.0 - smoothstep(0.98 - soft, 0.98, far);
		float blaze = smoothstep(0.004, 0.02, state.x) * lasts * shell * mix(0.35, 1.0, smoothstep(0.35, 0.85, far));
		// The blow goes out the other side as a wave.
		float gone = min(1.0, state.x / 0.5);
		float late = 1.0 - pow(1.0 - gone, 2.5);
		vec2 wave = at + 0.24 * late * from;
		float wide = 0.13 * (1.0 - gone) * smoothstep(-0.75, 0.6, -dot(wave / max(length(wave), 0.001), from));
		float ring = smoothstep(0.004, 0.02, state.x) * smoothstep(wide + soft, wide, abs(length(wave) - mix(0.9, 1.3, late))) * step(0.001, wide);
		ALBEDO = mix(mix(COLOR.rgb, vec3(1.0), max(max(crack, flash), max(blaze, ring * 0.6))), edge, dark * (1.0 - max(max(flash, blaze), ring)));
		ALPHA = COLOR.a * max(max(blaze * 0.9, ring * 0.95), lasts * max(max(inside * max(body, crack), line * 0.95), max(flash * inside, dark * 0.8)));
	}
}
