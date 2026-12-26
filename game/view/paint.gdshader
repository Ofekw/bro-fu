shader_type spatial;
render_mode unshaded;
// Plain painted low poly. A corner's alpha is how much light it takes: 1 is matte and 0
// glows with exactly its own colour.

#include "res://game/view/light.gdshaderinc"
#include "res://game/view/lamps.gdshaderinc"

// Lamps don't reach further back than this.
const float DEEP = -5.0;

varying vec3 gain;
varying vec3 lift;
varying vec4 lamp;

void vertex() {
	vec3 own;
	vec3 added;
	look_light(normalize(mat3(MODEL_MATRIX) * NORMAL), -MODEL_MATRIX[3].z, own, added);
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float dark = look_gloom(place, CAMERA_POSITION_WORLD);
	gain = own * look_left(dark);
	lift = look_dim(added, dark);
	lamp = lamps > 0 && place.z > DEEP ? lamp_light(place, normalize(mat3(MODEL_MATRIX) * NORMAL)) : vec4(0.0);
}

void fragment() {
	ALBEDO = mix(COLOR.rgb, lamp_mix(COLOR.rgb * look_plain * gain + lift, lamp), COLOR.a);
}
