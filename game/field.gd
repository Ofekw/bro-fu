extends "res://game/crew.gd"

const Arena = preload("res://game/arena.gd")
const Cast = preload("res://game/cast.gd")
const City = preload("res://game/city.gd")
const Controls = preload("res://game/controls.gd")
const Debris = preload("res://game/debris.gd")
const Fighter = preload("res://game/fighter.gd")
const Objective = preload("res://game/objective.gd")
const PunchClock = preload("res://game/punch_clock.gd")
const Rock = preload("res://game/rock.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const STRIP := [Color("ff6893"), Color("ff915a"), Color("4ae6cb")]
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


var city := City.new()
var rock := Rock.new()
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


func _ready() -> void:
	city.show_behind_parent = true
	add_child(city)
	add_child(rock)
	for tint: Color in PAINT:
		_impacts[tint] = _stitch(IMPACT, tint, INK)
	_impacts[MUTED] = _stitch(IMPACT, MUTED, INK)


func show_match(game: Series) -> void:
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
	rock.tick(arena)
	if series:
		series.event.connect(_event)


func _project() -> void:
	transform = arena.view if arena else Transform2D.IDENTITY
	city.transform = transform.affine_inverse()


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	match kind:
		&"map":
			arena = series.arena
			_project()
			city.reset(value, series.arena.route)
			debris.reset(value)
			rock.tick(arena)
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
		&"jump", &"flip", &"land", &"kick":
			debris.sparks(at, PAINT[actor], 5, 125)
		&"launch":
			var lane := int(at.x > arena.width * 0.5)
			_pod_kick[lane] = 0.22
			debris.sparks(arena.face(arena.pods[lane]), GOLD, 21, 223)
		&"warp":
			_door_flash = 0.24
			for door: Vector2 in arena.doors:
				debris.sparks(arena.face(door) - Vector2(0, 22 * arena.down), VIOLET, 18, 241)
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
			debris.rubble(at, value, rock.color_at(at), arena.down)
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
			if value:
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
	_door_flash = maxf(0.0, _door_flash - dt)
	for i: int in _pod_kick.size():
		_pod_kick[i] = maxf(0.0, _pod_kick[i] - dt)
	var focus := Vector2.ZERO
	if series and series.phase == Series.Phase.PLAY:
		var living := 0
		for body: Fighter in series.fighters:
			if body.hp:
				focus += arena.view * body.center()
				living += 1
		if living:
			focus = (focus / living / Vector2(640, 360) - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
	city.tick(dt, focus, still)
	rock.tick(arena)
	if series:
		debris.advance(dt, series.arena, series.phase == Series.Phase.RESULT)
	queue_redraw()


func _clear_contacts() -> void:
	for strike: Strike in _strikes:
		if strike.kind == &"ko":
			strike.first_draw = false
	queue_redraw()


func _draw() -> void:
	if not series:
		return
	_rails()
	for panel: Arena.Platform in series.arena.platforms:
		_platform(panel)
	_grid()
	for strike: Strike in _strikes:
		if not strike.launch:
			for at: Vector2 in _images(strike.origin, 108):
				_strike(strike, at.round())
	var helmets := debris.paint(self)
	for strike: Strike in _strikes:
		if strike.launch:
			for at: Vector2 in _images(strike.origin, 36):
				_last_cast(strike, at.round())
	var signs: Array[Rect2] = []
	var prize := arena.special()
	if prize:
		signs.append(_kiosk(prize))
	for pod: Vector2 in arena.pods:
		_launch_pod(pod)
	for door: Vector2 in arena.doors:
		_transfer_door(door)
	for trap: Vector2 in arena.spikes:
		_teeth(trap)
	for crate: Arena.Cache in arena.caches:
		signs.append(_ammo_crate(crate))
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
	draw_set_transform_matrix(city.transform)
	for body: Fighter in series.fighters:
		if body.hp and (series.controls.seats[body.id].source == Controls.CPU or not series.shot_ready(body)):
			_reticle(body)
	draw_set_transform(Vector2.ZERO)
	for shot: Cast.Pulse in series.pulses:
		if shot.hidden:
			continue
		var reach := 354.0 if shot.family == Family.LAG else 105.0
		var forecast := _forecast(shot)
		for at: Vector2 in _images(shot.pos, reach):
			_wake(shot, at.round(), forecast)
			if shot.live():
				var center := arena.view * at.round()
				var radius := 14 * _round_size(shot) * arena.view.x.x
				for tag: Tag in labels:
					if Rect2(tag.label - Vector2(15, 15), tag.size).grow(radius).has_point(center):
						tag.crossed = true
	# Trails and forecasts stay under badges. Only the live center passes in front.
	draw_set_transform_matrix(city.transform)
	_tags(labels, true)
	draw_set_transform(Vector2.ZERO)
	for shot: Cast.Pulse in series.pulses:
		if not shot.live():
			continue
		for at: Vector2 in _images(shot.pos, 28):
			_pulse(shot, at.round())
	# At a shared seam, the player on this side must read over the continuation.
	for body: Fighter in series.fighters:
		if body.hp > 0:
			var center := body.center() + Vector2(0, body.settle)
			for at: Vector2 in _images(center, 72):
				if at != center:
					_fighter(body, at.round(), true)
	for body: Fighter in series.fighters:
		if body.hp > 0:
			_fighter(body, (body.center() + Vector2(0, body.settle)).round())
	draw_set_transform_matrix(city.transform)
	for body: Fighter in series.fighters:
		if body.hp > 0 and series.controls.seats[body.id].source != Controls.CPU and series.shot_ready(body):
			_reticle(body)
	_tags(labels)
	_trim()


func _images(point: Vector2, reach: float) -> Array[Vector2]:
	var copies: Array[Vector2] = [point]
	if point.x < reach or point.x > arena.width - reach:
		copies.append(point + Vector2(arena.width if point.x < reach else -arena.width, 0))
	var row := copies.size()
	for i: int in row:
		if point.y < Arena.TOP + reach:
			copies.append(copies[i] + Vector2(0, arena.height))
		if point.y > arena.bottom - reach:
			copies.append(copies[i] - Vector2(0, arena.height))
	return copies


func _trim() -> void:
	# Mask the ghost images exactly at the two vertical seams.
	box(0, 0, 1280, Arena.TOP, Color("090b1d"))
	box(0, Arena.BOTTOM, 1280, 24, Color("090b1d"))
	for x: int in [350, 930]:
		for row: int in 3:
			box(x - 40, 703 + row * 4, 80, 2, Color("283350"))
		for i: int in [-1, 1]:
			for k: int in 4:
				box(x + i * (10 - k * 3) - 2, 702 + k * 3, 4, 3, MINT)


func _rails() -> void:
	for rail: Vector2 in series.arena.rails:
		draw_set_transform(Vector2(0, arena.face(rail).y), 0, Vector2(1, arena.down))
		var x := rail.x
		var y := -Arena.RAIL_HEIGHT
		box(x - 8, y, 16, Arena.RAIL_HEIGHT, INK)
		box(x - 5, y + 4, 10, Arena.RAIL_HEIGHT - 4, Color("344069"))
		box(x - 3, y + 4, 6, Arena.RAIL_HEIGHT - 4, Color("151c38"))
		for k: int in 4:
			box(x - 5, y + 11 + k * 18, 10, 7, Color("6783ae"))
			box(x - 5, y + 11 + k * 18, 10, 3, Color("b1dcf4"))
		box(x - 10, y, 20, 9, INK)
		box(x - 7, y + 2, 14, 4, GOLD)
		halo(Vector2(x, y), 25, Color("ffbe3460"))
	draw_set_transform(Vector2.ZERO)
	for x: int in [8, int(arena.width) - 8]:
		var dir := 1 if x == 8 else -1
		for y: float in [Arena.TOP + 83, Arena.TOP + arena.height * 0.5, arena.bottom - 75]:
			for k: int in 4:
				box(x + k * dir * 2 - 2, y + k * 3, 4, 4, Color("97e4faac"))
				box(x + k * dir * 2 - 2, y + 18 - k * 3, 4, 4, Color("97e4faac"))
	if not arena.lift:
		return
	var middle := roundi(arena.lift.home.y)
	for y: int in range(middle - 72, middle + 73, 12):
		box(arena.lift.pos.x - 16, y, 4, 6, Color("8fc7e257"))
		box(arena.lift.pos.x + 12, y, 4, 6, Color("8fc7e257"))


func _counterweight(p: Arena.Platform) -> void:
	var x := p.left()
	var y := p.pos.y
	var w := p.width
	var h := p.depth
	var paint: Color = STRIP[city.route]
	var steel := Color("25263e").lerp(paint, 0.17)
	box(x - 3, y - 3, w + 6, h + 6, INK)
	box(x, y, w, h, steel)
	box(x + 10, y + 8, w - 20, h - 16, Color("10152a"))
	var bays := maxi(1, roundi((w - 28) / 94))
	var span := (w - 28) / bays
	for i: int in bays:
		var left := x + 14 + i * span
		box(left, y + 13, span - 2, h - 26, steel)
		box(left + 4, y + 19, span - 10, h - 38, Color("181c34"))
		for j: int in 3:
			box(left + 7, y + 24 + j * 7, span - 16, 4, INK)
			box(left + 7, y + 24 + j * 7, span - 16, 2, steel.lightened(0.16))
		box(left + 6, y + h - 30, span - 14, 6, INK)
		box(left + 6, y + h - 30, minf(22, span - 14), 4, paint)
	for edge: float in [x, x + w - 10]:
		box(edge, y, 10, h, Color("344069"))
		for rung: int in range(12, int(h) - 12, 18):
			box(edge, y + rung, 10, 8, INK)
			box(edge, y + rung, 10, 4, Color("b1dcf4"))
		for end: float in [y + 4, y + h - 10]:
			box(edge, end, 10, 6, GOLD)
	box(x, y, w, 4, PAPER)
	box(x, y + h - 4, w, 4, VIOLET if arena.down < 0 else paint)


func _platform(p: Arena.Platform) -> void:
	var x := p.left()
	var y := roundf(p.pos.y)
	var w := p.width
	if not p.solid:
		for i: int in range(0, int(w), 14):
			box(x + i, y, 6, 2, Color("acdaff54"))
		return
	if p.is_block():
		_counterweight(p)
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
		if p != arena.lift:
			_express(p)
			return
		box(x - 4, y - 2, w + 8, 24, INK)
		box(x, y, w, 4, MINT)
		box(x + 6, y + 6, w - 12, 13, Color("174753"))
		var sign_y := 1 if p.pos.y > p.last_y else -1
		for k: int in [-1, 0, 1]:
			for j: int in 3:
				var a := p.pos.x + k * 23
				var b := y + 11 + (j - 1) * 3 * sign_y
				box(a - 8 + j * 3, b, 5, 3, MINT)
				box(a + 3 - j * 3, b, 5, 3, MINT)
		for tip: float in [x + 12, x + w - 12]:
			box(tip - 7, y + 6, 14, 18, INK)
			halo(Vector2(tip, y + 16), 29, Color("43fcec68"))
			box(tip - 3, y + 9, 6, 7, PAPER)
			box(tip - 4, y + 20, 8, 3, MINT)
		return
	var neon: Color = STRIP[city.route]
	var face := Color("343658").lerp(neon, 0.18)
	box(x - 3, y - 3, w + 6, 28, INK)
	box(x, y, w, 4, Color("d7e2f4"))
	box(x, y + 4, w, 3, face.lightened(0.26))
	match city.route:
		Arena.Route.STAIRS:
			# Uptown diner canopies, with a continuous pink tube behind the valance.
			box(x + 8, y + 9, w - 16, 12, Color("592548"))
			box(x + 10, y + 16, w - 20, 3, neon)
			for i: int in range(8, int(w) - 21, 26):
				box(x + i, y + 5, 22, 8, Color("8c4a6e"))
				box(x + i + 3, y + 12, 16, 3, Color("bd6c91"))
				box(x + i, y + 5, 5, 8, face)
		Arena.Route.CANYON:
			# The Cut's heat vents show between sections of bolted copper.
			box(x, y + 10, w, 11, Color("6c363c"))
			box(x, y + 13, w, 5, neon)
			for i: int in range(5, int(w) - 17, 17):
				box(x + i, y + 9, 12, 13, INK)
				box(x + i, y + 9, 8, 9, Color("894957"))
				box(x + i, y + 9, 8, 3, Color("da8569"))
		Arena.Route.SWITCHBACK:
			# Switchyard through-girders.
			box(x + 5, y + 19, w - 10, 3, Color("279c9f"))
			for i: int in range(10, int(w) - 30, 32):
				for step: int in 4:
					box(x + i + step * 3, y + 7 + step * 3, 7, 4, Color("417386"))
					box(x + i + 22 - step * 3, y + 7 + step * 3, 7, 4, Color("335068"))
				box(x + i + 10, y + 17, 8, 4, neon)
	if p.pos.y == arena.floor_y and arena.down > 0:
		box(x - 3, y + 20, w + 6, 27, INK)
		for i: int in range(6, int(w) - 22, 26):
			box(x + i, y + 23, 21, 24, Color("23203e"))
			box(x + i + 3, y + 26, 16, 20, Color("10122c"))
			box(x + i, y + 23, 10, 2, face)
	else:
		box(x + 18, y + 22, w - 36, 7, INK)
		box(x + 34, y + 22, w - 68, 3, neon.darkened(0.59))
		for i: int in [-1, 1]:
			box(p.pos.x + i * 48 - 8, y + 23, 16, 10, INK)
			box(p.pos.x + i * 48 - 5, y + 24, 10, 5, face)
	for tip: float in [x, x + w - 35]:
		box(tip, y, 35, 4, PAPER)
		box(tip, y + 5, 35, 17, INK)
		if city.route == Arena.Route.STAIRS:
			box(tip + 3, y + 6, 29, 4, neon)
			for i: int in 3:
				box(tip + 5 + i * 10, y + 13, 5, 6, Color("ffbc97"))
		elif city.route == Arena.Route.CANYON:
			box(tip + 3, y + 6, 29, 14, Color("874550"))
			for i: int in [8, 22]:
				box(tip + i, y + 9, 6, 7, INK)
				box(tip + i, y + 9, 6, 4, neon)
		else:
			for k: int in 3:
				for j: int in 4:
					box(tip + 3 + 9 * k + j * 2, y + 17 - j * 3, 5, 3, neon.darkened(0.25))
		halo(Vector2(tip + 16, y + 13), 36, Color(neon, 0.23))
	if arena.down < 0:
		box(x, y + Arena.UNDERSIDE - 2, w, 4, VIOLET)


func _express(p: Arena.Platform) -> void:
	var x := p.left()
	var y := p.pos.y
	var w := p.width
	var right := p.shift_x > 0
	plate(x - 4, y - 3, w + 8, 29, INK, 9)
	plate(x, y, w, 22, Color("185469"), 7)
	box(x + 6, y, w - 8, 4, MINT)
	box(x + 5, y + 18, w - 13, 3, MINT.darkened(0.25))
	for i: int in range(16, int(w) - 25, 17):
		box(x + i, y + 6, 14, 10, INK)
		box(x + i + 1, y + 7, 12, 4, Color("5197af"))
		box(x + i + 3, y + 7, 2, 5, PAPER)
	for end: int in [0, 1]:
		var light := PAPER if bool(end) == right else ROSE
		var tip := x + 6 if not end else x + w - 11
		box(tip, y + 9, 6, 7, light)
		halo(Vector2(tip, y + 12), 24, Color(light, 0.38))
	for wheel: float in [x + 22, x + w - 29]:
		box(wheel, y + 22, 16, 7, INK)
		box(wheel + 3, y + 24, 10, 3, MINT)


func _launch_pod(point: Vector2) -> void:
	var up := arena.down
	var heading := signf(arena.width * 0.5 - point.x)
	var force := _pod_kick[int(heading < 0)] / 0.22
	var height := roundf(10 * force)
	draw_set_transform(arena.face(point).round(), 0, Vector2(heading, up))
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
	for i: int in 2:
		var y := -6 - lift - i * 10 - height * 2
		for j: int in 4:
			box(-9 + j * 3, y - j * 2, 5, 4, PAPER if i else GOLD)
			box(10 - j * 3, y - j * 2, 5, 4, PAPER if i else GOLD)
	halo(Vector2(0, -6), 52, Color(GOLD, 0.29 + force * 0.4))
	draw_set_transform(Vector2.ZERO)


func _transfer_door(point: Vector2) -> void:
	var direction := signf(arena.width * 0.5 - point.x)
	var lit := _door_flash / 0.24
	draw_set_transform(arena.face(point).round(), 0, Vector2(direction, arena.down))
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
	box(point.x - 18, point.y + 2, 36, 20, INK)
	box(point.x - 3, point.y + 4, 6, 10, PAPER)
	for i: int in 4:
		box(point.x - 11 + i * 3, point.y + 10 + i * 2, 22 - i * 6, 3, VIOLET)


func _teeth(point: Vector2) -> void:
	var wait := arena.spikes_in
	var raised := wait <= 0
	var warning := wait <= Arena.SPIKE_WARNING
	var color := PAPER if raised else ROSE if warning else Color("94516c")
	draw_set_transform(arena.face(point).round(), 0, Vector2(1, arena.down))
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


func _grid() -> void:
	if series.edge <= 0:
		return
	var limit := minf(arena.width * 0.5, series.edge)
	var opacity := 0.12 + sin(series.elapsed * 10.3) * 0.035
	box(0, Arena.TOP, limit, arena.height, Color(1, 0.12, 0.24, opacity))
	box(arena.width - limit, Arena.TOP, limit, arena.height, Color(1, 0.12, 0.24, opacity))
	for x: float in [limit, arena.width - limit]:
		for y: int in range(90, int(arena.bottom), 24):
			box(x - 2, y, 4, 16, ROSE)


func _objective(signs: Array[Rect2]) -> void:
	var job := series.job
	if job.mode == Series.Mode.PAY:
		if not job.carrier:
			for point: Vector2 in _images(job.cash, 60):
				halo(point, 63, Color(LIME, 0.47))
				signs.append(arena.view * envelope(point, 2))
			_sign(signs, job.cash, 0)
		return
	var relay := job.mode == Series.Mode.RUN
	for point: Vector2 in _images(job.target, 105):
		if relay:
			_gate(point)
		else:
			_desk_zone(point)
	_sign(signs, job.target, (Objective.GATE_HEIGHT if relay else 69.0) * arena.down)
	if relay or job.remaining <= 1.5:
		for point: Vector2 in _images(job.preview, 58):
			for i: int in 3:
				box(point.x - 7 + i * 2, point.y - (15 - i * 3) * arena.down, 14 - i * 4, 3, MUTED)
		_sign(signs, job.preview, 39 * arena.down, true)


func _sign(signs: Array[Rect2], at: Vector2, rise: float, upcoming := false) -> void:
	# Keep one readable ticket per stop, even when the roof wraps or leaves the shot.
	var job := series.job
	var desk := job.mode == Series.Mode.DESK and not upcoming
	var pay := job.mode == Series.Mode.PAY
	var stop := arena.view * at
	var pair := series.players.size() == 4
	var size := Vector2((84 if pair else 62) if desk else 40, 26)
	var inset := size * 0.5 + Vector2(16, 16)
	var low := Vector2(0, Arena.TOP)
	var high := Vector2(Arena.WIDTH, Arena.BOTTOM)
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
	draw_set_transform_matrix(city.transform)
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
	draw_set_transform(at.round(), 0, Vector2(1, arena.down))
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
	draw_set_transform(at.round(), 0, Vector2(1, arena.down))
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


func _ammo_crate(crate: Arena.Cache) -> Rect2:
	var at := arena.face(crate.pos)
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


func _kiosk(pad: Arena.Pickup) -> Rect2:
	var family := Powers.family(pad.power)
	var color := VIOLET if pad.world else GOLD
	var live := pad.cooldown <= 0.0
	var charge := 1.0 - pad.cooldown / pad.charge_time
	# Keep the dial legible on the overview. Its ticket, like pilot tags, is screen-sized.
	var zoom := arena.view.x.x
	var scale_up := maxf(1.0, 0.8 / zoom)
	var center := (pad.pos - Vector2(0, 29 * scale_up)).round()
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
	draw_set_transform_matrix(city.transform)
	var bounds := _ticket(pad, color, charge)
	draw_set_transform(Vector2.ZERO)
	return bounds.expand(arena.view * center - Vector2(0, 25))


# What the gong holds, printed on the stub below it.
func _ticket(pad: Arena.Pickup, color: Color, charge: float) -> Rect2:
	var base := (arena.view * pad.pos).round()
	var half := 42 if pad.power and pad.shield else 30
	var height := 26 if pad.power or pad.world else 8
	var bounds := Rect2(base - Vector2(half, 0), Vector2(half * 2, height))
	draw_rect(bounds, INK)
	if pad.world:
		# Punch the whole shift onto the ticket, in scoreboard order.
		var lineup := [0, 2, 1, 3] if series.players.size() == 4 else series.players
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
	# Keep the dial broken and hollow until the actual burst fills the zone.
	var hours := age / 0.76 * 12
	var unit := maxf(1.0, 0.75 / arena.view.x.x)
	for i: int in 12:
		var angle := (i - 3) * TAU / 12
		var start := angle + 0.055
		var end := angle + TAU / 12 - 0.055
		var elapsed := i + 1 <= hours
		draw_arc(zone, radius, start, end, 4, INK, 8 * unit)
		draw_arc(zone, radius, start, end, 4, color, (5 if elapsed else 2) * unit)
	var hand := Vector2.UP.rotated(hours * TAU / 12)
	var tip := zone + hand * radius
	var stem := tip - hand * 14 * unit
	draw_line(stem, tip, INK, 10 * unit)
	draw_line(stem, tip, PAPER, 5 * unit)


func _forecast(p: Cast.Pulse) -> Vector2:
	if p.age < 0 or p.burst:
		return Vector2.INF
	var target: Vector2
	var blink_at := 0.0
	if p.family == Family.LAG:
		target = p.zone
	elif p.family == Family.SKIP:
		var step := floorf(p.age / Cast.Pulse.BLINK_TIME) + 1
		blink_at = step * Cast.Pulse.BLINK_TIME
		if blink_at >= Cast.DURATION[Family.SKIP]:
			return Vector2.INF
		target = p.blink_point(step)
	else:
		return Vector2.INF
	var travel := arena.delta(p.pos, arena.wrap_point(target))
	var before_flip := travel
	if arena.world == Rules.World.FLIP and travel:
		# World expiry precedes pulse movement, including the entire next blink.
		var hz := Engine.physics_ticks_per_second
		var ticks := ceili((arena.world_left - 0.00001) * hz) - 1
		var last_age := p.age + ticks * Powers.tempo(p.power) / hz
		if p.family == Family.LAG:
			before_flip = arena.delta(p.pos, arena.wrap_point(p.lag_point(last_age)))
		elif last_age < blink_at:
			before_flip = Vector2.ZERO
	if travel and not arena.forecast_clear(p.pos, travel, Cast.Pulse.CORE, before_flip):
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
		var limit := Vector2(Arena.WIDTH - (tag.size.x - 15) - 3, 658)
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
	if not tag.actor.ground or tag.actor.pos.y != arena.floor_y + Arena.UNDERSIDE:
		return
	for other: Tag in tags:
		if other == tag or not other.actor.ground or other.actor.pos.y != tag.actor.pos.y:
			continue
		var left := tag if tag.actor.pos.x <= other.actor.pos.x else other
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
	draw_set_transform_matrix(city.transform)
	var tags: Array[Tag] = []
	var used: Array[Rect2] = []
	for body: Fighter in series.fighters:
		if body.hp > 0:
			var anchor := (arena.view * body.center().round()).round()
			var tag := Tag.new(body, anchor)
			if series.carrying(body):
				tag.size.x += 22
			tags.append(tag)
			used.append(Rect2(anchor - Vector2(23, 21), Vector2(46, 42)))
	# Keep primary footprints in tag order for _tag_spot. Reserve space for
	# wrapped fragments too, but never give them a second identity.
	for tag: Tag in tags:
		var center := tag.actor.center()
		for point: Vector2 in _images(center, 42):
			if point != center:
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
