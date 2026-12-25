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
const NIGHT_SUN := [Color("d806b0"), Color("ee1488"), Color("f62e70"), Color("fa5468")]
const NIGHT_ROCK := Color("5a0477")
const NEON_PINK := Color("ff6cf2")
const NEON_CYAN := Color("49e2ff")
const NEON_AMBER := Color("ffb13c")
# For lines behind the fight. The three above belong to rock you can stand on.
const NEON_VIOLET := Color("a24cff")

# Energy: a white-hot core inside a pink glow with a violet edge.
const HOT := Color("ffffff")
const GLOW := Color("ff5cf0")
const HALO := Color("8c3cff")

# Words and marks. PAPER goes on NAVY or INK, and INK on anything bright.
const PAPER := Color("fffbe8")
const WARNING := Color("ff2e4d")
const GOOD := Color("7bf23c")

# Each player's colour: the one their body wears, then two steps into the shade.
const CREW := [
	[Color("4dfa9c"), Color("1ccb7c"), Color("017887")],
	[Color("ff2c62"), Color("cf0e58"), Color("760598")],
	[Color("2fa2ff"), Color("1068f8"), Color("0214d6")],
	[Color("ffcc18"), Color("f5960a"), Color("d05805")],
]
# The two sides of a 2v2, MOON then SUN, each between the colours of its own pair.
const TEAM := [
	[Color("8ef7ff"), Color("16c3ee"), Color("0a5fc4")],
	[Color("ffc24a"), Color("ff7a1a"), Color("b0208a")],
]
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
# it gets over lit faces, over shaded ones and at the horizon, and mist is what lies in the
# valley. Hush is laid over the scenery close behind each player and their shots, and flare
# behind knockouts. By day green and yellow need shade behind them, and red and blue light.
# Strip is what the scores sit on, and veil and line mark where the map's far end shows again.
#
# Everything behind the fight keeps to one narrow, calm range: violet by day, deep violet by
# night, with colour of its own only high up. No fighter wears it, so people, shots and the
# rock you stand on stay the strongest colours on screen.
const DAY := {
	"sky": [Color("1fd6e6"), Color("3adfe9"), Color("7cebee"), Color("c6f8ef")],
	"sun": SUN,
	"sun_at": Vector3(92, 150, -900),
	"key": Vector3(0.55, 0.62, 0.56),
	"plain": Vector3(1, 1, 1),
	"mid_gain": Vector3(0.90, 0.70, 0.94),
	"mid_lift": Vector3(0.02, 0.02, 0.10),
	"deep": Color(0.10, 0.12, 0.62, 0.22),
	"warm": Color("f49cc8", 0.46),
	"cool": Color("8462f0", 0.80),
	"far": Color("9ad6fb", 0.92),
	"mist": Color("8c6af2", 0.88),
	"hush": [Color("5a34e4", 0.42), Color("fff4f0", 0.55), Color("fff4f0", 0.55), Color("5a34e4", 0.42)],
	"flare": Color("fff4f0", 0.62),
	"strip": Color("090b1d"),
	"veil": Color(INK, 0.62),
	"line": Color(NEON_CYAN, 0.55),
	"cloud": Color("fdf8d2"),
	"cloud_mid": Color("dcebf8"),
	"cloud_shade": Color("86bbf8"),
	"cloud_seam": Color(1, 1, 1, 0),
	"floor": Color("b092f4"),
	"streaks": [Color("a084f4"), Color("dca8ea"), Color("a68af4"), Color("f0c8c8"), Color("cc9af0"), Color("987ef6")],
	"pool": Color("8ed0fa"),
	"shore": Color("f4e6f0"),
	"viaduct": Color.WHITE,
	"train": [Color("fdd9a0"), Color("b2267c"), Color("9a2a9e")],
	"neon": 0.0,
	# The bands of the rock at the fight, from low to high, each with its thickness.
	"rock": [
		[TEAL, 0.9], [MAGENTA, 1.0], [ORANGE, 0.75], [BUTTER, 0.3], [Color("d81a5c"), 0.9],
		[Color("fc5a28"), 0.8], [TEAL, 1.0], [MAGENTA, 1.1], [ORANGE, 0.7], [Color("b01878"), 0.8],
		[TEAL, 0.85], [BUTTER, 0.35], [ORANGE, 0.95], [MAGENTA, 1.0], [Color("fc5a28"), 0.7],
		[Color("d81a5c"), 0.85], [TEAL, 0.9], [ORANGE, 0.9], [BUTTER, 0.3], [MAGENTA, 0.95], [ORANGE, 0.7],
	],
	# And of the rock far behind it.
	"far_rock": [
		[Color("fb86a8"), 1.1], [Color("fcc0a0"), 0.9], [Color("fbdcb8"), 0.6], [Color("f98cb4"), 1.0],
		[Color("fcb2a4"), 0.8], [Color("ee8cce"), 1.0], [Color("fbd6b4"), 0.6], [Color("fca2a6"), 1.0],
		[Color("f78aba"), 0.9], [Color("fccaa8"), 0.8], [Color("e890d2"), 0.9], [Color("fcb8a6"), 0.9],
		[Color("fbdcb8"), 0.6], [Color("fa8cb0"), 1.1],
	],
	"seams": [],
	"far_seams": [],
}
const NIGHT := {
	"sky": NIGHT_SKY,
	"sun": NIGHT_SUN,
	"sun_at": Vector3(92, 46, -900),
	"key": Vector3(0.50, 0.58, 0.64),
	"plain": Vector3(0.62, 0.23, 0.93),
	"mid_gain": Vector3(0.58, 0.40, 0.92),
	"mid_lift": Vector3(0.03, 0.0, 0.12),
	"deep": Color(0.03, 0.02, 0.36, 0.22),
	"warm": Color("8c1cb4", 0.44),
	"cool": Color("3414b4", 0.72),
	"far": Color("7a20c4", 0.85),
	"mist": Color("3a14b4", 0.78),
	"hush": [Color("0e0448", 0.66), Color("0e0448", 0.66), Color("0e0448", 0.66), Color("0e0448", 0.66)],
	"flare": Color("0e0448", 0.66),
	"strip": Color("090b1d"),
	"veil": Color(INK, 0.62),
	"line": Color(NEON_CYAN, 0.55),
	"cloud": Color("a02cf6"),
	"cloud_mid": Color("7119ee"),
	"cloud_shade": Color("3a12c8"),
	"cloud_seam": Color("d05cff", 0.7),
	"floor": Color("3a16a6"),
	"streaks": [Color("30129a"), Color("5a1eb8"), Color("2a1090"), Color("6a20b0"), Color("4018ac"), Color("240e86")],
	"pool": Color("2b34d8"),
	"shore": Color("3f7ce8"),
	"viaduct": Color(0.36, 0.16, 0.70),
	"train": [Color("ff9a5c"), Color("8a1c9c"), Color("6a16a4")],
	"neon": 1.0,
	"rock": [
		[Color("7a0a8c"), 0.9], [Color("5a0480"), 1.0], [Color("93107c"), 0.75], [Color("4a0a92"), 1.2],
		[Color("a01470"), 0.8], [Color("5a0480"), 1.0], [Color("7a0a8c"), 1.1], [Color("3c0c94"), 1.5],
		[Color("93107c"), 0.85], [Color("5a0480"), 1.3], [Color("a01470"), 1.0], [Color("4a0a92"), 1.55],
		[Color("7a0a8c"), 0.9], [Color("5a0480"), 1.2],
	],
	"far_rock": [
		[Color("9a1cae"), 1.1], [Color("7a16a8"), 0.9], [Color("b4249c"), 0.8], [Color("6414a6"), 1.0],
		[Color("a01ea6"), 1.0], [Color("7a16a8"), 1.1], [Color("b4249c"), 0.7], [Color("8418aa"), 1.0],
		[Color("6414a6"), 0.9], [Color("9a1cae"), 1.0],
	],
	# Neon tubes between the bands: which band each sits on top of, its colour and its size.
	# Alpha is how bright it burns. Only rock you can stand on burns white-hot.
	"seams": [[0, NEON_PINK, 1.0], [3, NEON_CYAN, 1.4], [5, NEON_AMBER, 1.0], [8, NEON_PINK, 1.0], [10, NEON_CYAN, 1.3], [12, NEON_AMBER, 0.9]],
	"far_seams": [[2, Color(NEON_VIOLET, 0.4), 0.7], [6, Color(NEON_VIOLET, 0.4), 0.7]],
}

# Rows in a rock texture. Each paints the same bands in slightly different tones, so
# neighbouring facets never quite match.
const TONES := 8
# How many units of height the bands of a rock texture cover before they repeat.
const LAYERS := 19.0
const TEXELS := 1024

# The hour the materials are painted for.
static var hour := DAY
static var _materials := {}


# The banded rock people fight on.
static func rock() -> ShaderMaterial:
	return _material(&"rock", "res://game/view/rock.gdshader")


# Paler rock for whatever stands behind the fight. It also takes plain corner colours.
static func far_rock() -> ShaderMaterial:
	return _material(&"far_rock", "res://game/view/rock.gdshader")


static func cloud() -> ShaderMaterial:
	return _material(&"cloud", "res://game/view/cloud.gdshader")


# Glowing lines, added to whatever is behind them.
static func neon() -> ShaderMaterial:
	return _material(&"neon", "res://game/view/neon.gdshader")


# Corner colours in the light of the hour, for props. An alpha of 1 is matte and 0 glows.
static func paint() -> ShaderMaterial:
	return _material(&"paint", "res://game/view/paint.gdshader")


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
	for name: String in ["cloud", "cloud_mid", "cloud_shade", "cloud_seam"]:
		cloud().set_shader_parameter(name, hour[name])
	rock().set_shader_parameter(&"bands", _bands(hour.rock, hour.seams))
	far_rock().set_shader_parameter(&"bands", _bands(hour.far_rock, hour.far_seams))


# Bands run along x and tones along y. Alpha marks what glows by itself.
static func _bands(layers: Array, seams: Array) -> ImageTexture:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var total := 0.0
	for layer: Array in layers:
		total += layer[1]
	var image := Image.create_empty(TEXELS, TONES, false, Image.FORMAT_RGBA8)
	var tops := PackedInt32Array()
	var height := 0.0
	for layer: Array in layers:
		var from := roundi(height / total * TEXELS)
		height += layer[1]
		tops.append(roundi(height / total * TEXELS))
		for row: int in TONES:
			var color: Color = layer[0]
			var tone := random.randf_range(-1.0, 1.0)
			color = color.lerp(Color(1.0, 0.93, 0.72), tone * 0.16) if tone > 0 else color.lerp(Color(0.62, 0.05, 0.62), -tone * 0.15)
			color.a = 0.0
			image.fill_rect(Rect2i(from, row, tops[-1] - from, 1), color)
	var unit := TEXELS / LAYERS
	for seam: Array in seams:
		var middle: int = tops[seam[0]]
		var color: Color = seam[1]
		var reach := ceili(unit * 0.55)
		for x: int in range(-reach, reach + 1):
			var off: float = absf(x) / unit / seam[2]
			var core := smoothstep(0.075, 0.03, off)
			var glow := pow(clampf(1.0 - off / 0.5, 0.0, 1.0), 2.2) * 0.9
			var at := posmod(middle + x, TEXELS)
			for row: int in TONES:
				var under := image.get_pixel(at, row)
				var burn := maxf(glow, core) * color.a
				var tube := under.lerp(color, burn).lerp(HOT, core * 0.72 if color.a == 1.0 else 0.0)
				tube.a = burn
				image.set_pixel(at, row, tube)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
