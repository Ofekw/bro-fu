shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// bro.gdshader for one half of a bro who was cut through. Each half is the whole mesh again, with the other half's limbs
// put away. Its trunk ends at a plane, and whoever looks in there sees the inside of its far wall: that's where the cut
// is painted, so it's filled and has no triangles of its own. The light is the one from bro.gdshader, and so are the
// settings. What only somebody alive has is left out: the band, the light of a sword, a white-hot fist and the flash.

// Three rows per bone. Every point rides one bone; UV.x says which.
uniform vec4 bones[192];
uniform vec3 sun = vec3(-0.35, 0.65, 0.68);
uniform vec3 rim_ink = vec3(0.75, 0.95, 1.0);
uniform float rim = 0.25;
uniform vec3 tiers = vec3(-0.34, 0.16, 0.70);
uniform float soft = 0.05;
uniform float shaded = 0.34;
uniform vec3 deepest = vec3(0.66, 0.60, 0.84);
uniform vec2 planed = vec2(60.0, 130.0);
uniform vec4 glint = vec4(1.0, 0.99, 0.88, 0.20);
uniform float spark = 0.90;
uniform int severed = 0;
uniform float gore = 0.0;
uniform vec3 gore_ink = vec3(0.88, 0.03, 0.22);
uniform float cold = 0.0;
uniform float dead = 0.0;
uniform vec3 edge_ink = vec3(0.035, 0.02, 0.10);
uniform float edge = 1.25;
uniform float share = 0.0075;
uniform float part = 0.07;
uniform float specks = 72.0;
uniform float swell = 0.8;
uniform float small = 50.0;
uniform float large = 110.0;
uniform float screen = 720.0;
uniform vec4 cutout = vec4(0.0, 0.0, 0.0, 0.0);
// The cut, in the body's own space: which way is into this half, and how far that is from the middle. The bones that end
// at it, one bit each, and those of cloth, which ends at a plane of its own and isn't filled with anything. Whether the
// body was mirrored, which turns its triangles inside out.
uniform vec4 slit = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 hem = vec4(0.0, 1.0, 0.0, 0.0);
uniform ivec2 trunk = ivec2(7, 0);
uniform ivec2 cloth = ivec2(0);
uniform float mirrored = 0.0;
// The middle of the cut, and how far from there there's still something to cut, in units.
uniform vec3 core = vec3(0.0);
uniform float girth = 0.25;
// What he's made of, from the middle to the skin, and how thick the first and the last of it are, in units.
uniform vec3 bone_ink = vec3(1.0, 0.93, 0.80);
uniform vec3 inner_ink = vec3(0.58, 0.02, 0.10);
uniform vec3 outer_ink = vec3(0.88, 0.10, 0.16);
uniform float marrow = 0.036;
uniform float rind = 0.06;
// How hot the edge still is, and how wide it glows: on a 720-high screen, and for close-ups as a share of a unit.
uniform float sear = 0.0;
uniform vec2 glow = vec2(1.6, 0.022);
const vec3 WHITE_HOT = vec3(1.0, 0.98, 0.88);
const vec3 ORANGE_HOT = vec3(1.0, 0.45, 0.08);
varying vec3 shade;
varying vec3 middle;
varying float depth;
varying float chance;
varying float gloom;
varying vec3 plane;
varying float within;
// Whether it ends at the cut: as a part of the trunk, and as cloth.
varying vec2 cuts;
varying flat float eye_side;
varying flat vec3 centre;
varying flat float edging;
varying flat float coarse;
varying flat float unit;
varying flat float tall;

void vertex() {
	int bone = int(UV.x + 0.5);
	int row = bone * 3;
	vec4 p = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(bones[row], p), dot(bones[row + 1], p), dot(bones[row + 2], p));
	middle = CUSTOM0.rgb;
	gloom = CUSTOM0.a;
	shade = CUSTOM1.rgb;
	chance = CUSTOM1.a;
	depth = VERTEX.z;
	cuts.x = float((bone < 32 ? trunk.x >> bone : trunk.y >> (bone - 32)) & 1);
	cuts.y = float((bone < 32 ? cloth.x >> bone : cloth.y >> (bone - 32)) & 1);
	within = dot(cuts.y > 0.5 ? hem : slit, vec4(VERTEX, 1.0));
	centre = (MODELVIEW_MATRIX * vec4(core, 1.0)).xyz;
	eye_side = -dot(slit.xyz, inverse(mat3(MODELVIEW_MATRIX)) * centre);
	// What folds away, and what is a line, a speck or a raw end: see bro.gdshader. The band always does.
	int joint = int(UV.y + 0.5) / 64;
	float kind = UV.y - 64.0 * float(joint);
	kind -= 32.0 * step(31.5, kind);
	float outer = step(15.5, kind);
	kind -= 16.0 * outer;
	float speck = step(7.5, kind);
	kind -= 8.0 * speck;
	edging = step(3.5, kind);
	kind -= 4.0 * edging;
	bool loose = ((severed >> joint) & 1) == 1;
	bool folded = (loose ? abs(kind - 1.0) < 0.1 : kind > 1.5) || outer > 0.5;
	float left = step(0.00001, dot(bones[row].xyz, bones[row].xyz));
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(seen, 1.0);
	tall = length(MODELVIEW_MATRIX[1].xyz);
	vec4 feet = PROJECTION_MATRIX * vec4(0.0, 0.0, MODELVIEW_MATRIX[3].z, 1.0);
	float size = tall * abs(PROJECTION_MATRIX[1][1]) / feet.w * 0.5;
	unit = size * screen;
	coarse = 1.0 - smoothstep(planed.x, planed.y, size * VIEWPORT_SIZE.y);
	folded = folded || speck > 0.5 && kind < 0.5 && unit < specks;
	vec3 face = CUSTOM2.xyz * 255.0 - 128.0;
	face = vec3(dot(bones[row].xyz, face), dot(bones[row + 1].xyz, face), dot(bones[row + 2].xyz, face));
	plane = normalize((MODEL_MATRIX * vec4(face, 0.0)).xyz);
	if (folded) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	} else {
		vec3 way = vec3(dot(bones[row].xyz, NORMAL), dot(bones[row + 1].xyz, NORMAL), dot(bones[row + 2].xyz, NORMAL));
		way = normalize((MODELVIEW_MATRIX * vec4(way, 0.0)).xyz);
		vec2 aside = (PROJECTION_MATRIX * vec4(way.xy, 0.0, 0.0)).xy * VIEWPORT_SIZE;
		aside /= max(length(aside), 0.0001);
		float push = (1.0 - smoothstep(small, large, unit)) * swell * length(way.xy);
		push += edging * max(edge, share * unit);
		push *= left;
		POSITION.xy += aside * push * VIEWPORT_SIZE.y / VIEWPORT_SIZE * 2.0 / screen * POSITION.w;
		if (edging > 0.5) {
			vec4 back = PROJECTION_MATRIX * vec4(0.0, 0.0, seen.z - part * tall, 1.0);
			POSITION.z = back.z / back.w * POSITION.w;
		}
	}
}

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	n *= sign(dot(n, VIEW));
	bool front = FRONT_FACING == (mirrored < 0.5);
	bool trunked = cuts.x > 0.01;
	// The dark line goes a little past the cut, so there's one along that too.
	if ((trunked || cuts.y > 0.01) && within < -edging * max(edge, share * unit) / unit) {
		discard;
	}
	// Where whoever looks in there looks through the cut. A strap that hangs away from him behind it has an inside as well, and
	// a dark line round that, but there's nothing in it.
	bool into = trunked && eye_side < 0.0;
	vec3 spot = into ? VERTEX * (eye_side / (eye_side - within)) : VERTEX;
	float off = length(spot - centre) / tall;
	if (into && off > girth && (!front || edging > 0.5 && spot.z < centre.z + 0.25 * girth * tall)) {
		discard;
	}
	vec3 tone = edge_ink;
	if (front && edging < 0.5) {
		float facing = clamp(dot(n, VIEW), 0.0, 1.0);
		n = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		n = normalize(mix(n, plane, coarse));
		float light = dot(n, normalize(sun));
		float away = gloom * (1.0 - smoothstep(-0.16, -0.02, depth));
		vec3 lit = smoothstep(tiers - soft, tiers + soft, vec3(light - shaded * away));
		tone = mix(mix(mix(shade * deepest, shade, lit.x), middle, lit.y), COLOR.rgb, lit.z);
		tone *= mix(0.90 + 0.16 * smoothstep(-0.7, 1.0, light), 1.0, coarse);
		tone = mix(tone, glint.rgb, smoothstep(spark, 1.0, light) * glint.a);
		tone += rim_ink * rim * pow(1.0 - facing, 3.0) * (1.0 - coarse);
		tone = mix(tone, COLOR.rgb, COLOR.a);
		tone = mix(tone, dot(tone, vec3(0.30, 0.59, 0.11)) * vec3(0.84, 0.96, 0.98) + vec3(0.02, 0.05, 0.06), dead);
		tone = mix(tone, gore_ink * (0.62 + 0.45 * lit.y), step(chance + 0.002, gore));
		tone *= mix(vec3(1.0), vec3(0.50, 0.40, 0.58), cold);
		float near = within / max(glow.x / unit, glow.y);
		if (trunked && near < sear) {
			tone = mix(ORANGE_HOT, WHITE_HOT, step(near, sear * 0.6) * smoothstep(0.35, 0.75, sear));
		}
	} else if (!front) {
		// The inside of something. It's the cut if one looks in through that, and otherwise nothing that anybody should see.
		if (edging > 0.5 || !into) {
			discard;
		}
		float wall = length(VERTEX - spot) / tall;
		tone = off < marrow ? bone_ink : wall < rind || off > girth * 0.72 ? outer_ink : inner_ink;
		tone *= mix(vec3(1.0), vec3(0.50, 0.40, 0.58), cold);
		if (wall < sear * 0.6 * max(glow.x / unit, glow.y)) {
			tone = mix(ORANGE_HOT, WHITE_HOT, smoothstep(0.35, 0.75, sear));
		}
	}
	tone = mix(tone, cutout.rgb, cutout.a);
	tone = clamp(tone, 0.0, 1.0);
	// Mixed in screen colour, which is what the Compatibility renderer writes.
	ALBEDO = OUTPUT_IS_SRGB ? tone : mix(tone / 12.92, pow((tone + 0.055) / 1.055, vec3(2.4)), step(0.04045, tone));
}
