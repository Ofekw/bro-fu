shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
// Everything see-through in the sky: stars that twinkle or fall, the bow of a shower and an aurora.
// They share a shader, because a browser needs up to half a second to build one. INSTANCE_CUSTOM says
// how fast a copy twinkles and where in that it starts.

uniform float time;
uniform float shown = 1.0;
// The aurora's colours, at its hem and at its top. Nothing else has any.
uniform vec4 low;
uniform vec4 high;

varying vec4 ink;

void vertex() {
	float glow = sin(time * INSTANCE_CUSTOM.x + INSTANCE_CUSTOM.y);
	ink = vec4(COLOR.rgb, COLOR.a * (0.8 + 0.2 * glow));
	VERTEX *= 1.0 + 0.4 * glow;
	if (low.a > 0.0) {
		// A pleated ribbon that winds towards us from beyond the horizon, so it gets taller and climbs up
		// the sky. UV runs along it and up it, and UV2.x says which of its upright strips this is.
		float near = 0.45 * exp(1.18 * pow(UV.x, 0.85));
		float swing = mix(0.8, 6.6, UV.x) + 0.3 * sin(time * 0.05);
		float pleat = UV.x * 34.0 - time * 0.25;
		vec2 hem = vec2(cos(swing) * mix(500.0, 880.0, UV.x) - 40.0, 0.0);
		hem += vec2(sin(pleat) * 90.0, 128.0 + cos(pleat) * 14.0 + sin(UV.x * 13.0 + time * 0.2) * 12.0) * near;
		// The strips that face us are the brightest, and the light wanders along them. Each is as tall as it likes.
		float strip = UV2.x;
		float ray = 0.62 + 0.38 * cos(strip * 34.0 - time * 0.25);
		ray *= 0.68 + 0.32 * sin(strip * 17.0 + time * 0.45);
		ray *= smoothstep(0.0, 0.12, strip) * (1.0 - smoothstep(0.82, 1.0, strip)) * mix(1.25, 1.0, strip);
		float up = UV.y * (0.72 + 0.28 * sin(strip * 211.0 + time * 0.3));
		VERTEX = vec3(hem.x * (1.0 - 0.1 * up), hem.y + up * 290.0 * near, 0.0);
		ink = vec4(mix(low.rgb, high.rgb, smoothstep(0.08, 0.7, up)), ray * smoothstep(0.0, 0.04, UV.y) * pow(1.0 - UV.y, 1.5));
	}
	ink.a *= shown;
}

void fragment() {
	ALBEDO = ink.rgb;
	ALPHA = ink.a;
}
