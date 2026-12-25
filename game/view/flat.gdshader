shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;

// A picture the size of the screen, hung somewhere in the scene so that solid things can
// stand in front of it. It never slides: every pixel keeps its place on the screen.
uniform sampler2D art : filter_nearest;

void fragment() {
	vec4 ink = texture(art, SCREEN_UV);
	// The picture arrives already multiplied by its alpha. Undo that: on its way out this
	// renderer rounds colours close to black down to black, which left faint glows a dark rim.
	ALBEDO = ink.rgb / max(ink.a, 0.001);
	ALPHA = ink.a;
}
