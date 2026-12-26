shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled;

// One layer of the light in somebody's hand. Only its far side is drawn, so whatever is inside it stays in front.
uniform vec4 ink : source_color = vec4(1.0);
// How much weaker it gets towards its edge: 0 for a solid beam, 2 for a glow that fades out.
uniform float fades = 0.0;
// Small, a sword is drawn fatter, the same as whoever holds it. It starts below "large" pixels to a unit on a screen that's
// 720 high.
uniform float swell = 1.55;
uniform float small = 50.0;
uniform float large = 110.0;

void vertex() {
	vec4 middle = PROJECTION_MATRIX * vec4(0.0, 0.0, MODELVIEW_MATRIX[3].z, 1.0);
	float unit = length(MODELVIEW_MATRIX[1].xyz) * abs(PROJECTION_MATRIX[1][1]) / middle.w * 360.0;
	VERTEX.xz *= mix(swell, 1.0, smoothstep(small, large, unit));
}

void fragment() {
	ALBEDO = ink.rgb;
	ALPHA = ink.a * pow(abs(dot(normalize(NORMAL), VIEW)), fades);
}
