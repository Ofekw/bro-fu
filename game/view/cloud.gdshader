shader_type spatial;
render_mode unshaded;
// Clouds, in three flat tones from the light and from how high up the cloud a corner is.
// COLOR.r is that height, from 0 at the flat bottom to 1 at the top. A neon line runs where
// COLOR.g crosses one half, as bright as COLOR.b. The repeat works as in rock.gdshader.

#include "res://game/view/light.gdshaderinc"
#include "res://game/view/row.gdshaderinc"

uniform vec4 cloud;
uniform vec4 cloud_mid;
uniform vec4 cloud_shade;
uniform vec4 cloud_seam; // a neon line through the cloud at night; a is its strength
uniform float thin; // how much of a cloud is lost in the air
uniform float drift; // how far the wind has gone

varying vec3 tone;
varying vec2 seam;

void vertex() {
	if (INSTANCE_CUSTOM.x > 0.0) {
		VERTEX += inverse(mat3(MODEL_MATRIX)) * row_skip(MODEL_MATRIX, CAMERA_POSITION_WORLD, INSTANCE_CUSTOM.x, drift * INSTANCE_CUSTOM.a);
	}
	float lit = clamp(look_facing(normalize(mat3(MODEL_MATRIX) * NORMAL)) * 0.8 + COLOR.r * 0.42 - 0.16, 0.0, 1.0);
	tone = mix(mix(cloud_shade.rgb, cloud_mid.rgb, clamp(lit * 2.0, 0.0, 1.0)), cloud.rgb, clamp(lit * 2.0 - 1.0, 0.0, 1.0));
	float gone = smoothstep(260.0, 1100.0, -(MODEL_MATRIX * vec4(VERTEX, 1.0)).z) * look_air_far.a;
	tone = mix(tone, look_air_far.rgb, max(gone * 0.7, thin));
	seam = vec2(COLOR.g, COLOR.b * cloud_seam.a);
}

void fragment() {
	ALBEDO = mix(tone, cloud_seam.rgb, (1.0 - smoothstep(0.0, 0.05, abs(seam.x - 0.5))) * seam.y);
}
