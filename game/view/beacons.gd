## The light of every sword, wide and soft enough to find from the corner of the eye. Whoever holds one stands in it, and that's how
## to tell from across the room who's where and who can cut: it's gone as long as the beam is out, or somebody else has knocked it
## away. Then the sword lies in a pool of that light, along the blade, or it would look like a line through a ball. It breathes,
## because nothing else in the canyon does. A tall shaft of light over it helped nobody, and a much smaller pool finds only half as many.
## By day that isn't enough for a red one on red rock, so it has also burnt the canyon dark all round itself.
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
# How far a sword has burnt everything dark, along the blade and across it, next to how far its light reaches, and how dark.
const BURNS := Vector3(2.2, 1.35, 1.0)
const BURNT := Color(Look.INK, 0.85)
# The same for whoever holds theirs: how far it reaches, how tall that is for how wide, how far over their middle it is, and how strong.
const STANDS := 52.0
const UPRIGHT := Vector3(0.86, 1.12, 1.0)
const CHEST := 12.0
const SOFT := 0.8
# How much further it reaches as they take a prize.
const FLARES := 0.7
# By day, rock and sky shine through all of that. So it's purer than the sword itself, or green would turn blue on violet rock.
const BY_DAY: Array[Color] = [Color("1ff545"), Color("ff1426"), Color("0f66ff"), Color("ffcc00")]
# The golden sword's light, and how far that reaches round whoever has it.
const GOLDEN := Color("ffb01c")
const GILDS := 64.0
# What it lies in when it's metal, which has no light of its own.
const PALE := Color("fff0c4")

## Who has just taken a prize, and how much of that moment is left. See actors.gd.
var takes: Dictionary[int, float] = {}

var _front := Node3D.new()
var _glows := Part.new(Forms.disc(), 64, Look.glow())
var _burns := Part.new(Forms.disc(), 32, _soot())
var _inks := BY_DAY
var _burnt := true
var _clock := 0.0
# How long each of them has been out of everyone's hands without being able to hurt anybody.
var _lost: Dictionary[Sword, float] = {}


func _init() -> void:
	add_child(_front)
	for part: Part in [_burns, _glows]:
		_parts.append(part)
		_front.add_child(part)


func dress(night: bool) -> void:
	_inks = Roster.INKS if night else BY_DAY
	_burnt = not night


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
			if body.hp > 0 and body.sword and body.sword.in_hand() and body.sword.out <= 0.0:
				if body.sword.golden and Rays.gold == Rays.BEAM:
					_gild(body)
				else:
					_light_up(body)
	for part: Part in _parts:
		part.finish()


func _light_up(body: Fighter) -> void:
<<<<<<< Updated upstream
	for at: Vector2 in _flat.spots(body.center() - Vector2(0, CHEST * body.down) + Fall.shift(body), _flat.reach(body, STANDS)):
		_glows.put(Hang.at(Basis.from_scale(UPRIGHT), STANDS, at), Color(_inks[body.id], SOFT))
=======
	var size := STANDS * (1.0 + FLARES * smoothstep(0.0, 1.0, takes.get(body.id, 0.0)))
	for at: Vector2 in _flat.spots(body.center() - Vector2(0, CHEST * body.down) + Fall.shift(body), size):
		_glows.put(Hang.at(Basis.from_scale(UPRIGHT), size, at), Color(_inks[body.id], SOFT))
>>>>>>> Stashed changes


# Whoever has the golden sword stands in its light, because everybody is after them.
func _gild(body: Fighter) -> void:
	var size := GILDS * (1.0 if _flat.still else 1.0 + SWELL * 0.6 * sin(_clock * TAU / BREATH))
	for at: Vector2 in _flat.spots(body.center() - Vector2(0, 8 * body.down) + Fall.shift(body), _flat.reach(body, size)):
		_glows.put(Hang.at(Basis.IDENTITY, size, at), Color(GOLDEN, 1.0))


func _shine(sword: Sword, since: float) -> void:
	var perks := _series.perks
	if since <= 0.0 or (perks and perks.fuses.any(func(fuse: Perks.Fuse) -> bool: return fuse.sword == sword)):
		return
	var swell := 1.0 if _flat.still else 1.0 + SWELL * sin(_clock * TAU / BREATH)
	var size := REACH * swell * smoothstep(0.0, RISES, since)
	var along := Basis(Vector3.BACK, -sword.way.angle())
	var gold := PALE if Rays.solid() else GOLDEN
	var ink := gold if sword.golden else _inks[sword.owner]
	for at: Vector2 in _flat.spots(Fall.seen(sword), REACH * BURNS.x):
		if _burnt:
			_burns.put(Hang.at(along * Basis.from_scale(BURNS), REACH * smoothstep(0.0, RISES, since), at), BURNT)
		_glows.put(Hang.at(along * Basis.from_scale(LIES), size, at), Color(ink, 1.0))


# The same soft disc as the light, but it hides what's behind it instead of shining, and the light lies on top.
func _soot() -> ShaderMaterial:
	var ink := ShaderMaterial.new()
	ink.shader = Look.glow().shader
	ink.set_shader_parameter(&"halo", BURNT)
	ink.set_shader_parameter(&"glow", Vector2.ONE)
	ink.render_priority = 1
	return ink
