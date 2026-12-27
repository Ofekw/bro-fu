extends "res://game/crew.gd"

const Arena = preload("res://game/arena.gd")
const Blast = preload("res://game/blast.gd")
const Blueprint = preload("res://game/blueprint.gd")
const Cast = preload("res://game/cast.gd")
const City = preload("res://game/city.gd")
const Controls = preload("res://game/controls.gd")
const Debris = preload("res://game/debris.gd")
const Fighter = preload("res://game/fighter.gd")
const Landing = preload("res://game/landing.gd")
const Look = preload("res://game/view/look.gd")
const Objective = preload("res://game/objective.gd")
const PunchClock = preload("res://game/punch_clock.gd")
const Rock = preload("res://game/rock.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const IMPACT := [
	"..................##..........",
	".....##..........#o#..........",
	".....#o##.......#oo#..........",
	"......#oo##....#ow#...........",
	"......#owoo####oww#....###....",
	".......#owwoooowwo####ooo#....",
	"..###..#owwwwwwwwloooow##.....",
	"..#oo###owwwwwwwwwwww##.......",
	"...#oowwwwwwwwwwwwwwwo#####...",
	"....##oowwwwwwwwwwwwwwoooo###.",
	"......#owwwwwwwwwwwwwwwwwwoo##",
	".######owwwwwwwwwwwwwwooo###..",
	"#ooowwwwwwwwwwwwwwwwo####.....",
	".####oowwwwwwwwwwwwwo#........",
	"....#oowwwwwwlwwwwwwwo##......",
	"...#oo##owwwo#oowwwlwwwo##....",
	"..###..#owwo#..##oowooowoo#...",
	"......#owoo#.....##oo#####....",
	"......#oo##........#o#........",
	".....#oo#...........##........",
	".....###......................",
]
const TAG_SLOTS := [
	Vector2(0, -39), Vector2(32, -39), Vector2(-32, -39),
	Vector2(40, -18), Vector2(-40, -18), Vector2(40, 14), Vector2(-40, 14),
	Vector2(0, 39), Vector2(32, 39), Vector2(-32, 39),
	Vector2(0, -55), Vector2(44, -44), Vector2(-44, -44),
	Vector2(54, 0), Vector2(-54, 0),
	Vector2(0, -70), Vector2(0, 70),
	Vector2(48, -74), Vector2(-48, -74), Vector2(48, 74), Vector2(-48, 74),
	Vector2(82, -40), Vector2(-82, -40), Vector2(82, 40), Vector2(-82, 40),
	Vector2(82, 74), Vector2(-82, 74), Vector2(82, -74), Vector2(-82, -74),
]


class Tag:
	var actor: Fighter
	var anchor: Vector2
	var label: Vector2
	var crossed := false
	var size: Vector2

	func _init(body: Fighter, point: Vector2) -> void:
		actor = body
		anchor = point
		size = Vector2(48 if body.shielded else 30, 30)


class Strike:
	const DURATION := 0.20

	var kind: StringName
	var origin: Vector2
	var angle: float
	var color: Color
	var age := 0.0
	var first_draw := true
	var launch: Cast.Pulse

	func _init(event: StringName, point: Vector2, direction: Vector2, tint: Color) -> void:
		kind = event
		origin = point
		angle = direction.angle()
		color = tint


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


var city := City.new()
var rock := Rock.new()
# The new side while the canyon tips over. Its ends come round with the old one's middle.
var _ends := Rock.new()
var debris := Debris.new()
var series: Series
var arena: Arena
var time := 0.0
var still := false
var _strikes: Array[Strike] = []
var _impacts: Dictionary[Color, ImageTexture] = {}
var _pod_kick: Array[float] = [0.0, 0.0]
var _door_flash := 0.0
var _tag_slots: Array[int] = [0, 0, 0, 0]
# By fighter id.
var _twangs: Array[Twang] = [Twang.new(), Twang.new(), Twang.new(), Twang.new()]
var _dials: Dictionary[Vector3, ArrayMesh] = {}
# Drawn over the whole map, in screen space, and only when the view changes.
var _mask := Node2D.new()
# Turns screen space into ours.
var _screen := Transform2D.IDENTITY
# The stretch of the endless map on screen.
var _shown := Rect2()
# The part of the screen with the map on it, once over.
var _frame := Rect2()
# While the rock turns, the side of it that shows and how it looks from the front.
var _side: Arena.Slice
var _card := Transform2D.IDENTITY
var _blueprint := Blueprint.new()
var _landing := Landing.new()


func _ready() -> void:
	city.show_behind_parent = true
	add_child(city)
	_ends.visible = false
	add_child(_ends)
	add_child(rock)
	_mask.draw.connect(_trim)
	add_child(_mask)
	for tint: Color in PAINT:
		_impacts[tint] = _stitch(IMPACT, tint, INK)
	_impacts[MUTED] = _stitch(IMPACT, MUTED, INK)


func show_match(game: Series) -> void:
	if series:
		series.event.disconnect(_event)
	series = game
	arena = game.arena if game else null
	_project()
	_strikes.clear()
	_pod_kick.fill(0.0)
	_door_flash = 0.0
	_tag_slots.fill(0)
	var key := game.arena.map_seed if game else 7
	city.reset(key, game.arena.route if game else Arena.Route.STAIRS)
	debris.reset(key)
	_face()
	if series:
		series.event.connect(_event)


func _project() -> void:
	transform = arena.view if arena else Transform2D.IDENTITY
	_screen = transform.affine_inverse()
	_shown = _screen * Rect2(0, Arena.strip, Arena.SCREEN.x, Arena.SCREEN.y - Arena.strip)
	city.transform = _screen
	_mask.transform = _screen
	var frame := arena.frame() if arena else Rect2()
	if frame != _frame:
		_frame = frame
		_mask.queue_redraw()


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	match kind:
		&"map":
			arena = series.arena
			_project()
			city.reset(value, series.arena.route)
			debris.reset(value)
			_face()
			_strikes.clear()
			_pod_kick.fill(0.0)
			_door_flash = 0.0
			_tag_slots.fill(0)
		&"cast":
			var pilot := series.fighters[series.players.find(actor)]
			var flash := Strike.new(kind, at, pilot.aim, PAINT[actor])
			if value == 0:
				# TEMP emits exactly one pulse immediately before this signal.
				flash.launch = series.pulses.back()
			_strikes.append(flash)
			if Powers.pattern(value) == Powers.Pattern.BACK:
				_strikes.append(Strike.new(kind, at, -pilot.aim, PAINT[actor]))
		&"ko", &"hit":
			var victim := series.fighters[series.players.find(target)]
			_strikes.append(Strike.new(kind, at, victim.impact, PAINT[actor] if actor >= 0 else MUTED))
			if kind == &"ko":
				debris.burst(at, target, victim.impact, arena.down)
				_tag_slots[target] = 0
			else:
				debris.sparks(at, GOLD, 12, 372)
				debris.sparks(at, PAPER, 6, 206)
		&"pop":
			debris.keep_head()
		&"jump", &"flip", &"land", &"kick", &"boing":
			debris.sparks(at, PAINT[actor], 5, 125)
		&"launch":
			for i: int in arena.pods.size():
				if absf(arena.delta(at, arena.pods[i]).x) < 40:
					_pod_kick[i] = 0.22
					debris.sparks(arena.mount(arena.pods[i]), GOLD, 21, 223)
		&"warp":
			_door_flash = 0.24
			for door: Vector2 in arena.doors:
				debris.sparks(arena.mount(door) - Vector2(0, 22 * arena.down), VIOLET, 18, 241)
		&"dash":
			debris.sparks(at - Vector2(0, 16 * arena.down), PAINT[actor], 10, 244)
		&"absorb":
			var guard := series.fighters[series.players.find(actor)]
			# A close Fan can emit three absorbs (and three perfects) on one tick.
			for strike: Strike in _strikes:
				if strike.age == 0 and strike.kind in [&"absorb", &"perfect"] and strike.color == PAINT[actor]:
					return
			_strikes.append(Strike.new(&"perfect" if guard.precise else kind, at, guard.velocity, PAINT[actor]))
			debris.sparks(at, GOLD if guard.precise else PAPER, 10, 275)
		&"catch":
			debris.sparks(at, PAPER, 16, 275)
		&"cover":
			debris.sparks(at, PAPER, 5, 148)
		&"dig":
			debris.rubble(at, value, _soil(), arena.down)
		&"plough":
			debris.plough(at, series.roller.way, _soil(), arena.down)
		&"ram":
			debris.rubble(series.roller.wall, 30, _soil(), arena.down)
		&"slam":
			debris.rubble(arena.wrap_point(at + Vector2(0, Arena.Roller.RADIUS * arena.down)), 24, _soil(), arena.down)
		&"smash":
			debris.smash(at, PAINT[actor] if actor >= 0 else PAPER, arena.down)
		&"grind":
			debris.grind(series.boulder, _soil(), arena)
		&"crumble":
			debris.break_up(series.boulder, _soil(), arena)
		&"pickup":
			debris.sparks(at, FAMILY_INK[Powers.family(value)], 14, 230)
		&"ammo":
			debris.sparks(at, CRATE, 10, 165)
		&"return":
			debris.sparks(at, PAINT[actor], 14, 230)
		&"point":
			debris.sparks(at, LIME, 5, 132)
		&"carry", &"drop", &"move":
			debris.sparks(at, LIME, 18, 219)
		&"unlink":
			debris.sparks(at, PAINT[actor], 9, 117)
		&"world":
			# Everything hangs still while the rock turns, sparks too.
			if value and not Rules.turns(value):
				debris.sparks(at, VIOLET, 24, 280)
		&"glass":
			for i: int in 8:
				debris.sparks(at + Vector2((i / 7.0 - 0.5) * value, 0), Color("a2d0ff"), 4, 133)


func tick(dt: float, quiet := false) -> void:
	if arena and transform != arena.view:
		_project()
	time += dt
	still = quiet
	for i: int in range(_strikes.size() - 1, -1, -1):
		var strike := _strikes[i]
		if strike.launch and strike.age == 0:
			# A nearer fighter can consume TEMP before its preliminary wall stop.
			if strike.launch.caster.hp or not strike.launch.made_contact():
				strike.launch = null
		strike.age += dt
		if strike.age > (0.10 if strike.kind == &"cast" else Strike.DURATION):
			_strikes.remove_at(i)
	for body: Fighter in series.fighters if series else []:
		_pluck(body, dt)
	_door_flash = maxf(0.0, _door_flash - dt)
	for i: int in _pod_kick.size():
		_pod_kick[i] = maxf(0.0, _pod_kick[i] - dt)
	var focus := Vector2.ZERO
	if series and series.phase == Series.Phase.PLAY:
		var living := 0
		for body: Fighter in series.fighters:
			if body.hp:
				focus += arena.on_screen(body.center())
				living += 1
		if living:
			focus = (focus / living / Vector2(640, 360) - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
	city.tick(dt, focus, still)
	_face()
	if series:
		if series.rules.swords:
			_landing.tick(dt, series)
		else:
			_blueprint.tick(dt, series)
		if arena.turn:
			dt = 0.0
		for piece: Arena.Boulder in arena.boulders:
			if dt and piece.wait > 0:
				debris.trickle(piece, _soil(), arena)
		for island: Arena.Ground.Island in arena.ground.islands:
			if dt and island.cracked:
				debris.shed(island, _soil(), arena)
		for stone: Arena.Roller in arena.rollers:
			if dt and stone.rev > 0:
				debris.kick_up(stone.pos + Vector2(0, Arena.Roller.RADIUS * arena.down), stone.way, _soil(), arena.down)
		debris.advance(dt, series.arena, series.phase == Series.Phase.RESULT)
	queue_redraw()


# What gives the colour of the rock at a point.
func _soil() -> Callable:
	return rock.color_at


# Flat rock turns like a card: its old side narrows to a line, then the new one opens. To tip over it
# goes round in one piece, and the ends of the new side come round with it. When it falls onto its back
# everything keeps its place.
func _face() -> void:
	var turn := arena.turn if arena and not (arena.turn and arena.turn.kind == Rules.World.TILT) else null
	_side = null
	_card = Transform2D.IDENTITY
	_ends.visible = turn != null and turn.kind == Rules.World.ROLL
	rock.ends_only = false
	if not turn:
		rock.tick(arena)
		return
	var done := smoothstep(0.0, 1.0, turn.progress)
	_side = turn.from if turn.progress < 0.5 else turn.to
	if _ends.visible:
		var old := _about(turn.pivot, turn.way * done * PI * 0.5)
		var new := _about(turn.pivot, turn.way * (done - 1.0) * PI * 0.5)
		_card = old if _side == turn.from else new
		# Both have the middle, each tidied up its own way. It changes hands where it goes too fast to see.
		rock.ends_only = _side == turn.to
		_ends.ends_only = _side == turn.from
		rock.tick(arena, turn.from, old)
		_ends.tick(arena, turn.to, new)
		return
	var breadth := maxf(0.001, absf(cos(PI * done)))
	_card = Transform2D(0, Vector2(breadth, 1), 0, Vector2(turn.pivot.x * (1.0 - breadth), 0))
	rock.tick(arena, _side, _card)


func _about(point: Vector2, angle: float) -> Transform2D:
	return Transform2D(angle, point - point.rotated(angle))


func _clear_contacts() -> void:
	for strike: Strike in _strikes:
		if strike.kind == &"ko":
			strike.first_draw = false
	queue_redraw()


func _draw() -> void:
	if not series:
		return
	# The arena, or the side of it that shows while it turns. They go by the same names.
	var side: Variant = _side if _side else arena
	_ledges(side)
	for island: Arena.Ground.Island in arena.ground.islands:
		if island.cracked and not _side:
			_fault(island)
	for piece: Arena.Boulder in arena.boulders:
		_boulder(piece)
	for stone: Arena.Roller in arena.rollers:
		for at: Vector2 in _images(stone.pos, 34):
			_round_stone(at, stone.spin, stone.digger)
		_arrows(stone)
	_grid()
	# With swords the word in the air says which way the rock is about to turn, and everybody only needs their own place.
	if series.rules.swords:
		_landing.paint(self, arena, spots, still)
	else:
		_axis()
		_blueprint.paint(self, series, _shown, still)
	for strike: Strike in _strikes:
		if not strike.launch:
			for at: Vector2 in _images(strike.origin, 108):
				_strike(strike, at.round())
	var helmets := debris.paint(self, arena, _shown, _side, _card)
	for strike: Strike in _strikes:
		if strike.launch:
			for at: Vector2 in _images(strike.origin, 36):
				_last_cast(strike, at.round())
	var signs: Array[Rect2] = []
	_fixtures(side, signs)
	# Fixtures can hide the hit. Keep objectives like the dropped check above it.
	for strike: Strike in _strikes:
		if strike.kind == &"ko" and strike.first_draw:
			for at: Vector2 in _images(strike.origin, 64):
				draw_set_transform(at.round(), strike.angle)
				draw_texture_rect(_impacts[strike.color], Rect2(-36, -30, 90, 63), false)
			draw_set_transform(Vector2.ZERO)
			# Several physics redraws can precede one presentation. Clear even if play pauses.
			if not RenderingServer.frame_post_draw.is_connected(_clear_contacts):
				RenderingServer.frame_post_draw.connect(_clear_contacts, CONNECT_ONE_SHOT)
	for helmet: Debris.Bit in helmets:
		for at: Vector2 in _images(helmet.pos, 36):
			debris.paint_helmet(self, helmet, at.round())
	if series.job:
		_objective(signs)
	var labels := _tethers(signs)
	# Only a ready human sight needs to stay in front of a live round.
	draw_set_transform_matrix(_screen)
	for body: Fighter in series.fighters:
		if body.hp and (series.controls.seats[body.id].source == Controls.CPU or not series.shot_ready(body)):
			_reticle(body)
	draw_set_transform(Vector2.ZERO)
	for shot: Cast.Pulse in series.pulses:
		if shot.hidden:
			continue
		var forecast := _forecast(shot)
		var ahead := forecast if forecast.is_finite() else Vector2.ZERO
		for at: Vector2 in _images(shot.pos, 105 + ahead.length()):
			# Where it's heading can be most of a map away. Skip a copy that shows neither end.
			if not _shown.grow(105).intersects(Rect2(at, ahead).abs()):
				continue
			_wake(shot, at.round(), forecast)
			if shot.live():
				var center := arena.view * at.round()
				var radius := 14 * _round_size(shot) * arena.view.x.x
				for tag: Tag in labels:
					if Rect2(tag.label - Vector2(15, 15), tag.size).grow(radius).has_point(center):
						tag.crossed = true
	# Trails and forecasts stay under badges. Only the live center passes in front.
	draw_set_transform_matrix(_screen)
	_tags(labels, true)
	draw_set_transform(Vector2.ZERO)
	for shot: Cast.Pulse in series.pulses:
		if not shot.live():
			continue
		for at: Vector2 in _images(shot.pos, 28):
			_pulse(shot, at.round())
	# Across the top and bottom, the player on this side must read over the continuation. Past the
	# sides it looks the same, and the trim dims whatever shows twice.
	for body: Fighter in series.fighters:
		if body.hp > 0:
			var center := body.center() + Vector2(0, body.settle)
			for at: Vector2 in _images(center, 72).slice(1):
				_fighter(body, at.round(), at.y != center.y)
	for body: Fighter in series.fighters:
		if body.hp > 0:
			_fighter(body, arena.nearest(body.center() + Vector2(0, body.settle)).round())
	draw_set_transform_matrix(_screen)
	for body: Fighter in series.fighters:
		if body.hp > 0 and series.controls.seats[body.id].source != Controls.CPU and series.shot_ready(body):
			_reticle(body)
	_tags(labels)


# What to stand on besides the rock.
func _ledges(side: Variant) -> void:
	if arena.lift and not _side:
		for at: Vector2 in _across(arena.lift.pos, 18):
			_track(at.x)
	for panel: Arena.Platform in side.platforms:
		for at: Vector2 in _fixed(panel.pos, panel.width * 0.5 + 24):
			_platform(panel, at)


# The cracks in an island that comes down with the next hit.
func _fault(island: Arena.Ground.Island) -> void:
	var ground := arena.ground
	var cracks: Arena.Boulder.Cracks = Arena.Boulder.Cracks.of(ground, island)
	var middle := cracks.box.get_center()
	for at: Vector2 in _images(arena.wrap_point(middle), maxf(cracks.box.size.x, cracks.box.size.y) * 0.5 + 8):
		draw_set_transform(at - middle)
		for line: Arena.Boulder.Cracks.Line in cracks.lines:
			for i: int in range(1, line.points.size()):
				var wide := line.open(i - 1, island.since * Arena.Boulder.Cracks.SPEED)
				if wide and ground.cells[line.cells[i - 1]] and ground.cells[line.cells[i]]:
					draw_line(line.points[i - 1], line.points[i], INK, wide)
	draw_set_transform(Vector2.ZERO)


# A piece of rock that has come loose, row by row, with a dark rim and cracks in the colour of whoever did it.
func _boulder(piece: Arena.Boulder) -> void:
	var columns := piece.rock.columns
	var box := piece.box()
	var runs: Array[Rect2] = []
	var last := -2
	for cell: int in piece.cells:
		if cell == last + 1 and cell % columns:
			runs[-1].size.x += Arena.Ground.CELL
		else:
			runs.append(Rect2(piece.rock.corner(cell % columns, cell / columns), Vector2.ONE * Arena.Ground.CELL))
		last = cell
	for at: Vector2 in _images(arena.wrap_point(box.get_center()), maxf(box.size.x, box.size.y) * 0.5 + 8):
		draw_set_transform(at - box.get_center() + Vector2(piece.shiver(), 0))
		for run: Rect2 in runs:
			draw_rect(run.grow(3), INK)
		for run: Rect2 in runs:
			draw_rect(run, rock.color_at(run.get_center() - Vector2(0, piece.fallen)))
		for layer: int in 2:
			for line: Arena.Boulder.Cracks.Line in piece.cracks.lines:
				for i: int in range(1, line.points.size()):
					var wide := piece.gap(line, i - 1) * 2
					if wide and piece.rock.cells[line.cells[i - 1]] and piece.rock.cells[line.cells[i]]:
						draw_line(line.points[i - 1] + Vector2(0, piece.fallen), line.points[i] + Vector2(0, piece.fallen),
							INK if layer == 0 else (PAINT[piece.digger] if piece.digger >= 0 else PAPER), wide + 4 - layer * 4)
	draw_set_transform(Vector2.ZERO)


# A great round stone with a bro's face. Its shades light up in the colour of whoever sent it rolling.
func _round_stone(at: Vector2, turned: float, digger: int) -> void:
	draw_set_transform(at, turned)
	draw_circle(Vector2.ZERO, Arena.Roller.RADIUS + 3, INK)
	draw_circle(Vector2.ZERO, Arena.Roller.RADIUS, Color("d99a63"))
	draw_rect(Rect2(-24, -12, 48, 5), INK)
	for side: int in [-1, 1]:
		draw_rect(Rect2(side * 11 - 9, -12, 18, 13), INK)
		draw_rect(Rect2(side * 11 - 6, -8, 12, 6), PAINT[digger] if digger >= 0 else Color("3b2b4f"))
	draw_rect(Rect2(-9, 10, 18, 5), INK)
	draw_set_transform(Vector2.ZERO)


# Where a round stone is about to go. The arrows light up one after another until it does, and two arcs close in on it.
func _arrows(stone: Arena.Roller) -> void:
	const SHAPE: PackedVector2Array = [Vector2(-9, -20), Vector2(9, 0), Vector2(-9, 20)]
	var tint: Color = PAINT[stone.digger] if stone.digger >= 0 else PAPER
	var arrows := stone.arrows()
	for nth: int in arrows.size():
		var arrow := arrows[nth]
		for at: Vector2 in _images(arrow.origin, 30):
			draw_set_transform_matrix(Transform2D(arrow.x, arrow.y, at))
			draw_polyline(SHAPE, INK, 15)
			draw_polyline(SHAPE, tint if stone.lit(nth) else tint.darkened(0.6), 8)
	draw_set_transform(Vector2.ZERO)
	for at: Vector2 in _images(stone.pos, 80) if stone.rev > 0 else []:
		for from: float in [0.0, PI]:
			for wide: float in [11.0, 5.0]:
				draw_arc(at, lerpf(72, 48, stone.wound()), stone.spin + from, stone.spin + from + 2.2, 16, INK if wide > 5 else tint, wide)


# Whatever is fixed to the rock. Signs collects the space it takes on screen.
func _fixtures(side: Variant, signs: Array[Rect2]) -> void:
	var prize := arena.special()
	if prize and side.ground == arena.ground:
		for at: Vector2 in _fixed(prize.pos, 90):
			signs.append(_kiosk(prize, at))
	for i: int in side.pods.size():
		for at: Vector2 in _fixed(arena.mount(side.pods[i]), 64):
			_launch_pod(i, at.round(), side.throws[i])
	for i: int in side.doors.size():
		for at: Vector2 in _fixed(arena.mount(side.doors[i]), 64):
			_transfer_door(side.doors[i], at.round(), side.doors[1 - i])
	for trap: Vector2 in side.spikes:
		for at: Vector2 in _fixed(arena.mount(trap), 66):
			_teeth(at.round())
	for charge: Arena.Charge in side.charges:
		for at: Vector2 in _fixed(charge.pos, 40):
			_dynamite(at.round(), charge.way, Color("d8163c"), 0.0)
	for stone: Vector2 in side.stones:
		for at: Vector2 in _fixed(stone, 34):
			_round_stone(at.round(), 0.0, -1)
	for crate: Arena.Cache in side.caches:
		for at: Vector2 in _fixed(arena.face(crate.pos), 62):
			signs.append(_ammo_crate(crate, at))


# Where something fixed to the rock shows. While it turns, each copy of the map narrows about its
# own middle, and there's only one to tip over.
func _fixed(point: Vector2, reach: float) -> Array[Vector2]:
	if _card.get_rotation():
		return [_card * point + Vector2(arena.lap(), 0)]
	return _across(_card * point, reach)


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


# The same, and over the top and bottom too.
func _images(point: Vector2, reach: float) -> Array[Vector2]:
	var copies := _across(point, reach)
	var y := copies[0].y - arena.slid
	for i: int in copies.size():
		if y < Arena.TOP + reach:
			copies.append(copies[i] + Vector2(0, arena.height))
		if y > arena.bottom - reach:
			copies.append(copies[i] - Vector2(0, arena.height))
	return copies


# The same for something that's as high up as it should be already. Only the 3D view tells the two apart.
func spots(point: Vector2, reach: float) -> Array[Vector2]:
	return _images(point, reach)


# Keep the HUD's strip clear, and dim what's past the sides: that's the far end of the map again.
func _trim() -> void:
	if not arena:
		return
	_mask.draw_rect(Rect2(0, 0, Arena.SCREEN.x, Arena.strip), Color("090b1d"))
	var side := _frame.position.x
	if side <= 0:
		return
	for x: float in [0.0, Arena.SCREEN.x - side]:
		_mask.draw_rect(Rect2(x, Arena.strip, side, Arena.SCREEN.y - Arena.strip), Color(Look.INK, 0.62))
	for x: float in [side - 2, Arena.SCREEN.x - side]:
		for y: float in range(int(Arena.strip) + 4, int(Arena.SCREEN.y), 16):
			_mask.draw_rect(Rect2(x, y, 2, 8), Color(Look.NEON_CYAN, 0.55))


# How far the lift goes.
func _track(x: float) -> void:
	var reach := arena.lift_reach
	for y: float in range(int(arena.lift.home.y - reach), int(arena.lift.home.y + reach) + 24, 14):
		box(x - 18, y, 4, 7, Color(Look.SKY, 0.5))
		box(x + 14, y, 4, 7, Color(Look.SKY, 0.5))


func _platform(p: Arena.Platform, at: Vector2) -> void:
	var w := p.width
	var x := at.x - w * 0.5
	var y := roundf(at.y)
	if _side and p.kind != Arena.Kind.ROOF:
		# It turns too quickly to show more than a bar.
		if p.solid:
			draw_set_transform(at, _card.get_rotation(), _card.get_scale())
			box(-w * 0.5, 0, w, 12, MINT if p.kind == Arena.Kind.LIFT else Color("9ceaff"))
			draw_set_transform(Vector2.ZERO)
		return
	if not p.solid:
		for i: int in range(0, int(w), 14):
			box(x + i, y, 6, 2, Color("acdaff54"))
		return
	if p.kind == Arena.Kind.GLASS:
		if p.timer > 0:
			# Only the backing gives way. Keep the entire landing face lit until it breaks.
			draw_set_transform(Vector2(x, p.surface(arena.down)), 0, Vector2(1, arena.down))
			var inset := w * 0.5 * (1.0 - p.timer / Arena.GLASS_WARNING)
			box(-2, -2, w + 4, 10, INK)
			box(0, 0, w, 6, ROSE)
			box(0, 0, w, 2, PAPER)
			var count := 2 * maxi(1, roundi(w / 38))
			var span := w / count
			for i: int in count:
				var start := i * span
				var end := start + span
				var split := maxf(0, inset - minf(start, w - end)) / span
				if split >= 1:
					continue
				var fall := roundf(20 * split * split) + (2 if i % 2 else 0)
				var shard := GOLD.lerp(ROSE, split)
				for row: int in 3:
					var offset := row * 2 if i % 2 else -row * 2
					var a := maxf(0, start + offset)
					var b := minf(w, end - offset)
					var top := 6 + row * 4 + fall
					box(a, top, b - a, 6, INK)
					box(a + 2, top, b - a - 4, 4, shard)
			box(inset, 2, w - 2 * inset, 4, GOLD)
			draw_set_transform(Vector2.ZERO)
			return
		var tint := Color("9ceaff")
		box(x - 2, y - 2, w + 4, 17, Color("060920da"))
		box(x, p.surface(arena.down) - (4 if arena.down < 0 else 0), w, 4, PAPER)
		box(x, y + 3, w, 10, Color(tint, 0.27))
		box(x, y + 12, w, 2, Color(tint, 0.7))
		for i: int in range(6, int(w) - 14, 24):
			for k: int in 3:
				box(x + i + k * 3, y + 9 - k * 3, 5, 3, Color(tint, 0.8))
				box(x + i + k * 3 + 7, y + 9 - k * 3, 2, 3, Color(tint, 0.52))
		for end: float in [x, x + w - 6]:
			box(end, y - 1, 6, 15, tint)
		return
	if p.kind == Arena.Kind.LIFT:
		box(x - 4, y - 2, w + 8, 24, INK)
		box(x, y, w, 4, MINT)
		box(x + 6, y + 6, w - 12, 13, Color("174753"))
		var sign_y := 1 if p.pos.y > p.last_y else -1
		for k: int in [-1, 0, 1]:
			for j: int in 3:
				var a := x + w * 0.5 + k * 23
				var b := y + 11 + (j - 1) * 3 * sign_y
				box(a - 8 + j * 3, b, 5, 3, MINT)
				box(a + 3 - j * 3, b, 5, 3, MINT)
		for tip: float in [x + 12, x + w - 12]:
			box(tip - 7, y + 6, 14, 18, INK)
			halo(Vector2(tip, y + 16), 29, Color("43fcec68"))
			box(tip - 3, y + 9, 6, 7, PAPER)
			box(tip - 4, y + 20, 8, 3, MINT)
		return
	_slab(Vector2(at.x, y if arena.down > 0 else y + p.depth), w, p.depth)


# A thin shelf of the same rock, too tough to dig. The pale crust is the side to stand on, and at is
# the middle of it.
func _slab(at: Vector2, w: float, depth: float) -> void:
	var night := arena.night
	var crust := Look.NEON_PINK if night else Look.CREAM
	var upper := Look.NIGHT_ROCK if night else Look.MAGENTA
	var lower := Look.NIGHT_ROCK.darkened(0.35) if night else Look.PLUM
	draw_set_transform(at, _card.get_rotation(), Vector2(_card.get_scale().x, arena.down))
	var half := w * 0.5
	draw_colored_polygon(PackedVector2Array([Vector2(-half - 3, -3), Vector2(half + 3, -3),
		Vector2(half + 3, depth * 0.45), Vector2(half - 15, depth + 3), Vector2(15 - half, depth + 3), Vector2(-half - 3, depth * 0.45)]), Look.INK)
	draw_colored_polygon(PackedVector2Array([Vector2(-half, 0), Vector2(half, 0),
		Vector2(half, depth * 0.4), Vector2(half - 17, depth), Vector2(17 - half, depth), Vector2(-half, depth * 0.4)]), lower)
	draw_colored_polygon(PackedVector2Array([Vector2(-half, 0), Vector2(half, 0),
		Vector2(half, depth * 0.4), Vector2(half - 6, depth * 0.62), Vector2(6 - half, depth * 0.62), Vector2(-half, depth * 0.4)]), upper)
	for i: int in range(0, int(w) - 24, 30):
		# Facets catch the sun one way and lose it the other.
		draw_colored_polygon(PackedVector2Array([Vector2(i - half + 4, 6), Vector2(i - half + 26, 6), Vector2(i - half + 15, depth * 0.62)]), Color(crust, 0.2))
	box(-half, 0, w, 6, crust)
	draw_set_transform(Vector2.ZERO)


func _launch_pod(index: int, at: Vector2, throw: Vector2) -> void:
	var force := _pod_kick[index] / 0.22
	var height := roundf(10 * force)
	draw_set_transform(at, 0, Vector2(signf(throw.x), arena.down))
	box(-30, -6, 60, 21, INK)
	box(-28, -height, 56, 6 + height, Color("8e4924"))
	box(-28, -height, 56, 5, PAPER if force else GOLD)
	for x: int in [-24, 17]:
		box(x, -9, 8, 11, Color("b65f29"))
		box(x, -9, 8, 4, GOLD)
		box(x + 2, -6, 3, 8, PAPER)
	for i: int in 6:
		box(-25 + i * 9, 6, 5, 6, Color("754522"))
	var lift := 2.0 if still else floorf(fmod(time * 11, 6))
	# Two arrowheads leaning the way it throws, a little more than it really does.
	var way := Vector2(absf(throw.x) * 1.7, -throw.y).normalized()
	for i: int in 2:
		var tip := Vector2(0, -8) + way * (13 + lift + i * 12 + height * 2)
		var wing := way.orthogonal() * 13
		draw_polyline(PackedVector2Array([tip - way * 9 - wing, tip, tip - way * 9 + wing]), PAPER if i else GOLD, 5)
	halo(Vector2(0, -6), 52, Color(GOLD, 0.29 + force * 0.4))
	draw_set_transform(Vector2.ZERO)


func _transfer_door(point: Vector2, at: Vector2, other: Vector2) -> void:
	var direction := signf(arena.delta(point, other).x)
	var lit := _door_flash / 0.24
	draw_set_transform(at, 0, Vector2(direction, arena.down))
	plate(-24, -60, 48, 63, INK, 10)
	plate(-20, -56, 40, 58, Color("7844b2"), 8)
	plate(-16, -52, 32, 52, Color("261543").lerp(VIOLET, lit), 6)
	for x: int in [-20, 16]:
		box(x, -46, 4, 46, VIOLET)
		box(x, -39, 4, 14, PAPER)
		box(x - 3, -6, 10, 6, INK)
	box(-10, -57, 20, 4, PAPER)
	for k: int in 2:
		var x := -12 + k * 10 + (2.0 if still else floorf(fmod(time * 14, 6)))
		for j: int in 4:
			box(x + j * 2, -35 + j * 3, 5, 4, VIOLET)
			box(x + j * 2, -15 - j * 3, 5, 4, VIOLET)
	halo(Vector2(0, -32), 54, Color(VIOLET, 0.24 + lit * 0.5))
	draw_set_transform(Vector2.ZERO)
	# This is the input direction, even in Flip World.
	at.y += point.y - arena.mount(point).y
	box(at.x - 18, at.y + 2, 36, 20, INK)
	box(at.x - 3, at.y + 4, 6, 10, PAPER)
	for i: int in 4:
		box(at.x - 11 + i * 3, at.y + 10 + i * 2, 22 - i * 6, 3, VIOLET)


# Three sticks of dynamite that lean out from the rock, and how much of their fuse is left.
func _dynamite(at: Vector2, way: Vector2i, color: Color, burnt: float) -> void:
	const FUSE: Array[Vector2] = [Vector2(0, -12), Vector2(0, -18), Vector2(5, -22), Vector2(11, -21), Vector2(15, -15)]
	var side := -1.0 if way.x < 0 else 1.0
	var up := -1.0 if way.y > 0 or arena.down < 0 else 1.0
	draw_set_transform(at, 0.22 * side * up, Vector2(side, up))
	for i: int in 3:
		box(-14 + i * 9, -14 + absi(i - 1) * 3, 11, 30 - absi(i - 1) * 3, INK)
	for i: int in 3:
		box(-12 + i * 9, -12 + absi(i - 1) * 3, 7, 26 - absi(i - 1) * 3, color)
		box(-12 + i * 9, -12 + absi(i - 1) * 3, 7, 4, PAPER)
	box(-14, 2, 29, 4, INK)
	var length := (1.0 - burnt) * (FUSE.size() - 1)
	for i: int in ceili(length):
		var end := FUSE[i].lerp(FUSE[i + 1], minf(1.0, length - i))
		draw_line(FUSE[i], end, INK, 5)
		draw_line(FUSE[i], end, Color("fddb90"), 2.5)
		if burnt > 0 and i >= length - 1:
			kite(end, 8, GOLD)
	draw_set_transform(Vector2.ZERO)


func _teeth(at: Vector2) -> void:
	var wait := arena.spikes_in
	var raised := wait <= 0
	var warning := wait <= Arena.SPIKE_WARNING
	var color := PAPER if raised else ROSE if warning else Color("94516c")
	draw_set_transform(at, 0, Vector2(1, arena.down))
	box(-34, -3, 68, 20, INK)
	for i: int in 5:
		var x := -25 + 12 * i
		var height := 18 if raised else 6
		for j: int in 3:
			box(x - 5 + j * 2, -height * (j + 1) / 3.0, 11 - j * 4, height / 3.0 + 2, color)
		box(x - 5, 1, 11, 5, ROSE if warning else Color("672641"))
	if warning:
		halo(Vector2(0, -5), 66, Color(ROSE, 0.44))
		var amount := 1.0 + wait / Arena.SPIKE_OUT if raised else 1.0 - wait / Arena.SPIKE_WARNING
		box(-30, 9, 60 * amount, 5, ROSE if raised else GOLD)
		if not raised:
			for side: int in [-1, 1]:
				box(23 * side - 4, -22, 8, 11, GOLD)
				box(23 * side - 4, -9, 8, 4, GOLD)
	else:
		for i: int in 8:
			box(-28 + i * 7, 9, 4, 4, color)
	draw_set_transform(Vector2.ZERO)


# The walls that close in at the end. In a sword fight they're the ropes of a ring, and it gets darker outside.
func _grid() -> void:
	if series.edge <= 0:
		return
	var limit := minf(arena.width * 0.5, series.edge)
	var ropes := series.rules.swords
	var shade := Color(INK, 0.3) if ropes else Color(1, 0.12, 0.24, 0.12 + sin(series.elapsed * 10.3) * 0.035)
	var top := Arena.TOP + arena.slid
	# It closes in from where the map meets itself, so it carries on past both sides.
	for seam: Vector2 in _across(Vector2.ZERO, limit):
		box(seam.x - limit, top, limit * 2, arena.height, shade)
	for side: float in [limit, arena.width - limit]:
		for at: Vector2 in _across(Vector2(side, 0), 30 if ropes else 2):
			if ropes:
				_rope(Vector2(at.x, top), signf(side - arena.width * 0.5))
				continue
			for y: int in range(90, int(arena.bottom), 24):
				var shown := top + fposmod(y - top, arena.height)
				box(at.x - 2, shown, 4, 16, ROSE)
				if shown > top + arena.height - 16:
					box(at.x - 2, shown - arena.height, 4, 16, ROSE)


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


# For the second before the rock turns: the line it turns round, and which way its near face goes.
func _axis() -> void:
	var due := Rules.turns(series.coming)
	var left := series.coming_in if due else arena.world_left if Rules.turns(arena.world) else 0.0
	if arena.turn or series.phase != Series.Phase.PLAY or left <= 0 or left > Series.HEADS_UP:
		return
	var kind := series.coming if due else arena.world
	if kind == Rules.World.ROLL:
		_tip_arrows(1.0 - left / Series.HEADS_UP)
	if kind != Rules.World.SWING:
		return
	var glow := 0.9 if still else 0.75 + 0.25 * sin(left * TAU * 3)
	var tint := Color(Look.NEON_CYAN, glow)
	# The outline is what shows against a day sky.
	var outline := Color(INK, glow)
	for middle: Vector2 in _across(Vector2(arena.width * 0.5, 0), 100):
		for y: int in range(int(Arena.TOP) + 4, int(arena.bottom), 22):
			box(middle.x - 4, y - 2, 8, 17, outline)
			box(middle.x - 2, y, 4, 13, tint)
		for y: float in [Arena.TOP + 44, arena.bottom - 44]:
			for i: int in 3:
				var tip := middle.x + arena.way * (34 + i * 20 + (0.0 if still else 14 * (Series.HEADS_UP - left)))
				var wing := tip - 9 * arena.way
				var arrow := PackedVector2Array([Vector2(wing, y - 11), Vector2(tip, y), Vector2(wing, y + 11)])
				draw_polyline(arrow, outline, 11)
				draw_polyline(arrow, tint, 5)


# Two arrows round the middle of the map, going the way the canyon is about to tip over. They fill
# up from the tail, and once they're full, it goes.
func _tip_arrows(spent: float) -> void:
	var middle := arena.nearest(Vector2(arena.width * 0.5, Arena.TOP + arena.height * 0.5))
	var tint := Look.NEON_CYAN if still else Look.NEON_CYAN.lerp(Look.HOT, 0.35 - 0.35 * cos(spent * TAU * 3))
	for facing: float in [-PI * 0.5, PI * 0.5]:
		var whole := _bent_arrow(middle, facing, 1.0)
		draw_colored_polygon(whole, Color(INK, 0.85))
		whole.append(whole[0])
		draw_polyline(whole, INK, 11)
		draw_polyline(whole, Look.NEON_CYAN, 4)
		if spent > 0.02:
			draw_colored_polygon(_bent_arrow(middle, facing, spent), tint)


# The outline of an arrow bent round this point, as far as this share of the way from tail to tip.
func _bent_arrow(middle: Vector2, facing: float, share: float) -> PackedVector2Array:
	const NECK := 0.72
	var radius := arena.height * 0.36
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i: int in 18:
		# Thirteen points along the shaft, then five along the head.
		var at := minf(share, NECK * i / 12.0 if i < 13 else lerpf(NECK, 1.0, (i - 13) / 4.0))
		var half := lerpf(0.018, 0.06, at / NECK) if i < 13 else 0.16 * (1.0 - at) / (1.0 - NECK)
		var ray := Vector2.from_angle(facing + arena.way * (at - 0.5) * 1.6)
		outer.append(middle + ray * radius * (1.0 + half))
		if half > 0.001:
			inner.append(middle + ray * radius * (1.0 - half))
		if at >= share:
			break
	inner.reverse()
	outer.append_array(inner)
	return outer


func _objective(signs: Array[Rect2]) -> void:
	var job := series.job
	if job.mode == Series.Mode.PAY:
		if not job.sword and not job.carrier and not (job.gold and job.gold.hot):
			for point: Vector2 in _images(job.cash, 60):
				halo(point, 63, Color(LIME, 0.47))
				signs.append(arena.view * envelope(point, 2))
			_sign(signs, job.cash, 0)
		return
	# Stops belong to the rock, and the job has moved to the new side's already.
	if _side and _side.ground != arena.ground:
		return
	var relay := job.mode == Series.Mode.RUN
	var places := _fixed(job.target, 105) if _side else _images(job.target, 105)
	for point: Vector2 in places:
		if relay:
			_gate(point)
		else:
			_desk_zone(point)
	_sign(signs, _card * job.target, (Objective.GATE_HEIGHT if relay else 69.0) * job.up)
	if not _side and (relay or job.remaining <= 1.5):
		var up := job.stands(job.upcoming)
		for point: Vector2 in _images(job.preview, 58):
			for i: int in 3:
				box(point.x - 7 + i * 2, point.y - (15 - i * 3) * up, 14 - i * 4, 3, MUTED)
		_sign(signs, job.preview, 39 * up, true)


func _sign(signs: Array[Rect2], at: Vector2, rise: float, upcoming := false) -> void:
	# Keep one readable ticket per stop, even when the roof wraps or leaves the shot.
	var job := series.job
	var desk := job.mode == Series.Mode.DESK and not upcoming
	var pay := job.mode == Series.Mode.PAY
	var stop := arena.on_screen(at)
	var pair := series.pairs
	var size := Vector2((84 if pair else 62) if desk else 40, 26)
	var inset := size * 0.5 + Vector2(16, 16)
	var low := Vector2(0, Arena.strip)
	var high := Arena.SCREEN
	var point := (stop - Vector2(0, rise * arena.view.y.y)).round().clamp(low + inset, high - inset)
	var outside := stop - stop.clamp(low, high)
	if pay and not outside:
		return
	var side := absf(outside.x) > absf(outside.y)
	var bounds := Rect2(point - size * 0.5, size)
	for other: Rect2 in signs:
		if not other.intersects(bounds.grow(6)):
			continue
		# Keep the edge arrow on its edge while clearing supplies and the active stop.
		var axis := Vector2.AXIS_Y if side else Vector2.AXIS_X
		inset[axis] = size[axis] * 0.5 + 8
		var occupied := other.grow(8)
		var before := occupied.position[axis] - size[axis] * 0.5
		var after := occupied.end[axis] + size[axis] * 0.5
		var later := point[axis] > occupied.get_center()[axis] and after <= high[axis] - inset[axis]
		point[axis] = roundf(after if later or before < low[axis] + inset[axis] else before)
		bounds.position = point - size * 0.5
	draw_set_transform_matrix(_screen)
	var color := MUTED if upcoming else LIME
	if desk:
		if job.owner >= 0:
			color = PAINT[job.owner]
		elif job.owner == Objective.CONTESTED:
			color = PAPER
	box(bounds.position.x - 3, bounds.position.y - 3, size.x + 6, size.y + 6, INK)
	if upcoming:
		for side_y: int in [-1, 1]:
			for i: int in 5:
				box(point.x - 19 + i * 8, point.y + side_y * 12 - 1, 6, 2, MUTED)
		stop_mark(point, job.mode == Series.Mode.RUN, MUTED)
	else:
		draw_rect(bounds, color)
		if pay:
			envelope(point)
		elif desk:
			if job.owner == Objective.CONTESTED:
				text("X", point.x - 12, point.y - 10, 3, INK, MID)
			elif job.owner >= 0:
				var holder: String = TEAM[job.owner] if pair else "P%d" % (job.owner + 1)
				text(holder, point.x - (14 if pair else 12), point.y - 7, 2, INK, MID)
			else:
				stop_mark(point - Vector2(12, 0), false, INK)
			text(str(ceili(job.remaining)), bounds.end.x - 14, point.y - 10, 3, INK, MID)
		else:
			stop_mark(point, true, INK)
	if outside:
		var dir := Vector2(signf(outside.x), 0) if side else Vector2(0, signf(outside.y))
		var base := point + dir * size * 0.5
		var wing := dir.orthogonal() * 9
		var tip := base + dir * 12
		draw_colored_polygon(PackedVector2Array([base - wing, tip, base + wing]), color)
		bounds = bounds.expand(tip)
	signs.append(bounds.grow(3))
	draw_set_transform(Vector2.ZERO)


func _gate(at: Vector2) -> void:
	var half := Objective.GATE_WIDTH * 0.5
	var rise := Objective.GATE_HEIGHT
	draw_set_transform(at.round(), 0, Vector2(1, series.job.up))
	box(-half, -rise, half * 2, rise, Color(LIME, 0.16))
	for side: int in [-1, 1]:
		var post := side * (half + 3)
		box(post - 6, -rise - 4, 12, rise + 5, INK)
		box(post - 3, -rise, 6, rise, LIME)
		for i: int in 4:
			box(post - 4, -14 - i * 16, 8, 6, Color("68953b"))
		for i: int in 3:
			box(side * (half - 8 - i * 4) - 2, -44 + i * 4, 5, 5, PAPER)
			box(side * (half - 8 - i * 4) - 2, -28 - i * 4, 5, 5, PAPER)
	box(-half - 5, -rise - 3, half * 2 + 10, 7, LIME)
	var scan := 8.0 if still else fmod(time * 65, rise - 8)
	box(-half, -scan - 4, half * 2, 3, Color(LIME, 0.74))
	draw_set_transform(Vector2.ZERO)


func _desk_zone(at: Vector2) -> void:
	var job := series.job
	var half := job.half_width
	var tint: Color = PAINT[job.owner] if job.owner >= 0 else LIME
	var split := job.owner == Objective.CONTESTED
	draw_set_transform(at.round(), 0, Vector2(1, job.up))
	for i: int in 4:
		box(-half, -56 + i * 14, half * 2, 14, Color(tint, 0.06 + 0.04 * i))
	for side: int in [-1, 1]:
		var lamp := side * half
		box(lamp - 5, -53, 10, 55, INK)
		box(lamp - 2, -51, 4, 50, LIME)
		box(lamp - 7, -54, 14, 10, INK)
		box(lamp - 4, -51, 8, 5, PAPER)
		halo(Vector2(lamp, -48), 26, Color(LIME, 0.5))
	box(-half, -6, half * 2, 9, INK)
	box(-half, -4, half * 2 * job.remaining / Objective.CHANGE, 5, LIME)
	if split:
		for i: int in range(-int(half), int(half), 16):
			box(i, -4, 7, 5, ROSE)
	draw_set_transform(Vector2.ZERO)


func _ammo_crate(crate: Arena.Cache, at: Vector2) -> Rect2:
	var charge := 1.0 - crate.cooldown / series.rules.cache_delay
	var live := crate.cooldown <= 0
	var amount := mini(series.rules.cache_amount, series.rules.ammo)
	var span := cell_span(amount)
	var w := maxi(46, span + 14)
	draw_set_transform(at.round(), 0, Vector2(1, arena.down))
	box(-w * 0.5, -24, w, 25, INK)
	box(-w * 0.5 + 4, -20, w - 8, 18, Color("19465e"))
	var lift := roundf(11 * charge)
	box(-span * 0.5 - 3, -22 - lift, span + 6, 20, INK)
	cells(Vector2(-span * 0.5, -11 - lift), amount, amount if live else 0, CRATE)
	box(-w * 0.5 - 3, -12, w + 6, 14, INK)
	box(-w * 0.5, -9, w, 5, Color("254461"))
	box(-w * 0.5, -9, w * charge, 5, CRATE)
	if live:
		halo(Vector2(0, -18), 44, Color(CRATE, 0.28))
		box(-13, 0, 26, 21, INK)
		box(-8, 8, 16, 5, CRATE)
		box(-2, 3, 5, 15, CRATE)
	draw_set_transform(Vector2.ZERO)
	var corner := at - Vector2(w * 0.5 + 3, 33 if arena.down > 0 else 21)
	return arena.view * Rect2(corner, Vector2(w + 6, 54))


func _flip_clock() -> void:
	# The case is a cutaway: fall up, plant both boots and hang there.
	box(-22, -11, 44, 39, INK)
	box(-21, -11, 42, 4, VIOLET)
	var step := 0 if still else int(time * 60) % 72
	var drop := roundi(7 * sin(PI * (step - 42) / 30.0)) if step >= 42 else 0
	for side: int in [-1, 1]:
		box(-4 + side * 7, -7 + drop, 8, 4, PAPER)
		box(-3 + side * 5, -4 + drop, 6, 6, PAPER)
		box(-3 + side * 12, 7 + drop, 6, 5, PAPER)
		if step < 8 and not still:
			box(-2 + side * 16, -5, 4, 3, VIOLET)
			box(-1 + side * 18, -2, 3, 3, VIOLET)
	box(-6, 1 + drop, 12, 7, PAPER)
	box(-13, 5 + drop, 26, 4, PAPER)
	box(-5, 12 + drop, 10, 9, PAPER)
	box(-6, 14 + drop, 12, 5, PAPER)
	box(-7, 19 + drop, 14, 3, VIOLET)


func _kiosk(pad: Arena.Pickup, at: Vector2) -> Rect2:
	var family := Powers.family(pad.power)
	var color := VIOLET if pad.world else GOLD
	var live := pad.cooldown <= 0.0
	var charge := 1.0 - pad.cooldown / pad.charge_time
	# Keep the dial legible on the overview. Its ticket, like pilot tags, is screen-sized.
	var zoom := arena.view.x.x
	var scale_up := maxf(1.0, 0.8 / zoom)
	var center := (at - Vector2(0, 29 * scale_up)).round()
	draw_set_transform(center, 0, Vector2.ONE * scale_up)
	if live:
		halo(Vector2.ZERO, 66, Color(color, 0.6))
		for side: int in [-1, 1]:
			for i: int in 3:
				var tip := side * (39 - 3 * i)
				box(tip - 2, -8 + 3 * i, 4, 4, PAPER)
				box(tip - 2, 4 - 3 * i, 4, 4, PAPER)
	box(-19, 21, 38, 8, INK)
	box(-17, 24, 34, 3, color.darkened(0.62))
	PunchClock.paint(self, Vector2.ZERO, color if live else color.darkened(0.14), charge, 0.0 if still else time)
	if pad.world == World.FLIP:
		_flip_clock()
	elif pad.world:
		world_glyph(Vector2.ZERO, pad.world)
	elif pad.power:
		emblem(family, center, FAMILY_INK[family], scale_up)
	else:
		shield_badge(Vector2.ZERO, GOLD)
	# The ticket is printed where the gong stands, so a copy past the edge takes it along.
	var along := arena.view.basis_xform(at - arena.nearest(pad.pos)).round()
	draw_set_transform_matrix(_screen * Transform2D(0, along))
	var bounds := _ticket(pad, color, charge)
	draw_set_transform(Vector2.ZERO)
	return Rect2(bounds.position + along, bounds.size).expand(arena.view * center - Vector2(0, 25))


# What the gong holds, printed on the stub below it.
func _ticket(pad: Arena.Pickup, color: Color, charge: float) -> Rect2:
	var base := arena.on_screen(pad.pos).round()
	var half := 42 if pad.power and pad.shield else 30
	var height := 26 if pad.power or pad.world else 8
	var bounds := Rect2(base - Vector2(half, 0), Vector2(half * 2, height))
	draw_rect(bounds, INK)
	if pad.world:
		# Punch the whole shift onto the ticket, in scoreboard order.
		var lineup := [0, 2, 1, 3] if series.pairs else series.players
		var x := base.x - (lineup.size() - 1) * 6
		for id: int in lineup:
			var ink: Color = PAINT[id]
			box(x - 2, base.y + 3, 4, 7, ink)
			box(x - 3, base.y + 4, 6, 5, ink)
			box(x - 3, base.y + 11, 6, 2, ink)
			box(x - 5, base.y + 13, 10, 5, ink)
			x += 12
	elif pad.power:
		# Pattern and effect share a cartridge. The shield is packed alongside it.
		var row := base + Vector2(-15 if pad.shield else 0, 11)
		var brass := Color("71432e")
		box(row.x - 25, row.y - 10, 46, 19, brass)
		box(row.x + 21, row.y - 7, 3, 13, brass)
		box(row.x + 24, row.y - 4, 2, 7, brass)
		pattern_mark(row - Vector2(12, 0), Powers.pattern(pad.power), GOLD)
		effect_mark(row + Vector2(13, 0), Powers.effect(pad.power))
		if pad.shield:
			cross_at(base + Vector2(17, 11), 4, PAPER)
			shield_badge(base + Vector2(31, 11), GOLD)
	box(base.x - half + 2, base.y + height - 5, half * 2 - 4, 3, color.darkened(0.68))
	box(base.x - half + 2, base.y + height - 5, (half * 2 - 4) * charge, 3, PAPER)
	return bounds


func _last_cast(strike: Strike, at: Vector2) -> void:
	# The cuff kicks back; the two tongues stay rooted at the actual muzzle.
	var kick := roundf(strike.age * 84)
	var tint := strike.color
	var down := -1 if cos(strike.angle) < 0 else 1
	draw_set_transform(at, strike.angle, Vector2(1, down))
	box(-13 - kick, -7, 26, 13, INK)
	box(-12 - kick, 3, 13, 12, INK)
	box(-9 - kick, 3, 7, 9, tint)
	box(-10 - kick, -5, 20, 7, tint)
	box(-7 - kick, -5, 12, 2, PAPER)
	box(4 - kick, -5, 3, 8, INK)
	box(9 - kick, -4, 3, 7, PAPER)
	for side: int in [-1, 1]:
		var y := side * (4 + floorf(kick * 0.5))
		var x := Cast.MUZZLE - kick
		box(x - 3, y - 5, 14, 10, INK)
		box(x, y - 3, 8, 6, tint)
		box(x + 4, y + side * 5 - 3, 6, 6, tint)
		box(x, y - 2, 6, 4, PAPER)
		box(x + 3, y + side * 3 - 2, 4, 4, PAPER)
	draw_set_transform(Vector2.ZERO)


func _strike(strike: Strike, at: Vector2) -> void:
	var t := strike.age / Strike.DURATION
	var color := strike.color
	draw_set_transform(at, strike.angle)
	match strike.kind:
		&"cast":
			# A split flash at the release point, not a second moving round.
			var gap := roundf(t * 40)
			for side: int in [-1, 1]:
				var y := side * (14 + gap)
				var x := 17 + gap
				var length := 37 - gap * 1.5
				box(x - 3, y - 7, length + 6, 14, INK)
				box(x, y - 4, length, 8, color)
				box(x + 6, y - 3, length - 6, 6, PAPER if t < 0.3 else color)
				box(x + 4, y + side * 8 - 3, 10, 6, color)
			if t < 0.25:
				box(24, -16, 11, 32, PAPER)
		&"perfect", &"absorb":
			var perfect := strike.kind == &"perfect"
			var r := 32 + t * 28
			var alpha := minf(1, (1 - t) * 2)
			if perfect:
				var stamp := PackedVector2Array([
					Vector2(-r, 0), Vector2(0, -r), Vector2(r, 0), Vector2(0, r), Vector2(-r, 0),
				])
				draw_polyline(stamp, Color(INK, alpha), 14)
				draw_polyline(stamp, Color(GOLD, alpha), 9)
				draw_polyline(stamp, Color(PAPER, alpha), 3)
				kite(Vector2.ZERO, 21 * (1 - t), Color(INK, alpha))
				kite(Vector2.ZERO, 16 * (1 - t), Color(color, alpha))
				kite(Vector2.ZERO, 9 * (1 - t), Color(PAPER, alpha))
			else:
				ring(Vector2.ZERO, r, Color(INK, alpha), 9)
				ring(Vector2.ZERO, r, Color(PAPER, alpha), 5)
			for side: int in [-1, 1]:
				var tip := Vector2(0, side * (r + 6))
				kite(tip, 12, Color(INK, alpha))
				kite(tip, 9, Color(GOLD if perfect else PAPER, alpha))
				kite(tip, 4, Color(PAPER if perfect else color, alpha))
		&"hit":
			# The gold shell splits across the hit, leaving the protected pilot inside.
			var fade := minf(1, (1 - t) * 2)
			for side: int in [-1, 1]:
				var center := Vector2(t * 22, side * t * 30)
				var angle := side * (PI * 0.5 - t * 0.7)
				var arc := 1.55 - t
				draw_arc(center, 28, angle - arc, angle + arc, 9, Color(INK, fade), 12)
				draw_arc(center, 28, angle - arc, angle + arc, 9, Color(GOLD, fade), 7)
				draw_arc(center, 28, angle - arc, angle, 5, Color(PAPER, fade), 4)
			box(-48, -4, 28, 8, Color(color, fade))
		&"ko":
			halo(Vector2.ZERO, 118, Color(ROSE, (1 - t) * 0.7))
			var reach := roundf(t * 66)
			for side: int in [-1, 1]:
				var y := side * (17 + reach * 0.48)
				var w := 40 - reach * 0.56
				var x := reach + (16 if side < 0 else 0)
				box(x - 3, y - 6, w + 6, 12, INK)
				box(x, y - 4, w, 8, color)
				box(x + w * 0.45, y - 2, w * 0.55, 4, PAPER)
	draw_set_transform(Vector2.ZERO)


func _round_size(p: Cast.Pulse) -> float:
	return (1.24 if p.heavy else 1.0) * maxf(1.0, 0.72 / arena.view.x.x)


func _late_fee_clock(zone: Vector2, radius: float, color: Color, age: float) -> void:
	var unit := maxf(1.0, 0.75 / arena.view.x.x)
	if not _shown.grow(radius + 5 * unit).has_point(zone):
		return
	# Keep the dial broken and hollow until the actual burst fills the zone.
	var hours := age / 0.76 * 12
	var place := Transform2D(0, zone)
	draw_mesh(_dial(radius, unit, -1), null, place, INK)
	draw_mesh(_dial(radius, unit, clampi(int(hours), 0, 12)), null, place, color)
	var hand := Vector2.UP.rotated(hours * TAU / 12)
	var tip := zone + hand * radius
	var stem := tip - hand * 14 * unit
	draw_line(stem, tip, INK, 10 * unit)
	draw_line(stem, tip, PAPER, 5 * unit)


# Twelve arcs in one piece: thick for the hours gone and thin for the rest, or for -1 the dark ring
# behind them. An arc drawn on its own is a draw call on its own, and a volley makes hundreds.
func _dial(radius: float, unit: float, gone: int) -> ArrayMesh:
	var key := Vector3(radius, unit, gone)
	if key not in _dials:
		var corners := PackedVector2Array()
		for i: int in 36:
			var hour := floori(i / 3.0)
			var half := unit * (4.0 if gone < 0 else 2.5 if hour < gone else 1.0)
			var from := (hour - 3) * TAU / 12 + 0.055 + (i % 3) * (TAU / 12 - 0.11) / 3
			var one := Vector2.from_angle(from)
			var two := Vector2.from_angle(from + (TAU / 12 - 0.11) / 3)
			for corner: Vector2 in [one * (radius - half), one * (radius + half), two * (radius + half),
					one * (radius - half), two * (radius + half), two * (radius - half)]:
				corners.append(corner)
		var parts := []
		parts.resize(Mesh.ARRAY_MAX)
		parts[Mesh.ARRAY_VERTEX] = corners
		_dials[key] = ArrayMesh.new()
		_dials[key].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return _dials[key]


func _forecast(p: Cast.Pulse) -> Vector2:
	if p.age < 0 or p.burst:
		return Vector2.INF
	var target: Vector2
	if p.family == Family.LAG:
		target = p.zone
	elif p.family == Family.SKIP:
		var step := floorf(p.age / Cast.Pulse.BLINK_TIME) + 1
		if step * Cast.Pulse.BLINK_TIME >= Cast.DURATION[Family.SKIP]:
			return Vector2.INF
		target = p.blink_point(step)
	else:
		return Vector2.INF
	var travel := arena.delta(p.pos, arena.wrap_point(target))
	if travel and arena.shot_cover(p.pos, travel, Cast.Pulse.CORE, false, true).fraction <= 1:
		return Vector2.INF
	return travel


func _wake(p: Cast.Pulse, at: Vector2, forecast: Vector2) -> void:
	var color: Color = PAINT[p.caster.id]
	var accent: Color = FAMILY_INK[p.family]
	if p.age < 0:
		kite(at, 4, Color(color, 0.72))
		return
	if p.family == Family.LAG and not p.burst:
		if forecast.is_finite():
			var zone := at + forecast
			_late_fee_clock(zone, 84 if p.heavy else 71, color, p.age)
			cross_at(zone, 8, color)
			draw_dashed_line(at, zone, Color(color, 0.5), 1.0, 6)
		emblem(p.family, at, color)
		return
	var size := _round_size(p)
	if p.family == Family.SKIP:
		if forecast.is_finite():
			var ghost := at + forecast
			for side: float in [0.0, PI]:
				draw_arc(ghost, 10 * size, side - 0.85, side + 0.85, 6, Color(color, 0.7), 2 * size)
	elif not p.burst:
		# The orbit's launch direction isn't the direction of its current sweep.
		var sweep := arena.delta(p.last, p.pos)
		draw_set_transform(at, sweep.angle() if sweep else p.velocity.angle(), Vector2.ONE * size)
		box(-34, -5, 32, 10, INK)
		box(-24, -8, 21, 16, INK)
		box(-31, -3, 28, 6, color)
		box(-21, -6, 18, 12, color)
		box(-41, -2, 6, 4, color)
		box(-16, -2, 14, 4, PAPER)
		draw_set_transform(Vector2.ZERO)
	if p.burst or p.family == Family.HYPE:
		draw_circle(at, p.radius, Color(color, 0.12))
		ring(at, p.radius, Color(color, 0.9), 3)
		ring(at, p.radius * 0.79, Color(accent, 0.54))
	halo(at, 43, Color(color, 0.45))


func _pulse(p: Cast.Pulse, at: Vector2) -> void:
	var size := _round_size(p)
	var color: Color = PAINT[p.caster.id]
	var blast := p as Blast
	if blast:
		_dynamite(at, blast.way, color, blast.age / Blast.FUSE)
		return
	var accent: Color = FAMILY_INK[p.family]
	var twist := time * 14 if p.family in [Family.SPIN, Family.ORBIT, Family.COMET] else 0.0
	if p.family == Family.SKIP:
		twist = p.velocity.angle()
		accent = PAPER
	draw_circle(at, 14 * size, INK)
	draw_circle(at, 11 * size, color)
	if not p.power:
		kite(at, 9 * size, PAPER)
		return
	draw_circle(at, 8 * size, INK)
	emblem(p.family, at, accent, size, twist)


func _shield_opacity(body: Fighter) -> float:
	# Don't merge overlapping pilots into one bubble or one white silhouette.
	var opacity := 1.0
	for other: Fighter in series.fighters:
		if other != body and other.hp:
			var gap := arena.delta(body.center(), other.center()).length()
			opacity = minf(opacity, (gap - 32) / 22)
	return opacity


func _shield(body: Fighter, at: Vector2) -> void:
	var opacity := _shield_opacity(body)
	if opacity <= 0:
		return
	draw_circle(at, 28, Color(GOLD, opacity * 0.12))
	ring(at, 28, Color(INK, opacity), 5)
	ring(at, 28, Color(GOLD, opacity), 3)
	for i: int in 2:
		var angle := time * 2.5 + PI * i
		draw_arc(at, 28, angle, angle + 0.6, 5, Color(PAPER, opacity), 4)


func _dash_guard(body: Fighter, at: Vector2, tint: Color) -> void:
	var remaining := body.dash / Fighter.DASH_WINDOW
	var forward := body.velocity.normalized() if body.velocity else Vector2(body.facing, 0)
	var wing := forward.orthogonal()
	var reach := 14 + 44 * remaining
	for side: int in [-1, 1]:
		var start := at - forward * 9 + wing * side * 13
		draw_line(start, start - forward * reach, Color(tint, 0.58), 4)
		draw_line(start, start - forward * reach * 0.65, tint, 2)
	# Shots remain guardable in blackout. Only the grid surge bypasses the dash.
	var span := 0.13 + remaining * 1.28
	var radius := 34 if body.shielded or body.entry > 0 else 28
	var heading := forward.angle()
	for angle: float in [heading, heading + PI]:
		draw_arc(at, radius, angle - span, angle + span, 5, INK, 8)
		draw_arc(at, radius, angle - span, angle + span, 5, tint, 6)
		draw_arc(at, radius + 1, angle - span, angle + span, 5, PAPER, 2)


func _fighter(body: Fighter, at: Vector2, continuation := false) -> void:
	var tint: Color = PAINT[body.id]
	var pose := Pose.IDLE
	var family := Powers.family(body.power)
	var flash := body.protection == Fighter.SHIELD_FLASH and _shield_opacity(body) > 0
	halo(at, 46, Color(tint, 0.30))
	if body.ground:
		box(at.x - 15, at.y + 16 * body.down - 2, 30, 4, Color(INK, 0.76))
	if body.shielded:
		_shield(body, at)
	if body.entry > 0:
		draw_arc(at, 26, -PI * 0.5, TAU * body.entry / Fighter.ENTRY_TIME - PI * 0.5, 24, PAPER, 3)
	if body.dash > 0:
		pose = Pose.RUSH
		_dash_guard(body, at, tint)
	elif body.cooldown > Powers.interval(body.power) - 0.105:
		pose = Pose.CAST if body.ground else Pose.AIR_CAST
	elif body.gripping:
		pose = Pose.CLING
	elif not body.ground:
		pose = Pose.LEAP
	elif body.coast > 0 and body.velocity.x:
		pose = Pose.SLIDE
	elif absf(body.velocity.x) > 70:
		pose = Pose.STRIDE if int(time * 14) % 2 == 0 else Pose.PASS
	var gold := body.perfect_flash > 0
	var remaining := body.perfect_flash if gold else body.absorbed
	if remaining > 0:
		var size := 44.0 - remaining * 72.0
		var flash_color := Color(GOLD if gold else PAPER, minf(1.0, remaining * 7))
		ring(at, size, flash_color, 4 if gold else 2)
		if gold:
			for side: int in [-1, 1]:
				var mark := at + Vector2(side * size, 0)
				kite(mark, 8, INK)
				kite(mark, 6, flash_color)
				kite(mark, 3, PAPER)
		if not body.precise:
			cross_at(at + Vector2(21, -19), 7, PAPER)
	if body.frost > 0 or body.haste > 0:
		var color := Color("93d9ff") if body.frost > 0 else GOLD
		box(at.x - 10, at.y + 11, 21, 2, color)
		for i: int in 3:
			var px := at.x - body.facing * (8 + i * 4)
			box(px - 3, at.y + 3 - 6 * i, 6, 2, color)
	var facing := body.facing
	if pose == Pose.CLING and body.wall:
		facing = -body.wall
	elif pose == Pose.SLIDE:
		facing = signf(body.velocity.x)
	var direction := Vector2(1, body.down)
	worker(at + Vector2(0, 16 * body.down), body.id, family, facing * body.down, pose,
		int(2 * body.down), flash, body.aim * direction, body, time, continuation, series.shot_ready(body))
	if pose == Pose.CLING:
		var palm := at + Vector2(facing * 13, -14 * body.down)
		box(palm.x - 2, palm.y - 2, 4, 4, GOLD if body.grip_time <= Fighter.HANG_TIME else PAPER)
	elif pose == Pose.SLIDE:
		var heel := at + Vector2(-body.facing * 8, 14 * body.down)
		draw_line(heel, heel - Vector2(40 * body.coast / Fighter.COAST_TIME * body.facing, 0), tint, 3)
	if body.protection > 0:
		var fade := body.protection / Fighter.SHIELD_FLASH
		ring(at, 21, Color(PAPER, fade))


func _shoulder_room(actor: Fighter) -> Vector2:
	# Compare solid bodies, not dim copies across a wrap. The earlier
	# seat draws behind, so it peeks over the nearer seat's shoulder.
	var shift := Vector2.ZERO
	for other: Fighter in series.fighters:
		if other == actor or not other.hp:
			continue
		var gap := actor.center() - other.center()
		if absf(gap.y) < 18 and absf(gap.x) < 24:
			var weight := (1 - absf(gap.x) / 24) * (1 - absf(gap.y) / 18)
			var height := -4 if actor.id < other.id else 5
			shift += Vector2(clampf(gap.x * 3, -6, 6), height) * weight
	return shift.clamp(Vector2(-6, -4), Vector2(6, 5))


func _sight(body: Fighter) -> Vector2:
	if series.phase not in [Series.Phase.READY, Series.Phase.PLAY] or series.carrying(body):
		return Vector2.INF
	var cpu := series.controls.seats[body.id].source == Controls.CPU
	if cpu and (not body.ammo or body.cooldown > 0):
		return Vector2.INF
	return arena.wrap_point(body.center() + body.aim * (44 if cpu else 68)).round()


func _reticle(body: Fighter) -> void:
	var point := _sight(body)
	if not point.is_finite():
		return
	var color: Color = PAINT[body.id]
	for image: Vector2 in _images(point, 13 / arena.view.x.x):
		var at := (arena.view * image).round()
		if series.controls.seats[body.id].source == Controls.CPU:
			var back := at - body.aim * 5
			var wing := body.aim.orthogonal() * 8
			var tip := at + body.aim * 5
			var notch := PackedVector2Array([back + wing, tip, back - wing])
			draw_line(at - body.aim * 12, at, INK, 7)
			draw_polyline(notch, INK, 8)
			draw_line(at - body.aim * 10, tip, color, 3)
			draw_polyline(notch, color, 4)
			continue
		for axis: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var start := at + axis * 6
			draw_line(start, start + axis * 6, INK, 7)
			draw_line(start, start + axis * 5, color, 3)
		if not body.ammo:
			continue
		if body.refill_flash > 0:
			kite(at, 11, INK)
			kite(at, 9, GOLD)
		kite(at, 7, INK)
		kite(at, 5, color)
		kite(at, 3, PAPER if series.shot_ready(body) else INK)


func _tag_spot(tag: Tag, index: int, used: Array[Rect2]) -> Vector2:
	var point := tag.anchor
	# Only return from a side slot when there's room to stay overhead.
	var previous := _tag_slots[tag.actor.id]
	var preferred := [0, previous] if previous > 0 else []
	var fallback := Vector2.ZERO
	for attempt: int in preferred.size() + TAG_SLOTS.size() + 32:
		var retry := attempt < preferred.size()
		var i: int = preferred[attempt] if retry else attempt - preferred.size()
		var offset: Vector2
		if i < TAG_SLOTS.size():
			offset = TAG_SLOTS[i]
		else:
			if fallback != Vector2.ZERO:
				return fallback
			# A cluster pinned in a corner can exhaust all the adjacent slots.
			var step := i - TAG_SLOTS.size()
			offset = Vector2((2 + (step >> 1)) * (40 if step % 2 == 0 else -40), -39)
		var limit := Vector2(Arena.SCREEN.x - (tag.size.x - 15) - 3, Arena.SCREEN.y - 20)
		var label := (point + offset).clamp(Vector2(18, 105), limit)
		var space := Rect2(label - Vector2(15, 15), tag.size)
		var clearance := space.grow(8) if retry and i == 0 else space
		var midpoint := point.lerp(label, 0.6)
		var free := true
		var clear := true
		for j: int in used.size():
			if used[j].intersects(space if j == index else clearance):
				free = false
				break
			if j != index and used[j].has_point(midpoint):
				clear = false
		if free:
			if clear or i >= TAG_SLOTS.size():
				_tag_slots[tag.actor.id] = i if i < TAG_SLOTS.size() else 0
				return label
			if not retry and fallback == Vector2.ZERO:
				fallback = label
				_tag_slots[tag.actor.id] = i
	return fallback


func _roof_pair(tag: Tag, tags: Array[Tag], used: Array[Rect2]) -> void:
	if not tag.actor.ground:
		return
	for other: Tag in tags:
		if other == tag or not other.actor.ground or other.actor.pos.y != tag.actor.pos.y:
			continue
		var left := tag if arena.nearest(tag.actor.pos).x <= arena.nearest(other.actor.pos).x else other
		var right := other if left == tag else tag
		var gap := right.anchor.x - left.anchor.x
		if gap >= left.size.x or other.label:
			continue
		for third: Tag in tags:
			if third != left and third != right and third.anchor.y == tag.anchor.y and third.anchor.x > left.anchor.x - 48 and third.anchor.x < right.anchor.x + 48:
				return
		for space: int in [0, 40]:
			var separation := left.size.x + space
			var x := floorf((left.anchor.x + right.anchor.x - separation) * 0.5)
			x = clampf(x, 18, Arena.WIDTH - separation - right.size.x + 12)
			var point := Vector2(x, tag.anchor.y - 39)
			var a := Rect2(point - Vector2(15, 15), left.size)
			var b := Rect2(a.position + Vector2(separation, 0), right.size)
			var free := true
			for obstacle: Rect2 in used:
				if a.intersects(obstacle) or b.intersects(obstacle):
					free = false
					break
			if not free:
				continue
			left.label = point
			right.label = point + Vector2(separation, 0)
			_tag_slots[left.actor.id] = 2 if gap < 24 else 0
			_tag_slots[right.actor.id] = 1 if gap < 24 else 0
			used.append(a)
			used.append(b)
			return
		return


func _tethers(signs: Array[Rect2]) -> Array[Tag]:
	# Labels stay pixel-aligned and full-sized throughout a zoom.
	draw_set_transform_matrix(_screen)
	var tags: Array[Tag] = []
	var used: Array[Rect2] = []
	for body: Fighter in series.fighters:
		if body.hp > 0:
			var anchor := (arena.view * arena.nearest(body.center()).round()).round()
			var tag := Tag.new(body, anchor)
			if series.carrying(body):
				tag.size.x += 22
			tags.append(tag)
			used.append(Rect2(anchor - Vector2(23, 21), Vector2(46, 42)))
	# Keep primary footprints in tag order for _tag_spot. Reserve space for
	# wrapped fragments too, but never give them a second identity.
	for tag: Tag in tags:
		for point: Vector2 in _images(tag.actor.center(), 42).slice(1):
			var anchor := (arena.view * point.round()).round()
			used.append(Rect2(anchor - Vector2(23, 21), Vector2(46, 42)))
	for body: Fighter in series.fighters:
		var sight := _sight(body)
		if body.hp and sight.is_finite():
			for point: Vector2 in _images(sight, 13 / arena.view.x.x):
				used.append(Rect2(arena.view * point - Vector2(13, 13), Vector2(26, 26)))
	used.append_array(signs)
	for i: int in tags.size():
		var tag := tags[i]
		if arena.down < 0 and not tag.label:
			_roof_pair(tag, tags, used)
		if not tag.label:
			tag.label = _tag_spot(tag, i, used)
			used.append(Rect2(tag.label - Vector2(15, 15), tag.size))
		if tag.label != tag.anchor - Vector2(0, 39):
			draw_line(tag.label, tag.anchor, INK, 4)
			draw_line(tag.label, tag.anchor, PAINT[tag.actor.id], 2)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	return tags


func _tags(tags: Array[Tag], crossed := false) -> void:
	for tag: Tag in tags:
		if tag.crossed != crossed:
			continue
		var actor := tag.actor
		var color: Color = PAINT[actor.id]
		var label := tag.label
		if actor.shielded:
			plate(label.x + 6, label.y - 12, 26, 24, INK, 4)
			shield_badge(label + Vector2(21, -1), GOLD)
		if series.carrying(actor):
			var check := label + Vector2(43 if actor.shielded else 24, 0)
			envelope(check)
			halo(check, 28, Color(LIME, 0.26))
		if actor.id % 2 == 0:
			plate(label.x - 12, label.y - 11, 24, 22, INK, 5)
			plate(label.x - 10, label.y - 9, 20, 18, color, 4)
		else:
			draw_circle(label, 13, INK)
			draw_circle(label, 11, color)
		text(str(actor.id + 1), label.x, label.y - 7, 2, INK, MID)
		box(label.x - 10, label.y + 11, 20, 3, INK)
		box(label.x - 10, label.y + 11, 20 * (1 - actor.recharge / Fighter.DASH_COOLDOWN), 2,
			PAPER if actor.recharge == 0 else color)
