shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, fog_disabled;
// Light in the air close round what burns: its owner's colour, and violet where it runs out.

uniform vec4 halo;
// How strong it is, and how much it hides of what's behind it. If it hid nothing, a few of them in one
// place would add up to white.
uniform vec2 glow = vec2(1.0, 0.6);

varying vec2 at;

void vertex() {
	at = VERTEX.xy;
}

void fragment() {
	float far = length(at);
	// As far out as what burns it's all there.
	float near = min(1.0, max(0.0, 1.0 - far) / 0.62);
	float much = near * near * COLOR.a * glow.x;
	ALBEDO = mix(halo.rgb, COLOR.rgb, smoothstep(0.0, 0.5, near)) * much;
	ALPHA = much * glow.y;
}
