extends RefCounted

# Everybody there is to play as. Any player can be any of them, two can even be the same one, and they're all exactly as
# big where it counts. To add one: a file in bros/ and a line here. His voice is one of MOUTHS in tools/audio/sfx/bros.mjs.

const Hilts := preload("res://game/view/crew/hilts.gd")

# Whose sword it is, and the line round somebody who has lost his. Nothing else in the game has these colours.
const INKS: Array[Color] = [Color("4dfaa2"), Color("ff2f58"), Color("2290ff"), Color("ffd61a")]

const LIST := [
	{name = "The Chosen Bro", body = preload("res://game/view/crew/bros/chosen.gd"), hilt = Hilts.LACQUER, voice = "chosen"},
	{name = "Officer Brotocol", body = preload("res://game/view/crew/bros/brotocol.gd"), hilt = Hilts.PATROL, voice = "brotocol"},
]
# Who the players are as long as nobody chooses. -1 is a fighter from the game with guns, until there are enough bros.
const SEATS: Array[int] = [0, 0, 1, 1]
