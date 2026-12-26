## The last seconds of a job pay double. A big golden ×2 says where: at the hot rock, the gate, the gold or whoever carries
## that. It hangs in front of the rock but behind the fighters, so it looks for a place around there where nobody hides it
## and it's behind nobody's number, and points from there at what it's for. Under it burns a fuse with a piece for each second
## that's left. It jumps in as those seconds begin, and again every second and with every point.
extends "res://game/view/air.gd"

const Icon = preload("res://game/ui/icons.gd")
const Letters = Models.Letters
const Objective = preload("res://game/objective.gd")
const Solid = Models.Solid

# How tall its letters are, how wide the slope round their faces, how much dark shows around them, and the gap between them.
const TALL := 48.0
const SLOPE := 3.4
const EDGE := 4.5
const GAP := 5.0
# How thick the fuse is, alone and with the dark around it, and the gap between its pieces.
const FUSE := 8.0
const CASE := 13.5
const CUT := 2.5
# How big the pointer is, and how much dark shows around it.
const TIP := 17.0
const RIM := 3.0
# Half the height of all that. The letters reach up as far as the fuse reaches down.
const HIGH := (TALL + EDGE * 2.0 + CASE - 1.5) * 0.5
# How big it is at a carrier.
const LOADED := 0.72
# On the screen: how far it stays away from what it's for, from the edges and from the score.
const SPACE := 5.0
const MARGIN := 8.0
const SCORE := Rect2(330, 0, 620, 62)
# A fighter, up from the feet, and on the screen half the size of their number with its shots and the gap to that.
const FIGURE := Vector2(38, 46)
const NUMBER := Vector2(38, 11)
const OFF := 6.0
# How high fighters and their numbers reach who stand on the hot rock or run through a gate, and how much room gold needs.
const STAND := 76.0
const LIES := 14.0
# What it costs to hang straight over that, and then a twelfth of the way round further each time. To hang behind someone or
# their number costs this much if they hide all of it, and counts both now and this many seconds from now.
const PLACES: Array[float] = [0.0, 0.04, 0.08, 0.14, 0.22, 0.24, 0.2]
const HIDES := 1.6
const SOON := 0.16
const TURNING := 0.03
# It only moves for a place that's this much better, and then stays for this long.
const STAYS := 0.16
const RESTS := 0.3
# How long it takes for a new size, how fast it goes round what it's for and how fast it gets closer or further away.
const RESIZES := 0.12
const CIRCLES := 11.0
const CLIMBS := 900.0
# How far in front of the fight it hangs, and where its light comes from.
const NEAR := 0.16
const LIGHT := Vector3(-0.35, 0.94, 0)
# How long it takes to come and go, how much bigger a second and a point make it, and how fast that wears off.
const COMES := 0.22
const GOES := 0.12
const BEAT := 0.24
const PAID := 0.14
const EASE := 7.0

var _signs: Array[Part] = [_part(_cast("×"), 4), _part(_cast("2"), 4)]
var _backs: Array[Part] = [_part(Models.emblem("×", TALL, EDGE), 4), _part(Models.emblem("2", TALL, EDGE), 4)]
var _tip := _part(_cast(Icon.PLAY), 4)
var _tip_back := _part(Models.emblem(Icon.PLAY, TALL, RIM * TALL / TIP), 4)
# How far the middle of each letter is from the middle of both, and half the size of everything.
var _aside: Array[float] = [-0.5 * (_wide("2") + GAP), 0.5 * (_wide("×") + GAP)]
var _half := Vector2(0.5 * (_wide("×") + _wide("2") + GAP) + EDGE, HIGH)
var _seen := 0.0
var _jump := 0.0
var _points := 0
# Where its middle is, and how big it is.
var _at := Vector2.ZERO
var _size := 1.0
# Which way it hangs from what it's for and which way it should, 0 being straight over it, how far away, and for how long it
# has to stay.
var _lean := 0.0
var _goal := 0.0
var _reach := 0.0
var _rest := 0.0
# On the screen, the way from there to what it's for, and how much of the pointer shows.
var _way := Vector2.DOWN
var _shows := 0.0


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	_eye = eye
	if _series:
		_arena = _series.arena
		var job: Objective = _series.job
		# A stop moves to the new side with the rock and isn't shown meanwhile. Gold hangs where it is, like everyone else.
		var held := _arena.turn == null or (job != null and job.mode == Series.Mode.PAY)
		var pays := job != null and _series.pay > 1 and _series.phase == Series.Phase.PLAY and held
		var since := _seen
		_seen = float(pays) if _flat.still else move_toward(_seen, float(pays), dt / (COMES if pays else GOES))
		if pays:
			_follow(job, dt, since == 0.0)
			var earned: int = job.points.reduce(func(sum: int, more: int) -> int: return sum + more, 0)
			_jump = PAID if earned > _points else _jump * exp(-EASE * 2.0 * dt)
			_points = earned
		if _seen > 0.0:
			_put(_grown())
	for part: Part in _parts:
		part.finish()


# Finds it a place and moves it there in an arc, never across what it's for.
func _follow(job: Objective, dt: float, new: bool) -> void:
	var body := job.carrier
	var zoom := _arena.view.get_scale().y
	var fast := INF if new or _flat.still else dt
	_size = move_toward(_size, LOADED if body else 1.0, fast / RESIZES)
	var half := _half * _size * zoom
	var own: Array[Rect2] = _taken(body, 0.0) if body else _home(job, zoom)
	var up: float = body.down if body else _arena.down if job.mode == Series.Mode.PAY else job.up
	var now: Array[Rect2] = []
	var soon: Array[Rect2] = []
	for other: Fighter in _series.fighters:
		if other.hp > 0:
			now.append_array(_taken(other, 0.0))
			soon.append_array(_taken(other, SOON))
	_rest = maxf(0.0, _rest - dt)
	if new:
		_lean = 0.0
	if new or _rest <= 0.0:
		var least := INF if new else _cost(_goal, up, half, own, now, soon) - STAYS
		for i: int in PLACES.size() * 2 - 2:
			var lean := TAU * i / (PLACES.size() * 2 - 2)
			var cost := _cost(lean, up, half, own, now, soon)
			if cost < least:
				least = cost
				_goal = lean
				_rest = RESTS
	_lean = rotate_toward(_lean, _goal, fast * CIRCLES)
	_reach = move_toward(_reach, _clear(_lean, up, half, own), fast * CLIMBS * zoom)
	var spot := _inside(own[0].get_center() + _toward(_lean, up) * _reach, half)
	_at = _arena.view.affine_inverse() * spot
	# It points at the nearest part of what it's for. On the hot rock that's the rock, not whoever stands there.
	var aim := own[0]
	if job.mode == Series.Mode.DESK:
		aim = Rect2(aim.position.x + aim.size.x * 0.3, aim.end.y if up > 0.0 else aim.position.y, aim.size.x * 0.4, 0)
	var gap := spot.clamp(aim.position, aim.end) - spot
	_way = gap.normalized() if gap else Vector2(0, up)
	var tip := Rect2(spot + _way * (_edge(half) + TIP * 0.5 * _size * zoom), Vector2.ZERO).grow(TIP * 0.4 * _size * zoom)
	var clear := gap.length() > _edge(half) + TIP * _size * zoom and not now.any(func(box: Rect2) -> bool: return box.intersects(tip))
	_shows = move_toward(_shows, float(clear), fast / GOES)


# On the screen, someone and their number this many seconds from now. That number is over their head, or under their feet where
# the picture ends or the score is.
func _taken(body: Fighter, wait: float) -> Array[Rect2]:
	var zoom := _arena.view.get_scale().y
	var feet := _arena.on_screen(body.pos + body.velocity * wait)
	var tall := FIGURE.y * zoom
	var number := Rect2(feet - Vector2(0, (tall + OFF + NUMBER.y) * body.down) - NUMBER, NUMBER * 2.0)
	if number.position.y < 0.0 or number.end.y > _arena.SCREEN.y or number.intersects(SCORE):
		number.position.y = feet.y + (OFF + NUMBER.y) * body.down - NUMBER.y
	return [Rect2(feet.x - FIGURE.x * 0.5 * zoom, feet.y - tall if body.down > 0.0 else feet.y, FIGURE.x * zoom, tall), number]


# On the screen, what it's for when nobody carries that, with the room it takes to stand there.
func _home(job: Objective, zoom: float) -> Array[Rect2]:
	var at := _arena.on_screen(job.target)
	if job.mode == Series.Mode.PAY:
		return [Rect2(at, Vector2.ZERO).grow(LIES * zoom)]
	var wide := job.half_width * 2.0 * zoom
	var tall := STAND * zoom
	return [Rect2(at.x - wide * 0.5, at.y - tall if job.up > 0.0 else at.y, wide, tall)]


# How bad it is to hang there.
func _cost(lean: float, up: float, half: Vector2, own: Array[Rect2], now: Array[Rect2], soon: Array[Rect2]) -> float:
	var wanted := own[0].get_center() + _toward(lean, up) * _clear(lean, up, half, own)
	var spot := _inside(wanted, half)
	var box := Rect2(spot - half, half * 2.0)
	var hidden := 0.0
	for i: int in now.size():
		hidden += box.intersection(now[i]).get_area() * 0.6 + box.intersection(soon[i]).get_area() * 0.4
	var step := roundi(absf(angle_difference(0.0, lean)) * (PLACES.size() - 1) / PI)
	return HIDES * hidden / box.get_area() + PLACES[step] + TURNING * absf(angle_difference(_lean, lean)) + wanted.distance_to(spot) * 0.01


# On the screen, the way from what it's for to a place this far round it.
static func _toward(lean: float, up: float) -> Vector2:
	return Vector2(sin(lean), -up * cos(lean))


# How far away it has to be that way to leave all of that free. The pointer needs room too, unless it's straight over it.
static func _clear(lean: float, up: float, half: Vector2, own: Array[Rect2]) -> float:
	var way := _toward(lean, up)
	var space := SPACE + half.y * TIP / HIGH * smoothstep(0.0, 1.0, absf(angle_difference(0.0, lean)))
	var far := 0.0
	for box: Rect2 in own:
		var room := Rect2(box.position - own[0].get_center() - half, box.size + half * 2.0).grow(space)
		var enters := 0.0
		var leaves := INF
		for axis: int in 2:
			if absf(way[axis]) > 0.001:
				var one := room.position[axis] / way[axis]
				var two := room.end[axis] / way[axis]
				enters = maxf(enters, minf(one, two))
				leaves = minf(leaves, maxf(one, two))
			elif room.position[axis] > 0.0 or room.end[axis] < 0.0:
				enters = INF
		if enters < leaves:
			far = maxf(far, leaves)
	return far


# How far it is from its middle to its edge towards what it's for.
func _edge(half: Vector2) -> float:
	return minf(half.x / maxf(0.001, absf(_way.x)), half.y / maxf(0.001, absf(_way.y)))


# The nearest place inside the picture that leaves the score alone.
func _inside(spot: Vector2, half: Vector2) -> Vector2:
	var room := half + Vector2.ONE * MARGIN
	spot = spot.clamp(room, _arena.SCREEN - room)
	if Rect2(SCORE.position - half, SCORE.size + half * 2.0).has_point(spot):
		spot.y = SCORE.end.y + room.y
	return spot


# It grows past its size as it comes, and jumps as each second begins.
func _grown() -> float:
	if _flat.still:
		return 1.0
	var since := 1.0 - fposmod(_series.rules.seconds - _series.elapsed, 1.0)
	return smoothstep(0.0, 1.0, _seen) * (1.0 + 0.5 * sin(PI * _seen)) + BEAT * exp(-EASE * since) + _jump


func _put(grown: float) -> void:
	# It stays upright on the screen, whichever way the view leans, and grows away from what it's for.
	var lean := _arena.view.get_rotation()
	var right := Vector2.from_angle(-lean)
	var down := Vector2(-right.y, right.x)
	var aim := _way.rotated(-lean)
	var size := maxf(0.02, _size * grown)
	var more := maxf(0.0, grown - 1.0)
	var near := _edge(_half * _size)
	for shift: Vector2 in _shifts(Rect2(_at, Vector2.ZERO).grow(TALL * 1.5)):
		var at := _at + shift - aim * near * more
		for i: int in 2:
			var spot := at + (right * _aside[i] + down * (TALL * 0.5 + EDGE - HIGH)) * size
			_backs[i].put(_upright(spot, lean, size, NEAR), Color(Look.INK, 0))
			_signs[i].put(_upright(spot, lean, size, NEAR + 0.02), Color(1, 1, 1, 0))
		_burn(at + down * (HIGH - CASE * 0.5) * size, right * size, size)
		if _shows > 0.0:
			var ahead := _at + shift + aim * (near + TIP * 0.5 * (_size + more))
			var tilt := lean - _way.angle()
			_tip_back.put(_upright(ahead, tilt, size * _shows * TIP / TALL, NEAR), Color(Look.INK, 0))
			_tip.put(_upright(ahead, tilt, size * _shows * TIP / TALL, NEAR + 0.02), Color(1, 1, 1, 0))


func _upright(at: Vector2, lean: float, size: float, z: float) -> Transform3D:
	var near := size * _shrink(z)
	return Transform3D(Basis(Vector3.BACK, lean) * Basis.from_scale(Vector3(near, near, 0.1 * near)), _spot(at, z))


# The fuse around this point: a piece for every second that still pays double, and the one that burns gets shorter. Nobody
# knows how long a map goes on that's level when its time is up.
func _burn(at: Vector2, right: Vector2, size: float) -> void:
	var left := _series.rules.seconds - _series.elapsed
	if left <= 0.0:
		return
	var reach := _half.x - EDGE
	_bar(at - right * (reach - CASE * 0.25), at + right * (reach - CASE * 0.25), CASE * size, NEAR, Color(Look.INK, 0))
	var step := reach * 2.0 / Series.PHOTO
	for i: int in ceili(minf(left, Series.PHOTO)):
		var long := maxf(FUSE, (step - CUT) * minf(1.0, left - i)) - FUSE
		var from := at + right * (step * i + (CUT + FUSE) * 0.5 - reach)
		var tone: Color = Look.GOLD[1 if left - i >= 1.0 else 0]
		_bar(from, from + right * long, FUSE * size, NEAR + 0.02, Color(tone, 0))


static func _wide(letter: String) -> float:
	return Letters.glyph(letter).width * TALL / 100.0


# One of the game's own letters cut from gold: a flat face, and a slope all round it that catches the light.
static func _cast(letter: String) -> ArrayMesh:
	var solid := Solid.new()
	var drawn := Letters.glyph(letter)
	var size := TALL / 100.0
	var tones := Look.GOLD
	for piece: Letters.Piece in drawn.pieces:
		var face := PackedVector3Array()
		for i: int in piece.rings.size():
			var outside := PackedVector3Array()
			var inside := PackedVector3Array()
			for k: int in piece.rings[i].size():
				var corner := piece.rings[i][k] - Vector2(drawn.width * 0.5, 50.0)
				var slope := piece.miters[i][k] * SLOPE / size
				outside.append(Vector3(corner.x, -corner.y, 0) * size)
				inside.append(Vector3(corner.x - slope.x, slope.y - corner.y, 0) * size)
			for k: int in outside.size():
				var next := (k + 1) % outside.size()
				var out := outside[k] + outside[next] - inside[k] - inside[next]
				var lit := 0.5 + 0.5 * out.normalized().dot(LIGHT)
				var tone: Color = tones[2].lerp(tones[0], lit)
				solid.quad(outside[k], outside[next], inside[next], inside[k], tone)
			face.append_array(inside)
		for i: int in range(0, piece.faces.size(), 3):
			var a := face[piece.faces[i]]
			var b := face[piece.faces[i + 1]]
			var c := face[piece.faces[i + 2]]
			# They may run either way round, but only one of those faces the viewer.
			if (c - a).cross(b - a).z > 0.0:
				solid.tri(a, b, c, tones[1])
			else:
				solid.tri(a, c, b, tones[1])
	return solid.model()
