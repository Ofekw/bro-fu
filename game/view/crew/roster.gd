extends RefCounted

# Everybody there is to play as. Any player can be any of them, two can even be the same one, and they're all exactly as
# big where it counts. To add one: a file in bros/ and a line here. His voice is one of MOUTHS in tools/audio/sfx/bros.mjs.
# Somebody "dark" is all in black. He'd be lost in the night, so then the moon draws a line round him and lights the haze behind.

const Hilts := preload("res://game/view/crew/hilts.gd")

# Whose sword it is, and the line round somebody who has lost his. Nothing else in the game has these colours. With p4=violet in the
# address the last one is VIOLET, and if that stays or goes this doesn't have to change any more.
const VIOLET := Color("f04cff")
static var INKS: Array[Color] = [Color("4dfaa2"), Color("ff2f58"), Color("2290ff"), Color("ffd61a")]

const LIST := [
	{name = "The Chosen Bro", body = preload("res://game/view/crew/bros/chosen.gd"), hilt = Hilts.LACQUER, voice = "chosen", dark = true},
	{name = "Officer Brotocol", body = preload("res://game/view/crew/bros/brotocol.gd"), hilt = Hilts.PATROL, voice = "brotocol"},
	{name = "Major Broblem", body = preload("res://game/view/crew/bros/broblem.gd"), hilt = Hilts.JUNGLE, voice = "broblem"},
	{name = "The Bro-800", body = preload("res://game/view/crew/bros/sunburn.gd"), hilt = Hilts.ENGINE, voice = "bro800"},
]
# Who the players are as long as nobody chooses. -1 is a fighter from the game with guns, until there are enough bros.
const SEATS: Array[int] = [2, 0, 1, 3]
