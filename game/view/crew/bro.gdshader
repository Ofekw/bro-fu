shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

// facet.gdshader for the bros. The mesh and the settings are the same, so whatever can be done to a fighter can be done
// to them. But a bro keeps its natural colours at every size: the player's colour is only in the light a sword throws on
// whoever holds it, and in the band round somebody whose sword is gone.

// Three rows per bone. Every point rides one bone; UV.x says which.
uniform vec4 bones[192];
uniform vec3 sun = vec3(-0.35, 0.65, 0.68);
uniform vec3 rim_ink = vec3(0.75, 0.95, 1.0);
uniform float rim = 0.25;
// How much light it takes to leave each of the lower three tones, how gradually, and how much of it the far arm and leg
// lose, so near and far limbs never merge.
uniform vec3 tiers = vec3(-0.34, 0.16, 0.70);
uniform float soft = 0.05;
uniform float shaded = 0.34;
// What the deepest tone keeps of the third one.
uniform vec3 deepest = vec3(0.66, 0.60, 0.84);
// Whole planes are lit instead of single facets as long as the window has no more than this many pixels to a unit. From
// the second number on every facet is lit by itself.
uniform vec2 planed = vec2(60.0, 130.0);
// The colour the brightest facets catch and how much of it, and the light it starts at.
uniform vec4 glint = vec4(1.0, 0.99, 0.88, 0.20);
uniform float spark = 0.90;
// Flash, frost and return shimmer: a colour and how much of it.
uniform vec4 wash = vec4(1.0, 1.0, 1.0, 0.0);
// Where the body has come apart, one bit for every joint: facets across it let go and the raw ends show. Past zero,
// "apart" cuts them all.
uniform int severed = 0;
uniform float apart = 0.0;
// The share of facets that are covered in blood.
uniform float gore = 0.0;
uniform vec3 gore_ink = vec3(0.88, 0.03, 0.22);
// How far a body that stays down has darkened, so nobody takes it for a live one, and how far the colour has gone out of
// somebody undead.
uniform float cold = 0.0;
uniform float dead = 0.0;
// Something glowing hot: the bone it's on, -2 for all of them, -3 for both boots or -4 for no more than their soles, and
// how hot.
uniform vec2 heat = vec2(-1.0, 0.0);
// How much nearer the eye a white-hot fist or boot is drawn, in units, so that nobody stands in front of what can hit
// them. While the open hands hold on to something ("grabs") they come forward too.
uniform float fore = 0.0;
uniform float grabs = 0.0;
// The dark line round the body and between its parts: its colour, how wide it is on a 720-high screen and, for close-ups,
// what share of a unit. It stands this far behind each part, and the band behind the whole body.
uniform vec3 edge_ink = vec3(0.035, 0.02, 0.10);
uniform float edge = 1.25;
uniform float share = 0.0075;
uniform float part = 0.07;
uniform float behind = 0.55;
// The player's colour. "halo" is how much of the band shows, "band" its width in those pixels and as a share of a unit.
uniform vec3 halo_ink = vec3(1.0);
uniform float halo = 0.0;
uniform vec2 band = vec2(2.8, 0.022);
// The moon's line round somebody all in black: its colour, and how much of that band it takes while the player's own doesn't
// show. It's only for play size. Up close anybody can see him.
uniform vec4 moon = vec4(0.0);
// The sword's light: where the beam starts and ends, how far its light reaches and how bright it is. At play size that light
// is how to tell whose bro this is, so all of him has some of it: "aglow" is how much of the player's colour is on whatever
// is far from the beam or faces away from it, and on what's right in front of it. Up close he keeps his own colours, and
// only what faces the beam nearby catches its light: "beam_near" and "modest" instead.
uniform vec3 beam_from = vec3(0.0);
uniform vec3 beam_to = vec3(0.0);
uniform float beam_far = 1.2;
uniform float beam_near = 0.5;
uniform float beam_on = 0.0;
uniform vec2 aglow = vec2(0.09, 0.42);
uniform vec2 modest = vec2(0.0, 0.46);
// Decoration too small to be more than specks isn't drawn below this many pixels to a unit.
uniform float specks = 72.0;
// Small, everybody is drawn a little fatter, the way small type is. It starts below "large" pixels to a unit.
uniform float swell = 0.8;
uniform float small = 50.0;
uniform float large = 110.0;
// And a hilt that small is drawn this many times as thick, thicker by this much on top, and with this many times as much
// of its pommel out behind the fist: the metal is what makes it a sword and not a stick of light.
uniform vec3 stout = vec3(1.3, 0.012, 1.5);
// How tall the picture is in those pixels. Only a view smaller than the screen needs another.
uniform float screen = 720.0;
// 1 paints the whole figure one flat colour, to judge its outline.
uniform vec4 cutout = vec4(0.0, 0.0, 0.0, 0.0);
varying vec3 shade;
varying vec3 middle;
varying float depth;
varying float chance;
varying float gloom;
varying vec3 plane;
varying vec3 ray;
varying float close;
varying flat float edging;
varying flat float outer;
varying flat float coarse;
varying flat float hot;
varying float lofty;
varying flat float big;

void vertex() {
	int row = int(UV.x + 0.5) * 3;
	float tall = length(MODELVIEW_MATRIX[1].xyz);
	vec4 feet = PROJECTION_MATRIX * vec4(0.0, 0.0, MODELVIEW_MATRIX[3].z, 1.0);
	float size = tall * abs(PROJECTION_MATRIX[1][1]) / feet.w * 0.5;
	float unit = size * screen;
	big = smoothstep(small + 20.0, large, unit);
	vec4 p = vec4(VERTEX, 1.0);
	if (row == 132 || row == 165) {
		vec3 more = mix(stout, vec3(1.0, 0.0, 1.0), big);
		p.yz *= more.x + more.y / max(length(p.yz), 0.001);
		// One with light at both ends has another hilt behind it instead: see hilts.gd.
		p.x *= p.x < 0.0 && fract(UV.x) < 0.1 ? more.z : 1.0;
	}
	VERTEX = vec3(dot(bones[row], p), dot(bones[row + 1], p), dot(bones[row + 2], p));
	middle = CUSTOM0.rgb;
	gloom = CUSTOM0.a;
	shade = CUSTOM1.rgb;
	chance = CUSTOM1.a;
	depth = VERTEX.z;
	// 1 marks a facet between two pieces and 2 a raw end. Whichever doesn't belong folds away. Add 4 for the dark line
	// and 16 for the band. The 8 and 32 of facet.gdshader mean nothing here. The joint is above those.
	int joint = int(UV.y + 0.5) / 64;
	float kind = UV.y - 64.0 * float(joint);
	kind -= 32.0 * step(31.5, kind);
	outer = step(15.5, kind);
	kind -= 16.0 * outer;
	float speck = step(7.5, kind);
	kind -= 8.0 * speck;
	edging = step(3.5, kind);
	kind -= 4.0 * edging;
	hot = heat.y;
	// How high it is on a boot of which only the sole glows. Every facet has its own idea of where that ends.
	lofty = 0.0;
	if (heat.x < -2.5) {
		hot *= step(abs(UV.x - 42.5), 0.6);
		lofty = heat.x < -3.5 ? max(p.y + 0.09 * (CUSTOM1.a - 0.5), 0.002) : 0.0;
	} else if (heat.x > -1.5) {
		hot *= step(abs(UV.x - heat.x), 0.5);
	}
	float nearer = abs(heat.x + 2.0) > 0.5 ? fore * step(0.9, hot) : 0.0;
	if (grabs > 0.5 && (row == 123 || row == 147)) {
		nearer = fore;
	}
	// Whatever shines by itself keeps its own colour.
	hot *= 1.0 - COLOR.a;
	bool cut = apart > 0.0 || ((severed >> joint) & 1) == 1;
	bool folded = (cut ? abs(kind - 1.0) < 0.1 : kind > 1.5) || outer > 0.5 && max(halo, moon.a) < 0.01;
	// A part that has shrunk away leaves no line behind, not even a dot. It stays where it is all the same: skin runs
	// across the joints, and the rest of a facet may still be there to see.
	float left = step(0.00001, dot(bones[row].xyz, bones[row].xyz));
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(seen, 1.0);
	coarse = 1.0 - smoothstep(planed.x, planed.y, size * VIEWPORT_SIZE.y);
	folded = folded || speck > 0.5 && kind < 0.5 && unit < specks;
	vec3 face = CUSTOM2.xyz * 255.0 - 128.0;
	face = vec3(dot(bones[row].xyz, face), dot(bones[row + 1].xyz, face), dot(bones[row + 2].xyz, face));
	plane = normalize((MODEL_MATRIX * vec4(face, 0.0)).xyz);
	vec3 beam = beam_to - beam_from;
	vec3 across = beam_from + beam * clamp(dot(VERTEX - beam_from, beam) / max(dot(beam, beam), 0.0001), 0.0, 1.0) - VERTEX;
	close = 1.0 - smoothstep(0.05, mix(beam_far, beam_near, big), length(across));
	// A face has to stay a face, and from across the room most of all. The head, his hat and all of his face: see
	// physique.gd and bro.gd.
	int bone = row / 3;
	if (bone == 3 || bone == 20 || bone == 21 || bone > 44 && bone < 53) {
		close *= mix(0.4, 0.3, big);
	}
	// Metal in the color of its own light is no metal any more once it is only a few pixels long.
	if (bone == 44 || bone == 55) {
		close *= mix(0.25, 1.0, big);
	}
	ray = (MODEL_MATRIX * vec4(across, 0.0)).xyz;
	if (folded) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	} else {
		vec3 way = vec3(dot(bones[row].xyz, NORMAL), dot(bones[row + 1].xyz, NORMAL), dot(bones[row + 2].xyz, NORMAL));
		way = normalize((MODELVIEW_MATRIX * vec4(way, 0.0)).xyz);
		vec2 aside = (PROJECTION_MATRIX * vec4(way.xy, 0.0, 0.0)).xy * VIEWPORT_SIZE;
		aside /= max(length(aside), 0.0001);
		float push = (1.0 - smoothstep(small, large, unit)) * swell * length(way.xy);
		push += edging * max(edge, share * unit) + outer * max(halo, moon.a * (1.0 - big)) * max(band.x, band.y * unit);
		push *= left;
		POSITION.xy += aside * push * VIEWPORT_SIZE.y / VIEWPORT_SIZE * 2.0 / screen * POSITION.w;
	}
	float deep = seen.z;
	if (edging > 0.5) {
		deep = outer > 0.5 ? MODELVIEW_MATRIX[3].z - behind * tall : seen.z - part * tall;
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
	n = normalize(mix(n, plane, coarse));
	float light = dot(n, normalize(sun));
	float away = gloom * (1.0 - smoothstep(-0.16, -0.02, depth));
	vec3 lit = smoothstep(tiers - soft, tiers + soft, vec3(light - shaded * away));
	vec3 tone = mix(mix(mix(shade * deepest, shade, lit.x), middle, lit.y), COLOR.rgb, lit.z);
	// Up close no two facets are quite alike.
	tone *= mix(0.90 + 0.16 * smoothstep(-0.7, 1.0, light), 1.0, coarse);
	tone = mix(tone, glint.rgb, smoothstep(spark, 1.0, light) * glint.a);
	tone += rim_ink * rim * pow(1.0 - facing, 3.0) * (1.0 - coarse);
	tone = mix(tone, COLOR.rgb, COLOR.a);
	// The light of the sword, in steps as well. Only a lamp outshines it.
	float fall = close * clamp(dot(n, normalize(ray)) * mix(0.75, 1.10, big) + mix(0.36, 0.0, big), 0.0, 1.0);
	fall = (step(0.12, fall) + step(0.34, fall) + step(0.60, fall)) / 3.0;
	vec2 shine = beam_on * mix(aglow, modest, big);
	float tint = mix(shine.x, shine.y, fall) * (1.0 - smoothstep(0.6, 1.0, COLOR.a));
	tone = mix(tone, halo_ink * (0.66 + 0.60 * dot(tone, vec3(0.30, 0.59, 0.11))), tint);
	tone = mix(tone, dot(tone, vec3(0.30, 0.59, 0.11)) * vec3(0.84, 0.96, 0.98) + vec3(0.02, 0.05, 0.06), dead);
	tone = mix(tone, gore_ink * (0.62 + 0.45 * lit.y), step(chance + 0.002, gore));
	tone *= mix(vec3(1.0), vec3(0.50, 0.40, 0.58), cold);
	// White, then a stretch in the player's colour, and then it's the boot he always wears.
	vec3 blaze = mix(mix(COLOR.rgb, halo_ink, 0.5), vec3(1.0, 1.0, 0.92), mix(0.80, 1.0, lit.y));
	if (lofty > 0.0) {
		// A sole takes on his colour while he winds up, and burns white as soon as it can hit somebody.
		float above = step(0.115, lofty);
		float full = smoothstep(0.5, 0.9, hot);
		tone = mix(tone, mix(halo_ink, blaze, (1.0 - above) * full), mix(min(1.0, hot * 1.9), 0.7 * full, above) * step(lofty, 0.21));
	} else {
		tone = mix(tone, blaze, hot);
	}
	tone = mix(tone, wash.rgb, wash.a);
	tone = mix(tone, mix(edge_ink, halo < 0.01 ? moon.rgb : halo_ink, outer), edging);
	tone = mix(tone, cutout.rgb, cutout.a);
	tone = clamp(tone, 0.0, 1.0);
	// Mixed in screen colour, which is what the Compatibility renderer writes.
	ALBEDO = OUTPUT_IS_SRGB ? tone : mix(tone / 12.92, pow((tone + 0.055) / 1.055, vec3(2.4)), step(0.04045, tone));
}
