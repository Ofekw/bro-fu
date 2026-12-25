shader_type spatial;
render_mode unshaded;
// Banded rock. UV.y is the height in the layer cake and UV.x picks one of its tone rows,
// so every facet cuts the bands into patches of its own. At -1 the face is plain and takes
// the corner's colour as the hour tints it, and at -2 it takes the colour as it is, both
// with the glow rule of paint.gdshader. Alpha in the bands marks what glows by itself.
//
// In a MultiMesh, custom data x is a width to repeat over: the copy nearest the camera
// is drawn, so a row of rocks goes on for ever. y and z are the height it stands at and
// how much it is stretched upwards, which say how deep in the mist a corner is.

#include "res://game/view/light.gdshaderinc"

const float ROWS = 8.0;
const float LAYERS = 19.0;

uniform sampler2D bands : repeat_enable, filter_linear_mipmap;

varying vec3 gain;
varying vec3 lift;
varying flat float row;

void vertex() {
	float high = INSTANCE_CUSTOM.y + VERTEX.y * INSTANCE_CUSTOM.z;
	if (INSTANCE_CUSTOM.x > 0.0) {
		float at = MODEL_MATRIX[3].x;
		float skip = round((CAMERA_POSITION_WORLD.x - at) / INSTANCE_CUSTOM.x) * INSTANCE_CUSTOM.x;
		VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(skip, 0.0, 0.0);
	}
	row = UV.x;
	vec3 own;
	vec3 added;
	vec3 facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	look_light(facing, -(MODEL_MATRIX * vec4(VERTEX, 1.0)).z, own, added);
	if (row > -1.5) {
		float mist = (1.0 - smoothstep(-30.0, 46.0, high)) * look_mist.a;
		own *= 1.0 - mist;
		added = mix(added, look_mist.rgb + vec3(0.12, 0.05, -0.03) * (look_facing(facing) - 0.4), mist);
	}
	gain = own;
	lift = added;
}

void fragment() {
	vec4 band = texture(bands, vec2(UV.y / LAYERS, (row + 0.5) / ROWS));
	vec3 base = row < -1.5 ? COLOR.rgb : row < 0.0 ? COLOR.rgb * look_plain : band.rgb;
	float glow = row < 0.0 ? 1.0 - COLOR.a : band.a;
	ALBEDO = mix(base * gain + lift, row < 0.0 ? COLOR.rgb : base, glow);
}
