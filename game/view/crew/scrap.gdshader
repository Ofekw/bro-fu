shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, skip_vertex_transform;

// The letters, cards, keys and feathers that spill out of the fallen, in one draw call. The mesh
// holds every kind, and each instance shows only its own.
// Origin: where it is, in the simulation's pixels, y down and z toward the camera. Its axes are the
// world's, y up. Custom data: which kind it is, and a dice roll.
uniform vec2 middle;
uniform vec2 map;
uniform float twin = 0.0;
// Past 1 is behind the fight, without moving on the screen.
uniform float share = 1.0;
uniform vec3 blood = vec3(0.90, 0.02, 0.18);
varying flat vec3 tone;
// Which corner of it is soaked: the way there, and how far along that the blood begins.
varying flat vec3 soaked;
varying vec2 spot;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	at.xy = middle + mod(at.xy - middle + map * 0.5, map) - map * 0.5;
	at.x += twin * (at.x < middle.x ? map.x : -map.x);
	mat3 turn = mat3(MODEL_MATRIX);
	// It glitters as it turns over. The dark rim, with no alpha, never does.
	float light = abs(dot(normalize(turn * NORMAL), normalize(vec3(0.35, 0.75, 0.55))));
	tone = COLOR.rgb;
	if (COLOR.a > 0.5) {
		// The things that a bro loses come after the feathers. They're only dark once they've nearly turned away from you, or a gold
		// star would be brown half of the time.
		tone *= light < (UV.x > 5.5 ? 0.3 : 0.5) ? vec3(0.62, 0.60, 0.86) : vec3(1.0);
		tone = mix(tone, vec3(1.0), light > 0.955 ? 0.45 : 0.0);
	}
	float dice = INSTANCE_CUSTOM.y;
	float dry = dice < 0.35 && COLOR.a > 0.5 ? mix(0.4, 2.6, fract(dice * 17.0)) : 1000.0;
	soaked = vec3(cos(dice * 40.0), sin(dice * 40.0), dry);
	spot = VERTEX.xy * 32.0;
	vec3 world = vec3(at.x, -at.y, at.z) / 32.0 + turn * VERTEX;
	world = mix(CAMERA_POSITION_WORLD, world, share);
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	POSITION = abs(UV.x - INSTANCE_CUSTOM.x) < 0.5 ? PROJECTION_MATRIX * vec4(VERTEX, 1.0) : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	vec3 ink = dot(spot, soaked.xy) > soaked.z ? blood : tone;
	ALBEDO = OUTPUT_IS_SRGB ? ink : mix(ink / 12.92, pow((ink + 0.055) / 1.055, vec3(2.4)), step(0.04045, ink));
}
