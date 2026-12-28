extends RefCounted

# In teams, somebody who has been cut in two drags himself to his partner by the arms. Where he is and how fast he goes is up to the
# simulation, see _crawl() in series.gd. In here is how that looks: which way he's headed, how far he is in a pull, and how he lies.

const Bro := preload("res://game/view/crew/bro.gd")
const Surfaces := preload("res://game/view/crew/surfaces.gd")

# How far he's turned to whoever is watching, or his shoulder would hide his face, and how fast he turns round, in radians a second.
const TURNS := 0.65
const WHEELS := 9.0
# How long he takes from whatever he was doing until he lies like this, in seconds.
const SETTLES := 0.18
# How fast he gets going, how fast he sinks back when he stops, and how fast his arms are up when there's nothing under him any more:
# that's as soon as he falls this many pixels a second.
const STARTS := 18.0
const STOPS := 6.0
const PANICS := 12.0
const FALLS := 60.0

# Which way his head points: from the right to whoever is watching, or down the map when the canyon lies on its back.
var heading := TURNS
# How steep it is where he lies.
var climbs := 0.0
# Seconds since he began.
var clock := 0.0

var _bro: Bro
var _lies := false
# Whether he's mirrored, and how he lay when he began.
var _hand := 1.0
var _from: Quaternion
var _pulls := 0.0


# "drawn" is how he's turned right now.
func _init(bro: Bro, lies: bool, drawn: Basis, crawls: Vector2) -> void:
	_bro = bro
	_lies = lies
	_hand = signf(drawn.determinant())
	_from = _plain(drawn)
	_bro.stroke = 0.0
	_bro.hauling = 0.0
	_bro.rests = 0.0
	_bro.flails = 0.0
	# Head first if he's lying already, and otherwise the way he looks.
	var ahead := drawn.y if absf(drawn.y.dot(_sky(1.0))) < 0.6 else drawn.x
	if crawls:
		ahead = Vector3(crawls.x, 0, 0) + Surfaces.SOUTH * crawls.y
	heading = atan2(ahead.dot(Surfaces.SOUTH), ahead.x) if lies else _to(ahead.x)


# One step on: how fast he drags himself which way, and how fast he falls.
func step(dt: float, crawls: Vector2, drops: float) -> void:
	clock += dt
	var goes := crawls.length()
	if goes > 1.0:
		if _bro.hauling <= 0.0:
			# The very next picture has an arm out in front of him.
			_pulls = floorf(_pulls) + _bro.hauls.y
		_pulls += goes * dt / _bro.hauls.x
		_bro.rests = 0.0
		heading = rotate_toward(heading, crawls.angle() if _lies else _to(crawls.x), WHEELS * dt)
	else:
		_bro.rests += dt
	_bro.hauling = move_toward(_bro.hauling, 1.0 if goes > 1.0 else 0.0, dt * (STARTS if goes > 1.0 else STOPS))
	_bro.flails = move_toward(_bro.flails, 1.0 if drops > FALLS else 0.0, dt * PANICS)
	_bro.stroke = fposmod(_pulls, 2.0)
	_bro.seen = signf(_hand * cos(heading)) if absf(cos(heading)) > 0.05 else _bro.seen


# How many pixels he's ahead of where he'd be if he slid along evenly: he gets anywhere only while an arm pulls.
func ahead() -> Vector2:
	var haul := _bro.hauls
	var at := fposmod(_bro.stroke, 1.0)
	var off := haul.x * _bro.hauling * (smoothstep(haul.y, haul.z, at) - at - 0.5 + 0.5 * (haul.y + haul.z))
	return Vector2.from_angle(heading) * off if _lies else Vector2(signf(cos(heading)) * off, 0)


# How he has to be turned: on his belly with his head first, and his front as far off the ground as he gets it.
func lay(down: float) -> Basis:
	var sky := _sky(down)
	var along := Vector3.RIGHT * cos(heading) + (Surfaces.SOUTH if _lies else Vector3.BACK) * sin(heading)
	var up := _bro.rears + climbs
	var spine := along * cos(up) + sky * sin(up)
	var front := along * sin(up) - sky * cos(up)
	var turn := Basis(_from.slerp(_plain(Basis(front, spine, front.cross(spine))), smoothstep(0.0, SETTLES, clock)))
	return turn if _hand > 0.0 else Basis(turn.x, turn.y, -turn.z)


func _sky(down: float) -> Vector3:
	return Surfaces.SKY if _lies else Vector3.UP * down


static func _to(way: float) -> float:
	return TURNS if way > 0.0 else PI - TURNS


# How something is turned that may be mirrored.
static func _plain(turn: Basis) -> Quaternion:
	var way := turn.orthonormalized()
	if way.determinant() < 0.0:
		way.z = -way.z
	return way.get_rotation_quaternion()
