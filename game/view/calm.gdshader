shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
// A soft round patch over the scenery. It keeps its place on the play plane but takes its
// depth from well behind it, so the rock and everyone in the fight cover it. Where two bros have put out the light
// there's none of it, because everyone stands out by themselves.

#include "res://game/view/light.gdshaderinc"

uniform float behind = 8.0;

varying vec2 at;
varying float much;

void vertex() {
	at = VERTEX.xy;
	much = COLOR.a * (1.0 - look_gloom((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD));
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec4 back = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(0.0, 0.0, -behind, 1.0));
	POSITION.z = back.z / back.w * POSITION.w;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = much * (1.0 - smoothstep(0.1, 1.0, length(at)));
}
