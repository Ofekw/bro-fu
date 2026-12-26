## A great round stone once somebody has set it rolling. It's faster than anyone can run, takes steps in its stride and
## goes off ledges and round the edge of the map. It drives straight through rock and leaves a tunnel. Only bedrock turns
## it round, and after a while it bursts. Before it goes, and before it goes back, it spins on the spot, so everybody can see
## it coming.
extends "res://game/ball.gd"

const RADIUS := 36.0
# Narrower than it looks, so it doesn't hang in the air past the end of a ledge.
const HALF := Vector2(29, 36)
const WEIGHT := 2100.0
## How long it spins on the spot first, in seconds, and how long if it was already rolling and has to go back.
const REV := 0.4
const TURN := 0.2
## How fast it is in the open and inside rock, and how quickly it gets from one to the other on the ground.
const SPEED := 420.0
const GRIND := 300.0
const PUSH := 1300.0
## From this speed on it knocks out whoever it runs over.
const DEADLY := 260.0
## How far ahead of itself it cuts, so it doesn't have to every tick.
const BITE := 24.0
## How often it can hit bedrock, and how long it can go on for.
const WALLS := 4
const LASTS := 6.0
## How long it has to be left alone for before the same fighter can send it off again, in seconds. A beam hits it every
## tick, and that's still only one push.
const LULL := 0.06
## How far ahead anyone can tell where it's going, in seconds, and how long the steps are.
const FORESEEN := 0.7
const BEAT := 0.05
## How many of those steps of its way it lets everyone know when it's sent off, and how many arrows it shows for that.
const COURSE := 11
const ARROWS := 4

## Whoever sent it on its way, or -1.
var digger := -1
## Which way it's going: 1 for the right, -1 for the left.
var way := 1.0
## Whether it's still in its place, as part of the ground. It is until it goes, so nobody can run through it.
var lies := false
## How much longer it spins on the spot, whether it has got going this tick, and how long ago it was sent off.
var rev := 0.0
var away := false
var going := 0.0
## Where it's about to go: its middle after every BEAT from the moment it gets going. Only as good as it was when it was
## sent off.
var course := PackedVector2Array()
## Where it has run into rock this tick, or INF. If it goes through, only its first touch counts.
var wall := Vector2.INF
## What has to go this tick for it to get through, and how many cells that was.
var cut := Rect2()
var bitten := 0
## Whether it has come down hard this tick.
var thud := false
## How far it went this tick.
var step := Vector2.ZERO
## The fighters it's done with, one bit each, until it goes another way.
var struck := 0
var knocks := 0
var age := 0.0
var _hit := 0.0
var _sent := 0.0
var _inside := false
# A copy that runs on ahead, how old this one was when it set off, and where it has been after every beat since.
var _ghost: Variant
var _since := 0.0
var _track := PackedVector2Array()


func _init(point: Vector2, arena: Arena) -> void:
	super(point, HALF, WEIGHT, arena)
	tumbling = true


## Off it goes. To go the other way it has to stop and spin on the spot first.
func send(towards: float, by: int) -> void:
	if towards != way:
		rev = REV if lies else TURN
	velocity.x = 0.0 if rev else towards * SPEED
	way = towards
	digger = by
	struck = 0
	going = 0.0
	_sent = age
	_ghost = null
	course.clear()
	for beat: int in COURSE:
		course.append(at(rev + beat * BEAT))


## How far it has got with spinning on the spot, from 0 to 1.
func wound() -> float:
	return 1 - rev / REV



## The arrows that show where it's about to go. Each of them points along x and is as big as it has got. They come up when
## somebody sends it, and go again when it gets there.
func arrows() -> Array[Transform2D]:
	var shown: Array[Transform2D] = []
	for nth: int in ARROWS:
		var beat := 3 + nth * 2
		var size := smoothstep(0.0, 0.1, wound() - nth * 0.05)
		var along := stage.delta(course[beat - 1], course[beat + 1]) if course else Vector2.ZERO
		if size and along.length() > 4 and beat * BEAT > going + 0.14:
			shown.append(Transform2D(along.angle(), Vector2.ONE * size, 0, course[beat]))
	return shown


## Whether this one of its arrows is lit. They light up one after another while it spins, and once all of them have, off it
## goes.
func lit(nth: int) -> bool:
	return wound() * ARROWS >= nth


## How long ago somebody sent it, in seconds.
func since() -> float:
	return age - _sent


## A copy of it that's sent this way instead.
func sent(towards: float, by: int) -> Variant:
	var copy: Variant = get_script().new(pos, stage)
	copy.rev = rev
	copy.lies = lies
	copy.way = way
	copy.send(towards, by)
	return copy


## Whether this hit sends it off, or is only more of the last one.
func pushed(by: int) -> bool:
	var more := by == digger and age - _hit < LULL
	_hit = age
	return not more


func deadly() -> bool:
	return velocity.length() >= DEADLY


## Whether there's nothing left in it.
func spent() -> bool:
	return knocks >= WALLS or age >= LASTS


## Where it'll be this many seconds from now if nobody sends it another way.
func at(time: float) -> Vector2:
	if not _ghost or stage.delta(pos, _foreseen(0.0)).length() > 12:
		_ghost = get_script().new(pos, stage)
		_ghost.velocity = velocity
		_ghost.rev = rev
		_ghost.way = way
		_ghost.grounded = grounded
		_ghost._inside = _inside
		_since = age
		_track = [pos]
	return _foreseen(time)


func _foreseen(time: float) -> Vector2:
	var beats := (age - _since + time) / BEAT
	while _track.size() < beats + 2:
		for tick: int in 3:
			_ghost.advance(BEAT / 3)
		_track.append(_ghost.pos)
	return _track[int(beats)] + stage.delta(_track[int(beats)], _track[int(beats) + 1]) * fmod(beats, 1.0)


func advance(dt: float) -> void:
	var from := pos
	age += dt
	away = false
	if rev > 0:
		rev = maxf(0.0, rev - dt)
		away = not rev
		# It leans back first. Then it spins, faster and faster.
		spin = wrapf(spin + way * lerpf(-4.0, 40.0, pow(1 - rev / REV, 3)) * dt, -PI, PI)
		velocity.x = way * SPEED * float(away)
	if lies:
		return
	_stay_put()
	# Look past what it has cut out already. The copy that runs on ahead doesn't cut anything.
	_inside = _inside and stage.ground.hits(box(Vector2(way * (HALF.x * 2 + BITE), 0)))
	if not rev and not away:
		going += dt
		if grounded:
			velocity.x = move_toward(velocity.x, way * (GRIND if _inside else SPEED), PUSH * dt)
	_roll(dt)
	step = stage.delta(from, pos)


# It goes over whatever is low and through the rest, and landing doesn't slow it down either. Bedrock turns it round.
func _move(dt: float) -> void:
	var before := velocity
	var through := _through(velocity.x * dt)
	wall = Vector2.INF
	cut = Rect2()
	if through.is_finite():
		pos += through
		velocity.x = 0
	super(dt)
	thud = before.y * down > HARD and velocity.y * down <= 0
	var front := stage.wrap_point(pos + Vector2(way * RADIUS, 0))
	if through.is_finite():
		cut = box().merge(box(Vector2(way * BITE, 0)))
		if not _inside:
			wall = front
		_inside = true
	elif before.x and velocity.x * before.x <= 0:
		wall = front
		knocks += 1
		way = -way
		before.x = -before.x
		struck = 0
		_inside = false
	velocity.x = before.x


# The way it takes through the rock ahead, up a step if there's bedrock at the bottom of it. INF if there's nothing to cut
# through, or no way to.
func _through(travel: float) -> Vector2:
	var rock := stage.ground
	var made := rock.reach_x(box(), travel)
	if made == travel:
		return Vector2.INF
	var steps := [1, 2] if grounded else []
	for cells: int in steps:
		var lifted := box(Vector2(made, -cells * rock.CELL * down))
		if not rock.hits(lifted) and rock.reach_x(lifted, travel - made) == travel - made:
			return Vector2.INF
	for cells: int in [0] + steps:
		var there := Vector2(travel, -cells * rock.CELL * down)
		if not rock.firm(box(there)):
			return there
	return Vector2.INF
