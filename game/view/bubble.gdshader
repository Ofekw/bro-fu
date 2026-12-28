shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A bubble of light round somebody, on a square with UV from 0 to 1. COLOR is its owner's. INSTANCE_CUSTOM.x is how far it has
// burst, from 0 to 1, and y how far its lights have gone round.

// How many times the size of the bubble the square is, because it flies apart.
uniform float room = 2.0;
// Dark round the edge, so that it stands out from a bright sky as well.
uniform vec3 edge = vec3(0.03, 0.02, 0.09);

varying flat vec4 state;

void vertex() {
	state = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 at = (UV * 2.0 - 1.0) * vec2(1.0, -1.0) * room;
	float far = length(at);
	float soft = max(fwidth(far), 0.001);
	float angle = atan(at.y, at.x);
	vec3 light = mix(COLOR.rgb, vec3(1.0), 0.75);
	if (state.x <= 0.0) {
		float inside = 1.0 - smoothstep(0.94 - soft, 0.94, far);
		float dark = (1.0 - smoothstep(1.0 - soft, 1.0, far)) * (1.0 - inside);
		// It's clear in the middle, where somebody stands, and gets denser towards the edge, as a ball of glass does.
		float body = 0.10 + 0.38 * pow(min(far, 1.0), 5.0);
		float line = smoothstep(0.83 - soft, 0.83, far) * inside;
		// The window it mirrors, at the upper left, and a smaller one across from it.
		float shine = smoothstep(0.10, 0.03, abs(far - 0.70)) * smoothstep(0.55, 0.35, abs(angle - 2.25));
		shine = max(shine, 0.7 * smoothstep(0.07, 0.02, abs(far - 0.72)) * smoothstep(0.26, 0.12, abs(angle + 0.8)));
		// A light runs round the edge.
		float run = pow(0.5 + 0.5 * cos(angle + state.y), 5.0) * line;
		ALBEDO = mix(mix(COLOR.rgb, light, max(run, shine)), edge, dark);
		ALPHA = COLOR.a * max(max(inside * body, line * 0.92), max(shine * 0.85, dark * 0.7));
	} else {
		// A flash at first. Then its edge breaks into pieces that fly out and get shorter and thinner.
		float gone = state.x;
		float out_to = 0.92 + 0.85 * (1.0 - pow(1.0 - gone, 2.6));
		float wide = 0.15 * (1.0 - gone * 0.8);
		float ring = smoothstep(wide + soft, wide, abs(far - out_to));
		float turned = (angle + state.y) / TAU * 9.0;
		float middle = abs(fract(turned) - 0.5) * 2.0;
		float piece = smoothstep(1.0, 0.94, middle / mix(0.96, 0.34, gone));
		float flash = (1.0 - smoothstep(0.0, 0.22, gone)) * (1.0 - smoothstep(0.98 - soft, 0.98, far));
		float seen = ring * piece * (1.0 - smoothstep(0.75, 1.0, gone));
		ALBEDO = mix(COLOR.rgb, vec3(1.0), max(flash, 0.55 * (1.0 - gone)));
		ALPHA = COLOR.a * max(seen, flash * 0.9);
	}
}
