extends "res://game/field.gd"
## What the 3D view still draws flat, just behind the fighters. The old 2D view without its
## backdrop, shrinking as each part moves into 3D.

const Palette = preload("res://game/view/look.gd")
const Icon = preload("res://game/ui/icons.gd")
const Type = preload("res://game/ui/type.gd")
# Every shot flies from the same spot beside the body, but each model holds its barrel somewhere
# else. A shot is drawn from the barrel and settles onto its real line in this many seconds.
const SETTLE := 0.08


# For when gore.gd does the bleeding: sparks and rubble still fly, but no blood.
class Dry extends "res://game/debris.gd":
	func burst(at: Vector2, _id: int, _direction: Vector2, _down: float = 1.0) -> void:
		sparks(at, Ink.PAPER, 12, 360)


# Whether the rock and everything fixed to it stand in the scene as models, which turn there too.
var solid := false
# Gives the colour of that rock at a point, for the rubble that flies out of a hole.
var soil: Callable
var _dark := false
# How far from its real place each new shot starts out, and each fighter's latest one.
var _leads: Dictionary[Cast.Pulse, Vector2] = {}
var _flashes: PackedVector2Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]


func _ready() -> void:
	super()
	city.visible = false
	rock.visible = not solid


# The map fills the screen, and the scores lie over it.
func _trim() -> void:
	pass


func _face() -> void:
	if not solid:
		super()
		return
	# Stains belong to the rock too, so leave them out until it has turned.
	_card = Transform2D(0, Vector2(-100000, 0)) if arena and arena.turn else Transform2D.IDENTITY


func _ledges(side: Variant) -> void:
	if not solid:
		super(side)


func _fixtures(side: Variant, signs: Array[Rect2]) -> void:
	if not solid:
		super(side, signs)


# Stops are fixed to the rock, but loose gold isn't.
func _objective(signs: Array[Rect2]) -> void:
	if not solid or not arena.turn or series.job.mode == Series.Mode.PAY:
		super(signs)


# The HUD draws these four in front of the fighters: sights, numbers with shots left, signs,
# and what the gong holds.
func _reticle(_body: Fighter) -> void:
	pass


func _tethers(_signs: Array[Rect2]) -> Array[Tag]:
	return []


func _sign(_signs: Array[Rect2], _at: Vector2, _rise: float, _upcoming := false) -> void:
	pass


func _ticket(pad: Arena.Pickup, _color: Color, _charge: float) -> Rect2:
	return Rect2(arena.view * pad.pos, Vector2.ZERO)


# The gong shows a world effect with the same symbol as its sign and the score.
func world_glyph(at: Vector2, effect: World) -> void:
	Type.draw(self, Icon.world(effect), at - Vector2(0, 7), 14.0, PAPER, Type.MID)


func dress(night: bool) -> void:
	_dark = night


# Call it once the models are posed. "muzzle" gives where a fighter's barrel is, on any lap of the map.
func lead(muzzle: Callable) -> void:
	var leads: Dictionary[Cast.Pulse, Vector2] = {}
	if series:
		for shot: Cast.Pulse in series.pulses:
			if shot.age < 0 or shot.age >= Cast.Pulse.BLINK_TIME or shot.family == Family.ORBIT:
				continue
			if shot in _leads:
				leads[shot] = _leads[shot]
				continue
			var barrel: Vector2 = arena.wrap_point(muzzle.call(shot.caster.id))
			var away := arena.delta(shot.origin, barrel)
			# Shots out of the back, or from far off, don't leave by the barrel.
			if shot.velocity.dot(arena.delta(shot.caster.center(), barrel)) <= 0 or away.length() > 56:
				away = Vector2.ZERO
			leads[shot] = away
			_flashes[shot.caster.id] = away
	_leads = leads


# Where to draw a shot that's really at this point.
func _led(shot: Cast.Pulse, at: Vector2) -> Vector2:
	var left := maxf(0.0, 1.0 - shot.age / SETTLE)
	# One that blinks stays at the barrel until it first jumps.
	return at + _leads.get(shot, Vector2.ZERO) * (1.0 if shot.family == Family.SKIP else left * left)


# A knockout bursts in the colour of whoever was hit, so it says who is out.
func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	if solid and kind == &"dig":
		debris.rubble(at, value, soil, arena.down)
		return
	super(kind, actor, target, at, value)
	if kind == &"ko":
		_strikes.back().color = PAINT[target]


# The fighters are models. Only what surrounds them is drawn here.
func worker(_at: Vector2, _id: int, _family: int, _direction: float, _pose: Pose, _zoom := 2,
		_flash := false, _aim := Vector2.RIGHT, _actor: WorkerBody = null, _clock := 0.0,
		_continuation := false, _ready := false) -> void:
	pass


# Where someone has just been knocked out.
func knockouts() -> PackedVector2Array:
	var places := PackedVector2Array()
	for strike: Strike in _strikes:
		if strike.kind == &"ko":
			places.append(strike.origin)
	return places


# Coloured light only shows in the dark. Over bright rock it's a smudge.
func halo(point: Vector2, radius: float, color: Color) -> void:
	if _dark:
		super(point, radius, color)


# A knockout is a star that bursts open behind the blood.
func _strike(strike: Strike, at: Vector2) -> void:
	if strike.kind == &"cast":
		at += _flashes[maxi(0, PAINT.find(strike.color))]
	if strike.kind == &"ko":
		var t := strike.age / Strike.DURATION
		var star := PackedVector2Array()
		for i: int in 23:
			var tip := (0.86 + 0.14 * sin(i * 4.1)) if i % 2 else 0.56
			star.append(at + Vector2.from_angle(strike.angle + TAU * (i % 22) / 22.0) * lerpf(58, 108, sqrt(t)) * tip)
		if t < 0.45:
			draw_colored_polygon(star.slice(0, 22), Palette.HOT)
		var left := minf(1.0, 2.0 - 2.0 * t)
		draw_polyline(star, INK, 16 * left)
		draw_polyline(star, strike.color, 9 * left)
	super(strike, at)


# A white-hot round in its owner's colour. The dark edge shows it against anything.
func _pulse(p: Cast.Pulse, at: Vector2) -> void:
	var size := _round_size(p)
	at = _led(p, at)
	_disc(at, 15.5 * size, INK)
	_disc(at, 12.5 * size, PAINT[p.caster.id])
	_disc(at, 9 * size, Palette.HOT)
	if p.power:
		var twist := time * 14 if p.family in [Family.SPIN, Family.ORBIT, Family.COMET] else 0.0
		emblem(p.family, at, INK, size, p.velocity.angle() if p.family == Family.SKIP else twist)


func _wake(p: Cast.Pulse, at: Vector2, forecast: Vector2) -> void:
	var color: Color = PAINT[p.caster.id]
	if p.age < 0:
		kite(at, 8, INK)
		kite(at, 5, color)
		return
	var size := _round_size(p)
	var led := _led(p, at)
	forecast -= led - at
	at = led
	if p.family == Family.LAG and not p.burst:
		# A demonstration only shows where the main shot will go off, or nobody could see a thing.
		if forecast.is_finite() and (not p.demo or p.primary_volley >= 0):
			var zone := at + forecast
			var reach := 84 if p.heavy else 71
			_disc(zone, reach, Color(color, 0.22))
			_dots(at, zone, color)
			_late_fee_clock(zone, reach, color, p.age)
			kite(zone, 12 * size, INK)
			kite(zone, 8 * size, color)
		_disc(at, 13 * size, INK)
		_disc(at, 10.5 * size, color)
		emblem(p.family, at, INK, size)
		return
	if p.family == Family.SKIP:
		if forecast.is_finite():
			for side: float in [0.0, PI]:
				for line: Array in [[INK, 6.0], [color, 3.0]]:
					draw_arc(at + forecast, 11 * size, side - 0.85, side + 0.85, 6, line[0], line[1] * size)
	elif not p.burst:
		# The orbit's launch direction isn't the direction of its current sweep.
		var sweep := arena.delta(p.last, p.pos)
		draw_set_transform(at, sweep.angle() if sweep else p.velocity.angle(), Vector2.ONE * size)
		for tail: Array in [[INK, 15.0, 60.0], [color, 11.0, 47.0], [Palette.HOT, 6.0, 31.0]]:
			draw_primitive([Vector2(0, -tail[1]), Vector2(-tail[2], 0), Vector2(0, tail[1])], [tail[0]], [])
		draw_set_transform(Vector2.ZERO)
	if p.burst or p.family == Family.HYPE:
		_disc(at, p.radius, Color(color, 0.22))
		ring(at, p.radius, INK, 8)
		ring(at, p.radius, color, 4)
		ring(at, p.radius * 0.79, FAMILY_INK[p.family])


# A filled circle. In the browser draw_circle sends its own buffers every frame, while these
# four-cornered pieces all share one.
func _disc(at: Vector2, radius: float, color: Color) -> void:
	var sides := 16 if radius < 30 else 32
	var rim := PackedVector2Array()
	for i: int in sides + 1:
		rim.append(at + Vector2.from_angle(TAU * i / sides) * radius)
	for i: int in range(1, sides - 1, 2):
		draw_primitive([rim[0], rim[i], rim[i + 1], rim[i + 2]], [color], [])


func _dots(from: Vector2, to: Vector2, color: Color) -> void:
	var unit := maxf(1.0, 0.75 / arena.view.x.x)
	var count := floori(from.distance_to(to) / (15.0 * unit))
	for i: int in range(1, count):
		var at := from.lerp(to, float(i) / count)
		box(at.x - 4 * unit, at.y - 4 * unit, 8 * unit, 8 * unit, INK)
		box(at.x - 2 * unit, at.y - 2 * unit, 4 * unit, 4 * unit, color)
