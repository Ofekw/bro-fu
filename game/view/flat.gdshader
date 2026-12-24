shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, fog_disabled;

// A picture the size of the screen, hung somewhere in the scene so that solid things can
// stand in front of it. It never slides: every pixel keeps its place on the screen.
uniform sampler2D art : filter_nearest;

void fragment() {
	vec4 ink = texture(art, SCREEN_UV);
	ALBEDO = ink.rgb;
	ALPHA = ink.a;
}
