shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
// Glass on the blocks of game/view/props/models.gd. Every face is see-through, clearer on one side
// of its diagonal than on the other, with a bright line round it.

void fragment() {
	// The distance to the nearest edges in real pixels, so the line is as thick on a face seen from the side.
	vec2 away = min(UV, 1.0 - UV) / max(fwidth(UV), vec2(0.00001));
	float scale = VIEWPORT_SIZE.y / 720.0;
	float rim = 1.0 - smoothstep(1.5 * scale, 2.5 * scale, min(away.x, away.y));
	float body = mix(0.22, 0.44, step(UV.x, UV.y));
	ALBEDO = mix(COLOR.rgb, vec3(1.0), rim * 0.5);
	ALPHA = COLOR.a * mix(body, 1.0, rim);
}
