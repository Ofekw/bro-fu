shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, fog_disabled;
// Light in the air close round a shot: its owner's colour, and violet where it runs out. With a UV.y of 3, as
// shot_models.gd counts the kinds, it's a flat disc instead, which hides as much as its alpha says.

uniform vec4 halo;
// How strong it is, and how much it hides of what's behind it. If it hid nothing, a few of them in one
// place would add up to white.
uniform vec2 glow = vec2(1.0, 0.6);

varying vec2 at;
varying float solid;

void vertex() {
	at = VERTEX.xy;
	solid = step(2.5, UV.y);
}

void fragment() {
	float far = length(at);
	// As far out as the shot itself it's all there.
	float near = min(1.0, max(0.0, 1.0 - far) / 0.62);
	float much = near * near * COLOR.a * glow.x;
	float inside = clamp((1.0 - far) / max(fwidth(far), 0.0001), 0.0, 1.0) * COLOR.a;
	ALBEDO = mix(mix(halo.rgb, COLOR.rgb, smoothstep(0.0, 0.5, near)) * much, COLOR.rgb * inside, solid);
	ALPHA = mix(much * glow.y, inside, solid);
}
