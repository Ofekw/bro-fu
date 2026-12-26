shader_type spatial;
render_mode unshaded;
// Banded rock. UV.y is the height in the layer cake and UV.x picks one of its tone rows,
// so every facet cuts the bands into patches of its own. At -1 the face is plain and takes
// the corner's colour as the hour tints it, and at -2 it takes the colour as it is, both
// with the glow rule of paint.gdshader. At -3 it's a step of the valley floor: UV.y counts off
// its colour, and clouds drift over it. Alpha in the bands marks what glows by itself.
//
// In a MultiMesh, custom data x is a width to repeat over: the copy nearest the camera
// is drawn, so a row of rocks goes on for ever. y and z are the height it stands at and
// how much it is stretched upwards, which say how deep in the mist a corner is. The last one is
// how much of the wind's way it goes along.

#include "res://game/view/light.gdshaderinc"
#include "res://game/view/row.gdshaderinc"

const float ROWS = 8.0;
const float LAYERS = 19.0;
// How much of the wind's way the shadows of the clouds go, and how much of the light they take.
const float CREEP = 0.35;
const float OVERCAST = 0.45;

uniform sampler2D bands : repeat_enable, filter_linear_mipmap;
uniform vec3 sunward; // where the light back there comes from: far round to one side, so rocks show a lit flank and a dark one
uniform vec2 relief; // how far a facet has to turn towards it for none of that light, and for all of it
uniform vec2 fade; // how far off things start to get lost in the distance, and how slowly
uniform vec3 far_lit; // what a lit facet fades to
uniform vec3 far_shade; // and one in the shade
uniform vec4 horizon; // what the last rows sink into instead, and how much
uniform vec2 sinks; // from how far off they begin to, and where they have
uniform vec4 traces; // the colour of all the bands together, and how much of them is left however far off they are
uniform float veil; // how much of the mist there is over what stands nearest
uniform vec2 mist_reach; // from what height up the mist gets thinner, and where it ends
uniform float drift; // how far the wind has gone
uniform vec4 terrace[9]; // what the valley floor is painted in

varying vec3 gain;
varying vec3 lift;
varying float clear;
varying flat float row;

void vertex() {
	float high = INSTANCE_CUSTOM.y + VERTEX.y * INSTANCE_CUSTOM.z;
	row = UV.x;
	if (INSTANCE_CUSTOM.x > 0.0) {
		vec3 shift = row_skip(MODEL_MATRIX, CAMERA_POSITION_WORLD, INSTANCE_CUSTOM.x, drift * INSTANCE_CUSTOM.a);
		if (row > -2.5) {
			shift += row_trail(MODEL_MATRIX, VERTEX, CAMERA_POSITION_WORLD);
		}
		VERTEX += inverse(mat3(MODEL_MATRIX)) * shift;
	}
	if (row < -2.5) {
		int ink = int(UV.y);
		COLOR *= mix(terrace[ink], terrace[min(ink + 1, 8)], fract(UV.y));
		// A canyon on its side stands right behind the fight, so most of its colour goes with the light.
		COLOR.a = 1.0 - (1.0 - COLOR.a) * mix(0.4, 1.0, clamp(MODEL_MATRIX[1].y, 0.0, 1.0));
		vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float along = dot(place, normalize(MODEL_MATRIX[0].xyz)) - drift * CREEP;
		float cloud = sin(along * 0.021 + place.z * 0.013) + sin(along * 0.034 - place.z * 0.021 + 2.0);
		COLOR.rgb = mix(COLOR.rgb, look_air_cool.rgb, OVERCAST * smoothstep(0.3, 1.1, cloud));
	}
	vec3 own;
	vec3 added;
	float lit = smoothstep(relief.x, relief.y, dot(normalize(mat3(MODEL_MATRIX) * NORMAL), sunward) * 0.5 + 0.5);
	float depth = -(MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
	// Whatever has no row to repeat in broke off the rock people fight on, so it's as clear as that is.
	look_shade(lit, INSTANCE_CUSTOM.x > 0.0 ? depth : 0.0, own, added);
	// Distance comes on top of the mist, so far rock is pale down to its foot.
	float gone = (1.0 - 0.5 * min(abs(look_whip) / 0.45, 1.0)) * (1.0 - exp(min(fade.x - depth, 0.0) / fade.y)) * look_air_far.a;
	float last = smoothstep(sinks.x, sinks.y, depth);
	vec3 air = mix(look_air_far.rgb, horizon.rgb, horizon.a * last);
	vec3 far = air;
	float mist = 0.0;
	if (row > -1.5 || row < -2.5) {
		mist = (1.0 - smoothstep(mist_reach.x, mist_reach.y, high)) * look_mist.a * mix(veil, 1.0, smoothstep(110.0, 300.0, depth));
		own *= 1.0 - mist;
		added = mix(added, look_mist.rgb + vec3(0.12, 0.05, -0.03) * (lit - 0.4), mist);
		// The further off it stands, the less its two sides differ.
		far = mix(mix(far_shade, far_lit, lit), air, gone);
	}
	gain = own * (1.0 - gone);
	lift = mix(added, far, gone);
	clear = 1.0 - gone;
	if (row > -0.5) {
		vec3 more = max(traces.a * (1.0 - 0.5 * last) * (1.0 - mist) - gain, 0.0);
		gain += more;
		lift -= traces.rgb * more;
	}
	float dark = look_gloom((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	gain *= look_left(dark);
	lift = look_dim(lift, dark);
}

void fragment() {
	vec4 band = texture(bands, vec2(UV.y / LAYERS, (row + 0.5) / ROWS));
	vec3 base = row < -1.5 ? COLOR.rgb : row < 0.0 ? COLOR.rgb * look_plain : band.rgb;
	float glow = row < 0.0 ? max(1.0 - COLOR.a, 0.0) : band.a;
	ALBEDO = mix(base * gain + lift, row < 0.0 ? COLOR.rgb : base, glow * clear);
}
