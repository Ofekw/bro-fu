// The canyon on its back, seen from above at an angle. Every place on the map stays where it is on the screen, and
// whatever is high up shows higher. Only cliffs that face the viewer show their layers.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D heights : repeat_enable, filter_linear; // how high the cliffs are at the corner of every cell, in pixels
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
uniform vec3 low : source_color; // level ground: below the cliffs, on top of them, and the floor of a hole
uniform vec3 top : source_color;
uniform vec3 bed : source_color;
uniform vec3 crown : source_color; // what level ground turns to on the highest hills
uniform vec3 side : source_color; // cliffs to the right and left, and the far ones
uniform vec3 far : source_color;
uniform vec4 lip : source_color; // the edge at the top of a cliff. a is how many pixels it goes down
uniform vec4 bands[5]; // the layers of a cliff from its foot up. a is how high each one goes, in pixels
uniform vec4 pits[4]; // the same for the walls of a hole, as a share of how deep it is
uniform vec3 water : source_color;
uniform vec3 shallow : source_color;
uniform vec3 glint : source_color; // the ripples on it
uniform vec2 stream; // which way it runs
uniform float time; // in seconds
uniform vec4 rings[10]; // where somebody has run through it: where, how wide the ring is by now and how much of it is left
uniform vec4 shades[12]; // who has a shadow: where, how wide and how dark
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
const float SHINE = 0.5; // how much of the light in a pit is left where its floor meets its side

varying vec3 place;
varying vec3 slant;
varying vec4 own; // a number of its own, how much of its height is cliff, 1 for a cliff and 2 more if it was dug, and how high that cliff is, or less than 0 if there's no level ground on top. For level ground it's how far down the map its middle is. Inside a pit the third is 4, or 8 if it has only just opened, and the last how far down it is, from 0 to 1
varying vec4 kind; // how much it's turned to the viewer and away, how high the cliff is in its middle, and how high the floor of the hole is, both as a share of 96. For 2 it starts with how much its side is turned to the light, 0.5 if it isn't, and how high the hill is there. Where there's no hole, the last is how far the edge of a pit is, as a share of 64. Inside one it's where that is, 0.5 for the middle and 128 pixels for 1, and how much its side is turned to the light
varying vec2 away; // how far up the maps this is, and how far from the eye
varying float slope; // how much light level ground gets while the jolt goes through it, from -1 to 1
varying float leap; // how far the ground has jumped up around a cliff

float height_at(vec2 spot) {
	return textureLod(heights, spot / extent + 0.5 / vec2(textureSize(heights, 0)), 0.0).r;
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

vec3 pit(float share, float soft) {
	vec3 color = pits[0].rgb;
	for (int i = 1; i < 4; i++) {
		color = mix(color, pits[i].rgb, smoothstep(-soft, soft, share - pits[i - 1].a));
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
	away = vec2(lap - place.y, -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z);
}

void fragment() {
	int what = int(own.z + 0.5);
	bool sunken = what > 3;
	// A pit that has only just opened is a hole in the ground as it was. This is where that would be for whatever shows through it.
	vec2 seen = place.xy + vec2(0.0, what > 7 ? rise * own.w * DEEP : 0.0);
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
	float tone = own.x - 0.5;
	float tall = own.y;
	float hill = (place.z - tall) * swell;
	float cliff = float(what & 1);
	float dug = float((what >> 1) & 1);
	vec4 about = sunken ? vec4(0.5, 0.0, 0.0, 1.0) : kind;
	float soft = fwidth(tall) * 0.7 + 0.001;
	vec3 level = mix(low, top, smoothstep(5.0, 29.0, about.b * 96.0));
	level = mix(level, crown, clamp(hill / 60.0, 0.0, 1.0) * 0.5);
	float high = tall + hill;
	float fine = soft;
	if (hills == 1) {
		level = mix(mix(low, top, smoothstep(0.0, 40.0, high)), crown, smoothstep(40.0, 95.0, high));
	} else if (hills == 2) {
		// The sides of the rocks have bands that aren't quite level. On open ground every facet has one colour.
		high += (spots(place.xy, 200.0) - 0.5) * 6.0 * smoothstep(1.0, 8.0, high);
		fine = fwidth(high) * 0.7 + 0.001;
		level = cliff * (1.0 - dug) > 0.5 ? wave(high, fine) : wave((about.b + about.g * swell) * 96.0, 5.0);
	}
	// Anybody can run up the side of a rock, and these two show it. Only the wall of a hole looks like a wall.
	float ramp = hills > 0 ? cliff * (1.0 - dug) : 0.0;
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

	float river = textureLod(banks, place.xy / extent + 0.5 / vec2(textureSize(banks, 0)), 0.0).r;
	float edge = fwidth(river) * 0.7 + 0.001;
	float dry = sunken ? 1.0 : max(smoothstep(9.0, 12.0, tall), smoothstep(18.0, 24.0, place.z));
	level *= mix(0.9, 1.0, max(smoothstep(1.32 - edge, 1.32 + edge, river), dry));
	float flood = (1.0 - smoothstep(1.0 - edge, 1.0 + edge, river)) * (1.0 - dry);
	vec3 wet = water;
	float blur = fwidth(place.y) * 0.7 + 0.001;
	if (flood > 0.0) {
		float bent = river + 0.3 * (spots(place.xy, 58.0) - 0.5);
		wet = mix(water, shallow, smoothstep(0.62 - edge, 0.62 + edge, bent));
		vec2 drift = place.xy - stream * time * 9.0;
		float light = max(stroke(abs(bent - 0.8) * blur / edge, spots(drift, 41.0), blur),
				0.6 * stroke(abs(bent - 0.42) * blur / edge, spots(drift + 71.0, 53.0), blur));
		for (int i = 0; i < 10; i++) {
			if (rings[i].w > 0.0) {
				vec2 off = place.xy - rings[i].xy;
				off -= extent * floor(off / extent + 0.5);
				off.y *= 1.6;
				light = max(light, rings[i].w * smoothstep(-blur, blur, 1.4 - abs(length(off) - rings[i].z)));
			}
		}
		wet = mix(wet, glint, max(light * (1.0 - smoothstep(0.86, 0.98, river)), push * 0.5));
	}
	// Water is flat, so no facet shows in it.
	level = mix(mix(level, bed, dug) * (1.0 + tone * 0.05), wet, flood);

	float crest = own.w > 0.0 ? max(own.w, 14.0) : 40.0;
	float front = about.r;
	vec3 rock = mix(mix(side, far, about.g), layer(tall, soft), front);
	rock = mix(rock, lip.rgb, smoothstep(-soft, soft, tall - own.w + lip.a) * front * step(0.0, own.w));
	// The walls of a hole look the same all round.
	float deep = max(crest - about.a * 96.0, 1.0);
	rock = mix(rock, pit((tall - about.a * 96.0) / deep, soft / deep), dug);
	if (hills == 1) {
		incline = mix(dull, bright, smoothstep(-0.12, 0.12, dot(slant, WARMTH) - WARMTH.z * 0.86));
	}
	rock = mix(rock, incline, ramp);
	vec3 color = mix(level, rock * (1.0 + tone * 0.1), cliff);

	vec3 cut = vec3(fract(own.x * 7.3) - 0.5, fract(own.x * 13.7) - 0.5, 0.0) * mix(hills > 0 ? 0.04 : 0.1, mix(0.34, 0.14, dug), cliff);
	vec3 turns = normalize(slant + cut);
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
		if (ramp > 0.5) {
			color = mix(color, shaded(high, fine) * (1.0 + tone * 0.1), 1.0 - smoothstep(-0.15, 0.1, shine));
			tint = vec4(warm.rgb, warm.a * smoothstep(0.1, 0.5, shine));
		} else {
			tint = mix(vec4(mix(cool.rgb, dusk[6].rgb, smoothstep(24.0, 50.0, (about.b + about.g) * 96.0)), cool.a), warm, smoothstep(-0.4, 0.4, shine));
			tint.a *= smoothstep(0.05, 0.2, length(slant.xy)) * mix(gentle, 1.0, smoothstep(10.0, 30.0, about.b * 96.0)) * smoothstep(2.0, 16.0, (about.b + about.g) * 96.0);
		}
	}
	float open = (hills == 2 ? 1.0 - cliff * dug : 1.0 - cliff) * (1.0 - flood) * swell;
	color = mix(color, tint.rgb, tint.a * open) * mix(vec3(1.0), light, open);
	float facing = mix(1.0, smoothstep(0.05, 0.75, sun), cliff * (1.0 - ramp));
	// Whatever cliff is higher than the way to the light is in it.
	float hidden = -8.0;
	if (!sunken && (hills != 2 || dug > 0.5)) {
		for (int i = 1; i <= 7; i++) {
			float ahead = float(i) * 13.0;
			hidden = max(hidden, height_at(place.xy + shady.xy * ahead) - tall - ahead * shady.z);
		}
	}
	// The floor of a hole would be all dark.
	facing *= mix(1.0, mix(0.36, 0.7, dug * (1.0 - cliff)), smoothstep(2.0, 4.0, hidden));
	float brim = sunken || cliff * dug > 0.5 ? ASIDE : min(about.a * ASIDE, rim);
	float hard = fwidth(brim) * 0.7 + 0.001;
	color = mix(color, brink.rgb, (1.0 - smoothstep(brink.a - hard, brink.a + hard, brim)) * smoothstep(0.2, 0.7, swell));
	vec3 lit = color * mix(shade, vec3(1.0), facing) + lift * (1.0 - facing);
	float sharp = fwidth(own.w) * 0.7 + 0.001;
	if (sunken) {
		vec3 wall = chasm[0].rgb;
		for (int i = 1; i < 4; i++) {
			wall = mix(wall, chasm[i].rgb, smoothstep(-sharp, sharp, own.w - chasm[i - 1].a));
		}
		wall = mix(wall, abyss, step(0.999, own.w)) * (1.0 + tone * 0.1);
		// The sun comes in at an angle, so the edge throws a round shadow down the side and across the floor.
		vec2 spot = (kind.rg - 0.5) * 128.0 + LAMP * own.w * DEEP;
		wall *= mix(gloom, vec3(1.0), smoothstep(-blur, blur, WIDE - length(spot))) * (0.85 + 0.3 * kind.b);
		lit = mix(lit, wall, smoothstep(0.1, 0.5, swell));
	}

	float under = 0.0;
	for (int i = 0; i < 12; i++) {
		if (shades[i].w > 0.0) {
			vec2 off = place.xy - shades[i].xy;
			off -= extent * floor(off / extent + 0.5);
			off.y *= 2.1;
			under = max(under, shades[i].w * (1.0 - smoothstep(shades[i].z * 0.72, shades[i].z, length(off))));
		}
	}
	vec3 shown = lit * mix(vec3(1.0), shadow, under);
	for (int i = 0; i < 4; i++) {
		if (marks[i].w > 0.0 && (marks[i].z > 0.0 || sunken)) {
			// Whoever looks here would see this place if all the ground were level and as high as there. So a ring is round for them,
			// however steep the ground really is.
			vec2 past = VERTEX.xy / away.y * nearer;
			vec2 off = place.xy + (tall + hill - fills[i].x) * vec2(past.x, -past.y - rise) - marks[i].xy;
			off -= extent * floor(off / extent + 0.5);
			float from = length(off);
			float wide = abs(marks[i].z);
			float bright = fills[i].w;
			vec3 ink = mix(inks[i].rgb, vec3(1.0), bright);
			// The light in a pit comes up its side as well, and it's brightest in the middle of the floor.
			shown = mix(shown, ink, marks[i].w * bright * SHINE * own.w * own.w);
			// Their colour grows from the middle of the dark until it's as wide as the ring, and that's when they land.
			shown = mix(shown, shown * shadow, marks[i].w * (1.0 - bright) * POOL * smoothstep(-blur, blur, wide - from));
			float much = mix(mix(FILL.x, FILL.y, fills[i].z), 1.0 - SHINE * from / wide, bright);
			shown = mix(shown, ink, marks[i].w * much * smoothstep(-blur, blur, wide * fills[i].y - from));
			float line = abs(from - wide) - inks[i].a;
			if (fills[i].z > 0.0) {
				// A wedge from each corner with its tip in the ring: how far out this is that way, and how far to the side of it.
				vec2 nook = vec2(abs(off.x) + abs(off.y), abs(abs(off.x) - abs(off.y))) * 0.7071 - vec2(wide - 2.0, 0.0);
				line = min(line, max((nook.y - nook.x * 0.6) * 0.86, nook.x - WEDGE) + (1.0 - fills[i].z) * 9.0);
			}
			// The dark on both sides keeps it apart from ground in much the same colour.
			shown = mix(shown, shown * shadow, marks[i].w * (1.0 - bright) * 0.7 * (1.0 - smoothstep(-blur, blur, line - 1.4)));
			shown = mix(shown, ink, marks[i].w * (1.0 - smoothstep(-blur, blur, line)));
		}
	}
	ALBEDO = mix(shown, haze, smoothstep(45.0, 150.0, away.y) * 0.85);
}
