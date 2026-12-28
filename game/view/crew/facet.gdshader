shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

// Three rows per bone. Every point rides one bone; UV.x says which.
uniform vec4 bones[159];
uniform vec3 sun = vec3(0.58, 0.66, 0.38);
uniform vec3 rim_ink = vec3(0.75, 0.95, 1.0);
uniform float rim = 0.35;
// How much light the far arm and leg keep, so near and far limbs never merge.
uniform float recede = 0.55;
uniform float dusk = -0.12;
uniform float noon = 0.72;
// The colour the brightest facets catch and how much of it, and the light it starts at.
uniform vec4 glint = vec4(1.0, 0.99, 0.88, 0.35);
uniform float spark = 0.84;
// Flash, frost and return shimmer: a colour and how much of it.
uniform vec4 wash = vec4(1.0, 1.0, 1.0, 0.0);
// Where the body has come apart, one bit for every joint: facets across it let go and the raw ends
// show. Past zero, "apart" cuts them all.
uniform int severed = 0;
uniform float apart = 0.0;
// The share of facets that are covered in blood.
uniform float gore = 0.0;
uniform vec3 gore_ink = vec3(0.88, 0.03, 0.22);
// How far a body that stays down has darkened, so nobody takes it for a live one.
uniform float cold = 0.0;
// Something glowing hot: the bone it's on, -2 for all of them or -3 for both boots, and how hot.
uniform vec2 heat = vec2(-1.0, 0.0);
// How much nearer the eye a white-hot fist or boot is drawn, in units, so that nobody stands in front of what can
// hit them. It stays where it is in the picture.
uniform float fore = 0.0;
// 1 while the open hands hold on to something: then they come forward too. 2 brings the gun forward and the forearm that
// holds it, with the row in "sleeve".
uniform float grabs = 0.0;
uniform int sleeve = -1;
// The dark line around the silhouette: its colour, its width in pixels on a 720-high screen, and
// how far behind the feet it stands, which has to be behind the whole body. 0 wide is none.
uniform vec3 edge_ink = vec3(0.02, 0.02, 0.30);
uniform float edge = 1.5;
uniform float behind = 0.55;
// A neon line outside the dark one, only while small. 0 wide is none.
uniform vec3 halo_ink = vec3(1.0);
uniform float halo = 0.0;
// Small fighters are drawn bolder, the way small type is: a little fatter, and in the player's own
// colour but for the parts marked loud. The far leg takes a deeper one, so crossed legs stay two
// legs. It starts below `large` pixels to a unit and is complete at `small`.
uniform vec3 flag = vec3(1.0);
uniform vec3 flag_low = vec3(0.7);
uniform vec3 flag_far = vec3(0.5);
// How much light a small facet needs before it counts as lit, and how gradually it gets there.
uniform float split = 0.4;
uniform float soft = 0.07;
uniform float bold = 1.0;
uniform float swell = 1.2;
uniform float fine = 1.0;
// Small, the line also runs between a limb and anything this far behind it.
uniform float part = 0.07;
uniform float small = 50.0;
uniform float large = 110.0;
// How tall the picture is in those pixels. Only a view smaller than the screen needs another.
uniform float screen = 720.0;
// 1 paints the whole figure one flat colour, to judge its outline.
uniform vec4 cutout = vec4(0.0, 0.0, 0.0, 0.0);
varying vec3 shade;
varying vec3 middle;
varying float depth;
varying float chance;
varying float gloom;
varying float other;
varying flat float edging;
varying flat float outer;
varying flat float loud;
varying flat float dim;
varying flat float tiny;
varying flat float hot;

void vertex() {
	int row = int(UV.x + 0.5) * 3;
	// The far leg's bones, and the far boot.
	other = step(15.5, UV.x) * step(UV.x, 19.5) + step(abs(UV.x - 43.0), 0.5);
	vec4 p = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(bones[row], p), dot(bones[row + 1], p), dot(bones[row + 2], p));
	middle = CUSTOM0.rgb;
	gloom = CUSTOM0.a;
	shade = CUSTOM1.rgb;
	depth = VERTEX.z;
	// Bare bones stay clean, or they'd no longer be white.
	chance = row > 140 && row != 147 ? 2.0 : CUSTOM1.a;
	// 1 marks a facet between two pieces and 2 a raw end. Whichever doesn't belong folds away.
	// Add 4 for the dark line, 8 for a part that keeps its own colour however small it is, 16 for the
	// neon line, 32 for a part that takes the shaded colour when small and 40 for one that takes the
	// colour of the neon line. The joint is above those.
	int joint = int(UV.y + 0.5) / 64;
	float kind = UV.y - 64.0 * float(joint);
	dim = step(31.5, kind);
	kind -= 32.0 * dim;
	outer = step(15.5, kind);
	kind -= 16.0 * outer;
	loud = step(7.5, kind);
	kind -= 8.0 * loud;
	edging = step(3.5, kind);
	kind -= 4.0 * edging;
	hot = heat.y;
	if (heat.x < -2.5) {
		hot *= step(abs(UV.x - 42.5), 0.6);
	} else if (heat.x > -1.5) {
		hot *= step(abs(UV.x - heat.x), 0.5);
	}
	// All of it comes forward, the dark parts too.
	float nearer = abs(heat.x + 2.0) > 0.5 ? fore * step(0.9, hot) : 0.0;
	bool aimed = row > 14 && row < 24 || row == 132 || row == 135 || row == sleeve;
	if (grabs > 1.5 ? aimed : grabs > 0.5 && (row == 123 || row == 147)) {
		nearer = fore;
	}
	// Whatever shines by itself keeps its own colour.
	hot *= 1.0 - COLOR.a;
	bool cut = apart > 0.0 || ((severed >> joint) & 1) == 1;
	bool folded = cut ? abs(kind - 1.0) < 0.1 : kind > 1.5;
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(seen, 1.0);
	float tall = length(MODELVIEW_MATRIX[1].xyz);
	vec4 feet = PROJECTION_MATRIX * vec4(0.0, 0.0, MODELVIEW_MATRIX[3].z, 1.0);
	tiny = 1.0 - smoothstep(small, large, tall * abs(PROJECTION_MATRIX[1][1]) / feet.w * screen * 0.5);
	folded = folded || outer * (1.0 - step(0.01, halo * tiny)) > 0.5;
	if (folded) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	} else {
		vec3 way = vec3(dot(bones[row].xyz, NORMAL), dot(bones[row + 1].xyz, NORMAL), dot(bones[row + 2].xyz, NORMAL));
		way = normalize((MODELVIEW_MATRIX * vec4(way, 0.0)).xyz);
		vec2 aside = (PROJECTION_MATRIX * vec4(way.xy, 0.0, 0.0)).xy * VIEWPORT_SIZE;
		aside /= max(length(aside), 0.0001);
		// What someone carries gets a bolder line, the way a sign does.
		float line = fine * (row > 130 && row < 147 ? 1.6 : 1.0);
		// Bony fingers stay thin, or there'd be no gaps left between them.
		float fat = swell * (row > 149 ? 0.4 : 1.0);
		float push = tiny * (fat * length(way.xy) + outer * halo) + edging * edge * mix(1.0, line, tiny);
		// A part that has shrunk away would still leave its line behind, as a dot.
		push *= step(0.00001, dot(bones[row].xyz, bones[row].xyz));
		POSITION.xy += aside * push * VIEWPORT_SIZE.y / VIEWPORT_SIZE * 2.0 / screen * POSITION.w;
	}
	float deep = seen.z;
	if (edging > 0.5) {
		deep = mix(MODELVIEW_MATRIX[3].z - behind * tall, seen.z - part * tall, tiny * (1.0 - outer));
	}
	deep += nearer;
	if (deep != seen.z && !folded) {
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
	float lit = smoothstep(split - soft, split + soft, day) * (1.0 - dim);
	vec3 own = mix(mix(flag_low, flag, lit), flag_far * (0.8 + 0.2 * lit), other);
	own = mix(own, mix(COLOR.rgb, halo_ink, dim) * (0.78 + 0.30 * day), loud);
	tone = mix(tone, own, bold * tiny);
	tone = mix(tone, glint.rgb, smoothstep(spark, 1.0, light) * glint.a * day * mix(1.0, 0.5, tiny));
	tone += rim_ink * rim * pow(1.0 - facing, 3.0);
	tone = mix(tone, COLOR.rgb, COLOR.a);
	tone = mix(tone, gore_ink * (0.55 + 0.6 * day), step(chance + 0.002, gore));
	tone *= mix(vec3(1.0), vec3(0.50, 0.40, 0.58), cold);
	// Still in facets: white where the light falls, a breath of the player's own colour in the shade.
	vec3 glow = mix(mix(COLOR.rgb, flag, 0.5), vec3(1.0, 1.0, 0.92), mix(0.80, 1.0, smoothstep(dusk, noon, light)));
	tone = mix(tone, glow, hot);
	tone = mix(tone, wash.rgb, wash.a);
	tone = mix(tone, mix(edge_ink, halo_ink, outer), edging);
	tone = mix(tone, cutout.rgb, cutout.a);
	tone = clamp(tone, 0.0, 1.0);
	// Mixed in screen colour, which is what the Compatibility renderer writes.
	ALBEDO = OUTPUT_IS_SRGB ? tone : mix(tone / 12.92, pow((tone + 0.055) / 1.055, vec3(2.4)), step(0.04045, tone));
}
