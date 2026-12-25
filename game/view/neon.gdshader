shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
// A neon tube with its glow, for ribbons from shape.gd. UV.x runs from -1 to 1 across it
// and alpha is how bright it burns. Added to what is behind, so keep it for the night.
// Repeats like rock.gdshader.

void vertex() {
	if (INSTANCE_CUSTOM.x > 0.0) {
		float at = MODEL_MATRIX[3].x;
		float skip = round((CAMERA_POSITION_WORLD.x - at) / INSTANCE_CUSTOM.x) * INSTANCE_CUSTOM.x;
		VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(skip, 0.0, 0.0);
	}
}

void fragment() {
	float off = abs(UV.x);
	float glow = pow(1.0 - off, 2.4);
	float core = smoothstep(0.2, 0.08, off);
	ALBEDO = (COLOR.rgb * (glow * 0.75 + core * 0.4) + vec3(core * 0.45)) * COLOR.a;
}
