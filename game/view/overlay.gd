extends "res://game/field.gd"
## What the 3D view still draws flat, just behind the fighters. The old 2D view without its
## backdrop, shrinking as each part moves into 3D.

const Icon = preload("res://game/ui/icons.gd")
const Type = preload("res://game/ui/type.gd")
# Every shot flies from the same spot beside the body, but each model's barrel ends somewhere else. A
# shot is drawn as far ahead as that, and drops back to its real place in this many seconds. It never
# leaves its real line, so it's clear from the start which way it flies.
const SETTLE := 0.08


# blows.gd has the sparks.
class Quiet extends "res://game/debris.gd":
	func sparks(_at: Vector2, _color: Color, _count: int, _speed := 0.0) -> void:
		pass


# For when gore.gd does the bleeding too, so only rubble still flies.
class Dry extends Quiet:
	func burst(_at: Vector2, _id: int, _direction: Vector2, _down: float = 1.0) -> void:
		pass


# Whether the rock and everything fixed to it stand in the scene as models, which turn there too.
var solid := false
# Gives the colour of that rock at a point, for the rubble that flies out of a hole.
var soil: Callable
var _dark := false
# How far from its real place each new shot starts out.
var _leads: Dictionary[Cast.Pulse, Vector2] = {}
# Whose punch or dive only began once the round was decided, by fighter id.
var _idle: Dictionary[int, bool] = {}


func _init() -> void:
	debris = Quiet.new()


func _ready() -> void:
	super()
	city.visible = false
	rock.visible = not solid


func tick(dt: float, quiet := false) -> void:
	super(dt, quiet)
	for body: Fighter in series.fighters if series else []:
		if body.lunge <= 0 and not body.diving:
			_idle[body.id] = series.phase != Series.Phase.PLAY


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


# Which way the canyon is about to turn: two slim arrows at the edges of the screen, out of the fight's way, that
# fill up over the second before it goes. It rolls the way they run down one side and up the other, or its near
# face swings the way they run along the top and the bottom.
func _axis() -> void:
	if not solid:
		super()
		return
	var due := Rules.turns(series.coming)
	var kind: int = series.coming if due else arena.world
	var left := series.coming_in if due else arena.world_left
	if arena.turn or series.phase != Series.Phase.PLAY or not Rules.turns(kind) or left <= 0 or left > Series.HEADS_UP:
		return
	var spent := 1.0 - left / Series.HEADS_UP
	draw_set_transform_matrix(_screen)
	if kind == World.ROLL:
		_sweep(Vector2(36, 380), Vector2.RIGHT, 600.0, 480.0 * arena.way, spent)
		_sweep(Vector2(1244, 380), Vector2.LEFT, 600.0, 480.0 * arena.way, spent)
	else:
		_sweep(Vector2(640, 84), Vector2.DOWN, 1100.0, 600.0 * arena.way, spent)
		_sweep(Vector2(640, 690), Vector2.UP, 1100.0, -600.0 * arena.way, spent)
	draw_set_transform(Vector2.ZERO)


# An arrow with its middle here, bent round a point this far inwards. It's as long as "run", which counts clockwise,
# and as full as "spent".
func _sweep(middle: Vector2, inward: Vector2, radius: float, run: float, spent: float) -> void:
	var whole := _swept(middle, inward, radius, run, 1.0)
	draw_colored_polygon(whole, Color(INK, 0.85))
	whole.append(whole[0])
	draw_polyline(whole, INK, 9)
	draw_polyline(whole, Look.NEON_CYAN, 3)
	if spent > 0.02:
		draw_colored_polygon(_swept(middle, inward, radius, run, spent), Look.NEON_CYAN)


# The outline of that arrow, as far as this share of the way from its tail to its tip.
func _swept(middle: Vector2, inward: Vector2, radius: float, run: float, share: float) -> PackedVector2Array:
	const NECK := 0.93
	var hub := middle + inward * radius
	var facing := (-inward).angle()
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i: int in 18:
		# Sixteen points along the shaft, then the corners of the head and its tip.
		var at := minf(share, NECK * minf(1.0, i / 15.0) if i < 17 else 1.0)
		var half := lerpf(3.0, 6.0, at / NECK) if i < 16 else 17.0 * (1.0 - at) / (1.0 - NECK)
		var ray := Vector2.from_angle(facing + (at - 0.5) * run / radius)
		outer.append(hub + ray * (radius + half))
		if half > 0.01:
			inner.append(hub + ray * (radius - half))
		if at >= share:
			break
	inner.reverse()
	outer.append_array(inner)
	return outer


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
			var way := shot.velocity.normalized()
			# Shots out of the back, or from far off, don't leave by the barrel.
			leads[shot] = way * maxf(0.0, way.dot(away)) if away.length() < 56 else Vector2.ZERO
	_leads = leads


# Where a shot that has only just been fired left from.
func barrel(shot: Cast.Pulse) -> Vector2:
	return shot.origin + _leads.get(shot, Vector2.ZERO)


# Where to draw a shot that's really at this point.
func led(shot: Cast.Pulse, at: Vector2) -> Vector2:
	var left := maxf(0.0, 1.0 - shot.age / SETTLE)
	# One that blinks stays at the barrel until it first jumps.
	return at + _leads.get(shot, Vector2.ZERO) * (1.0 if shot.family == Family.SKIP else left * left)


func _fault(island: Arena.Ground.Island) -> void:
	if not solid:
		super(island)


func _boulder(piece: Arena.Boulder) -> void:
	if not solid:
		super(piece)


func _soil() -> Callable:
	return soil if solid else super()


# Once a round is decided nobody can be hurt. The blow that did it still burns to its end.
func harmless(body: Fighter) -> bool:
	return _idle.get(body.id, false)


# The middle of the fist or the boots that can hit someone right now, or INF. The models burn white for just as
# long, and light up whatever is around them.
func strike(body: Fighter) -> Vector2:
	if body.hp > 0 and not harmless(body):
		if body.lunge > 0:
			return body.center() + body.swing * (Fighter.FIST_REACH - 10)
		if body.diving and body.hang <= 0:
			return body.pos - Vector2(0, 5 * body.down)
	return Vector2.INF


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	super(kind, actor, target, at, value)
	# Blows are models, see blows.gd, and so is the flash of a barrel.
	_strikes.clear()


# The fighters are models, and so is whatever guards them. That leaves the shadow at their feet and a few marks.
func _fighter(body: Fighter, at: Vector2, _continuation := false) -> void:
	halo(at, 46, Color(PAINT[body.id], 0.30))
	if body.ground:
		box(at.x - 15, at.y + 16 * body.down - 2, 30, 4, Color(INK, 0.76))
	if body.frost > 0 or body.haste > 0:
		var color := Color("93d9ff") if body.frost > 0 else GOLD
		box(at.x - 10, at.y + 11, 21, 2, color)
		for i: int in 3:
			box(at.x - body.facing * (8 + i * 4) - 3, at.y + 3 - 6 * i, 6, 2, color)
	if body.dash > 0 or body.cooldown > Powers.interval(body.power) - 0.105:
		return
	if body.gripping:
		var palm := at + Vector2(-body.wall if body.wall else body.facing, -body.down) * Vector2(13, 14)
		box(palm.x - 2, palm.y - 2, 4, 4, GOLD if body.grip_time <= Fighter.HANG_TIME else PAPER)
	elif body.ground and body.coast > 0 and body.velocity.x:
		var heel := at + Vector2(-body.facing * 8, 14 * body.down)
		draw_line(heel, heel - Vector2(40 * body.coast / Fighter.COAST_TIME * body.facing, 0), PAINT[body.id], 3)


# Coloured light only shows in the dark. Over bright rock it's a smudge.
func halo(point: Vector2, radius: float, color: Color) -> void:
	if _dark:
		super(point, radius, color)


# Shots are models, and so are the marks where they'll land.
func _pulse(_shot: Cast.Pulse, _at: Vector2) -> void:
	pass


func _wake(_shot: Cast.Pulse, _at: Vector2, _ahead: Vector2) -> void:
	pass


func _forecast(_shot: Cast.Pulse) -> Vector2:
	return Vector2.INF


# How far from a shot the spot is that it's bound for, if it has one and nothing is in the way.
func landing(shot: Cast.Pulse) -> Vector2:
	return super._forecast(shot)
