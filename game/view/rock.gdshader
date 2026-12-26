shader_type spatial;
render_mode unshaded;
// Banded rock. UV.y is the height in the layer cake and UV.x picks one of its tone rows,
// so every facet cuts the bands into patches of its own. At -1 the face is plain and takes
// the corner's colour as the hour tints it, and at -2 it takes the colour as it is, both
// with the glow rule of paint.gdshader. Alpha in the bands marks what glows by itself.
//
// In a MultiMesh, custom data x is a width to repeat over: the copy nearest the camera
// is drawn, so a row of rocks goes on for ever. y and z are the height it stands at and
// how much it is stretched upwards, which say how deep in the mist a corner is. The last one is
// how much of the wind's way it goes along.

#include "res://game/view/light.gdshaderinc"
#include "res://game/view/row.gdshaderinc"

const float ROWS = 8.0;
const float LAYERS = 19.0;

uniform sampler2D bands : repeat_enable, filter_linear_mipmap;
uniform vec3 sunward; // where the light back there comes from: far round to one side, so rocks show a lit flank and a dark one
uniform vec2 relief; // how far a facet has to turn towards it for none of that light, and for all of it
uniform vec2 fade; // how far off things start to get lost in the distance, and how slowly
uniform vec3 far_lit; // what a lit facet fades to
uniform vec3 far_shade; // and one in the shade
uniform float veil; // how much of the mist there is over what stands nearest
uniform vec2 mist_reach; // from what height up the mist gets thinner, and where it ends
uniform float drift; // how far the wind has gone

varying vec3 gain;
varying vec3 lift;
varying float clear;
varying flat float row;

void vertex() {
	float high = INSTANCE_CUSTOM.y + VERTEX.y * INSTANCE_CUSTOM.z;
	if (INSTANCE_CUSTOM.x > 0.0) {
		VERTEX += inverse(mat3(MODEL_MATRIX)) * row_skip(MODEL_MATRIX, CAMERA_POSITION_WORLD, INSTANCE_CUSTOM.x, drift * INSTANCE_CUSTOM.a);
	}
	row = UV.x;
	vec3 own;
	vec3 added;
	float lit = smoothstep(relief.x, relief.y, dot(normalize(mat3(MODEL_MATRIX) * NORMAL), sunward) * 0.5 + 0.5);
	float depth = -(MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
	look_shade(lit, depth, own, added);
	// Distance comes on top of the mist, so far rock is pale down to its foot.
	float gone = (1.0 - exp(min(fade.x - depth, 0.0) / fade.y)) * look_air_far.a;
	vec3 far = look_air_far.rgb;
	if (row > -1.5) {
		float mist = (1.0 - smoothstep(mist_reach.x, mist_reach.y, high)) * look_mist.a * mix(veil, 1.0, smoothstep(110.0, 300.0, depth));
		own *= 1.0 - mist;
		added = mix(added, look_mist.rgb + vec3(0.12, 0.05, -0.03) * (lit - 0.4), mist);
		// The further off it stands, the less its two sides differ.
		far = mix(mix(far_shade, far_lit, lit), far, gone);
	}
	gain = own * (1.0 - gone);
	lift = mix(added, far, gone);
	clear = 1.0 - gone;
}

void fragment() {
	vec4 band = texture(bands, vec2(UV.y / LAYERS, (row + 0.5) / ROWS));
	vec3 base = row < -1.5 ? COLOR.rgb : row < 0.0 ? COLOR.rgb * look_plain : band.rgb;
	float glow = row < 0.0 ? max(1.0 - COLOR.a, 0.0) : band.a;
	ALBEDO = mix(base * gain + lift, row < 0.0 ? COLOR.rgb : base, glow * clear);
}
