shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

// Three rows per bone. Every point rides one bone; UV.x says which.
uniform vec4 bones[126];
uniform vec3 sun = vec3(0.40, 0.74, 0.54);
uniform vec3 rim_ink = vec3(0.75, 0.95, 1.0);
uniform float rim = 0.35;
// How much light the far arm and leg keep, so near and far limbs never merge.
uniform float recede = 0.55;
// Flash, frost and return shimmer: a colour and how much of it.
uniform vec4 wash = vec4(1.0, 1.0, 1.0, 0.0);
// Past zero, facets that bridge two bones let go and the body is in pieces.
uniform float apart = 0.0;
// 1 paints the whole figure one flat colour, to judge its outline.
uniform vec4 cutout = vec4(0.0, 0.0, 0.0, 0.0);
varying vec3 shade;
varying vec3 middle;
varying float depth;
varying float spans;

void vertex() {
	int row = int(UV.x + 0.5) * 3;
	vec4 p = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(bones[row], p), dot(bones[row + 1], p), dot(bones[row + 2], p));
	middle = CUSTOM0.rgb;
	shade = CUSTOM1.rgb;
	depth = VERTEX.z;
	spans = UV.y;
}

void fragment() {
	if (apart > 0.0 && spans > 0.01) {
		discard;
	}
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	n *= sign(dot(n, VIEW));
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	n = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float light = dot(n, normalize(sun));
	float day = smoothstep(-0.40, 0.80, light);
	day *= mix(recede, 1.0, smoothstep(-0.16, -0.02, depth));
	vec3 tone = mix(mix(shade, middle, clamp(day * 2.0, 0.0, 1.0)), COLOR.rgb, clamp(day * 2.0 - 1.0, 0.0, 1.0));
	tone = mix(tone, vec3(1.0, 0.99, 0.88), smoothstep(0.84, 1.0, light) * 0.35 * day);
	tone += rim_ink * rim * pow(1.0 - facing, 3.0);
	tone = mix(tone, COLOR.rgb, COLOR.a);
	tone = mix(tone, wash.rgb, wash.a);
	tone = mix(tone, cutout.rgb, cutout.a);
	tone = clamp(tone, 0.0, 1.0);
	// Mixed in screen colour, which is what the Compatibility renderer writes.
	ALBEDO = OUTPUT_IS_SRGB ? tone : mix(tone / 12.92, pow((tone + 0.055) / 1.055, vec3(2.4)), step(0.04045, tone));
}
