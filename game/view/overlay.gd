extends Node2D
## What the 3D view draws on a flat picture just behind the fighters: the ropes at the end, the rings where people will come
## down, the rubble that flies about and the shadows at everyone's feet. It also knows where on the screen a point of the map
## shows, which can be in several places at once, because the map goes round.

const Arena = preload("res://game/arena.gd")
const Blueprint = preload("res://game/blueprint.gd")
const Debris = preload("res://game/debris.gd")
const Fighter = preload("res://game/fighter.gd")
const Landing = preload("res://game/landing.gd")
const Look = preload("res://game/view/look.gd")
const Relief = preload("res://game/relief.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const INK := Color("080916")
const PAPER := Color("f0f7ff")
const GOLD := Color("ffd15a")
const ROSE := Color("ff5c80")
# How long a pad that has just thrown somebody and a door that has let somebody through show it. See props.gd.
const KICK := 0.22
const FLASH := 0.24
# How far along one of the arrows for a turn its head begins.
const NECK := 0.92


# Where somebody has run into one of the ropes at the end, and how it swings after that.
class Twang:
	const REACH := 46.0
	const BEAT := 38.0
	const FADE := 5.0

	var side := 0.0
	var at := 0.0
	var out := 0.0
	var age := 0.0

	# How far out the rope is this far above or below them.
	func bend(off: float) -> float:
		return out * exp(-pow(off / REACH, 2) - FADE * age) * cos(BEAT * age)


static var _glow: ImageTexture

var series: Series
var arena: Arena
var time := 0.0
var still := false
# Gives the colour of the rock at a point, for the rubble that flies out of a hole.
var soil: Callable
var debris := Debris.new()
var _dark := false
# The stretch of the endless map on screen, and what turns the screen into the map.
var _shown := Rect2()
var _screen := Transform2D.IDENTITY
var _pod_kick: Array[float] = [0.0, 0.0]
var _door_flash := 0.0
# By fighter id.
var _twangs: Array[Twang] = [Twang.new(), Twang.new(), Twang.new(), Twang.new()]
# Whose punch or dive only began once the round was decided, by fighter id.
var _idle: Dictionary[int, bool] = {}
var _landing := Landing.new()
var _blueprint := Blueprint.new()


func _init() -> void:
	if _glow:
		return
	var disc := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y: int in 128:
		for x: int in 128:
			var k := maxf(0, 1.0 - Vector2(x - 64, y - 64).length() / 64.0)
			disc.set_pixel(x, y, Color(1.0, 1.0, 1.0, k * k))
	_glow = ImageTexture.create_from_image(disc)


func show_match(game: Series) -> void:
	if series:
		series.event.disconnect(_event)
	series = game
	arena = game.arena if game else null
	_project()
	_clear(arena.map_seed if arena else 7)
	if series:
		series.event.connect(_event)


func dress(night: bool) -> void:
	_dark = night


func tick(dt: float, quiet := false) -> void:
	if arena and transform != arena.view:
		_project()
	time += dt
	still = quiet
	_door_flash = maxf(0.0, _door_flash - dt)
	for i: int in _pod_kick.size():
		_pod_kick[i] = maxf(0.0, _pod_kick[i] - dt)
	if series:
		for body: Fighter in series.fighters:
			_pluck(body, dt)
			if body.lunge <= 0 and not body.diving:
				_idle[body.id] = series.phase != Series.Phase.PLAY
		if series.rules.swords:
			_landing.tick(dt, series)
		else:
			_blueprint.tick(dt, series)
		if not arena.turn:
			_crumble(dt)
	queue_redraw()


# Pebbles rain off rock that's about to come down, and everything that flies about goes on. All of it hangs still while the rock
# turns.
func _crumble(dt: float) -> void:
	for piece: Arena.Boulder in arena.boulders:
		if dt and piece.wait > 0:
			debris.trickle(piece, soil, arena)
	for island: Arena.Ground.Island in arena.ground.islands:
		if dt and island.cracked:
			debris.shed(island, soil, arena)
	debris.advance(dt, arena)


func _project() -> void:
	transform = arena.view if arena else Transform2D.IDENTITY
	_screen = transform.affine_inverse()
	_shown = _screen * Rect2(Vector2.ZERO, Arena.SCREEN)


func _clear(key: int) -> void:
	_pod_kick.fill(0.0)
	_door_flash = 0.0
	debris.reset(key)


func _event(kind: StringName, _actor: int, _target: int, at: Vector2, value: int) -> void:
	match kind:
		&"map":
			arena = series.arena
			_project()
			_clear(value)
		&"launch":
			for i: int in arena.pods.size():
				if absf(arena.delta(at, arena.pods[i]).x) < 40:
					_pod_kick[i] = KICK
		&"warp":
			_door_flash = FLASH
		&"dig":
			debris.rubble(at, value, soil, arena.down)
		&"grind":
			debris.grind(series.boulder, soil, arena)
		&"crumble":
			debris.break_up(series.boulder, soil, arena)


# Where something shows from side to side: first where it's nearest the middle of the screen, then
# wherever it turns up again, because the map goes round.
func _across(point: Vector2, reach: float) -> Array[Vector2]:
	var first := arena.nearest(point)
	var copies: Array[Vector2] = [first]
	if first.x - reach + arena.width < _shown.end.x:
		copies.append(first + Vector2(arena.width, 0))
	if first.x + reach - arena.width > _shown.position.x:
		copies.append(first - Vector2(arena.width, 0))
	return copies


## Every place where something shows that's as high up as it should be already. See moved in fall.gd.
func spots(point: Vector2, reach: float) -> Array[Vector2]:
	var copies := _across(point, reach)
	var y := copies[0].y - arena.slid
	for i: int in copies.size():
		if y < Arena.TOP + reach:
			copies.append(copies[i] + Vector2(0, arena.height))
		if y > arena.bottom - reach:
			copies.append(copies[i] - Vector2(0, arena.height))
	return copies


# The same for a point of the map. On the canyon's back everything shows as high up as the ground there, or as far down, and so
# it's over an edge sooner.
func _images(point: Vector2, reach: float) -> Array[Vector2]:
	var high := Relief.RISE * arena.relief.under(point) if arena.tilt >= 1.0 and arena.relief else 0.0
	var all := spots(point, reach + absf(high))
	for i: int in all.size():
		all[i].y -= high
	return all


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


func _draw() -> void:
	if not series:
		return
	_grid()
	# With swords the word in the air says which way the rock is about to turn, and everybody only needs their own place.
	if series.rules.swords:
		_landing.paint(self, arena, spots, still)
	else:
		_axis()
		_blueprint.paint(self, series, _shown, still)
	debris.paint(self, arena, _shown)
	# Across the edges of the map, the player on this side is in front of what shows of the others past the far one.
	for body: Fighter in series.fighters:
		if body.hp > 0:
			for at: Vector2 in _images(body.center() + Vector2(0, body.settle), 72).slice(1):
				_fighter(body, at.round())
	for body: Fighter in series.fighters:
		if body.hp > 0:
			_fighter(body, arena.nearest(body.center() + Vector2(0, body.settle)).round())


# What closes in at the end: the ropes of a ring. It gets darker outside.
func _grid() -> void:
	if series.edge <= 0:
		return
	var limit := minf(arena.width * 0.5, series.edge)
	var top := Arena.TOP + arena.slid
	# It closes in from where the map meets itself, so it carries on past both sides.
	for seam: Vector2 in _across(Vector2.ZERO, limit):
		_box(seam.x - limit, top, limit * 2, arena.height, Color(INK, 0.3))
	for side: float in [limit, arena.width - limit]:
		for at: Vector2 in _across(Vector2(side, 0), 30):
			_rope(Vector2(at.x, top), signf(side - arena.width * 0.5))


# One of the ropes, from here down to the bottom of the map. It bends where somebody pushes against it.
func _rope(from: Vector2, side: float) -> void:
	const STEP := 8.0
	const STRIPE := 3
	var line := PackedVector2Array()
	for i: int in ceili(arena.height / STEP) + 1:
		var at := from + Vector2(0, i * STEP)
		for twang: Twang in _twangs:
			if twang.side == side and twang.out:
				at.x += side * twang.bend(arena.delta(Vector2(0, twang.at), Vector2(0, at.y)).y)
		line.append(at)
	draw_polyline(line, INK, 9)
	draw_polyline(line, PAPER, 5)
	for i: int in range(0, line.size() - STRIPE, STRIPE * 2):
		draw_polyline(line.slice(i, i + STRIPE + 1), ROSE, 5)


# The rope goes along with whoever is behind it, and swings once it has let go of them or the round is over.
func _pluck(body: Fighter, dt: float) -> void:
	const SLACK := 10.0
	var twang := _twangs[body.id]
	twang.age += dt
	var off := body.pos.x - arena.width * 0.5
	var over := absf(off) + series.edge - arena.width * 0.5
	if over > 0.0 and body.hp > 0 and series.phase == Series.Phase.PLAY:
		twang.side = signf(off)
		twang.at = body.center().y
		twang.out = over + SLACK
		twang.age = 0.0
	elif still or twang.age > 1.0:
		twang.out = 0.0


# The fighters are models, and so is whatever guards them. That leaves the shadow at their feet and a few marks.
func _fighter(body: Fighter, at: Vector2) -> void:
	# Seen from above they have a round shadow on the ground instead.
	if arena.tilt > 0.0:
		return
	var color: Color = Look.CREW[body.id][0]
	_halo(at, 46, Color(color, 0.30))
	if body.ground:
		_box(at.x - 15, at.y + 16 * body.down - 2, 30, 4, Color(INK, 0.76))
	if body.dash > 0:
		return
	if body.gripping:
		var palm := at + Vector2(-body.wall if body.wall else body.facing, -body.down) * Vector2(13, 14)
		_box(palm.x - 2, palm.y - 2, 4, 4, GOLD if body.grip_time <= Fighter.HANG_TIME else PAPER)
	elif body.ground and body.coast > 0 and body.velocity.x:
		var heel := at + Vector2(-body.facing * 8, 14 * body.down)
		draw_line(heel, heel - Vector2(40 * body.coast / Fighter.COAST_TIME * body.facing, 0), color, 3)


func _box(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(roundf(x), roundf(y), roundf(w), roundf(h)), color)


# Coloured light only shows in the dark. Over bright rock it's a smudge.
func _halo(point: Vector2, radius: float, color: Color) -> void:
	if _dark:
		var size := Vector2.ONE * radius
		draw_texture_rect(_glow, Rect2(point - size, size * 2), false, color)


# --- From here on it's all about the game with guns.


# Which way the canyon is about to turn: slim arrows at the edges of the screen, out of the fight's way, that fill up
# over the second before it goes. For a Roll, one runs up one side and one down the other. For a Swing, they come round
# a corner of the canyon and along its front, above the fight and below it.
func _axis() -> void:
	const STEPS := 36
	var due := Rules.turns(series.coming)
	var kind: int = series.coming if due else arena.world
	var left := series.coming_in if due else arena.world_left
	if arena.turn or series.phase != Series.Phase.PLAY or not Rules.turns(kind) or left <= 0 or left > Series.HEADS_UP:
		return
	if kind == Rules.World.TILT:
		return
	draw_set_transform_matrix(_screen)
	for side: int in [-1, 1]:
		var line := PackedVector3Array()
		for i: int in STEPS + 2:
			var share := NECK * i / STEPS if i <= STEPS else 1.0
			line.append(_beside(side, share) if kind == Rules.World.ROLL else _round(side, share))
		_arrow(line, 1.0 - left / Series.HEADS_UP)
	draw_set_transform(Vector2.ZERO)


# Where a Roll's arrow at the left or the right edge is after this share of its way. "z" is how large it is there.
func _beside(side: int, share: float) -> Vector3:
	const RADIUS := 600.0
	const RUN := 480.0
	var at := Vector2(640 + 4 * side, 380) + Vector2.from_angle((share - 0.5) * RUN / RADIUS * arena.way) * RADIUS * side
	return Vector3(at.x, at.y, lerpf(0.5, 1.0, share))


# The same for a Swing's, above or below the fight. It starts out behind one corner and stops short of the other.
func _round(side: int, share: float) -> Vector3:
	const FRONT := 290.0
	const CORNER := 110.0
	const BACK := 70.0
	const EYE := 900.0
	const BEND := CORNER * PI / 2
	var gone := lerpf(-FRONT - BEND - BACK, FRONT + CORNER, share)
	var past := maxf(0.0, -FRONT - gone)
	var turn := minf(past / CORNER, PI / 2)
	var across := maxf(gone, -FRONT) - CORNER * sin(turn)
	var deep := CORNER * (1.0 - cos(turn)) + maxf(0.0, past - BEND)
	var near := EYE / (EYE + deep)
	var bow := 30.0 * pow(across / (FRONT + CORNER), 2)
	return Vector3(640 + across * near * arena.way, 384 + (312 - bow) * side * near, lerpf(0.6, 1.05, share) * near)


# An arrow along this line, as full as "spent". The last stretch of the line is its head.
func _arrow(line: PackedVector3Array, spent: float) -> void:
	var neck := line.size() - 2
	var base := _flat(line[neck])
	var tip := _flat(line[-1])
	var on := base.direction_to(tip)
	var long := base.distance_to(tip)
	var slope := 17.0 * line[neck].z / long
	# From the outside in: a rim, the outline, the inside, and what's full of it.
	for layer: Array in [[4.5, 1.0, INK], [1.5, 1.0, Look.NEON_CYAN], [-1.5, 1.0, INK], [-1.5, spent, Look.NEON_CYAN]]:
		var out: float = layer[0]
		var share: float = layer[1]
		var inks := PackedColorArray([layer[2], layer[2], layer[2], layer[2]])
		var full := share / NECK * neck
		var edge := PackedVector2Array()
		for i: int in mini(ceili(full), neck) + 1:
			var at := line[i] if i <= full else line[i - 1].lerp(line[i], full - i + 1)
			var way := _flat(line[i + 1] - line[maxi(i - 1, 0)]).normalized()
			var spot := _flat(at) - way * (out if i == 0 else 0.0)
			var aside := way.orthogonal() * (6.0 * at.z + out)
			if edge:
				draw_primitive([edge[0], spot + aside, spot - aside, edge[1]], inks, [])
			edge = PackedVector2Array([spot + aside, spot - aside])
		if share > NECK:
			var start := base - on * out
			var whole := long + out * (1.0 + sqrt(1.0 + 1.0 / (slope * slope)))
			var part := minf(1.0, (share - NECK) / (1.0 - NECK)) * whole
			var aside := on.orthogonal() * slope
			var end := start + on * part
			var rest := aside * (whole - part)
			draw_primitive([start + aside * whole, end + rest, end - rest, start - aside * whole], inks, [])


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.y)
