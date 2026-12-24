shader_type spatial;
render_mode unshaded;
// Plain painted low poly. A corner's alpha is how much light it takes: 1 is matte and 0
// glows with exactly its own colour.

#include "res://game/view/light.gdshaderinc"

varying vec3 gain;
varying vec3 lift;

void vertex() {
	vec3 own;
	vec3 added;
	look_light(normalize(mat3(MODEL_MATRIX) * NORMAL), -MODEL_MATRIX[3].z, own, added);
	gain = own;
	lift = added;
}

void fragment() {
	ALBEDO = mix(COLOR.rgb, COLOR.rgb * look_plain * gain + lift, COLOR.a);
}
