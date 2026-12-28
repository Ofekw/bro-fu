extends RefCounted
## What whoever is out first holds: the choice between two guns for the next map. One of them is always lit, and that's
## the one everybody gets. Dash lights the other.

# A press this soon after getting it was still meant for the fight.
const REFLEX := 0.35
# A player has at least this long to choose, or the break waits for them.
const LEAST := 2.2

# The first is what the next map would have started with anyway.
var guns: Array[int]
var pick := 0
# Who has it, or -1 while nobody's out, and for how long now.
var holder := -1
var held := 0.0
# Whether anyone has chosen yet. Until then the first gun is lit, which is as good as drawing one.
var chosen := false
# Whether the one who has it now has pressed yet.
var pressed := false
# Everyone who's out, the first of them first.
var out: Array[int] = []


func _init(one: int, other: int) -> void:
	guns = [one, other]


func swap() -> void:
	pick = 1 - pick
	chosen = true
	pressed = true
