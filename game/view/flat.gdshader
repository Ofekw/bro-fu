shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;

// A picture the size of the screen, hung somewhere in the scene so that solid things can
// stand in front of it. It never slides: every pixel keeps its place on the screen, unless the whole picture leans.
uniform sampler2D art : filter_nearest;
uniform mat3 lean = mat3(1.0);

void fragment() {
	vec3 at = lean * vec3(SCREEN_UV, 1.0);
	vec2 spot = at.xy / at.z;
	vec4 ink = texture(art, spot);
	// The picture arrives already multiplied by its alpha. Undo that: on its way out this
	// renderer rounds colours close to black down to black, which left faint glows a dark rim.
	ALBEDO = ink.rgb / max(ink.a, 0.001);
	// There's nothing past its edges.
	ALPHA = spot == clamp(spot, 0.0, 1.0) ? ink.a : 0.0;
}
