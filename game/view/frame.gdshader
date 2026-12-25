shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

// What frames the fight, drawn straight onto the screen in front of everything: a solid strip
// above and below the map, and a veil past its sides, where its far end shows again.
uniform vec4 strip : source_color;
uniform vec4 veil : source_color;
uniform vec4 line : source_color;
// The map's left, top, right and bottom, as shares of the screen.
uniform vec4 map = vec4(0.0, 0.0, 1.0, 1.0);

const vec2 SCREEN = vec2(1280.0, 720.0);

void vertex() {
	// Each corner names a line across the screen and one down it: 0 and 3 are the screen's own
	// edges, 1 and 2 the map's.
	vec2 at = vec2(
			UV.x < 0.5 ? 0.0 : UV.x < 1.5 ? map.x : UV.x < 2.5 ? map.z : 1.0,
			UV.y < 0.5 ? 0.0 : UV.y < 1.5 ? map.y : UV.y < 2.5 ? map.w : 1.0);
	// Some renderers draw 3D upside down and turn it over at the end. The projection knows.
	POSITION = vec4(at.x * 2.0 - 1.0, (1.0 - at.y * 2.0) * sign(PROJECTION_MATRIX[1][1]), 0.0, 1.0);
}

void fragment() {
	vec4 ink = COLOR.r > 0.5 ? strip : veil;
	vec2 at = SCREEN_UV * SCREEN;
	float past = max(map.x * SCREEN.x - at.x, at.x - map.z * SCREEN.x);
	if (COLOR.r < 0.5 && past < 2.0 && mod(at.y - map.y * SCREEN.y - 4.0, 16.0) < 8.0) {
		ink = line;
	}
	ALBEDO = ink.rgb;
	ALPHA = ink.a;
}
