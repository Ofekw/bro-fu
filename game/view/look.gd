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
const POOL := Color("53c4f2")
# The sun runs from the first of these at its lower left to the last at its upper right.
const SUN := [Color("fc3a96"), Color("fb5a7e"), Color("fc9a50"), Color("fddd42")]

# Night. Rock turns deep violet and its seams light up as neon tubes.
const NIGHT_SKY := [Color("120a8e"), Color("5a10b4"), Color("e02a9a"), Color("ff7a4c")]
const NIGHT_SUN := [Color("e504a8"), Color("f91d76"), Color("fb4d5e"), Color("fc8752")]
const NIGHT_ROCK := Color("5a0477")
const NEON_PINK := Color("ff6cf2")
const NEON_CYAN := Color("49e2ff")
const NEON_AMBER := Color("ffb13c")

# Energy: a white-hot core inside a pink glow with a violet edge.
const HOT := Color("ffffff")
const GLOW := Color("ff5cf0")
const HALO := Color("8c3cff")

# Words and marks. PAPER goes on NAVY or INK, and INK on anything bright.
const PAPER := Color("fffbe8")
const WARNING := Color("ff2e4d")
const GOOD := Color("7bf23c")

# Each player's colour in the light, at rest and in the shade.
const CREW := [
	[Color("b2fa38"), Color("35d873"), Color("017887")],
	[Color("ff6a6e"), Color("ee1650"), Color("760598")],
	[Color("2bb4ff"), Color("0a5cff"), Color("0214d6")],
	[Color("fdf73a"), Color("fcc806"), Color("d05805")],
]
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
