shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

// The light round somebody undead, in their own colour, and the wisps that climb out of it. Both always face the camera.
// See ghost.gd: UV.x is when a wisp sets off, or below 0 for the light, and UV.y how far to the side.
uniform vec3 ink = vec3(1.0);
uniform float clock = 0.0;
// The middle of the body in the model's own space, how far the light reaches from there, and -1 if they fall up.
uniform vec3 middle = vec3(0.0, 0.6, 0.0);
uniform float reach = 1.0;
uniform float up = 1.0;

varying vec2 at;
varying float wisp;

void vertex() {
	at = VERTEX.xy;
	wisp = step(0.0, UV.x);
	vec2 off = at * reach * (1.0 + 0.06 * sin(clock * 6.0));
	if (wisp > 0.5) {
		float age = fract(clock * 0.8 + UV.x);
		float side = UV.y * (1.0 - 0.4 * age) + 0.05 * sin(clock * 5.0 + UV.x * 40.0);
		off = vec2(side, mix(-0.40, 1.0, age)) * reach + at * 0.17 * sin(PI * sqrt(age));
		off.y *= up;
	}
	vec3 seen = (MODELVIEW_MATRIX * vec4(middle, 1.0)).xyz;
	float tall = length(MODELVIEW_MATRIX[1].xyz);
	VERTEX = seen + vec3(off * tall, 0.0);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	// The stage moves some fighters nearer the eye than others. This stays behind all of them and in front of the rock.
	float deep = min(MODEL_MATRIX[3].z - 0.5 * tall, 0.3);
	vec4 back = PROJECTION_MATRIX * vec4(0.0, 0.0, (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xy, deep, 1.0)).z, 1.0);
	POSITION.z = back.z / back.w * POSITION.w;
}

void fragment() {
	float near = clamp((1.0 - length(at)) / 0.75, 0.0, 1.0);
	float much = mix(near * near * 0.85, 0.9, wisp);
	ALBEDO = mix(ink, vec3(1.0), wisp * 0.35) * much;
	ALPHA = much * 0.85;
}
