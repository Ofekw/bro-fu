shader_type spatial;
render_mode unshaded;
// Clouds, in three flat tones from the light and from how high up the cloud a corner is.
// COLOR.r is that height, from 0 at the flat bottom to 1 at the top. A neon line runs where
// COLOR.g crosses one half, as bright as COLOR.b. The repeat works as in rock.gdshader.
//
// A cloud of dust boils instead: each of its lumps swells and sinks in its own time. COLOR.g is
// that time and COLOR.b how large the lump is. Its foot is lost in the haze on the valley floor.

#include "res://game/view/light.gdshaderinc"
#include "res://game/view/row.gdshaderinc"

uniform vec4 cloud;
uniform vec4 cloud_mid;
uniform vec4 cloud_shade;
uniform vec4 cloud_seam; // a neon line through the cloud at night; a is its strength
uniform float thin; // how much of a cloud is lost in the air
uniform float drift; // how far the wind has gone
uniform float boil; // how much the lumps of dust swell and sink
uniform vec4 flash; // where a bolt of lightning is, and how bright

varying vec3 tone;
varying vec2 seam;

void vertex() {
	VERTEX += NORMAL * COLOR.b * boil * sin(drift * 0.05 + INSTANCE_CUSTOM.y + COLOR.g * TAU);
	if (INSTANCE_CUSTOM.x > 0.0) {
		VERTEX += inverse(mat3(MODEL_MATRIX)) * (row_skip(MODEL_MATRIX, CAMERA_POSITION_WORLD, INSTANCE_CUSTOM.x, drift * INSTANCE_CUSTOM.a)
			+ row_trail(MODEL_MATRIX, VERTEX, CAMERA_POSITION_WORLD));
	}
	float lit = clamp(look_facing(normalize(mat3(MODEL_MATRIX) * NORMAL)) * 0.8 + COLOR.r * 0.42 - 0.16, 0.0, 1.0);
	tone = mix(mix(cloud_shade.rgb, cloud_mid.rgb, clamp(lit * 2.0, 0.0, 1.0)), cloud.rgb, clamp(lit * 2.0 - 1.0, 0.0, 1.0));
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gone = smoothstep(260.0, 1100.0, -place.z) * look_air_far.a;
	float foot = boil > 0.0 ? 1.0 - smoothstep(0.0, 75.0, COLOR.r * length(MODEL_MATRIX[1].xyz)) : 0.0;
	tone = mix(tone, look_air_far.rgb, max(max(gone * 0.7, thin), foot));
	tone = mix(tone, vec3(0.93, 0.8, 1.0), flash.w * 0.8 * exp(-distance(place, flash.xyz) / 90.0));
	tone = look_dim(tone, look_gloom(place, CAMERA_POSITION_WORLD));
	seam = vec2(COLOR.g, COLOR.b * cloud_seam.a);
}

void fragment() {
	ALBEDO = mix(tone, cloud_seam.rgb, (1.0 - smoothstep(0.0, 0.05, abs(seam.x - 0.5))) * seam.y);
}
