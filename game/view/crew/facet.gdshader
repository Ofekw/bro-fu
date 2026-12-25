shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

// Three rows per bone. Every point rides one bone; UV.x says which.
uniform vec4 bones[126];
uniform vec3 sun = vec3(0.58, 0.66, 0.38);
uniform vec3 rim_ink = vec3(0.75, 0.95, 1.0);
uniform float rim = 0.35;
// How much light the far arm and leg keep, so near and far limbs never merge.
uniform float recede = 0.55;
uniform float dusk = -0.12;
uniform float noon = 0.72;
// Flash, frost and return shimmer: a colour and how much of it.
uniform vec4 wash = vec4(1.0, 1.0, 1.0, 0.0);
// Past zero the body is in pieces: facets between them let go and the raw ends show.
uniform float apart = 0.0;
// The share of facets that are covered in blood.
uniform float gore = 0.0;
uniform vec3 gore_ink = vec3(0.88, 0.03, 0.22);
// The dark line around the silhouette: its colour, its width in pixels on a 720-high screen, and
// how far behind the feet it stands, which has to be behind the whole body. 0 wide is none.
uniform vec3 edge_ink = vec3(0.02, 0.02, 0.30);
uniform float edge = 1.5;
uniform float behind = 0.55;
// 1 paints the whole figure one flat colour, to judge its outline.
uniform vec4 cutout = vec4(0.0, 0.0, 0.0, 0.0);
varying vec3 shade;
varying vec3 middle;
varying float depth;
varying float chance;
varying float gloom;
varying flat float edging;

void vertex() {
	int row = int(UV.x + 0.5) * 3;
	vec4 p = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(bones[row], p), dot(bones[row + 1], p), dot(bones[row + 2], p));
	middle = CUSTOM0.rgb;
	gloom = CUSTOM0.a;
	shade = CUSTOM1.rgb;
	depth = VERTEX.z;
	chance = CUSTOM1.a;
	// 1 marks a facet between two pieces and 2 a raw end. Whichever doesn't belong folds away.
	// Add 4 for the edge.
	edging = step(3.5, UV.y);
	float kind = UV.y - 4.0 * edging;
	bool folded = apart > 0.0 ? abs(kind - 1.0) < 0.1 : kind > 1.5;
	if (folded) {
		VERTEX = vec3(0.0);
	}
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	if (edging > 0.5 && !folded) {
		vec3 way = vec3(dot(bones[row].xyz, NORMAL), dot(bones[row + 1].xyz, NORMAL), dot(bones[row + 2].xyz, NORMAL));
		way = (MODELVIEW_MATRIX * vec4(way, 0.0)).xyz;
		vec2 aside = (PROJECTION_MATRIX * vec4(way.xy, 0.0, 0.0)).xy * VIEWPORT_SIZE;
		aside *= edge * VIEWPORT_SIZE.y / 360.0 / max(length(aside), 0.0001);
		POSITION.xy += aside / VIEWPORT_SIZE * POSITION.w;
		float deep = MODELVIEW_MATRIX[3].z - behind * length(MODELVIEW_MATRIX[1].xyz);
		vec4 back = PROJECTION_MATRIX * vec4(0.0, 0.0, deep, 1.0);
		POSITION.z = back.z / back.w * POSITION.w;
	}
}

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	n *= sign(dot(n, VIEW));
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	n = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float light = dot(n, normalize(sun));
	float day = smoothstep(dusk, noon, light);
	day *= mix(1.0, mix(recede, 1.0, smoothstep(-0.16, -0.02, depth)), gloom);
	vec3 tone = mix(mix(shade, middle, clamp(day * 2.0, 0.0, 1.0)), COLOR.rgb, clamp(day * 2.0 - 1.0, 0.0, 1.0));
	tone = mix(tone, vec3(1.0, 0.99, 0.88), smoothstep(0.84, 1.0, light) * 0.35 * day);
	tone += rim_ink * rim * pow(1.0 - facing, 3.0);
	tone = mix(tone, COLOR.rgb, COLOR.a);
	tone = mix(tone, gore_ink * (0.55 + 0.6 * day), step(chance + 0.002, gore));
	tone = mix(tone, wash.rgb, wash.a);
	tone = mix(tone, edge_ink, edging);
	tone = mix(tone, cutout.rgb, cutout.a);
	tone = clamp(tone, 0.0, 1.0);
	// Mixed in screen colour, which is what the Compatibility renderer writes.
	ALBEDO = OUTPUT_IS_SRGB ? tone : mix(tone / 12.92, pow((tone + 0.055) / 1.055, vec3(2.4)), step(0.04045, tone));
}
