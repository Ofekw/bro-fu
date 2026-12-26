shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
// A neon tube with its glow, for ribbons from shape.gd. UV.x runs from -1 to 1 across it
// and alpha is how bright it burns. Added to what is behind, so keep it for the night.
// Repeats like rock.gdshader.

#include "res://game/view/row.gdshaderinc"

void vertex() {
	if (INSTANCE_CUSTOM.x > 0.0) {
		VERTEX += inverse(mat3(MODEL_MATRIX)) * (row_skip(MODEL_MATRIX, CAMERA_POSITION_WORLD, INSTANCE_CUSTOM.x, 0.0)
			+ row_trail(MODEL_MATRIX, VERTEX, CAMERA_POSITION_WORLD));
	}
}

void fragment() {
	float off = abs(UV.x);
	float glow = pow(1.0 - off, 2.4);
	float core = smoothstep(0.2, 0.08, off);
	ALBEDO = (COLOR.rgb * (glow * 0.75 + core * 0.4) + vec3(core * 0.45)) * COLOR.a;
}
