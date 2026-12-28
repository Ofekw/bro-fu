## Where the swords are that nobody holds. Each of them lies in a pool of its own light, wide and soft enough to find from the
## corner of the eye, and it breathes, because nothing else in the canyon does. A tall shaft of light over it helped nobody,
## and a much smaller pool finds only half as many. It lies along the blade, or that would look like a line through a ball.
extends "res://game/view/air.gd"

const Blades = preload("res://game/view/blades.gd")
const Fall = preload("res://game/view/fall.gd")
const Forms = preload("res://game/view/forms.gd")
const Perks = preload("res://game/perks.gd")
const Rays = preload("res://game/view/crew/rays.gd")
const Roster = preload("res://game/view/crew/roster.gd")
const Hang = preload("res://game/view/hang.gd")
const Sword = preload("res://game/sword.gd")

# Behind everybody, in front of the rock.
const AHEAD := 0.6
# How far the light reaches, how much further along the blade than across it, how long one breath takes, how much further it gets
# then, and how long it takes to come up.
const REACH := 36.0
const LIES := Vector3(1.8, 0.75, 1.0)
const BREATH := 0.9
const SWELL := 0.22
const RISES := 0.18
# The golden sword's light, and how far that reaches round whoever has it.
const GOLDEN := Color("ffb01c")
const GILDS := 64.0
# What it lies in when it's metal, which has no light of its own.
const PALE := Color("fff0c4")

var _front := Node3D.new()
var _glows := Part.new(Forms.disc(), 32, Look.glow())
var _clock := 0.0
# How long each of them has been out of everyone's hands without being able to hurt anybody.
var _lost: Dictionary[Sword, float] = {}


func _init() -> void:
	add_child(_front)
	_parts.append(_glows)
	_front.add_child(_glows)


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	_eye = eye
	_clock += dt
	_front.transform = Hang.ahead(AHEAD, eye)
	if _series:
		_arena = _series.arena
		var lost: Dictionary[Sword, float] = {}
		for sword: Sword in _series.swords:
			if not sword.in_hand() and not sword.hot and not sword.spare and not Blades.sleeps(_series, sword):
				lost[sword] = _lost.get(sword, 0.0) + dt
				_shine(sword, lost[sword])
		_lost = lost
		for body: Fighter in _series.fighters:
			if Rays.gold == Rays.BEAM and body.hp > 0 and body.sword and body.sword.golden and body.sword.in_hand():
				_gild(body)
	for part: Part in _parts:
		part.finish()


# Whoever has the golden sword stands in its light, because everybody is after them.
func _gild(body: Fighter) -> void:
	var size := GILDS * (1.0 if _flat.still else 1.0 + SWELL * 0.6 * sin(_clock * TAU / BREATH))
	for at: Vector2 in _flat.spots(body.center() - Vector2(0, 8 * body.down) + Fall.shift(body), size):
		_glows.put(Hang.at(Basis.IDENTITY, size, at), Color(GOLDEN, 1.0))


func _shine(sword: Sword, since: float) -> void:
	var perks := _series.perks
	if since <= 0.0 or (perks and perks.fuses.any(func(fuse: Perks.Fuse) -> bool: return fuse.sword == sword)):
		return
	var swell := 1.0 if _flat.still else 1.0 + SWELL * sin(_clock * TAU / BREATH)
	var size := REACH * swell * smoothstep(0.0, RISES, since)
	var along := Basis(Vector3.BACK, -sword.way.angle()) * Basis.from_scale(LIES)
	var gold := PALE if Rays.gold == Rays.METAL else GOLDEN
	var ink := gold if sword.golden else Roster.INKS[sword.owner]
	for at: Vector2 in _flat.spots(Fall.seen(sword), REACH * 2.0):
		_glows.put(Hang.at(along, size, at), Color(ink, 1.0))
