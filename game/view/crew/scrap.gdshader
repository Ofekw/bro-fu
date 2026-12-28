shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, skip_vertex_transform;

// What flies off the fallen, in one draw call. The mesh holds every kind, and each instance shows only its own.
// Origin: where it is, in the simulation's pixels, y down and z toward the camera. Its axes are the
// world's, y up. Custom data: which kind it is.
uniform vec2 middle;
uniform vec2 map;
uniform float twin = 0.0;
// Past 1 is behind the fight, without moving on the screen.
uniform float share = 1.0;
varying flat vec3 tone;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	at.xy = middle + mod(at.xy - middle + map * 0.5, map) - map * 0.5;
	at.x += twin * (at.x < middle.x ? map.x : -map.x);
	mat3 turn = mat3(MODEL_MATRIX);
	// It glitters as it turns over. The dark rim, with no alpha, never does.
	float light = abs(dot(normalize(turn * NORMAL), normalize(vec3(0.35, 0.75, 0.55))));
	tone = COLOR.rgb;
	if (COLOR.a > 0.5) {
		// It's only dark once it has nearly turned away from you, or a gold star would be brown half of the time.
		tone *= light < 0.3 ? vec3(0.62, 0.60, 0.86) : vec3(1.0);
		tone = mix(tone, vec3(1.0), light > 0.955 ? 0.45 : 0.0);
	}
	vec3 world = vec3(at.x, -at.y, at.z) / 32.0 + turn * VERTEX;
	world = mix(CAMERA_POSITION_WORLD, world, share);
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	POSITION = abs(UV.x - INSTANCE_CUSTOM.x) < 0.5 ? PROJECTION_MATRIX * vec4(VERTEX, 1.0) : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? tone : mix(tone / 12.92, pow((tone + 0.055) / 1.055, vec3(2.4)), step(0.04045, tone));
}
