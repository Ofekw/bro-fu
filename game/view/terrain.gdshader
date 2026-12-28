shader_type spatial;
render_mode unshaded;
// The rock people fight on. Its big faces are flat sheets as wide as the screen, cut to shape
// here by a small copy of the ground's cells, so a hole needs no new mesh. Only the edges and the
// walls are real geometry.
//
// UV.y is the height in the rock's layers, in pixels from the top of the map, and a corner's
// colour covers those layers by as much as its alpha. The sheets are the same for every map, so
// theirs is always that of a level one. UV.x says what the face is. From 0 up it's
// an edge or a wall, the whole part one of the tone rows and the fraction half of how much it
// glows. Row 8 is for edges that hide the layers completely: there UV.y is 1 along a hot line and 0
// away from it. Below 0 it's the front sheet, with -1 for the first tone row. At -20 it's the sheet at
// the back of the caves, and from -31 down it's the end of the rock, tone rows again, which shows
// while the map turns.
//
// UV2 is the middle of a ledge, and 0 for most of the rest. While the block behind the fight turns, all
// the rock lies bare: broad bands in plain light. Its y is 1 for whatever has something to do with that,
// plus how far it comes forward. Its x says what becomes of the colour over the layers: at 0 it shows up,
// at 1 it goes away, and at 2 it only stays where a cave is.

#include "res://game/view/light.gdshaderinc"
#include "res://game/view/lamps.gdshaderinc"

const float ROWS = 9.0; // the last one has the broad bands
const float PIXELS = 32.0;
// How far behind the edges the front lies.
const float FRONT = 0.36;
// How much the facets of bare rock differ.
const float RELIEF = 0.45;
// How far below its edge the front catches the shade of it, in pixels.
const float SHADE = 16.0;
// How high the rock is when the canyon lies on its back, in pixels, and how deep it is while it stands.
const float TALL = 40.0;
const float DEEP = 2.09;

uniform sampler2D cells : filter_linear, repeat_enable; // r is rock, g its kind, b the back of a cave
uniform sampler2D strata : filter_linear, repeat_enable; // alpha marks what glows by itself
uniform vec2 origin;
uniform vec2 extent;
uniform float down; // which way things fall: 1, or -1 when the world is upside down
uniform float crisp; // 1 keeps the layers' edges sharp however near the camera is
uniform vec4 shade;
uniform vec2 grain = vec2(0.2, 0.78); // how far round a facet of the front turns for none of the light, and for all of it
uniform float hot; // how strongly a line burns along edges that glow
uniform vec4 vein; // where bedrock starts; it glows as far as its alpha passes 1
uniform vec3 hub; // where the whole side stands, which is nowhere until it turns
uniform vec4 ends = vec4(-1000000.0, 1000000.0, -1000000.0, 1000000.0); // where the edges stop to either side, then the front and all behind it, in map pixels
uniform vec4 bounds = vec4(-1000000.0, 1000000.0, 0.0, 0.0); // the first and last row that show, then the stretch in the middle that's left out
uniform vec3 fold = vec3(0.0, 0.0, 1.0); // ledges between these two are this much of their size
uniform float bare; // how far the rock has come out into plain light, while the block turns
uniform vec4 shady; // what bare rock leans towards by its alpha where it's turned away from the light
uniform vec4 sunny; // and where it's lit
uniform vec2 upright; // how layers that stand on end change across the map, and what they start from: 0 if they lie flat
uniform float upended; // 1 if the canyon stands on its head, and its layers with it
uniform float lies; // how far the rock has taken on the colours of the canyon on its back, which are the ones in upland.gdshader
uniform vec3 lying_low : source_color;
uniform vec3 lying_top : source_color;
uniform vec3 lying_side : source_color;
uniform vec3 lying_far : source_color;
uniform vec4 lying_lip : source_color;
uniform vec4 lying_bands[5];
uniform vec4 lying_pits[4];
uniform vec3 lying_sunny;
uniform vec3 lying_shady;
uniform vec3 lying_shade : source_color;
uniform vec3 lying_lift : source_color;
uniform int lying_hills; // which of the three looks those have there

varying vec3 spot; // in map pixels, and how far behind the fight
varying float high; // in the layers, but for what changes across the map
varying flat float across;
varying flat vec2 above; // how far to look for the edge over a spot
varying flat vec3 kind; // tone row, glow, and 0 for edges, 1 for the front, 2 for the back, 3 for the end and 4 for the block's wall
varying flat vec4 ray; // how far light travels across the map to get this deep, and a step off the wall
varying flat vec3 gain;
varying flat vec3 lift;
varying vec4 lamp; // the light of whatever burns near by
varying flat vec3 slant; // which way it looks: right, up the map and towards the viewer

// How far the layers sag, which goes round with the map.
float sag(float share) {
	return abs(fract(share * 3.0) * 2.0 - 1.0) * 4.0 + abs(fract(share * 8.0 + 0.3) * 2.0 - 1.0) * 2.0;
}

// The layers of a cliff, and those of a wall somebody has blasted.
vec3 lying_layer(float tall, float soft) {
	vec3 color = lying_bands[0].rgb;
	for (int i = 1; i < 5; i++) {
		color = mix(color, lying_bands[i].rgb, smoothstep(-soft, soft, tall - lying_bands[i - 1].a));
	}
	return color;
}

vec3 lying_pit(float share, float soft) {
	vec3 color = lying_pits[0].rgb;
	for (int i = 1; i < 4; i++) {
		color = mix(color, lying_pits[i].rgb, smoothstep(-soft, soft, share - lying_pits[i - 1].a));
	}
	return color;
}

// What the rock looks like once the canyon lies on its back: the front is the high ground then, the backs of the caves
// are the low ground and the walls between them are cliffs.
vec3 lying(vec3 at, vec3 way, vec3 what, float tall, float soft) {
	float tone = fract(dot(way, vec3(173.3, 317.7, 71.9))) - 0.5;
	vec3 color = (what.z < 1.5 ? lying_top : lying_low) * (1.0 + tone * 0.05);
	float facing = 1.0;
	if (what.z < 0.5) {
		way.xy = normalize(way.xy + 0.0001);
		float front = smoothstep(0.3, 0.42, -way.y);
		color = mix(mix(lying_side, lying_far, smoothstep(0.42, 0.54, way.y)), lying_layer(tall, soft), lying_hills > 0 ? 1.0 : front);
		color = mix(color, lying_lip.rgb, smoothstep(-soft, soft, tall - TALL + lying_lip.a) * front);
		if (lying_hills == 2) {
			color = mix(color, mix(lying_low, lying_top, tall / TALL), smoothstep(-0.2, 0.2, dot(way.xy, vec2(1.3, 1.4))));
		}
		if (what.x > 7.5) {
			color = lying_pit(tall / TALL, soft / TALL);
		}
		color *= 1.0 + tone * 0.1;
		if (lying_hills == 0 || what.x > 7.5) {
			facing = smoothstep(0.05, 0.75, dot(normalize(vec3(way.xy, 0.55)), lying_sunny) + tone * 0.2);
		}
	}
	// Whatever cliff is higher than the way to the light is in it. They start a little inside the edge of the rock.
	float hidden = -8.0;
	for (int i = 1; i <= 7; i++) {
		float ahead = float(i) * 13.0;
		float rock = textureLod(cells, (at.xy + lying_shady.xy * ahead - origin) / extent, 0.0).r;
		hidden = max(hidden, TALL * rock - tall - (ahead + 24.0) * lying_shady.z);
	}
	facing *= mix(1.0, lying_hills == 2 ? 1.0 : 0.36, smoothstep(2.0, 4.0, hidden));
	return color * mix(lying_shade, vec3(1.0), facing) + lying_lift * (1.0 - facing);
}

void vertex() {
	// A side that's turning loses its depth towards its edge, but the light on it stays the same.
	mat3 turn = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	// However often the map repeats, count on from where its first copy starts.
	float lap = dot(MODEL_MATRIX[3].xyz - hub, turn[0]);
	float middle = (UV2.x + lap) * PIXELS;
	if (UV2.y < 0.0 && middle > fold.x && middle < fold.y) {
		VERTEX = mix(vec3(UV2, 0.0), VERTEX, fold.z);
	}
	if (UV2.y > 0.0) {
		COLOR.a *= abs(min(UV2.x, 1.0) - bare);
		VERTEX.z += (UV2.y - 1.0) * bare;
	}
	spot = vec3((VERTEX.x + lap) * PIXELS, -VERTEX.y * PIXELS, -VERTEX.z);
	slant = NORMAL;
	if (lies > 0.0) {
		// It ends up as high as the lying ground is there, and without the ridge along its edge.
		float past = VERTEX.z + FRONT;
		VERTEX.z = past * mix(1.0, past < 0.0 ? TALL / PIXELS / DEEP : 0.0, smoothstep(0.0, 1.0, lies)) - FRONT;
	}
	kind = vec3(floor(UV.x + 0.001), fract(UV.x + 0.001) * 2.0, 0.0);
	if (UV.x < -30.0) {
		kind = vec3(-31.0 - UV.x, 0.0, 3.0);
	} else if (UV.x < -10.0) {
		kind = vec3(0.0, 0.0, 2.0);
	} else if (UV.x < 0.0) {
		kind = vec3(-1.0 - UV.x, 0.0, 1.0);
	} else if (UV2.y > 0.0 && UV2.x > 1.5) {
		kind.z = 4.0;
	}
	high = UV.y;
	across = 0.0;
	if (upright.x != 0.0 && kind.z > 0.5 && kind.z < 2.5) {
		// What's down from the middle of a canyon on its side was left or right of it.
		vec2 at = spot.xy - origin;
		high += upright.y - at.y + sag(0.5 + upright.x * (extent.y * 0.5 - at.y) / extent.x) - sag(at.x / extent.x);
		across = upright.x;
	}
	if (upended > 0.5 && kind.z > 0.5 && kind.z < 2.5) {
		vec2 at = spot.xy - origin;
		high += extent.y - 8.0 - 2.0 * at.y + sag(1.0 - at.x / extent.x) - sag(at.x / extent.x);
	}
	vec3 up = transpose(turn) * vec3(0.0, down, 0.0);
	above = vec2(up.x, -up.y) * SHADE;
	// Whatever people stand on is lit, so the light comes from below when they fall upwards.
	vec3 sun = transpose(turn) * look_key;
	// It only grazes one side of the block, where a shadow would fall apart into stripes if it were any longer.
	ray.xy = vec2(sun.x, -sun.y * down) / max(sun.z, mix(0.2, 0.6, bare)) * PIXELS;
	ray.zw = kind.z > 0.5 ? vec2(0.0) : normalize(vec2(NORMAL.x, -NORMAL.y) + 0.0001) * 4.0;
	vec3 own;
	vec3 added;
	vec3 facet = normalize(turn * vec3(NORMAL.x, NORMAL.y * down, NORMAL.z));
	bool face = kind.z > 0.5 && kind.z < 1.5;
	float facing = face ? smoothstep(grain.x, grain.y, dot(facet, look_key) * 0.5 + 0.5) : look_facing(facet);
	look_shade(facing, -(MODEL_MATRIX * vec4(VERTEX, 1.0)).z, own, added);
	if (kind.z < 1.5 || kind.z > 2.5) {
		// Each side of the block has one light all over, and its facets only stray from that a little.
		bool broad = face || kind.z > 3.5;
		vec4 tint = mix(shady, sunny, smoothstep(0.4, 0.95, look_facing(broad ? turn[2] : facet)));
		float relief = broad ? 1.0 + RELIEF * dot(facet - turn[2], look_key) : 1.0;
		own = mix(own, vec3((1.0 - tint.a) * relief), bare);
		added = mix(added, tint.rgb * tint.a * relief, bare);
	}
	gain = own;
	lift = added;
	lamp = vec4(0.0);
	if (lamps > 0) {
		// Neon runs on from one facet to the next, so the light in it doesn't care which way they look.
		lamp = lamp_light((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, turn * (kind.z < 0.5 ? normalize(NORMAL) : vec3(0.0, 0.0, 1.0)));
	}
}

void fragment() {
	vec2 at = (spot.xy - origin) / extent;
	vec4 cell = textureLod(cells, at, 0.0);
	float level = high + across * mod(spot.x - origin.x, extent.x);
	float soft = max(fwidth(level), 0.001);
	// What the rock is made of here: 1 is dirt, 2 is hard and 3 is bedrock.
	float grade = 3.0 * cell.g / max(cell.r, 0.001);
	float border = abs(grade - 2.5) / max(fwidth(grade), 0.0001) * fwidth(spot.y);
	bool front = kind.z > 0.5 && kind.z < 1.5;
	bool wall = kind.z > 3.5;
	bool end = kind.z > 2.5 && !wall;
	// At a corner of the block the edges of both sides stand out from their fronts and meet.
	vec2 stops = mix(ends.xy, ends.zw, clamp(spot.z / FRONT, 0.0, 1.0));
	if (spot.x < stops.x || spot.x > stops.y || spot.y < bounds.x || spot.y > bounds.y || (spot.x > bounds.z && spot.x < bounds.w)) {
		discard;
	}
	if (end) {
		// Walls lean out as they go back, so the end widens with them.
		vec2 lean = vec2(0.0, 2.5 * spot.z / extent.y);
		if (max(textureLod(cells, at + lean, 0.0).r, textureLod(cells, at - lean, 0.0).r) < 0.5) {
			discard;
		}
	} else if (front ? cell.r < 0.95 : kind.z > 1.5 && !wall && cell.r + cell.b < 0.5) {
		discard;
	}
	float line = floor(level + 0.5);
	level = mix(level, line + clamp((level - line) / soft, -0.5, 0.5), crisp);
	vec4 band = textureLod(strata, vec2(level / extent.y, (kind.x + 0.5) / ROWS), 0.0);
	if (bare > 0.0) {
		// Halfway between two hues lies mud, so there's little time for that.
		band = mix(band, textureLod(strata, vec2(level / extent.y, 1.0 - 0.5 / ROWS), 0.0), smoothstep(0.3, 0.7, bare));
	}
	vec3 base = mix(band.rgb, COLOR.rgb, COLOR.a);
	float glow = mix(band.a, kind.y, COLOR.a);
	if (kind.x > 7.5) {
		// Hotter than its colour is what that colour turns to when it gets too bright.
		vec3 less = 1.0 - base;
		base = mix(base, 1.0 - 0.5 * less * less * less, hot * smoothstep(0.62, 0.74, high));
	}
	float hollow = 0.0;
	if (wall && at.y > 0.0 && at.y < 1.0) {
		// The wall comes nearer than the backs of the caves, but they stay as dark as they were.
		hollow = smoothstep(0.4, 0.6, cell.b);
		base = mix(base, COLOR.rgb, hollow);
		glow *= 1.0 - hollow;
	}
	float cover = 0.0;
	float dark = 0.0;
	if (front || end) {
		float bed = smoothstep(2.4, 2.6, grade) * (1.0 - bare);
		float edge = smoothstep(2.0, 1.0, border) * (1.0 - bare);
		base = mix(mix(base, COLOR.rgb, bed), vein.rgb, edge);
		glow = mix(glow * (1.0 - bed), clamp(vein.a - 1.0, 0.0, 1.0), edge);
		cover = 1.0 - textureLod(cells, at + above / extent, 0.0).r;
	} else {
		// Rock between here and the light throws its shadow on whatever lies behind the front.
		for (int i = 0; i < 5; i++) {
			vec2 past = spot.xy + ray.zw + ray.xy * spot.z * (float(i) + 0.5) / 5.0;
			// The block goes on over the top of the map, where there's nothing else.
			dark = max(dark, textureLod(cells, (past - origin) / extent, 0.0).r * (wall ? step(origin.y, past.y) : 1.0));
		}
		dark = max(smoothstep(0.35, 0.65, dark) * smoothstep(0.5, 0.9, spot.z) * 0.8, hollow);
	}
	vec3 lit = mix(base * gain + lift, base * look_deep.a + look_deep.rgb, dark);
	lit = mix(lit, shade.rgb, cover * shade.a);
	lit = mix(lit, base, glow);
	// The front only takes light in its neon and right below its rim, or whole facets would flash.
	ALBEDO = mix(front ? lit : lamp_mix(lit, lamp), lamp_run(lit, lamp),
		max(smoothstep(0.0, 0.45, glow), cover * shade.a));
	if (lies > 0.0) {
		float tall = TALL * (1.0 - clamp((spot.z - FRONT) / DEEP, 0.0, 1.0));
		vec3 next = lying(spot, slant, kind, tall, fwidth(tall) * 0.7 + 0.001);
		// Facets go one after another, undersides first because they face the viewer first. Halfway between the blue of
		// the shade and the colours of the sun lies mud, so that way leads through magenta.
		float order = slant.y < -0.3 ? 0.0 : 0.2 + 0.8 * fract(sin(dot(slant, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		float turned = smoothstep(0.0, 0.2, lies * 1.2 - order);
		vec3 between = front ? mix(ALBEDO, next, 0.5) : lying_bands[4].rgb;
		ALBEDO = mix(mix(ALBEDO, between, turned), mix(between, next, turned), turned);
	}
}
