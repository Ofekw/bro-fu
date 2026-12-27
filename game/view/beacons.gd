## Where the swords are that nobody holds. Each of them lies in a pool of its own light, wide and soft enough to find from the
## corner of the eye, and it breathes, because nothing else in the canyon does. A tall shaft of light over it helped nobody,
## and a much smaller pool finds only half as many. One that has been knocked out of a hand draws a line behind it on its way
## there, so everybody sees whose it is and where it went. One that was thrown never does.
extends "res://game/view/air.gd"

const Fall = preload("res://game/view/fall.gd")
const Forms = preload("res://game/view/shot_models.gd")
const Perks = preload("res://game/perks.gd")
const Roster = preload("res://game/view/crew/roster.gd")
const Shots = preload("res://game/view/shots.gd")
const Sword = preload("res://game/sword.gd")

# Behind everybody, in front of the rock.
const AHEAD := 0.6
# How far the light reaches, how long one breath takes, how much further it gets then, and how long it takes to come up. A
# sword that comes back by itself gets this long to do so first.
const REACH := 36.0
const BREATH := 0.9
const SWELL := 0.22
const RISES := 0.18
const PATIENCE := 0.5
# Half as wide as each layer of the line is, in pixels: a rim, the dark around it, the colour and no white-hot core, because it
# hurts nobody. How much of the way it shows at most, in ticks, and how long it takes to go once the sword has stuck.
const LINE := [0.0, 5.0, 3.6, 0.0]
const LONG := 36
const GOES := 0.2

# Where a sword has been since it was knocked away, up to where it is now, and how long ago it stuck.
class Arc:
	var spots := PackedVector2Array()
	var stuck := 0.0


var _front := Node3D.new()
var _glows := Part.new(Forms.disc(), 32, Look.glow())
var _lines := Part.new(Forms.trail(LINE), 16, Look.shot(), true)
var _arcs: Dictionary[Sword, Arc] = {}
var _clock := 0.0
# How long each of them has been out of everyone's hands without being able to hurt anybody.
var _lost: Dictionary[Sword, float] = {}


func _init() -> void:
	add_child(_front)
	for part: Part in [_glows, _lines]:
		_parts.append(part)
		_front.add_child(part)


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	_eye = eye
	_clock += dt
	_front.transform = Shots._layer(AHEAD, eye)
	if _series:
		_arena = _series.arena
		var lost: Dictionary[Sword, float] = {}
		for sword: Sword in _series.swords:
			if not sword.in_hand() and not sword.hot and not sword.spare:
				lost[sword] = _lost.get(sword, 0.0) + dt
				_shine(sword, lost[sword])
		_lost = lost
		_follow(dt)
	for part: Part in _parts:
		part.finish()


func _shine(sword: Sword, since: float) -> void:
	var perks := _series.perks
	if perks and Perks.Perk.RETURN in perks.kits[sword.owner]:
		since -= PATIENCE
	if since <= 0.0 or (perks and perks.fuses.any(func(fuse: Perks.Fuse) -> bool: return fuse.sword == sword)):
		return
	var swell := 1.0 if _flat.still else 1.0 + SWELL * sin(_clock * TAU / BREATH)
	var size := REACH * swell * smoothstep(0.0, RISES, since)
	for at: Vector2 in _flat.spots(Fall.seen(sword), REACH * 1.5):
		_glows.put(Shots._at(Basis.IDENTITY, size, at), Color(Roster.INKS[sword.owner], 1.0))


func _follow(dt: float) -> void:
	if _arena.turn:
		# From now on nothing is where it was.
		_arcs.clear()
		return
	var arcs: Dictionary[Sword, Arc] = {}
	for sword: Sword in _series.swords:
		if sword.in_hand() or sword.hot or not sword.whirl:
			continue
		var arc: Arc = _arcs.get(sword)
		if sword.state != Sword.State.FLYING:
			if not arc or arc.stuck >= GOES:
				continue
			arc.stuck += dt
		else:
			var seen := Fall.seen(sword)
			if arc:
				var last := arc.spots[-1]
				seen = last + _arena.delta(_arena.wrap_point(last), seen)
			else:
				arc = Arc.new()
			arc.spots.append(seen)
			if arc.spots.size() > LONG:
				arc.spots.remove_at(0)
		arcs[sword] = arc
		_trace(arc, Color(Roster.INKS[sword.owner], 0.0))
	_arcs = arcs


# From where the sword is now back to where it came from. All it does is fall, so three places are enough for a curve. Once it
# has stuck, the line runs in after it.
func _trace(arc: Arc, tint: Color) -> void:
	var last := arc.spots.size() - 1
	var from := roundi(last * minf(1.0, arc.stuck / GOES))
	var at := arc.spots[last]
	var half := arc.spots[(from + last) / 2] - at
	var back := arc.spots[from] - at
	if back.length() < 8.0:
		return
	for shift: Vector2 in _shifts(Rect2(at, Vector2.ZERO).expand(at + half).expand(at + back).grow(8.0)):
		_lines.put(Shots._at(Basis.IDENTITY, 1.0, at + shift), tint, Color(half.x, -half.y, back.x, -back.y))
