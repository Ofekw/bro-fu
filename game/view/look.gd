extends RefCounted
## The one source of colour, light, sky and haze, for the 3D view and the 2D interface.
##
## Colours are named for what they are in the world and sampled from the Sunburn frames.
## Nothing here is black or grey: shadow is always cobalt or violet, and INK is the
## darkest thing on screen. The brightest is always energy.

# Rock, from the flat tops people run on down through the bands of a cliff.
const CREAM := Color("fddb90")
const MAGENTA := Color("f62059")
const ORANGE := Color("fc7a1e")
const BUTTER := Color("fbcb74")
const TEAL := Color("049db4")
# Shade, from the lightest to the darkest.
const PLUM := Color("7d0a80")
const VIOLET := Color("5b2bd6")
const COBALT := Color("0c35e0")
const NAVY := Color("051a9c")
const INK := Color("010f66")

# Day.
const SKY := Color("1fdce4")
const SKY_LOW := Color("8cf1ee")
const CLOUD := Color("fcf8d0")
const CLOUD_SHADE := Color("95cbf8")
const LILAC := Color("ab86ee")
# Far away, lit rock fades to this and shaded rock to LILAC.
const HAZE := Color("f7a3b4")
const POOL := Color("53c4f2")
# The sun runs from the first of these at its lower left to the last at its upper right.
const SUN := [Color("ff64b6"), Color("ff5fb0"), Color("ff70a6"), Color("ff8698"), Color("ffc072"), Color("fff07a")]

# Night. Rock turns deep violet and its seams light up as neon tubes.
const NIGHT_SKY := [Color("120a8e"), Color("5a10b4"), Color("e02a9a"), Color("ff7a4c")]
const NIGHT_SUN := [Color("dc06a2"), Color("f00fa1"), Color("f41d90"), Color("fa206d"), Color("fb5a50"), Color("fd884e")]
const NEON_PINK := Color("ff6cf2")
const NEON_CYAN := Color("49e2ff")
# For lines behind the fight. The two above belong to rock you can stand on.
const NEON_VIOLET := Color("a24cff")

# Energy: a white-hot core inside a pink glow with a violet edge.
const HOT := Color("ffffff")
const GLOW := Color("ff5cf0")
const HALO := Color("8c3cff")

# Words and marks. PAPER goes on NAVY or INK, and INK on anything bright.
const PAPER := Color("fffbe8")
const WARNING := Color("ff2e4d")
const GOOD := Color("7bf23c")

# Each player's colour: the one their body wears, then two steps into the shade. This and the next are only variables as long as a
# violet fourth player is on trial, with p4=violet in the address.
static var CREW := [
	[Color("4dfa9c"), Color("1ccb7c"), Color("017887")],
	[Color("ff2c62"), Color("cf0e58"), Color("760598")],
	[Color("2fa2ff"), Color("1068f8"), Color("0214d6")],
	[Color("ffcc18"), Color("f5960a"), Color("d05805")],
]
# The two sides of a 2v2, MOON then SUN, each between the colours of its own pair.
static var TEAM := [
	[Color("8ef7ff"), Color("16c3ee"), Color("0a5fc4")],
	[Color("ffc24a"), Color("ff7a1a"), Color("b0208a")],
]
static var violet := false
# Light, main and shade of the lump everyone chases in Gold Rush.
const GOLD := [Color("fff6b0"), Color("ffc21c"), Color("e8720c")]
# One per power family, in the order of Powers.Family.
const POWER := [
	Color("ff5cf0"), Color("ffd21f"), Color("c93bff"), Color("ff5a1f"), Color("12d7ff"),
	Color("9dff2e"), Color("20e07a"), Color("6a6cff"), Color("ff3d77"),
]


# Blend along a list of evenly spaced colours.
static func along(stops: Array, t: float) -> Color:
	var at := clampf(t, 0.0, 1.0) * (stops.size() - 1)
	var i := mini(int(at), stops.size() - 2)
	return stops[i].lerp(stops[i + 1], at - i)

# One hour of one place. Solid things take these from the light rather than from their own
# colours, so a change of hour repaints everything at once. A colour in full light keeps
# itself times plain. Turned away it becomes itself times a gain plus a lift, and the alpha
# of deep is how much of itself it keeps in full shade. Each haze is a colour and how thick
# it gets over lit faces, over shaded ones and at the horizon. Fade is how far off that last one
# begins and how slowly it builds up, so every row of rock is paler than the one before it. Mist is
# what lies in the valley, and veil how much of it there is over the nearest rock. Hush is laid
# over the scenery close behind each player: by day green and yellow need shade
# behind them, and red and blue light. Somebody all in black needs light at any hour, whoever plays
# him. Glow is how strong the light round what burns is, and how much of what's behind it hides.
#
# Everything behind the fight keeps to a calm range: pastels in a lilac haze by day, cobalt and
# violet by night, when nothing down there but a thin edge is lit. No fighter wears it, so people,
# swords and the rock you stand on stay the strongest colours on screen.
const DAY := {
	"sky": [Color("1fd6e6"), Color("3adfe9"), Color("7cebee"), Color("c6f8ef")],
	"sun": SUN,
	"sun_at": Vector3(92, 150, -900),
	# How the sun's facets are coloured: how much each blends from corner to corner, and how far it strays.
	# Then the glow in the sky round it, and how much of its foot is lost in the haze of the horizon.
	"sun_facets": Vector2(0.45, 0),
	"halo": Color.TRANSPARENT,
	"sun_foot": 0.0,
	"key": Vector3(0.55, 0.62, 0.56),
	"plain": Vector3(1, 1, 1),
	"mid_gain": Vector3(0.90, 0.70, 0.94),
	"mid_lift": Vector3(0.02, 0.02, 0.10),
	"deep": Color(0.10, 0.12, 0.62, 0.22),
	"warm": Color("fcae9c", 0.36),
	"cool": Color("a486f8", 0.82),
	"far": Color("b8d4ff", 0.97),
	# What the last rows of mesas sink into, and how far. After that, how much of its bands rock keeps at any distance.
	"horizon": Color("98ecf6", 0.95),
	"sinks": Vector2(640, 1060),
	"traces": 0.35,
	# The rock far behind the fight: where the light on it comes from, how far a facet has to turn for
	# none of it and for all of it, and what lit and dark facets turn to on their way into the haze.
	"sunward": Vector3(0.74, 0.55, 0.38),
	"relief": Vector2(0.45, 0.85),
	"far_sides": [Color("e8caef"), Color("b8bbf7")],
	"fade": Vector2(170, 230),
	"veil": 0.58,
	"mist": Color("a88cf6", 0.62),
	"mist_reach": Vector2(-60, -6),
	"hush": [Color("5a34e4", 0.42), Color("fff4f0", 0.55), Color("fff4f0", 0.55), Color("5a34e4", 0.42)],
	"hush_black": Color("fff4f0", 0.55),
	"glow": Vector2(1.0, 0.6),
	# What the light of a blow does to the rock beside it: how much it brings out of the rock's own colours,
	# how much of its own it adds where that's dark, and how far the neon takes it on.
	"lamps": Vector3(0.12, 0.22, 0.2),
	"cloud": Color("fdf8d2"),
	"cloud_mid": Color("dcebf8"),
	"cloud_shade": Color("86bbf8"),
	"cloud_seam": Color(1, 1, 1, 0),
	# The valley floor: water close by and far off, the tops of four steps in turn, and their edges, with those
	# that are lit on either side of the plain one. The lower the alpha, the more it glows.
	"terraces": [
		Color("4cc4f4", 0.2), Color("d4f4f0", 0.3), Color("c0a8fa", 0.3), Color("ffe0b0", 0.3), Color("f4b4c8", 0.3),
		Color("fff0c8", 0.3), Color("fffaf0", 0.5), Color("fbe0cc", 0.5), Color("fff0c8", 0.5),
	],
	"viaduct": Color.WHITE,
	# How high its deck is and how far back it stands once the canyon lies on its side.
	"viaduct_over": Vector2(28, -130),
	"train": [Color("fdd9a0"), Color("b2267c"), Color("9a2a9e")],
	# What the canyon turns into while a map swings round: lines in the colours of its mesas, of the valley floor and
	# of a few that shine out between them.
	"smears": [
		[Color("f98cc0"), Color("b89cf6"), Color("ffb48c"), Color("f4a8dc"), Color("9c8cf4"), Color("ffd8a4")],
		[Color("8ea4fa"), Color("b48cf4"), Color("6ed4f0"), Color("f49ad0"), Color("ffc49c")],
		[Color("fffbe4"), Color("fff0b8"), Color("4ee4f0"), Color("ff6cb0")],
	],
	# Up to an alpha of 1, balloons are lit from inside. The lower it is, the more.
	"balloons": [Color("fff2d8", 6.0), Color("ffd884", 6.0), Color("bff2f4", 6.0), Color("f6c8ff", 6.0)],
	# The weather the hour can have, and what each kind does to the values above. "Wind" is how much
	# faster everything flies and "veil" lies over the sun. "Fall" is rain or dust in the air: which way it
	# goes in a second, how long its slivers are next to a shower's, and their colour. "Wall" is a bank of
	# dust in the valley, in three tones, and "bow" a rainbow.
	"weathers": {
		&"clear": {},
		&"dust": {
			"wind": 1.5,
			"sky": [Color("52cfd6"), Color("a4dcca"), Color("fbdfb0"), Color("ffd9a6")],
			"sun_veil": Color("fff0cc", 0.5),
			"far": Color("ffdcb0", 0.97),
			"horizon": Color("ffd9a6", 0.95),
			"fade": Vector2(310, 150),
			"far_sides": [Color("ffd8b0"), Color("dc9cc0")],
			"mist": Color("f6b894", 0.68),
			"cloud": Color("fff4da"), "cloud_mid": Color("fddcb4"), "cloud_shade": Color("f0b896"),
			"fall": [Vector2(52, -3), 1.7, Color("fff0d0")],
			"wall": [Color("ffdfa6"), Color("fca67c"), Color("d9749a")],
		},
		&"shower": {
			"wind": 1.0,
			"sky": [Color("34b4dc"), Color("66c8e6"), Color("aee0ee"), Color("def0f2")],
			"horizon": Color("bce6f0", 0.95),
			"cloud": Color("eceefc"), "cloud_mid": Color("b6c4f0"), "cloud_shade": Color("7e92e4"),
			"fall": [Vector2(11, -44), 1.0, Color("e2e9ff")],
			"bow": true,
		},
	},
	"neon": 0.0,
	# How near to white the line along an edge that glows gets. Only what's about to hurt someone is white-hot.
	"glare": 0.0,
	# The rock people fight on: the pairs of colours its layers are picked from, upper then lower,
	# the layer that's hard to dig, and the thin seams between some of them. A layer from an even
	# place in the list always lies next to ones from odd places, so stripes stay easy to tell apart.
	# They differ in colour much more than in how light they are, or they'd draw the eye off the fight.
	"strata": [
		[Color("fb8442"), Color("f57c43")], [Color("f66e5e"), Color("ef675e")], [Color("f69049"), Color("f18848")],
		[Color("ee696e"), Color("e7626f")], [Color("fb7548"), Color("f56d49")], [Color("de6782"), Color("d66181")],
	],
	"tough": [Color("6e4fc1"), Color("654bb9")],
	"seams": [Color("f7ab64")],
	"tough_seam": Color("9a80d8"),
	"spill": [],
	# While a whole block of that rock turns in the light its layers show in broad plain bands, a colour for each pair
	# of theirs, and its facets lean towards the first of these where they're turned away and the second where they're lit.
	"broad": [Color("f59740"), Color("e9597d"), Color("f7a74e"), Color("d14d7b"), Color("f97c3d"), Color("b94f87")],
	"sides": [Color(0.8, 0.0, 0.72, 0.16), Color(1.0, 0.95, 0.62, 0.24)],
	# Facets lean towards the first or the second of these by up to its alpha, so neighbours never quite match.
	"tones": [Color(1.0, 0.93, 0.72, 0.09), Color(0.62, 0.05, 0.62, 0.09)],
	# How far round the facets of the front have to turn for none of the light, and for all of it.
	"grain": Vector2(0.0, 0.8),
	# What covers those layers where rock meets air. Alpha is how much of them a colour hides, and past
	# 1 it glows, until at 2 it is all light. Crust is the edge you land on and top the ground behind
	# it, two tones in front and one at the back. Flank is an edge that catches the sun.
	"crust": BUTTER,
	"top": [Color("ffedb8"), Color("fbdc98"), Color("f8b9ae")],
	"flank": Color(CREAM, 0.35),
	# The bits of it that jump up where somebody lands hard, in the light and in the shade.
	"chips": [Color("fff3cc"), Color("f0953c")],
	"recede": Color(LILAC, 0.4),
	"under": Color(PLUM, 0.55),
	# A blast leaves an edge of its own, a brighter one where you can stand, and rings down the hole. All of it stays close
	# to the colours of the rock: a map gets full of holes, and none of them matters more than the fight.
	"scar": [Color("b05070"), Color("f7c274")],
	"rings": [Color("e07a48"), Color("f0a468"), Color("e8946a"), Color("c8607a"), Color("8a4a9a")],
	# Bedrock never breaks. Pale blue marks where it starts.
	"bed": [Color("111c82"), Color("161f85"), Color("192390"), Color("1d30a0")],
	"bed_edge": Color("3a61c4"),
	"cave": [Color("372892"), Color("3c238b"), Color("442387"), Color("352d9b"), Color("4b2483")],
	"lip": Color("63287a"),
	"shade": Color(PLUM, 0.45),
	# The bands of the rock far behind the fight, from low to high, each with its thickness.
	"far_rock": [
		[Color("fb86a8"), 1.1], [Color("fcc0a0"), 0.9], [Color("fbdcb8"), 0.6], [Color("f98cb4"), 1.0],
		[Color("fcb2a4"), 0.8], [Color("ee8cce"), 1.0], [Color("fbd6b4"), 0.6], [Color("fca2a6"), 1.0],
		[Color("f78aba"), 0.9], [Color("fccaa8"), 0.8], [Color("e890d2"), 0.9], [Color("fcb8a6"), 0.9],
		[Color("fbdcb8"), 0.6], [Color("fa8cb0"), 1.1],
	],
	"far_seams": [],
	# The canyon on its back, seen from above. Low is the ground between the hills and top what's on them. Bands are the
	# layers of a side that faces the viewer, from the lowest ground up, and pits the same in a hole while the rock comes
	# down. Their alpha is where each one ends: in pixels, or as a share of how deep the hole is. Side is a slope to the
	# right or left, far one that faces away, and lip the edge at the top of one, with how far that goes down. Sunny and
	# shady are where the light comes from, for the ground and for the shadows of the hills. Shade is what's left of a
	# colour out of the light and lift what the sky adds to it. Shadow is what's left of one below somebody, and glint the
	# ripples on the water. Chasm is the side of a pit from its edge down, with how far down each layer goes as a share,
	# abyss its floor, gloom what's left there out of the sun, and brink the line round it, with how wide that is in pixels.
	# Hem is how much of the light on the front edge of a hole goes on all the way round it.
	"lying": {
		"low": Color("f5ae7c"),
		"top": Color("fee7b6"),
		"crown": Color("fff6dc"),
		"side": Color("f79a52"),
		"far": Color("f3b183"),
		"lip": Color("fd8426", 5.0),
		"bands": [Color("6a1fa8", 6.0), Color("f08468", 7.4), Color("a8329c", 17.0), Color("f7ab64", 18.4), Color("e2407a", 99.0)],
		"pits": [Color("7a3a9c", 0.3), Color("b8507e", 0.6), Color("e07a58", 0.86), Color("fd8426", 1.0)],
		"chasm": [Color("c2527a", 0.22), Color("96388a", 0.55), Color("6a2a90", 1.0), Color("6a2a90", 1.0)],
		"abyss": Color("52288a"),
		"gloom": Vector3(0.62, 0.5, 0.8),
		"brink": Color("fbd3a2", 3.0),
		"hem": 0.0,
		"sunny": Vector3(0.55, 0.16, 0.82),
		"shady": Vector3(0.97, -0.24, 0.55),
		"shade": Color(0.52, 0.32, 0.6),
		"lift": Color(0.07, 0.01, 0.21),
		"gleam": Vector3(1.03, 1.08, 1.14),
		"dim": Vector3(0.95, 0.84, 0.82),
		"water": Color("187470"),
		"shallow": Color("22807a"),
		"glint": Color("9accb8"),
		"shadow": Color(0.62, 0.45, 0.58),
		"haze": Color("f9c9b0"),
	},
	# What the other two looks of its hills change about that. Bright and dull are the slopes of the rocks in the light and
	# out of it. Waves are bands along the height lines, from the lowest ground up, with how high each one goes in pixels.
	# Warm is what every slope in the light turns to then, and cool what open ground does out of it, with how much. The sides
	# of the rocks show the layers of dusk there. Low, top, lip and bands are for the rock while it falls over, and the last
	# of the bands is what it passes through on the way there.
	"hills": [{}, {
		"gleam": Vector3(1.02, 1.06, 1.08),
		"dim": Vector3(0.97, 0.82, 0.92),
		"bright": Color("fdd9a4"),
		"dull": Color("f0a087"),
		"lip": Color("f0a087", 0.0),
		"bands": [Color("f0a087", 99.0), Color("f0a087", 99.0), Color("f0a087", 99.0), Color("f0a087", 99.0), Color("e2407a", 99.0)],
	}, {
		"dim": Vector3(0.95, 0.76, 0.86),
		"waves": [
			Color("f0935a", 9.0), Color("f5a66c", 20.0), Color("f8b67e", 32.0), Color("f9c691", 46.0), Color("fbd3a2", 64.0),
			Color("fbdfb2", 82.0), Color("fbe7c0", 999.0),
		],
		"warm": Color("fff0bc", 0.45),
		"cool": Color("f09a84", 0.7),
		"gentle": 1.0,
		"dusk": [
			Color("f0935a", 5.0), Color("ea8266", 11.0), Color("e77678", 19.0), Color("ef8a84", 27.0), Color("f6a28e", 36.0),
			Color("fabc9a", 44.0), Color("fad5af", 999.0),
		],
		"water": Color("2aa4aa"),
		"shallow": Color("4abcbc"),
		"glint": Color("d8f4e4"),
		"low": Color("f0935a"),
		"top": Color("f9c691"),
		"lip": Color("f6a28e", 0.0),
		"bands": [Color("ea8266", 11.0), Color("e77678", 19.0), Color("ef8a84", 27.0), Color("f6a28e", 99.0), Color("e2407a", 99.0)],
	}],
	# The dust that flies up as it lands and gets up, from the light down into the shade. Burst is for the crown in front
	# and then for the one behind it.
	"slam": {
		"dust": [Color("ffebc8"), Color("fcc797"), Color("bd7cbc")],
		"burst": [Color("fff3d6"), Color("ffd6a0"), Color("f7a274"), Color("ffc084"), Color("fa9a68"), Color("e66f7c")],
	},
}
const NIGHT := {
	"sky": NIGHT_SKY,
	"sun": NIGHT_SUN,
	"sun_at": Vector3(92, 46, -900),
	"sun_facets": Vector2(0.15, 0.14),
	"halo": Color("f02a90", 0.75),
	"sun_foot": 1.0,
	"key": Vector3(0.50, 0.58, 0.64),
	"plain": Vector3(0.62, 0.23, 0.93),
	"mid_gain": Vector3(0.58, 0.40, 0.92),
	"mid_lift": Vector3(0.03, 0.0, 0.12),
	"deep": Color(0.03, 0.02, 0.36, 0.22),
	"warm": Color("e42c9c", 0.36),
	"cool": Color("4a22d8", 0.76),
	"far": Color("c03cc8", 0.95),
	"horizon": Color("ff6a7c"),
	"sinks": Vector2(160, 480),
	"traces": 0.4,
	"sunward": Vector3(0.74, 0.55, 0.38),
	"relief": Vector2(0.4, 0.9),
	"far_sides": [Color("b0409a"), Color("5a2eb8")],
	"fade": Vector2(112, 165),
	"veil": 0.72,
	"mist": Color("4a1cd0", 0.7),
	"mist_reach": Vector2(-60, -6),
	"hush": [Color("4a12d4", 0.55), Color("2c0cb0", 0.6), Color("4a12d4", 0.55), Color("4a12d4", 0.55)],
	"hush_black": Color("b8a8ff", 0.6),
	"glow": Vector2(0.65, 0.85),
	"lamps": Vector3(0.4, 0.28, 0.4),
	"cloud": Color("a02cf6"),
	"cloud_mid": Color("7119ee"),
	"cloud_shade": Color("3a12c8"),
	"cloud_seam": Color("d05cff", 0.7),
	"terraces": [
		Color("1c36e0", 0.3), Color("e84cc0", 0.35), Color("2416b0", 0.45), Color("4422cc", 0.45), Color("2e18bc", 0.45),
		Color("5a24c8", 0.45), Color("e0359e", 0.4), Color("6a30d8", 0.6), Color("d8642c", 0.4),
	],
	"viaduct": Color(0.36, 0.16, 0.70),
	"viaduct_over": Vector2(-20, -190),
	"train": [Color("ff9a5c"), Color("8a1c9c"), Color("6a16a4")],
	"smears": [
		[Color("8a18b8"), Color("5a16c4"), Color("c0289c"), Color("7420d4"), Color("3c18c0"), Color("e0408c")],
		[Color("2a16b4"), Color("4418c8"), Color("1c2cd0"), Color("6a1ab8"), Color("a0229c")],
		[Color("ff6ce0"), Color("49c8ff"), Color("ff9a5c"), Color("a46cff")],
	],
	"balloons": [Color("ff9a5c", 0.7), Color("ff6ab4", 0.7), Color("a878ff", 0.7)],
	# By night too: "curtain" is an aurora, in its colours at the hem and at the top, "bolt" lightning,
	# "stars" how many of the stars show and "meteors" a shower of falling ones.
	"weathers": {
		&"clear": {},
		&"aurora": {
			"sky": [Color("0a0a78"), Color("30129c"), Color("7a1eb6"), Color("e8509c")],
			"horizon": Color("e8509c"),
			"cloud": Color("6a3cf0"), "cloud_mid": Color("5420dc"), "cloud_shade": Color("2c14b0"),
			"curtain": [Color("18f0b0"), Color("9a3cff")],
		},
		&"storm": {
			"wind": 1.2,
			"sky": [Color("180c90"), Color("400ea0"), Color("a01e94"), Color("e8587c")],
			"horizon": Color("e8587c"),
			"cloud": Color("6c22cc"), "cloud_mid": Color("4612a8"), "cloud_shade": Color("260a86"),
			"stars": 0.15,
			"fall": [Vector2(14, -46), 1.05, Color("8a68f6")],
			"bolt": Color("e4b8ff"),
		},
		&"meteors": {
			"meteors": 1.0,
		},
	},
	"neon": 1.0,
	"glare": 0.35,
	"strata": [
		[Color("982379"), Color("8b1f77")], [Color("612399"), Color("551f93")], [Color("a22269"), Color("961d68")],
		[Color("5224a1"), Color("462099")], [Color("872385"), Color("7b1f81")], [Color("732091"), Color("671c8c")],
	],
	"tough": [Color("2418b4"), Color("1c129c")],
	# Deeper than the neon above, so that nothing on the rock is as light as a blade or the light round it.
	"seams": [Color("c02c9e", 0.35), Color("2c68dc", 0.35), Color("c65a2c", 0.35)],
	"tough_seam": NEON_VIOLET,
	# What each of those does to the rock around it, then what the tough one does. Alpha is how strongly.
	"spill": [Color("ff1a9c", 0.2), Color("0a7cff", 0.2), Color("ff5a14", 0.2), Color("6a1cff", 0.25)],
	"broad": [Color("9a1274"), Color("4a0f9c"), Color("a8185e"), Color("2810a0"), Color("84107e"), Color("5c0e94")],
	"sides": [Color(0.10, 0.0, 0.55, 0.3), Color(1.0, 0.25, 0.75, 0.16)],
	"tones": [Color("ff4ac0", 0.28), Color("1408b8", 0.3)],
	"grain": Vector2(-0.1, 0.88),
	"crust": Color("f8761a", 1.6),
	"top": [Color("c84464", 1.05), Color("aa307c", 1.05), Color("64108a")],
	"flank": Color("ff4ab8", 0.3),
	"chips": [Color("ffa651"), Color("cf2f6c")],
	"recede": Color("3a12c8", 0.45),
	"under": Color(INK, 0.5),
	"scar": [Color("a8347c", 1.2), Color("f8761a", 1.6)],
	"rings": [Color("c04a58", 1.2), Color("8a3a90", 1.1), Color("6a2a9c"), Color("8a3a80"), Color("a03a80")],
	"bed": [Color("0a0a6e"), Color("0c0c82"), Color("12129a"), Color("1a22b8")],
	"bed_edge": Color("2a6ad8", 1.4),
	"cave": [Color("1a0a6a"), Color("240a70"), Color("14086a"), Color("30107c"), Color("0e0a74")],
	"lip": Color("a024b0"),
	"shade": Color("ff5c34", 0.6),
	"far_rock": [
		[Color("9a1cae"), 1.1], [Color("7a16a8"), 0.9], [Color("b4249c"), 0.8], [Color("6414a6"), 1.0],
		[Color("a01ea6"), 1.0], [Color("7a16a8"), 1.1], [Color("b4249c"), 0.7], [Color("8418aa"), 1.0],
		[Color("6414a6"), 0.9], [Color("9a1cae"), 1.0],
	],
	# Neon tubes between the bands: which band each sits on top of, its colour and its size.
	# Alpha is how bright it burns.
	"far_seams": [[2, Color(NEON_VIOLET, 0.15), 0.7], [6, Color(NEON_VIOLET, 0.15), 0.7]],
	"lying": {
		"low": Color("26128c"),
		"top": Color("7228a4"),
		"crown": Color("9a48bc"),
		"side": Color("52189a"),
		"far": Color("4a1c98"),
		"lip": Color("a84cc0", 4.0),
		"bands": [Color("1c0f8c", 6.0), Color("4a3fc8", 7.6), Color("3a12a0", 17.0), Color("8a2a9c", 18.6), Color("8c1478", 99.0)],
		"pits": [Color("0a0a5c", 0.34), Color("2a10a0", 0.66), Color("5c0e94", 0.88), Color("a84cc0", 1.0)],
		"chasm": [Color("7a2cac", 0.22), Color("4a1890", 0.55), Color("2a0c60", 1.0), Color("2a0c60", 1.0)],
		"abyss": Color("1c0a54"),
		"gloom": Vector3(0.6, 0.55, 0.8),
		"brink": Color("a450c0", 3.0),
		"hem": 1.0,
		"sunny": Vector3(0.55, 0.16, 0.82),
		"shady": Vector3(0.97, -0.24, 0.55),
		"shade": Color(0.42, 0.36, 0.66),
		"lift": Color(0.0, 0.0, 0.08),
		"gleam": Vector3(1.2, 1.2, 1.14),
		"dim": Vector3(0.72, 0.68, 0.84),
		"water": Color("4326a8"),
		"shallow": Color("21137a"),
		"glint": Color("8e68e0"),
		"shadow": Color(0.36, 0.3, 0.6),
		"haze": Color("4a1694"),
	},
	"hills": [{}, {
		"gleam": Vector3(1.24, 1.24, 1.16),
		"dim": Vector3(0.66, 0.62, 0.86),
		"bright": Color("8a38b8"),
		"dull": Color("4a1a94"),
		"lip": Color("4a1a94", 0.0),
		"bands": [Color("4a1a94", 99.0), Color("4a1a94", 99.0), Color("4a1a94", 99.0), Color("4a1a94", 99.0), Color("8c1478", 99.0)],
	}, {
		"gleam": Vector3(1.1, 1.1, 1.08),
		"dim": Vector3(0.78, 0.72, 0.9),
		"waves": [
			Color("221088", 10.0), Color("401a96", 22.0), Color("5e24a0", 34.0), Color("7a2cac", 48.0), Color("9440b8", 64.0),
			Color("9c48bc", 82.0), Color("a450c0", 999.0),
		],
		"warm": Color("d85cb4", 0.4),
		"cool": Color("3a1cac", 0.7),
		"gentle": 0.65,
		"dusk": [
			Color("221088", 5.0), Color("3016a0", 12.0), Color("4620b4", 20.0), Color("622cbc", 28.0), Color("7e36c0", 36.0),
			Color("903cbe", 44.0), Color("9c48bc", 999.0),
		],
		"low": Color("221088"),
		"top": Color("7a2cac"),
		"lip": Color("7e36c0", 0.0),
		"bands": [Color("3016a0", 12.0), Color("4620b4", 20.0), Color("622cbc", 28.0), Color("7e36c0", 99.0), Color("8c1478", 99.0)],
	}],
	"slam": {
		"dust": [Color("8f6fd8"), Color("5a37b4"), Color("2e1a88")],
		"burst": [Color("f0b4ff"), Color("d67cf4"), Color("a040d8"), Color("b050ea"), Color("8a34cc"), Color("5c20a8")],
	},
}

# The bands of a rainbow, from the outside in.
const BOW := [Color("ff5c9c", 0.62), Color("ff9a4c", 0.62), Color("ffe070", 0.62), Color("4fd8b8", 0.62), Color("9a78ff", 0.62)]

# Rows in a rock texture. Each paints the same bands in slightly different tones, so
# neighbouring facets never quite match.
const TONES := 8
# How many units of height the bands of a rock texture cover before they repeat.
const LAYERS := 19.0
const TEXELS := 1024
# What the looks of the lying canyon's hills are called: as they are, soft slopes, and bands like those of The Wave in Arizona.
const HILLS: Array[String] = ["today", "soft", "wave"]
# A tube colours a strip of rock right below it. Past that its light fades out, this far above and below, in pixels.
const STRIP := 9.0
const SPILL := Vector2(10.0, 28.0)
# How much of that strip's light is its own, which is also what carries the light of a blow along it.
const CARRY := 0.55

# The hour the materials are painted for.
static var hour := DAY
# Which of the three looks the hills of the lying canyon have, as a place in HILLS, until one of them is picked for good.
static var hills := 0
static var _materials := {}


# The rock behind the fight. It also takes plain corner colours.
static func far_rock() -> ShaderMaterial:
	return _material(&"far_rock", "res://game/view/rock.gdshader")


static func cloud() -> ShaderMaterial:
	return _material(&"cloud", "res://game/view/cloud.gdshader")


# Clouds of dust, in colours of their own.
static func dust() -> ShaderMaterial:
	var ink := _material(&"dust", "res://game/view/cloud.gdshader")
	ink.set_shader_parameter(&"boil", 0.16)
	return ink


# Glowing lines, added to whatever is behind them. Like everything see-through in the canyon and the sky, they go under
# whatever is further forward.
static func neon() -> ShaderMaterial:
	var ink := _material(&"neon", "res://game/view/neon.gdshader")
	ink.render_priority = -2
	return ink


# Corner colours in the light of the hour, for props. An alpha of 1 is matte and 0 glows.
static func paint() -> ShaderMaterial:
	return _material(&"paint", "res://game/view/paint.gdshader")


# What burns, in its owner's colour with a white-hot core.
static func burn() -> ShaderMaterial:
	return _material(&"burn", "res://game/view/burn.gdshader")


# What a blow leaves in the air, in three shades of whoever it's about.
static func blow() -> ShaderMaterial:
	return _material(&"blow", "res://game/view/blow.gdshader")


# Dust that bursts up, in three tones of its own.
static func puffs() -> ShaderMaterial:
	return _material(&"puffs", "res://game/view/puffs.gdshader")


# The same for dust that shoots out as the canyon lands.
static func burst() -> ShaderMaterial:
	return _material(&"burst", "res://game/view/burst.gdshader")


# The light round what burns.
static func glow() -> ShaderMaterial:
	return _material(&"glow", "res://game/view/glow.gdshader")


static func _material(name: StringName, shader: String) -> ShaderMaterial:
	if name not in _materials:
		var made := ShaderMaterial.new()
		made.shader = load(shader)
		_materials[name] = made
	return _materials[name]


# Repaints every material for the hour.
static func apply(next: Dictionary) -> void:
	hour = next
	for name: String in ["key", "plain", "mid_gain", "mid_lift", "deep"]:
		var value: Variant = hour[name]
		RenderingServer.global_shader_parameter_set("look_" + name, value.normalized() if name == "key" else value)
	for name: String in ["warm", "cool", "far"]:
		RenderingServer.global_shader_parameter_set("look_air_" + name, hour[name])
	RenderingServer.global_shader_parameter_set("look_mist", hour.mist)
	for name: StringName in [&"sunward", &"relief", &"fade", &"veil", &"mist_reach", &"horizon", &"sinks"]:
		far_rock().set_shader_parameter(name, hour[name])
	far_rock().set_shader_parameter(&"far_lit", hour.far_sides[0])
	far_rock().set_shader_parameter(&"far_shade", hour.far_sides[1])
	far_rock().set_shader_parameter(&"terrace", PackedColorArray(hour.terraces))
	far_rock().set_shader_parameter(&"traces", Color(_average(hour.far_rock), hour.traces))
	for name: String in ["cloud", "cloud_mid", "cloud_shade", "cloud_seam"]:
		cloud().set_shader_parameter(name, hour[name])
	for ink: ShaderMaterial in [burn(), blow()]:
		ink.set_shader_parameter(&"hot", HOT)
		ink.set_shader_parameter(&"ink", INK)
		ink.set_shader_parameter(&"neon", hour.neon)
	for i: int in 3:
		puffs().set_shader_parameter([&"pale", &"plain", &"deep"][i], hour.slam.dust[i])
	burst().set_shader_parameter(&"inks", _layers(hour.slam.burst))
	glow().set_shader_parameter(&"halo", HALO)
	glow().set_shader_parameter(&"glow", hour.glow)
	var bands := _cake(hour.far_rock, hour.far_seams, TEXELS, TEXELS / LAYERS, 11, DAY.tones)
	bands.generate_mipmaps()
	far_rock().set_shader_parameter(&"bands", ImageTexture.create_from_image(bands))


# Lets so much of a weather come over whatever stands behind the fight. The fight keeps its light.
static func weather(to: Dictionary, share: float) -> void:
	RenderingServer.global_shader_parameter_set("look_air_far", blend("far", to, share))
	RenderingServer.global_shader_parameter_set("look_mist", blend("mist", to, share))
	for name: String in ["fade", "horizon"]:
		far_rock().set_shader_parameter(name, blend(name, to, share))
	var sides: Array = blend("far_sides", to, share)
	far_rock().set_shader_parameter(&"far_lit", sides[0])
	far_rock().set_shader_parameter(&"far_shade", sides[1])
	for name: String in ["cloud", "cloud_mid", "cloud_shade"]:
		cloud().set_shader_parameter(name, blend(name, to, share))


## From here on the fourth player is violet and not yellow. That has to happen before anything has been drawn.
static func turn_violet() -> void:
	violet = true
	CREW[3] = [Color("f25cff"), Color("b824e6"), Color("5c12b4")]
	TEAM[1] = [Color("ff6ac8"), Color("e8329a"), Color("8a1c8a")]


## What's laid over the scenery behind this player. Violet wants the same as blue.
static func hush(id: int) -> Color:
	return hour.hush[2 if violet and id == 3 else id]


# One of the hour's values, so far on its way to what a weather makes of it.
static func blend(name: String, to: Dictionary, share: float) -> Variant:
	var own: Variant = hour[name]
	if name not in to:
		return own
	if own is Array:
		return range(own.size()).map(func(i: int) -> Color: return own[i].lerp(to[name][i], share))
	return lerp(own, to[name], share)


# The colours of the lying canyon the way shaders take them, by name.
static func lying() -> Dictionary[StringName, Variant]:
	var all: Dictionary[StringName, Variant] = {&"hills": hills}
	var colors: Dictionary = hour.lying.merged(hour.hills[hills], true)
	for name: StringName in colors:
		var value: Variant = colors[name]
		all[name] = _layers(value) if value is Array else value
	all[&"sunny"] = (hour.lying.sunny as Vector3).normalized()
	return all


static func _layers(colors: Array) -> PackedVector4Array:
	var all := PackedVector4Array()
	for color: Color in colors:
		all.append(Vector4(color.r, color.g, color.b, color.a))
	return all


# The layers of one map's own rock, from the top of the map down, one texel to the pixel. Starts
# says where each of them begins and tough is the one that's hard to dig. Below their tones is one more
# row, with the broad bands they make while the rock turns.
static func strata(starts: PackedInt32Array, tough: int, height: int, key: int) -> Image:
	var random := RandomNumberGenerator.new()
	random.seed = key ^ 0x57A7A
	var layers := []
	var seams := []
	var pick := random.randi_range(0, hour.strata.size() - 1)
	var picks := PackedInt32Array()
	var hue := pick
	for i: int in starts.size():
		var thick := float((starts[i + 1] if i + 1 < starts.size() else height) - starts[i])
		var pair: Array = hour.tough if i == tough else hour.strata[pick]
		# The tough layer is marked along both edges, and a share of the others along the top.
		var marked := i == tough or i == tough + 1
		var seam: Color = hour.tough_seam if marked else hour.seams[hue % hour.seams.size()]
		if i > 0 and (random.randf() < (0.45 if hour.neon else 0.4) or marked):
			if hour.neon:
				seams.append([layers.size() - 1, seam, 1.2, hour.spill[-1 if marked else hue % hour.seams.size()]])
				# No tube has the colour of the one above it.
				hue += 1 + (pick & 1)
			else:
				layers.append([seam, 3.0 if marked else 5.0])
				thick -= layers[-1][1]
		layers.append([pair[0], thick * 0.6])
		layers.append([pair[1], thick * 0.4])
		picks.append(pick)
		pick = (pick + random.randi_range(0, hour.strata.size() / 2 - 1) * 2 + 1) % hour.strata.size()
	var image := _cake(layers, seams, height, 32.0, key, hour.tones)
	image.crop(height, TONES + 1)
	image.blit_rect(_broad(starts, picks, height, key), Rect2i(0, 0, height, 1), Vector2i(0, TONES))
	return image


# The same layers two by two, as one row. Each band takes the colour of one of its two layers. Those come from an even
# and an odd place in the list, so taking them in turn keeps every band apart from the next. The last hue stands out from
# all the others, so it's never missing for long.
static func _broad(starts: PackedInt32Array, picks: PackedInt32Array, height: int, key: int) -> Image:
	var bands := []
	var seams := []
	var count := starts.size()
	var rare: int = hour.broad.size() - 1
	var missed := 0
	for i: int in range(0, count, 2):
		var odd := i >> 1 & 1
		var pick: int = picks[i + odd] if i + odd < count else (picks[i] + 1) % hour.broad.size()
		# The last one lies on top of the first again.
		if i + 2 >= count and pick == picks[0]:
			pick = (pick + 2) % hour.broad.size()
		if odd:
			missed = 0 if pick == rare else missed + 1
			if missed == 3:
				pick = rare
				missed = 0
		if hour.neon and odd:
			var hue := (i >> 2) % int(hour.seams.size())
			seams.append([bands.size() - 1, hour.seams[hue], 1.2, hour.spill[hue]])
		bands.append([hour.broad[pick], float((starts[i + 2] if i + 2 < count else height) - starts[i])])
	return _cake(bands, seams, height, 32.0, key, [Color.TRANSPARENT, Color.TRANSPARENT], 1)


# Paint layers, each a colour and a thickness, along x and their tones along y. Seams are neon tubes:
# which layer each lies on, its colour, its size in units of so many texels, and perhaps what its light
# does to the rock around it. Alpha marks what glows by itself.
static func _cake(layers: Array, seams: Array, texels: int, unit: float, key: int, tones: Array, rows := TONES) -> Image:
	var random := RandomNumberGenerator.new()
	random.seed = key
	var total := 0.0
	for layer: Array in layers:
		total += layer[1]
	var image := Image.create_empty(texels, rows, false, Image.FORMAT_RGBA8)
	var tops := PackedInt32Array()
	var height := 0.0
	for layer: Array in layers:
		height += layer[1]
		tops.append(roundi(height / total * texels))
	# What the seams add at every height, how they colour the rock there, and how much of what's under a tube still
	# shows. All three are the same for every tone, so working them out once keeps a new map from stuttering.
	var light := PackedColorArray()
	var wash := PackedColorArray()
	var bare := PackedFloat32Array()
	light.resize(texels)
	wash.resize(texels)
	bare.resize(texels)
	light.fill(Color(0, 0, 0, 0))
	wash.fill(Color(0, 0, 0, 0))
	bare.fill(1.0)
	for seam: Array in seams:
		var middle := tops[seam[0]]
		var color: Color = seam[1]
		var spill: Color = seam[3] if seam.size() > 3 else Color.TRANSPARENT
		var size: float = unit * seam[2]
		var reach := maxi(ceili(size * 0.5), int(SPILL.y) if spill.a else 0)
		for x: int in range(-reach, reach + 1):
			var off := absf(x) / size
			var core := smoothstep(0.075, 0.03, off)
			var burn := maxf(pow(clampf(1.0 - off / 0.5, 0.0, 1.0), 3.6 if spill.a else 2.2) * 0.9, core) * color.a
			var tube := color.lerp(HOT, core * 0.3 if spill.a else 0.0) * burn
			var at := posmod(middle + x, texels)
			tube.a = maxf(burn, light[at].a)
			light[at] = light[at] * Color(1.0 - burn, 1.0 - burn, 1.0 - burn, 0.0) + tube
			bare[at] *= 1.0 - burn
			# The tube next door keeps its own colour.
			var free := _spill(x) * spill.a * (1.0 - wash[at].a)
			wash[at] += Color(spill.r * free, spill.g * free, spill.b * free, free)
	for i: int in layers.size():
		var from := tops[i - 1] if i else 0
		for row: int in rows:
			var color: Color = layers[i][0]
			var tone := random.randf_range(-1.0, 1.0)
			var other: Color = tones[0 if tone > 0 else 1]
			color = color.lerp(other, absf(tone) * other.a)
			color.a = 0.0
			image.fill_rect(Rect2i(from, row, tops[i] - from, 1), color)
			for at: int in range(from, tops[i]):
				if light[at].a > 0.0 or wash[at].a > 0.0:
					var rock := (color * (1.0 - wash[at].a) + wash[at] * (1.0 + tone * 0.25)) * bare[at]
					rock.a = maxf(wash[at].a * CARRY - light[at].a, 0.0)
					image.set_pixel(at, row, rock + light[at])
	return image


# The colour of all these layers together.
static func _average(layers: Array) -> Color:
	var sum := Color(0, 0, 0, 0)
	for layer: Array in layers:
		sum += layer[0] * layer[1]
	return sum / sum.a


# How strongly a tube colours the rock this far below it.
static func _spill(x: int) -> float:
	if x < 0:
		return pow(maxf(1.0 + x / SPILL.x, 0.0), 2.0) * 0.5
	return 1.0 if x <= STRIP else pow(maxf(1.0 - (x - STRIP) / (SPILL.y - STRIP), 0.0), 2.0) * 0.5
