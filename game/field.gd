extends "res://game/crew.gd"

const Arena = preload("res://game/arena.gd")
const Cast = preload("res://game/cast.gd")
const City = preload("res://game/city.gd")
const Controls = preload("res://game/controls.gd")
const Debris = preload("res://game/debris.gd")
const Fighter = preload("res://game/fighter.gd")
const Objective = preload("res://game/objective.gd")
const PunchClock = preload("res://game/punch_clock.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const CRATE := Color("82efff")
const VIOLET := Color("d8a1ff")
const DISTRICTS := ["UPTOWN", "THE CUT", "SWITCHYARD"]
const STRIP := [Color("ff6893"), Color("ff915a"), Color("4ae6cb")]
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
	var size: Vector2

	func _init(body: Fighter, point: Vector2) -> void:
		actor = body
		anchor = point
		size = Vector2(48 if body.shielded else 30, 30)


var city := City.new()
var debris := Debris.new()
var series: Series
var arena: Arena
var time := 0.0
var still := false
var _flash := 0.0
var _point := Vector2.ZERO
var _pod_kick: Array[float] = [0.0, 0.0]
var _door_flash := 0.0
var _tag_slots: Array[int] = [0, 0, 0, 0]


func _ready() -> void:
	city.show_behind_parent = true
	add_child(city)


func show_match(game: Series) -> void:
	series = game
	arena = game.arena if game else null
	transform = arena.view if arena else Transform2D.IDENTITY
	city.transform = transform.affine_inverse()
	_flash = 0
	_pod_kick.fill(0.0)
	_door_flash = 0.0
	_tag_slots.fill(0)
	var key := game.arena.map_seed if game else 7
	city.reset(key, game.arena.route if game else Arena.Route.STAIRS)
	debris.reset(key)
	if series:
		series.event.connect(_event)


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	match kind:
		&"map":
			arena = series.arena
			city.reset(value, series.arena.route)
			debris.reset(value)
			_flash = 0
			_pod_kick.fill(0.0)
			_door_flash = 0.0
			_tag_slots.fill(0)
		&"ko":
			for player: Fighter in series.fighters:
				if player.id == target:
					debris.burst(at, target, player.impact, arena.down)
					break
			_tag_slots[target] = 0
			_flash = 0.22
			_point = at
		&"hit":
			debris.sparks(at, GOLD, 26, 372)
			debris.sparks(at, PAPER, 10, 206)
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
		&"absorb", &"catch", &"perfect":
			debris.sparks(at, GOLD if kind == &"perfect" else PAPER, 16, 275)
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
	time += dt
	still = quiet
	_flash = maxf(0.0, _flash - dt)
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
	if series:
		debris.advance(dt, series.arena)
	queue_redraw()


func _draw() -> void:
	if not series:
		return
	_rails()
	for panel: Arena.Platform in series.arena.platforms:
		_platform(panel)
	_grid()
	debris.paint(self)
	if _flash > 0:
		var f := _flash / 0.22
		for at: Vector2 in _images(_point, 80):
			halo(at, 125, Color(1, 0.1, 0.29, f * 0.56))
			ring(at, 14 + 50 * (1 - f), Color(1, 0.76, 0.62, f), 2)
	var signs: Array[Rect2] = []
	if series.job:
		_objective(signs)
	signs.append(_kiosk(arena.special()))
	for pod: Vector2 in arena.pods:
		_launch_pod(pod)
	for door: Vector2 in arena.doors:
		_transfer_door(door)
	for trap: Vector2 in arena.spikes:
		_teeth(trap)
	for crate: Arena.Cache in arena.caches:
		_ammo_crate(crate)
	var labels := _tethers(signs)
	for shot: Cast.Pulse in series.pulses:
		var reach := 354.0 if shot.family == Family.LAG else 105.0
		for at: Vector2 in _images(shot.pos, reach):
			_pulse(shot, at.round())
	for body: Fighter in series.fighters:
		if body.hp > 0:
			for at: Vector2 in _images(body.center(), 72):
				_fighter(body, at.round())
	for body: Fighter in series.fighters:
		if body.hp > 0:
			_reticle(body)
	draw_set_transform_matrix(city.transform)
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
	text("BF // " + DISTRICTS[series.arena.route], 24, 701, 2, MUTED)
	text("SEED  %06d" % series.arena.map_seed, 1254, 701, 2, MUTED, RIGHT)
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
	for y: int in range(int(arena.floor_y) - 224, int(arena.floor_y) - 56, 12):
		box(arena.lift.pos.x - 16, y, 4, 6, Color("8fc7e257"))
		box(arena.lift.pos.x + 12, y, 4, 6, Color("8fc7e257"))


func _platform(p: Arena.Platform) -> void:
	var x := p.left()
	var y := roundf(p.pos.y)
	var w := p.width
	if not p.solid:
		for i: int in range(0, int(w), 14):
			box(x + i, y, 6, 2, Color("acdaff54"))
		return
	if p.kind == Arena.Kind.GLASS:
		var warn := p.timer > 0 and int(time * 15) % 2 == 0
		var tint := GOLD if warn else Color("9ceaff")
		box(x - 2, y - 2, w + 4, 17, Color("060920da"))
		box(x, y, w, 3, tint)
		box(x, y + 3, w, 10, Color(tint, 0.27))
		box(x, y + 12, w, 2, Color(tint, 0.7))
		for i: int in range(6, int(w) - 14, 24):
			for k: int in 3:
				box(x + i + k * 3, y + 9 - k * 3, 5, 3, Color(tint, 0.8))
				box(x + i + k * 3 + 7, y + 9 - k * 3, 2, 3, Color(tint, 0.52))
		for end: float in [x, x + w - 6]:
			box(end, y - 1, 6, 15, tint)
		if p.timer > 0:
			for i: int in range(14, int(w) - 12, 28):
				box(x + i, y, 3, 6, INK)
				box(x + i - 3, y + 5, 4, 4, INK)
				box(x + i + 1, y + 9, 3, 5, INK)
			box(x, y + 12, w * p.timer / Arena.GLASS_WARNING, 3, ROSE)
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
	box(point.x - 30, point.y + 3, 60, 18, INK)
	text("JUMP", point.x, point.y + 5, 2, GOLD, MID)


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
	box(point.x - 30, point.y + 2, 60, 19, INK)
	text("DOWN", point.x, point.y + 5, 2, VIOLET, MID)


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
				_envelope(point, 2)
				_sign(signs, point - Vector2(0, 32), "PAY", LIME)
		return
	var relay := job.mode == Series.Mode.RUN
	if relay or job.remaining <= 1.5:
		for point: Vector2 in _images(arena.face(job.upcoming.pos), 58):
			var next := point - Vector2(0, 29 * arena.down)
			_sign(signs, next, "NEXT", MUTED)
			for i: int in 3:
				box(point.x - 7 + i * 2, point.y - (15 - i * 3) * arena.down, 14 - i * 4, 3, MUTED)
	for point: Vector2 in _images(arena.face(job.stop.pos), 105):
		if relay:
			_gate(point, signs)
		else:
			_desk_zone(point, signs)


func _sign(signs: Array[Rect2], point: Vector2, label: String, color: Color) -> void:
	var size := Vector2(label.length() * 12 + 16, 22)
	var bounds := Rect2(point - size * 0.5, size)
	box(bounds.position.x - 3, bounds.position.y - 3, size.x + 6, size.y + 6, INK)
	draw_rect(bounds, color)
	text(label, point.x, point.y - 7, 2, INK, MID)
	signs.append(bounds.grow(3))


func _gate(at: Vector2, signs: Array[Rect2]) -> void:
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
	_sign(signs, at - Vector2(0, rise * arena.down), "GO", LIME)


func _desk_zone(at: Vector2, signs: Array[Rect2]) -> void:
	var job := series.job
	var half := job.half_width
	var tint: Color = PAINT[job.owner] if job.owner >= 0 else LIME
	var split := job.owner == Objective.CONTESTED
	var title := "TIED" if split else "HOLD"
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
	_sign(signs, at - Vector2(0, 69 * arena.down), "%s %d" % [title, ceili(job.remaining)], LIME if not split else PAPER)


func _envelope(at: Vector2, s: int) -> void:
	box(at.x - 11 * s, at.y - 8 * s, 22 * s, 16 * s, INK)
	box(at.x - 9 * s, at.y - 6 * s, 18 * s, 12 * s, LIME)
	box(at.x - 8 * s, at.y - 5 * s, 16 * s, 5 * s, PAPER)
	for i: int in 5:
		box(at.x + (-9 + i * 2) * s, at.y + (-4 + i) * s, 3 * s, 2 * s, INK)
		box(at.x + (6 - i * 2) * s, at.y + (-4 + i) * s, 3 * s, 2 * s, INK)
	box(at.x - 2 * s, at.y, 4 * s, 3 * s, Color("629a43"))


func _ammo_crate(crate: Arena.Cache) -> void:
	var at := arena.face(crate.pos)
	var charge := 1.0 - crate.cooldown / series.rules.cache_delay
	var live := crate.cooldown <= 0
	var color := CRATE if live else Color("537b9c")
	draw_set_transform(at.round(), 0, Vector2(1, arena.down))
	box(-26, -7, 52, 9, INK)
	box(-22, -22, 44, 23, INK)
	box(-18, -19, 36, 17, Color("19465e"))
	# Twin stacks of cells rise out of the loading tray.
	var lift := roundf(11 * charge)
	for i: int in [-1, 1]:
		var x := 11 * i
		box(x - 7, -17 - lift, 14, lift + 8, INK)
		box(x - 4, -14 - lift, 8, lift, color)
		box(x - 3, -18 - lift, 6, 3, PAPER if live else color)
		box(x - 4, -14 - lift, 3, lift, Color("d5fffc") if live else color)
	box(-24, -14, 48, 10, INK)
	box(-21, -11, 42 * charge, 4, color)
	if live:
		halo(Vector2(0, -18), 44, Color(CRATE, 0.28))
		box(-4, -27, 8, 4, PAPER)
		box(-2, -29, 4, 8, PAPER)
	draw_set_transform(Vector2.ZERO)
	var label := "+%d" % mini(series.rules.cache_amount, series.rules.ammo) if live else "%dS" % ceili(crate.cooldown)
	box(at.x - 23, crate.pos.y + 2, 46, 19, INK)
	text(label, at.x, crate.pos.y + 5, 2, CRATE if live else MUTED, MID)


func _kiosk(pad: Arena.Pickup) -> Rect2:
	if not pad:
		return Rect2()
	var family := Powers.family(pad.power)
	var color := VIOLET if pad.world else GOLD
	var live := pad.cooldown <= 0.0
	var x := pad.pos.x
	var y := pad.pos.y
	var center := Vector2(x, y - 35)
	var label: String = Rules.WORLD_NAMES[pad.world] if pad.world else Powers.HEROES[family] if family else "SHIELD"
	var pair := pad.shield and family != 0
	var half := maxf(46, label.length() * 6 + (20 if pair else 8))
	var bounds := Rect2(x - half, y + 3, half * 2, 23)
	draw_rect(bounds, INK)
	text(label, x + (12 if pair else 0), y + 7, 2, color if live else PAPER, MID)
	if pair:
		shield_badge(Vector2(x - half + 14, y + 13), GOLD)
	var charge := 1.0 - pad.cooldown / pad.charge_time
	box(x - half, y + 23, half * 2, 3, color.darkened(0.68))
	box(x - half, y + 23, half * 2 * charge, 3, PAPER)
	if live:
		halo(center, 74, Color(color, 0.6))
		for side: int in [-1, 1]:
			for i: int in 3:
				var tip := x + side * (39 - 3 * i)
				box(tip - 2, center.y - 8 + 3 * i, 4, 4, PAPER)
				box(tip - 2, center.y + 4 - 3 * i, 4, 4, PAPER)
	PunchClock.paint(self, center, color if live else color.darkened(0.3), charge, 0.0 if still else time)
	if pad.world:
		_world_glyph(center, pad.world)
	elif pad.power:
		emblem(family, center, FAMILY_INK[family])
		_pattern_mark(x, y, Powers.pattern(pad.power), color)
	else:
		shield_badge(center, GOLD)
	return bounds.expand(center - Vector2(0, 25))


func _world_glyph(at: Vector2, effect: Rules.World) -> void:
	if effect == Rules.World.SLOW:
		for i: int in 4:
			box(at.x - 7 + i * 2, at.y - 8 + i * 2, 14 - i * 4, 2, PAPER)
			box(at.x - 7 + i * 2, at.y + 6 - i * 2, 14 - i * 4, 2, VIOLET)
		return
	var rushing := effect == Rules.World.RUSH
	draw_set_transform(at.round(), PI / 2 if rushing else 0)
	for i: int in 2:
		var sign_y := 1 if effect == Rules.World.HEAVY or (effect == Rules.World.FLIP and i) else -1
		var base := (7 if not i else -1) * sign_y
		for j: int in 3:
			box(-2 - j * 3, base - j * 2 * sign_y - 2, 4 + j * 6, 3, PAPER if not i else VIOLET)
	draw_set_transform(Vector2.ZERO)


func _pattern_mark(x: float, y: float, pattern: int, color: Color) -> void:
	plate(x - 19, y - 11, 38, 13, INK, 3)
	match pattern:
		Powers.Pattern.HEAVY:
			kite(Vector2(x, y - 5), 6, GOLD)
			box(x - 2, y - 7, 4, 4, PAPER)
		Powers.Pattern.FAN:
			for i: int in [-1, 0, 1]:
				draw_line(Vector2(x - 9, y - 5), Vector2(x + 10, y - 5 + i * 4), color, 2)
		Powers.Pattern.ECHO:
			for i: int in [-1, 1]:
				box(x - 3 + i * 6, y - 8, 6, 6, color)
		Powers.Pattern.STACK:
			for i: int in 3:
				box(x - 9, y - 9 + i * 4, 18, 2, color)
		_:
			var outward := pattern == Powers.Pattern.BACK
			if outward:
				box(x - 12, y - 6, 24, 2, color)
			else:
				box(x - 2, y - 7, 4, 4, PAPER)
			for i: int in [-1, 1]:
				var tip := x + (13 if outward else 6) * i
				var base := x + (7 if outward else 12) * i
				draw_polyline(PackedVector2Array([Vector2(base, y - 9), Vector2(tip, y - 5),
					Vector2(base, y - 1)]), color, 2)


func _pulse(p: Cast.Pulse, at: Vector2) -> void:
	var color: Color = PAINT[p.caster.id]
	var accent: Color = FAMILY_INK[p.family]
	if p.age < 0:
		kite(at, 4, Color(color, 0.72))
		return
	if p.family == Family.LAG and not p.burst:
		var zone := at + arena.delta(p.pos, arena.wrap_point(p.zone))
		var radius := 84 if p.heavy else 71
		ring(zone, radius, Color(color, 0.45))
		draw_arc(zone, radius, -PI * 0.5, -PI * 0.5 + TAU * p.age / 0.76, 28, color, 3)
		cross_at(zone, 8, color)
		draw_dashed_line(at, zone, Color(color, 0.5), 1.0, 6)
	if p.family == Family.SKIP:
		var ghost := at + p.velocity.normalized() * 84
		ring(ghost, 12, Color(color, 0.42))
	elif not p.burst:
		var trail := at - p.velocity.normalized() * 25
		draw_line(at, trail, Color(color, 0.50), 5)
		draw_line(at, trail, Color(PAPER, 0.58), 2)
	if p.burst or p.family == Family.HYPE:
		draw_circle(at, p.radius, Color(color, 0.12))
		ring(at, p.radius, Color(color, 0.9), 3)
		ring(at, p.radius * 0.79, Color(accent, 0.54))
	halo(at, 43, Color(color, 0.45))
	var twist := time * 14 if p.family in [Family.SPIN, Family.ORBIT, Family.COMET] else 0.0
	var size := 1.24 if p.heavy else 1.0
	if p.family == Family.SKIP:
		twist = p.velocity.angle()
	draw_circle(at, 9 * size, INK)
	ring(at, 10 * size, color, 2)
	emblem(p.family, at, accent if p.power else color, size, twist)


func _shield(body: Fighter, at: Vector2) -> void:
	# Don't draw a shared-looking bubble when two fighters overlap.
	var opacity := 1.0
	for other: Fighter in series.fighters:
		if other != body and other.hp:
			var gap := arena.delta(body.center(), other.center()).length()
			opacity = minf(opacity, (gap - 32) / 22)
	if opacity <= 0:
		return
	draw_circle(at, 28, Color(GOLD, opacity * 0.12))
	ring(at, 28, Color(INK, opacity), 5)
	ring(at, 28, Color(GOLD, opacity), 3)
	for i: int in 2:
		var angle := time * 2.5 + PI * i
		draw_arc(at, 28, angle, angle + 0.6, 5, Color(PAPER, opacity), 4)


func _fighter(body: Fighter, at: Vector2) -> void:
	var tint: Color = PAINT[body.id]
	var pose := Pose.IDLE
	var family := Powers.family(body.power)
	var flash := body.protection > 0 and int(time * 35) % 2 == 0
	halo(at, 46, Color(tint, 0.30))
	if body.ground:
		box(at.x - 15, at.y + 16 * body.down - 2, 30, 4, Color(INK, 0.76))
	if body.shielded:
		_shield(body, at)
	if body.entry > 0:
		draw_arc(at, 26, -PI * 0.5, TAU * body.entry / Fighter.ENTRY_TIME - PI * 0.5, 24, PAPER, 3)
	if body.dash > 0:
		pose = Pose.RUSH
		var back := -body.velocity.normalized()
		for i: int in 5:
			var tail := at + back * (18 + i * 9)
			draw_line(tail, tail + back * 9, Color(tint, 0.5 - 0.09 * i), 23 - 3 * i)
		draw_circle(at, 26, Color(tint, 0.26))
		ring(at, 25, PAPER, 3)
		ring(at, 29, tint)
		draw_arc(at, 32, -PI * 0.5, -PI * 0.5 + TAU * body.dash / Fighter.DASH_WINDOW, 20, PAPER, 2)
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
	if pose in [Pose.CAST, Pose.AIR_CAST] and absf(body.aim.x) > 0.01:
		facing = signf(body.aim.x)
	elif pose == Pose.CLING and body.wall:
		facing = -body.wall
	elif pose == Pose.SLIDE:
		facing = signf(body.velocity.x)
	var direction := Vector2(1, body.down)
	worker(at + Vector2(0, 16 * body.down), body.id, family, facing * body.down, pose, int(2 * body.down), flash, body.aim * direction)
	if pose == Pose.CLING:
		var palm := at + Vector2(facing * 13, -14 * body.down)
		box(palm.x - 2, palm.y - 2, 4, 4, GOLD if body.grip_time <= Fighter.HANG_TIME else PAPER)
	elif pose == Pose.SLIDE:
		var heel := at + Vector2(-body.facing * 8, 14 * body.down)
		draw_line(heel, heel - Vector2(40 * body.coast / Fighter.COAST_TIME * body.facing, 0), tint, 3)
	if body.protection > 0:
		var fade := body.protection / Fighter.SHIELD_FLASH
		ring(at, 28 + 20 * (1 - fade), Color(GOLD, fade), 3)
		ring(at, 21, Color(PAPER, fade))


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
	for at: Vector2 in _images(point, 13):
		if series.controls.seats[body.id].source == Controls.CPU:
			draw_line(at - body.aim * 5, at + body.aim * 5, INK, 6)
			draw_line(at - body.aim * 5, at + body.aim * 4, color, 3)
			continue
		for axis: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var start := at + axis * 6
			draw_line(start, start + axis * 6, INK, 7)
			draw_line(start, start + axis * 5, color, 3)
		if body.ammo and body.refill_flash > 0:
			kite(at, 11, INK)
			kite(at, 9, GOLD)
			cross_at(at, 5, INK)
		elif body.ammo:
			kite(at, 7, INK)
			kite(at, 5, color)
			kite(at, 3, PAPER if series.shot_ready(body) else INK)


func _tag_spot(tag: Tag, index: int, used: Array[Rect2]) -> Vector2:
	var point := tag.anchor
	var primary := point == (arena.view * tag.actor.center().round()).round()
	# Only return from a side slot when there's room to stay overhead.
	var previous := _tag_slots[tag.actor.id] if primary else 0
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
				if primary:
					_tag_slots[tag.actor.id] = i if i < TAG_SLOTS.size() else 0
				return label
			if not retry and fallback == Vector2.ZERO:
				fallback = label
				if primary:
					_tag_slots[tag.actor.id] = i
	return fallback


func _tethers(signs: Array[Rect2]) -> Array[Tag]:
	# Labels stay pixel-aligned and full-sized at both zoom levels.
	draw_set_transform_matrix(city.transform)
	var tags: Array[Tag] = []
	var used: Array[Rect2] = []
	for body: Fighter in series.fighters:
		if body.hp > 0:
			# An edge or corner can show more than one part of the same fighter.
			for point: Vector2 in _images(body.center().round(), 16):
				var anchor := (arena.view * point).round()
				var tag := Tag.new(body, anchor)
				if series.carrying(body):
					tag.size.x += 22
				tags.append(tag)
				used.append(Rect2(anchor - Vector2(23, 21), Vector2(46, 42)))
	for body: Fighter in series.fighters:
		var sight := _sight(body)
		if body.hp and sight.is_finite():
			for point: Vector2 in _images(sight, 13):
				used.append(Rect2(arena.view * point - Vector2(13, 13), Vector2(26, 26)))
	for sign_box: Rect2 in signs:
		used.append(arena.view * sign_box)
	for crate: Arena.Cache in arena.caches:
		var anchor := arena.view * (crate.pos + Vector2(0, 11))
		used.append(Rect2(anchor - Vector2(24, 22), Vector2(48, 44)))
	for i: int in tags.size():
		var tag := tags[i]
		tag.label = _tag_spot(tag, i, used)
		used.append(Rect2(tag.label - Vector2(15, 15), tag.size))
		if tag.label != tag.anchor - Vector2(0, 39):
			draw_line(tag.label, tag.anchor, INK, 4)
			draw_line(tag.label, tag.anchor, PAINT[tag.actor.id], 2)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	return tags


func _tags(tags: Array[Tag]) -> void:
	for tag: Tag in tags:
		var actor := tag.actor
		var color: Color = PAINT[actor.id]
		var label := tag.label
		if actor.shielded:
			plate(label.x + 6, label.y - 12, 26, 24, INK, 4)
			shield_badge(label + Vector2(21, -1), GOLD)
		if series.carrying(actor):
			var envelope := label + Vector2(43 if actor.shielded else 24, 0)
			_envelope(envelope, 1)
			halo(envelope, 28, Color(LIME, 0.26))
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
