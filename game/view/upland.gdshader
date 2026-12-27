// The canyon on its back, seen from above at an angle. Every place on the map stays where it is on the screen, and
// whatever is high up shows higher. Only cliffs that face the viewer show their layers. The facets know nothing of what has
// been cut away. So wherever that's the case, this follows the line of sight on down until it meets the wall or the floor.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D cuts : repeat_enable, filter_linear; // for every cell, how far it is to the edge of what has been cut away, how high the cliff really is, and how high it was before that
uniform sampler2D banks : repeat_enable, filter_linear; // how far off the river every other one is. 1 is the bank
uniform vec2 extent; // of the map, in pixels
uniform float rise; // how far up the screen something shows for every pixel of height
uniform float nearer; // the same towards the eye
uniform float swell = 1.0; // how much of the hills has come up
uniform float reach = 1000000.0; // how far up the map the ground goes, in pixels from the top of the one in the middle
uniform vec3 sunny; // towards the light: right, north and up
uniform vec3 shady; // the same for the shadows of the cliffs: which way to look, and how much higher the light is there with every pixel
uniform vec3 shade : source_color; // what the dark leaves of a colour, and what it adds
uniform vec3 lift : source_color;
uniform vec3 gleam; // what the light does to a hillside turned towards it, and to one turned away
uniform vec3 dim;
uniform vec3 low : source_color; // level ground: below the cliffs and on top of them
uniform vec3 top : source_color;
uniform vec3 crown : source_color; // what level ground turns to on the highest hills
uniform vec3 side : source_color; // cliffs to the right and left, and the far ones
uniform vec3 far : source_color;
uniform vec4 lip : source_color; // the edge at the top of a cliff. a is how many pixels it goes down
uniform vec4 bands[5]; // the layers of a cliff from its foot up. a is how high each one goes, in pixels
uniform vec3 water : source_color;
uniform vec3 shallow : source_color;
uniform vec3 glint : source_color; // the ripples on it
uniform vec2 stream; // which way it runs
uniform float time; // in seconds
uniform vec4 rings[10]; // where somebody has run through it: where, how wide the ring is by now and how much of it is left
uniform vec4 shades[12]; // who has a shadow: where, how wide and how dark
uniform float soles[12]; // how high the ground is that they stand on
uniform vec3 shadow : source_color; // what that leaves of a colour
uniform vec3 haze : source_color; // what ground far off turns to
uniform float crumbs; // how much of the low ground has dropped away under the rock that went up. Everything else is gone then
uniform float jolt = -1000000.0; // how far up the maps the jolt has come that goes through the low ground when the rock hits it
uniform float since = -1.0; // how many seconds ago that was
uniform float buckle = 28.0; // how far the ground jumps up at the foot of a cliff then, in pixels
// Which look the hills have, until one of the three is picked: 0 as they were, 1 with soft slopes in two tones, and 2 like the
// sandstone of The Wave, with layers on the sides of the rocks and one side of every hill in the light.
uniform int hills;
uniform vec3 bright : source_color; // for 1, the slopes of the rocks in the light and out of it
uniform vec3 dull : source_color;
uniform vec4 waves[7]; // for 2, the ground from the lowest up. a is how high each colour goes, in pixels
uniform vec4 warm : source_color; // and what slopes in the light turn to, and open ground out of it. a is how much
uniform vec4 cool : source_color;
uniform float gentle; // how much of that the hills on the low ground get
uniform vec4 dusk[7]; // the layers that the sides of the rocks show out of the light, again from the lowest up
uniform vec4 chasm[4]; // the layers of the side of a pit from its edge down. a is how far down each one goes, as a share
uniform vec3 abyss : source_color; // its floor
uniform vec4 brink : source_color; // the line round it. a is how wide that is, in pixels
uniform vec3 gloom; // what's left in there where the sun doesn't reach
uniform vec4 wells[2]; // pits that have only just opened, until the ground is built anew: where, how wide they are by now, and how much wider the line round them is than it will be
uniform vec4 marks[4]; // where people are about to land: where, how wide the ring is, less than 0 for one down in a pit, and how much of it shows
uniform vec4 fills[4]; // how high the ground is there, how full the ring is, how much of the wedges round it shows and whether it's lit
uniform vec4 inks[4]; // and the colour of each. a is half as wide as its line, in pixels

const vec3 WARMTH = vec3(0.39825, 0.41816, 0.81642); // where the light comes from for 1
const vec2 LAMP = vec2(0.68, -0.73); // the same across the map, for the pits
const float ASIDE = 64.0;
const float WIDE = 44.0; // how far it is from the middle of a pit to its edge, and how deep it is
const float DEEP = 40.0;
const float POOL = 0.6; // how dark it is inside a ring
const vec2 FILL = vec2(0.6, 0.8); // and how much of their colour comes into it, on open ground and round somebody's feet
const float WEDGE = 14.0; // how long the wedges round it are, in pixels
const float FLOOR = 0.7; // how high the floor of a hole is, as a share of how high the ground is there for those who run through
const float BACK = 0.25; // how much further from the eye all the ground is, so it hides nobody who stands in a hole
const float PANELS = 10.0; // the wall of a round hole has so many flat sides
const float SHINE = 0.5; // how much of the light in a pit is left where its floor meets its side

varying vec3 place;
varying vec3 slant;
varying vec4 own; // a number of its own, how much of its height is cliff, 1 for a cliff, and how high that cliff is, or less than 0 if there's no level ground on top. For level ground it's how far down the map its middle is. Inside a pit the third is 4, or 8 if it has only just opened, and the last how far down it is, from 0 to 1
varying vec4 kind; // how much it's turned to the viewer and away, how high the cliff is in its middle, as a share of 96, and how far the edge of a pit is, as a share of 64. For 2 it starts with how much its side is turned to the light, 0.5 if it isn't, and how high the hill is there. Inside a pit it's where that is, 0.5 for the middle and 128 pixels for 1, and how much its side is turned to the light
varying vec3 look; // which way the eye looks at it
varying vec2 away; // how far up the maps this is, and how far from the eye
varying float slope; // how much light level ground gets while the jolt goes through it, from -1 to 1
varying float leap; // how far the ground has jumped up around a cliff

// How far it is to the edge of what has been cut away, less than 0 inside, how high the cliff really is, and how high it was
// before that. All in pixels.
vec3 cut_at(vec2 at) {
	return textureLod(cuts, at / extent, 0.0).rgb * vec3(31.875, 42.5, 42.5) - vec3(16.0, 0.0, 0.0);
}

// How much of its height the rock still has. That's all of it, unless there's only little left between two holes.
float left(vec3 cut) {
	return min(2.4 * (cut.y + 0.5) / (cut.z + 0.5), 1.0);
}

// How high that is. A facet can be a little higher there than the rock was, or lower.
float roof(vec3 cut, float extra) {
	return max(cut.z + min(extra, cut.z), 0.0) * left(cut);
}

vec3 layer(float tall, float soft) {
	vec3 color = bands[0].rgb;
	for (int i = 1; i < 5; i++) {
		color = mix(color, bands[i].rgb, smoothstep(-soft, soft, tall - bands[i - 1].a));
	}
	return color;
}

// The same for the side of a rock out of the light.
vec3 shaded(float high, float soft) {
	vec3 color = dusk[0].rgb;
	for (int i = 1; i < 7; i++) {
		color = mix(color, dusk[i].rgb, smoothstep(-soft, soft, high - dusk[i - 1].a));
	}
	return color;
}

vec3 wave(float high, float soft) {
	vec3 color = waves[0].rgb;
	for (int i = 1; i < 7; i++) {
		color = mix(color, waves[i].rgb, smoothstep(-soft, soft, high - waves[i - 1].a));
	}
	return color;
}

float dice(vec2 cell, vec2 count) {
	return fract(sin(dot(mod(cell, count), vec2(12.9898, 78.233))) * 43758.5453);
}

// Soft spots all over the map that are about this far apart, from 0 to 1.
float spots(vec2 at, float apart) {
	vec2 count = floor(extent / apart);
	vec2 cell = at / extent * count;
	vec2 from = floor(cell);
	vec2 share = smoothstep(0.0, 1.0, cell - from);
	return mix(mix(dice(from, count), dice(from + vec2(1.0, 0.0), count), share.x),
			mix(dice(from + vec2(0.0, 1.0), count), dice(from + vec2(1.0, 1.0), count), share.x), share.y);
}

// A stroke of light that follows the bank and gets thin at both ends, wherever such a spot drifts along there.
float stroke(float off, float spot, float blur) {
	float wide = smoothstep(0.5, 0.8, spot);
	return smoothstep(-blur, blur, wide * 1.6 - off) * smoothstep(0.0, 0.3, wide);
}

// The jolt is a ridge that runs up the map. This is how high it is where its front has been this many pixels ago, and how
// much light it gets there: more on the side it runs to, and less behind.
vec2 ridge(float past) {
	float share = clamp(past / 290.0, 0.0, 1.0);
	float high = 4.0 * share * (1.0 - share);
	return vec2(high * 22.0, high * (1.0 - 2.0 * share) * 2.6);
}

// When the rock hits it, the low ground jumps up at the foot of every cliff first and then further out, every corner in its
// own way. "near" is how near the cliff is, from 0 to 1.
float buckled(vec2 spot, float near) {
	float age = clamp((since - (1.0 - near) * 0.09) / 0.17, 0.0, 1.0);
	float least = 0.5 + 0.5 * sin(dot(spot / extent, floor(extent / vec2(7.3, 9.1))) * 6.2832);
	return buckle * mix(0.3, 1.0, least) * smoothstep(0.0, 0.3, near) * 6.75 * age * (1.0 - age) * (1.0 - age);
}

void vertex() {
	place = VERTEX;
	slant = NORMAL;
	own = vec4(UV, floor(UV2.x), UV2.y);
	kind = COLOR;
	float high = own.y + (place.z - own.y) * swell;
	float lap = INSTANCE_CUSTOM.x * extent.y;
	leap = buckled(place.xy, fract(UV2.x) / 0.49);
	high += max(ridge(jolt - lap + place.y).x * (1.0 - smoothstep(0.0, 10.0, own.y)), leap);
	slope = own.z < 0.5 ? ridge(jolt - lap + own.w + (own.x - 0.5) * 70.0).y * (1.0 - smoothstep(5.0, 29.0, kind.b * 96.0)) : 0.0;
	// Every facet goes at a moment of its own.
	float gone = max(crumbs - own.x * 0.55, 0.0);
	high -= 300.0 * gone * gone;
	VERTEX = vec3(place.x, rise * high - place.y, nearer * high);
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	away = vec2(lap - place.y, -seen.z);
	look = transpose(mat3(MODELVIEW_MATRIX)) * seen.xyz;
	// It stays right where it is on the screen.
	VERTEX += look / dot(MODELVIEW_MATRIX[0].xyz, MODELVIEW_MATRIX[0].xyz) * BACK / max(away.y, 1.0);
}

void fragment() {
	int what = int(own.z + 0.5);
	bool sunken = what > 3;
	float blur = fwidth(place.y) * 0.7 + 0.001;
	// What there is to see here: where on the map that is, how high up, how high the hill is, which way it's turned, whether it's
	// steep and how high it goes on from there.
	vec2 spot = place.xy;
	float tall = own.y;
	float hill = (place.z - own.y) * swell;
	vec3 face = slant;
	float cliff = float(what & 1);
	float crest = own.w;
	vec4 about = sunken ? vec4(0.5, 0.0, 0.0, 1.0) : kind;
	float tone = own.x - 0.5;
	float dusky = 0.0;
	// How far across the map the line of sight gets for every pixel it goes down.
	vec2 sight = vec2(-look.x, look.y) / min(look.z, -0.05 * length(look)) * nearer - vec2(0.0, rise);
	vec3 cut = cut_at(spot);
	// How far away the edge of a hole is, and how far it goes down there.
	float brow = cut.x;
	float drop = own.y - FLOOR * cut.y;
	if (!sunken && (tall > 0.0 || cliff > 0.0) && (cut.x < 0.0 || left(cut) < 1.0)) {
		// The rock is gone here. Go on down until there's some again, or the floor.
		float extra = own.y - cut.z;
		float from = tall;
		float to = tall;
		vec3 was = cut;
		vec3 next = cut;
		for (int i = 1; i <= 7; i++) {
			to = own.y * (1.0 - float(i) / 7.0);
			next = cut_at(place.xy + (own.y - to) * sight);
			if (to <= (next.x < 0.0 ? FLOOR * next.y : roof(next, extra))) {
				break;
			}
			from = to;
			was = next;
		}
		// Somewhere between these two it met the floor or some rock. The first is where it met the floor, as a share of the way,
		// and the other where the rock starts. It's more than 1 if there's none.
		float down = from - FLOOR * was.y;
		float below = to - FLOOR * next.y;
		float landed = next.x < 0.0 || below < 0.0 ? clamp(down / max(down - below, 0.001), 0.0, 1.0) : 2.0;
		float solid = next.x < 0.0 ? 2.0 : was.x < 0.0 ? was.x / (was.x - next.x) : 0.0;
		bool wall = false;
		bool above = false;
		float part = landed;
		if (landed >= solid) {
			// If the rock is higher there this is its wall. Otherwise the line of sight goes on until it meets the top.
			crest = roof(mix(was, next, solid), extra);
			float over = mix(from, to, solid) - crest;
			wall = solid > 0.0 && over <= 0.0;
			above = !wall;
			part = wall ? solid : solid + (1.0 - solid) * clamp(over / max(over - to + roof(next, extra), 0.001), 0.0, 1.0);
		}
		tall = mix(from, to, part);
		spot = place.xy + (own.y - tall) * sight;
		vec3 met = mix(was, next, part);
		// Which way it's turned. A wall leans in and has flat sides, and so does whatever is left of the rock.
		vec2 beside = vec2(5.0, 0.0);
		vec3 west = cut_at(spot - beside.xy);
		vec3 east = cut_at(spot + beside.xy);
		vec3 north = cut_at(spot - beside.yx);
		vec3 south = cut_at(spot + beside.yx);
		vec2 way = above ? vec2(roof(west, extra) - roof(east, extra), roof(north, extra) - roof(south, extra)) : vec2(west.x - east.x, north.x - south.x);
		cliff = above ? smoothstep(3.5, 4.5, length(way)) : wall ? smoothstep(-blur, blur, (landed - solid) * (from - to)) : 0.0;
		float panel = floor((dot(way, way) > 0.0 ? atan(way.y, way.x) : 1.57) / TAU * PANELS);
		way = vec2(cos((panel + 0.5) * TAU / PANELS), sin((panel + 0.5) * TAU / PANELS));
		tone = (fract(sin(panel * 12.9898) * 43758.5453) - 0.5) * cliff;
		face = normalize(mix(vec3(0.0, 0.0, 1.0), vec3(way.x, -way.y, 1.0), cliff));
		about.r = hills == 2 ? 0.5 + 0.5 * dot(way, LAMP) * cliff : smoothstep(0.3, 0.42, way.y);
		about.g = hills == 2 ? (place.z - own.y) / 96.0 : smoothstep(0.42, 0.54, -way.y);
		about.b = tall * (above ? 1.0 : 0.4) / 96.0;
		if (above) {
			crest = -1.0;
			brow = met.x;
			drop = tall - FLOOR * met.y;
		} else if (left(cut) < 1.0) {
			brow = -ASIDE;
		}
		// If there's rock towards the light it throws a shadow on the floor.
		vec3 ahead = cut_at(spot + (hills == 2 ? LAMP : shady.xy) * max(met.z - tall, 0.0) * 0.45);
		dusky = above ? 0.0 : smoothstep(-1.5, 1.5, ahead.x) * smoothstep(2.0, 6.0, roof(ahead, extra) - tall) * (1.0 - cliff);
	}

	// A pit that has only just opened is a hole in the ground as it was. This is where that would be for whatever shows through it.
	vec2 seen = spot + vec2(0.0, what > 7 ? rise * own.w * DEEP : 0.0);
	float gap = ASIDE;
	float rim = ASIDE;
	for (int i = 0; i < 2; i++) {
		if (wells[i].z > 0.0) {
			vec2 off = seen - wells[i].xy;
			off -= extent * floor(off / extent + 0.5);
			// The ground reaches in a little further than that. The side has corners, and nothing may show between the two.
			float past = length(off) - wells[i].z + (what > 7 ? 0.0 : 1.7);
			gap = min(gap, past);
			rim = min(rim, past - wells[i].w);
		}
	}
	// Its side goes on up past the edge. That only shows from the inside, and nowhere but in the hole.
	bool hides = what > 7 ? own.w < 0.15 && gap > 0.0 || slant.z < rise * slant.y : !sunken && gap < 0.0;
	if (hides || away.x > reach || crumbs > 0.0 && (own.z > 0.5 || kind.b * 96.0 > 5.0 || crumbs > own.x * 0.55 + 0.45)) {
		discard;
	}
	// Right at the edge of a hole the next pixel can be much lower down, and nothing may get blurred by that.
	float most = 1.6 * fwidth(place.y);
	float soft = min(fwidth(tall), most) * 0.7 + 0.001;
	vec3 level = mix(low, top, smoothstep(5.0, 29.0, about.b * 96.0));
	level = mix(level, crown, clamp(hill / 60.0, 0.0, 1.0) * 0.5);
	float high = tall + hill;
	float fine = soft;
	if (hills == 1) {
		level = mix(mix(low, top, smoothstep(0.0, 40.0, high)), crown, smoothstep(40.0, 95.0, high));
	} else if (hills == 2) {
		// The sides of the rocks have bands that aren't quite level. On open ground every facet has one colour.
		high += (spots(spot, 200.0) - 0.5) * 6.0 * smoothstep(1.0, 8.0, high);
		fine = min(fwidth(high), most) * 0.7 + 0.001;
		level = wave(mix((about.b + about.g * swell) * 96.0, high, cliff), mix(5.0, fine, cliff));
	}
	// Anybody can run up the side of a rock or out of a hole, and these two show it.
	float ramp = hills > 0 ? cliff : 0.0;
	vec3 incline = level;
	float push = slope;
	if (since >= 0.0) {
		// The sides that go down to the viewer and to the right are in the light.
		vec2 across = dFdx(place.xy);
		vec2 down = dFdy(place.xy);
		float turn = across.x * down.y - across.y * down.x;
		vec2 up = vec2(dFdx(leap) * down.y - dFdy(leap) * across.y, across.x * dFdy(leap) - down.x * dFdx(leap)) / (turn == 0.0 ? 1.0 : turn);
		push = clamp(slope - dot(up, vec2(1.4, 1.1)), -1.0, 1.0);
		level = mix(level, crown, clamp(leap / 24.0, 0.0, 1.0) * 0.7);
	}
	level = mix(level, top, max(push, 0.0) * 0.6) * mix(vec3(1.0), dim * dim, max(-push, 0.0));

	float river = textureLod(banks, spot / extent + 0.5 / vec2(textureSize(banks, 0)), 0.0).r;
	float edge = min(fwidth(river), 0.08 * fwidth(place.y)) * 0.7 + 0.001;
	float dry = sunken ? 1.0 : max(smoothstep(9.0, 12.0, tall), smoothstep(18.0, 24.0, place.z - own.y + tall));
	level *= mix(0.9, 1.0, max(smoothstep(1.32 - edge, 1.32 + edge, river), dry));
	float flood = (1.0 - smoothstep(1.0 - edge, 1.0 + edge, river)) * (1.0 - dry);
	vec3 wet = water;
	if (flood > 0.0) {
		float bent = river + 0.3 * (spots(spot, 58.0) - 0.5);
		wet = mix(water, shallow, smoothstep(0.62 - edge, 0.62 + edge, bent));
		vec2 drift = spot - stream * time * 9.0;
		float light = max(stroke(abs(bent - 0.8) * blur / edge, spots(drift, 41.0), blur),
				0.6 * stroke(abs(bent - 0.42) * blur / edge, spots(drift + 71.0, 53.0), blur));
		for (int i = 0; i < 10; i++) {
			if (rings[i].w > 0.0) {
				vec2 off = spot - rings[i].xy;
				off -= extent * floor(off / extent + 0.5);
				off.y *= 1.6;
				light = max(light, rings[i].w * smoothstep(-blur, blur, 1.4 - abs(length(off) - rings[i].z)));
			}
		}
		wet = mix(wet, glint, max(light * (1.0 - smoothstep(0.86, 0.98, river)), push * 0.5));
	}
	// Water is flat, so no facet shows in it.
	level = mix(level * (1.0 + tone * 0.05), wet, flood);

	vec3 rock = mix(mix(side, far, about.g), layer(tall, soft), about.r);
	rock = mix(rock, lip.rgb, smoothstep(-soft, soft, tall - crest + lip.a) * about.r * step(0.0, crest));
	if (hills == 1) {
		incline = mix(dull, bright, smoothstep(-0.12, 0.12, dot(face, WARMTH) - WARMTH.z * 0.86));
	}
	rock = mix(rock, incline, ramp);
	vec3 color = mix(level, rock * (1.0 + tone * 0.1), cliff);

	vec3 nick = vec3(fract((tone + 0.5) * 7.3) - 0.5, fract((tone + 0.5) * 13.7) - 0.5, 0.0) * mix(hills > 0 ? 0.04 : 0.1, 0.34, cliff);
	vec3 turns = normalize(face + nick);
	float sun = dot(turns, hills == 1 && cliff < 0.5 ? WARMTH : sunny);
	// The sides of a hill are all in the sun, but some more than others.
	float turned = sun - sunny.z;
	vec3 light = turned > 0.0 ? mix(vec3(1.0), gleam, min(turned / 0.14, 1.0)) : mix(vec3(1.0), dim, min(turned / -0.3, 1.0));
	vec4 tint = vec4(0.0);
	if (hills == 1) {
		light = turned > 0.0 ? mix(vec3(1.0), gleam, smoothstep(0.02, 0.09, turned)) : mix(dim, vec3(1.0), smoothstep(-0.13, -0.03, turned));
	} else if (hills == 2) {
		// Every facet is as light as it's turned. Which colours it has goes by how much its whole side is in the light.
		float glow = clamp(dot(turns.xy, vec2(1.84, -0.76)), -1.0, 1.0);
		light = mix(vec3(1.0), glow > 0.0 ? gleam : dim, abs(glow));
		float shine = about.r * 2.0 - 1.0;
		if (ramp < 1.0) {
			tint = mix(vec4(mix(cool.rgb, dusk[6].rgb, smoothstep(24.0, 50.0, (about.b + about.g) * 96.0)), cool.a), warm, smoothstep(-0.4, 0.4, shine));
			tint.a *= smoothstep(0.05, 0.2, length(face.xy)) * mix(gentle, 1.0, smoothstep(10.0, 30.0, about.b * 96.0)) * smoothstep(2.0, 16.0, (about.b + about.g) * 96.0);
		}
		if (ramp > 0.0) {
			color = mix(color, shaded(high, fine) * (1.0 + tone * 0.1), ramp * (1.0 - smoothstep(-0.15, 0.1, shine)));
			tint = mix(tint, vec4(warm.rgb, warm.a * smoothstep(0.1, 0.5, shine)), ramp);
		}
	}
	float open = (hills == 2 ? 1.0 : 1.0 - cliff) * (1.0 - flood) * swell;
	color = mix(color, tint.rgb, tint.a * open) * mix(vec3(1.0), light, open);
	float facing = mix(1.0, smoothstep(0.05, 0.75, sun), cliff - ramp);
	// Whatever cliff is higher than the way to the light is in it.
	float hidden = -8.0;
	if (!sunken && hills != 2) {
		for (int i = 1; i <= 7; i++) {
			float ahead = float(i) * 13.0;
			hidden = max(hidden, cut_at(spot + shady.xy * ahead).y - tall - ahead * shady.z);
		}
	}
	facing *= min(mix(1.0, 0.36, smoothstep(2.0, 4.0, hidden)), mix(1.0, 0.65, dusky));
	float brim = sunken ? ASIDE : min(about.a * ASIDE, rim);
	float hard = min(fwidth(brim), most) * 0.7 + 0.001;
	color = mix(color, brink.rgb, (1.0 - smoothstep(brink.a - hard, brink.a + hard, brim)) * smoothstep(0.2, 0.7, swell));
	vec3 lit = color * mix(shade, vec3(1.0), facing) + lift * (1.0 - facing);
	// The edge of a hole catches the light all round.
	lit = mix(lit, crown, sunken ? 0.0 : smoothstep(-2.0 * blur, 0.0, brow) * (1.0 - smoothstep(2.0 - blur, 2.0 + blur, brow)) * smoothstep(5.0, 14.0, drop));
	float sharp = fwidth(own.w) * 0.7 + 0.001;
	if (sunken) {
		vec3 wall = chasm[0].rgb;
		for (int i = 1; i < 4; i++) {
			wall = mix(wall, chasm[i].rgb, smoothstep(-sharp, sharp, own.w - chasm[i - 1].a));
		}
		wall = mix(wall, abyss, step(0.999, own.w)) * (1.0 + tone * 0.1);
		// The sun comes in at an angle, so the edge throws a round shadow down the side and across the floor.
		vec2 entry = (kind.rg - 0.5) * 128.0 + LAMP * own.w * DEEP;
		wall *= mix(gloom, vec3(1.0), smoothstep(-blur, blur, WIDE - length(entry))) * (0.85 + 0.3 * kind.b);
		lit = mix(lit, wall, smoothstep(0.1, 0.5, swell));
	}

	// Whoever looks here would see such a place if all the ground were level and as high as there. So a shadow is always right
	// at somebody's feet, and a ring is round, however steep the ground really is.
	float under = 0.0;
	for (int i = 0; i < 12; i++) {
		if (shades[i].w > 0.0) {
			vec2 off = spot + (tall + hill - soles[i]) * sight - shades[i].xy;
			off -= extent * floor(off / extent + 0.5);
			off.y *= 2.1;
			under = max(under, shades[i].w * (1.0 - smoothstep(shades[i].z * 0.72, shades[i].z, length(off))));
		}
	}
	vec3 shown = lit * mix(vec3(1.0), shadow, under);
	for (int i = 0; i < 4; i++) {
		// A ring down in a pit is only for the pit it's in.
		vec2 apart = place.xy - (kind.rg - 0.5) * 128.0 - marks[i].xy;
		apart -= extent * floor(apart / extent + 0.5);
		if (marks[i].w > 0.0 && (marks[i].z > 0.0 || sunken && length(apart) < 10.0)) {
			vec2 off = spot + (tall + hill - fills[i].x) * sight - marks[i].xy;
			off -= extent * floor(off / extent + 0.5);
			float from = length(off);
			float wide = abs(marks[i].z);
			float burn = fills[i].w;
			vec3 ink = mix(inks[i].rgb, vec3(1.0), burn);
			// The light in a pit comes up its side as well, and it's brightest in the middle of the floor.
			shown = mix(shown, ink, marks[i].w * burn * SHINE * own.w * own.w);
			// Their colour grows from the middle of the dark until it's as wide as the ring, and that's when they land.
			shown = mix(shown, shown * shadow, marks[i].w * (1.0 - burn) * POOL * smoothstep(-blur, blur, wide - from));
			float much = mix(mix(FILL.x, FILL.y, fills[i].z), 1.0 - SHINE * from / wide, burn);
			shown = mix(shown, ink, marks[i].w * much * smoothstep(-blur, blur, wide * fills[i].y - from));
			float line = abs(from - wide) - inks[i].a;
			if (fills[i].z > 0.0) {
				// A wedge from each corner with its tip in the ring: how far out this is that way, and how far to the side of it.
				vec2 nook = vec2(abs(off.x) + abs(off.y), abs(abs(off.x) - abs(off.y))) * 0.7071 - vec2(wide - 2.0, 0.0);
				line = min(line, max((nook.y - nook.x * 0.6) * 0.86, nook.x - WEDGE) + (1.0 - fills[i].z) * 9.0);
			}
			// The dark on both sides keeps it apart from ground in much the same colour.
			shown = mix(shown, shown * shadow, marks[i].w * (1.0 - burn) * 0.7 * (1.0 - smoothstep(-blur, blur, line - 1.4)));
			shown = mix(shown, ink, marks[i].w * (1.0 - smoothstep(-blur, blur, line)));
		}
	}
	ALBEDO = mix(shown, haze, smoothstep(45.0, 150.0, away.y) * 0.85);
}
