// The canyon on its back, seen from above at an angle. Every place on the map stays where it is on the screen, and
// whatever is high up shows higher. Only cliffs that face the viewer show their layers. The facets know nothing of what has
// been cut away. So wherever that's the case, this follows the line of sight on down until it meets the wall or the floor.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D cuts : repeat_enable, filter_linear; // for every cell, how high the cliff really is, and how high it was before anybody cut into it
uniform sampler2D rims : repeat_enable, filter_nearest; // up to four flat sides of holes that matter in each of them, two in the left half of this and two in the right: which way each one looks, into the rock, times how far it is from the middle of the cell with 32 pixels on top. That's 8 times as much for the second of two that meet in a corner of the rock, and 64 times as much for a wall that looks the way a ramp does. Far from any hole it's all 0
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
// sandstone of The Wave, with layers on the sides of the rocks and one side of every hill in the light. upland.gd puts the number
// in here, because this takes a second longer to build if it has to be ready for all of them.
const int hills = 0;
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
uniform float hem; // how much of a light line there is all the way round a hole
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
const float CELL = 8.0;
const float LEAN = 0.32; // how far the wall of a hole goes in for every pixel it goes down
const float RAMP = 1.6; // and how far a side does that faces away from the viewer. The rock in front of it would hide a wall there
const float CHIP = 64.0; // how wide the facets of a ramp are, and how much of the colour of rock in the sun they have
const float TINT = 0.3;
const float REACHES = 0.6; // how long the shadow of a wall is for every pixel it goes down, and what that leaves of the light
const float DUSK = 0.6;
const float PANELS = 10.0; // the rock behind a hole gets so many flat sides
const float SHINE = 0.5; // how much of the light in a pit is left where its floor meets its side

varying vec3 place;
varying vec3 slant;
varying vec4 own; // a number of its own, how much of its height is cliff, 1 for a cliff, and how high that cliff is, or less than 0 if there's no level ground on top. For level ground it's how far down the map its middle is. Inside a pit the third is 4, or 8 if it has only just opened, and the last how far down it is, from 0 to 1
varying vec4 kind; // how much it's turned to the viewer and away, how high the cliff is in its middle, as a share of 96, and how far the edge of a pit is, as a share of 64. For 2 it starts with how much its side is turned to the light, 0.5 if it isn't, and how high the hill is there. Inside a pit it's where that is, 0.5 for the middle and 128 pixels for 1, and how much its side is turned to the light
varying vec3 look; // which way the eye looks at it
varying vec2 away; // how far up the maps this is, and how far from the eye
varying float slope; // how much light level ground gets while the jolt goes through it, from -1 to 1
varying float leap; // how far the ground has jumped up around a cliff

// How high the cliff really is, and how high it was before anybody cut into it, in pixels.
vec2 cut_at(vec2 at) {
	return textureLod(cuts, at / extent, 0.0).rg * 42.5;
}

// How far a side of a hole goes in for every pixel it goes down. This is how much the rock behind it is towards the viewer.
float lean(float front) {
	return mix(LEAN, RAMP, clamp(front * 2.0 - 0.6, 0.0, 1.0));
}

// One of the sides that a cell knows of, seen from this far off its middle: how far away its edge is, or in the hole how far
// down this side of it is there, as less than 0. Then which way it looks, and how far it goes in for every pixel it goes down.
// How long that line is also says whether it's a wall although it looks the way a ramp does, and whether it's a spur.
vec4 side_of(vec2 line, vec2 off, out bool spur) {
	float span = length(line);
	vec2 way = line / max(span, 0.001);
	bool sheer = span > 900.0;
	float into = sheer ? LEAN : lean(way.y);
	span /= sheer ? 64.0 : 1.0;
	spur = span > 112.0;
	span /= spur ? 8.0 : 1.0;
	float past = dot(way, off) - span + 32.0;
	return vec4(past < 0.0 ? past / into : past, way, into);
}

// Two of them, and whether they meet in a corner of the rock. Then the lower one counts and not the higher one.
bool sides_of(vec4 two, vec2 off, out vec4 one, out vec4 other) {
	bool spur;
	one = side_of(two.xy, off, spur);
	other = side_of(two.zw, off, spur);
	return spur;
}

// How far it is to the edge of the nearest hole, or in one how far down its side is, as less than 0. Then which way that side
// looks: into the rock. Far from any hole that's 0. And how far it goes in for every pixel it goes down.
vec4 edge_in(vec2 cell, vec2 at) {
	vec2 off = at - (cell + 0.5) * CELL;
	ivec2 grid = textureSize(rims, 0) / ivec2(2, 1);
	ivec2 from = ivec2(mod(cell, vec2(grid)));
	vec4 most = vec4(-1000.0, 0.0, 0.0, 1.0);
	for (int i = 0; i < 2; i++) {
		vec4 one;
		vec4 other;
		bool spur = sides_of(texelFetch(rims, from + ivec2(grid.x * i, 0), 0), off, one, other);
		vec4 found = (one.x > other.x) != spur ? one : other;
		most = found.x > most.x ? found : most;
	}
	return most;
}

vec4 edge_at(vec2 at) {
	return edge_in(floor(at / CELL), at);
}

// Every side has a shade of its own, and two that look nearly the same way have nearly the same.
float tone_of(vec2 way) {
	vec2 twice = vec2(2.0 * way.x * way.y, way.x * way.x - way.y * way.y);
	return (twice.x * twice.y * 1.0806 + (twice.y * twice.y - twice.x * twice.x) * 0.8415) * 0.5;
}

// How much the side of a rock is turned to the viewer and how much away. In hills with sides of light and shade it's how much
// it's turned to the light.
vec2 turned_by(vec2 way) {
	return hills == 2 ? vec2(0.5 + 0.5 * dot(way, LAMP), 0.0) : vec2(smoothstep(0.3, 0.42, way.y), smoothstep(0.42, 0.54, -way.y));
}

// How high the rock is where it's still there. A facet can be a little higher there than the rock was, or lower.
float roof(float was, float extra) {
	return max(was + min(extra, was), 0.0);
}

// If something changes evenly along a way, from a to b: where it gets to 0 or more, and up to where it stays there, as shares of
// that way. If it never gets there, the first is behind the last.
vec2 within(float a, float b) {
	float zero = a == b ? 0.0 : a / (a - b);
	return vec2(a >= 0.0 ? 0.0 : (b >= 0.0 ? zero : 2.0), b >= 0.0 ? 1.0 : (a >= 0.0 ? zero : -1.0));
}

// The same for a bit of the line of sight, for where it's in the rock behind one side of a hole. "over" is how much higher that
// rock would be than the line at both ends with nothing cut away, and "bit" how far the line gets across the map.
vec2 behind(vec2 line, vec2 off, vec2 bit, vec2 over, out bool spur) {
	vec4 wall = side_of(line, off, spur);
	float high = wall.x > 0.0 ? wall.x / wall.w : wall.x;
	vec2 rock = within(over.x, over.y);
	vec2 shares = within(over.x + high, over.y + high + dot(wall.yz, bit) / wall.w);
	return vec2(max(rock.x, shares.x), min(rock.y, shares.y));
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

// How much light the side of a rock gets that's turned this way. Level ground always has all of it.
float sunlit(vec3 turned, float steep) {
	return mix(1.0, smoothstep(0.05, 0.75, dot(normalize(turned), sunny)), steep);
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
	vec4 verge = sunken ? vec4(32.0, 0.0, 0.0, 1.0) : edge_at(spot);
	vec3 cut = vec3(verge.x, cut_at(spot));
	// How far away the edge of a hole is, how far it goes down there, and how much of a light line there may be along it.
	float brow = cut.x * (cut.x < 0.0 ? verge.w : 1.0);
	float drop = own.y - FLOOR * cut.y;
	float shows = 1.0 - smoothstep(0.2, 0.5, verge.z);
	// How high it would be with nothing cut away.
	float peak = own.y;
	bool dug = false;
	float still = 1.0;
	float steep = 0.0;
	float sloped = 0.0; // how much of this is a ramp out of a hole
	vec3 front = face;
	if (!sunken && cut.x < 0.0 && (tall > 0.0 || cliff > 0.0)) {
		// The rock is gone here. Go on down until there's some again, or the wall or the floor of the hole. Within a cell all of
		// them are flat, so cell by cell it's clear where the line of sight meets the first one. Right at the edge some of what was
		// here still shows, or it would have steps.
		still = smoothstep(-2.0 * blur, 0.0, brow);
		float start = max(own.y, 0.0);
		float extra = start - cut.z;
		vec2 along = vec2(sight.x + (abs(sight.x) < 0.001 ? 0.002 : 0.0), sight.y);
		vec2 cell = floor(spot / CELL);
		ivec2 grid = textureSize(rims, 0) / ivec2(2, 1);
		vec2 last = cut.yz;
		float from = 0.0;
		tall = 0.0;
		for (int i = 0; i < 9; i++) {
			// How far down it gets to the end of the cell.
			vec2 ends = ((cell + step(0.0, along)) * CELL - place.xy) / along;
			float to = clamp(min(ends.x, ends.y), from, start);
			vec2 next = cut_at(place.xy + along * to);
			vec2 ray = start - vec2(from, to);
			vec2 whole = vec2(roof(last.y, extra), roof(next.y, extra));
			vec2 floors = min(FLOOR * vec2(last.x, next.x), whole) - ray;
			float first = within(floors.x, floors.y).x;
			vec2 off = place.xy + along * from - (cell + 0.5) * CELL;
			ivec2 texel = ivec2(mod(cell, vec2(grid)));
			for (int k = 0; k < 2; k++) {
				vec4 two = texelFetch(rims, texel + ivec2(grid.x * k, 0), 0);
				bool spur;
				vec2 one = behind(two.xy, off, along * (to - from), whole - ray, spur);
				vec2 other = behind(two.zw, off, along * (to - from), whole - ray, spur);
				// In a corner of the rock it has to be behind both.
				one = spur ? vec2(max(one.x, other.x), min(one.y, other.y)) : one;
				other = spur ? one : other;
				first = min(first, min(one.x > one.y ? 2.0 : one.x, other.x > other.y ? 2.0 : other.x));
			}
			if (first <= 1.0) {
				tall = start - mix(from, to, first);
				break;
			}
			last = next;
			from = to;
			cell += ends.x < ends.y ? vec2(sign(along.x), 0.0) : vec2(0.0, sign(along.y));
		}
		spot = place.xy + (start - tall) * along;
		// All the sides that this cell knows of. The highest one counts, but in a corner of the rock it's the lower one of the two.
		vec4 sides[5];
		float gaps[5];
		vec2 off = spot - (cell + 0.5) * CELL;
		ivec2 texel = ivec2(mod(cell, vec2(grid)));
		verge = vec4(-1000.0, 0.0, 0.0, 1.0);
		for (int k = 0; k < 2; k++) {
			vec4 one;
			vec4 other;
			bool spur = sides_of(texelFetch(rims, texel + ivec2(grid.x * k, 0), 0), off, one, other);
			vec4 found = (one.x > other.x) != spur ? one : other;
			verge = found.x > verge.x ? found : verge;
			sides[k * 2] = one;
			sides[k * 2 + 1] = other;
			gaps[k * 2] = abs(one.x - found.x) - found.x;
			gaps[k * 2 + 1] = abs(other.x - found.x) - found.x;
		}
		cut = vec3(verge.x, cut_at(spot));
		// The way is over the edge of the hole on the far side if the rock is lower there.
		bool above = cut.x >= 0.0;
		float full = roof(cut.z, extra);
		float bottom = min(FLOOR * cut.y, full) - full;
		if (above) {
			// Whatever is left of the rock has flat sides as well.
			vec2 beside = vec2(5.0, 0.0);
			vec2 way = vec2(roof(cut_at(spot - beside.xy).y, extra) - roof(cut_at(spot + beside.xy).y, extra),
					roof(cut_at(spot - beside.yx).y, extra) - roof(cut_at(spot + beside.yx).y, extra));
			cliff = smoothstep(3.5, 4.5, length(way));
			float panel = floor((dot(way, way) > 0.0 ? atan(way.y, way.x) : 1.57) / TAU * PANELS);
			way = vec2(cos((panel + 0.5) * TAU / PANELS), sin((panel + 0.5) * TAU / PANELS));
			tone = tone_of(way) * cliff;
			face = normalize(vec3(way.x * cliff, -way.y * cliff, 1.0));
			about = vec4(turned_by(way * cliff), tall / 96.0, about.a);
			brow = cut.x;
			drop = tall - FLOOR * cut.y;
			shows = 1.0 - smoothstep(0.2, 0.5, verge.z);
		} else {
			// The floor is one more of them. Where two of them meet a bit of both shows, or that line would have steps.
			sides[4] = vec4(bottom, 0.0, 0.0, 1.0);
			gaps[4] = -bottom;
			vec4 highest = verge.x > bottom ? verge : sides[4];
			// How fast it rises across the map, and how fast the line of sight gets nearer to it. The same for each of the others
			// says how far away on the screen the line is where the two of them meet.
			vec2 climb = highest.yz / highest.w;
			float nears = 1.0 + dot(climb, along);
			// One that's hardly any lower than the rock is no wall and no ramp.
			float stands = smoothstep(2.0, 6.0, -bottom);
			// The facets of a low ramp would be so small that they'd only make it look ragged.
			float big = smoothstep(8.0, 20.0, -bottom);
			float sum = 0.0;
			float walls = 0.0;
			cliff = 0.0;
			tone = 0.0;
			face = vec3(0.0);
			about.rgb = vec3(0.0);
			for (int i = 0; i < 5; i++) {
				vec2 way = -sides[i].yz;
				vec2 rises = sides[i].yz / sides[i].w;
				float comes = 1.0 + dot(rises, along);
				float gap = gaps[i] + highest.x;
				float much = gap <= 0.0 ? 1.0 : 0.0;
				if (gap > 0.0 && min(nears, comes) > 0.05) {
					much = max(1.0 - gap * nears / (blur * max(length(rises * nears - climb * comes), 0.001)), 0.0);
				}
				// A ramp isn't as steep as a wall, so it looks like open ground, and all of it has the colour of its middle.
				bool upright = sides[i].w < 0.75;
				float wall = upright ? stands : 0.0;
				float slide = i < 4 ? 1.0 - wall : 0.0;
				float counts = hills == 2 ? much : much * wall;
				sum += much;
				sloped += upright || i > 3 ? 0.0 : much;
				walls += counts;
				cliff += much * wall;
				face += much * normalize(vec3(way.x, -way.y, mix(sides[i].w, 1.0, wall)));
				about.rg += counts * turned_by(way);
				// A ramp is made of big facets, and each has a shade of its own. They're as long as the deepest one can be, so that all
				// their edges are straight.
				float run = dot(spot, vec2(-way.y, way.x)) / CHIP;
				float lower = mix(0.5, smoothstep(-blur, blur, (-sides[i].x / 40.0 - abs(fract(run) * 2.0 - 1.0)) * CHIP * 0.4), big);
				float chip = (mix(dice(vec2(floor(run + 0.5), 0.0), vec2(512.0)), dice(vec2(floor(run), 1.0), vec2(512.0)), lower) - 0.5) * big;
				float below = mix(0.3, 0.75, lower) + chip * 0.2;
				tone += much * mix(tone_of(way), chip, slide);
				about.b += much * mix(tall * 0.4, mix(min(full, 29.0), (full + bottom) * 0.4, below), slide) / 96.0;
			}
			cliff /= sum;
			sloped *= stands / sum;
			tone /= sum;
			face = normalize(face);
			about.rg /= max(walls, 0.001);
			about.b /= sum;
		}
		if (hills == 2) {
			about.g = (place.z - own.y) / 96.0;
		}
		// The edge at the top gets narrower where the wall gets lower.
		crest = above ? -1.0 : full + lip.a * (1.0 - smoothstep(0.0, 20.0, full - FLOOR * cut.y));
		// If there's rock towards the light it throws a shadow on the floor, with the same corners as the edge has.
		vec4 ahead = edge_at(spot + (hills == 2 ? LAMP : shady.xy) * (full - tall) * REACHES);
		dusky = above ? 0.0 : smoothstep(-1.0, 1.0, ahead.x * (ahead.x < 0.0 ? ahead.w : 1.0)) * smoothstep(1.0, 4.0, full - tall) * (1.0 - cliff);
		steep = cliff;
		front = face;
		peak = mix(above ? tall : full, own.y, still);
		tall = mix(tall, own.y, still);
		face = mix(face, slant, still);
		cliff = mix(cliff, float(what & 1), still);
		crest = (what & 1) == 1 ? mix(crest, own.w, still) : crest;
		about = mix(about, kind, still);
		sloped *= 1.0 - still;
		dug = still <= 0.5;
		tone = dug ? tone : own.x - 0.5;
	}
	// In the dark the edge of a hole catches the light where it's steep, or nobody could tell a hole from the shade.
	float fringe = sunken ? 0.0 : shows * smoothstep(-2.0 * blur, 0.0, brow) * (1.0 - smoothstep(2.0 - blur, 2.0 + blur, brow)) * smoothstep(8.0, 18.0, drop) * hem;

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
	// The ramp that leads out of a hole is a bit more like rock in the sun, or nobody could tell it from the floor.
	level = mix(level, side, sloped * TINT);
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
	// The river stays in its bed, however deep somebody cuts into its bank.
	float dry = sunken ? 1.0 : max(smoothstep(9.0, 12.0, tall), smoothstep(18.0, 24.0, place.z - own.y + tall));
	dry = max(dry, dug ? smoothstep(4.0, 5.0, cut.z) : 0.0);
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

	vec2 shake = dug ? 0.5 * sin(tone * vec2(5.0, 8.0)) : fract((tone + 0.5) * vec2(7.3, 13.7)) - 0.5;
	vec3 nick = vec3(shake, 0.0) * mix(hills > 0 ? 0.04 : 0.1, 0.34, cliff);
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
			tint.a *= smoothstep(0.05, 0.2, length(face.xy)) * mix(gentle, 1.0, max(smoothstep(10.0, 30.0, about.b * 96.0), sloped)) * max(smoothstep(2.0, 16.0, (about.b + about.g) * 96.0), sloped);
		}
		if (ramp > 0.0) {
			color = mix(color, shaded(high, fine) * (1.0 + tone * 0.1), ramp * (1.0 - smoothstep(-0.15, 0.1, shine)));
			tint = mix(tint, vec4(warm.rgb, warm.a * smoothstep(0.1, 0.5, shine)), ramp);
		}
	}
	float open = (hills == 2 ? 1.0 : 1.0 - cliff) * (1.0 - flood) * swell;
	color = mix(color, tint.rgb, tint.a * open) * mix(vec3(1.0), light, open);
	// Where a bit of both shows, each has its own light.
	float facing = hills > 0 ? 1.0 : mix(sunlit(front + nick, steep), sunlit(slant + nick, float(what & 1)), still);
	// Whatever cliff is higher than the way to the light is in it. A hole only has the shadow of its own walls, or its floor would
	// be half light and half dark. At night it has none, because the floor is dark enough.
	float hidden = -8.0;
	if (!sunken && hills != 2) {
		for (int i = 1; i <= 7; i++) {
			float ahead = float(i) * 13.0;
			hidden = max(hidden, cut_at(spot + shady.xy * ahead).x - peak - ahead * shady.z);
		}
	}
	facing *= min(mix(1.0, 0.36, smoothstep(4.0, 6.0, hidden)), mix(1.0, mix(DUSK, 1.0, hem), dusky * (1.0 - still)));
	float brim = sunken ? ASIDE : min(about.a * ASIDE, rim);
	float hard = min(fwidth(brim), most) * 0.7 + 0.001;
	color = mix(color, brink.rgb, (1.0 - smoothstep(brink.a - hard, brink.a + hard, brim)) * smoothstep(0.2, 0.7, swell));
	vec3 lit = color * mix(shade, vec3(1.0), facing) + lift * (1.0 - facing);
	lit = mix(lit, mix(crown, lip.rgb, float(what & 1)), fringe);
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
