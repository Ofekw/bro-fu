extends "res://game/crew.gd"

const Arena = preload("res://game/arena.gd")
const Cast = preload("res://game/cast.gd")
const City = preload("res://game/city.gd")
const Debris = preload("res://game/debris.gd")
const Fighter = preload("res://game/fighter.gd")
const Series = preload("res://game/series.gd")
const DISTRICTS := ["UPTOWN", "THE CUT", "SWITCHYARD"]
const TAG_SLOTS := [
	Vector2(0, -39), Vector2(32, -39), Vector2(-32, -39),
	Vector2(40, -18), Vector2(-40, -18), Vector2(40, 14), Vector2(-40, 14),
	Vector2(0, 39), Vector2(32, 39), Vector2(-32, 39),
	Vector2(0, -55), Vector2(44, -44), Vector2(-44, -44),
	Vector2(54, 0), Vector2(-54, 0),
	Vector2(0, -70), Vector2(0, 70),
]

var city := City.new()
var debris := Debris.new()
var series: Series
var time := 0.0
var _flash := 0.0
var _point := Vector2.ZERO
var _tag_slots: Array[int] = [0, 0, 0, 0]


func _ready() -> void:
	city.show_behind_parent = true
	add_child(city)


func show_match(game: Series) -> void:
	series = game
	_flash = 0
	_tag_slots.fill(0)
	var key := game.arena.map_seed if game else 7
	city.reset(key, game.arena.route if game else Arena.Route.STAIRS)
	debris.reset(key)
	if series:
		series.event.connect(_event)


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	match kind:
		&"map":
			city.reset(value, series.arena.route)
			debris.reset(value)
			_flash = 0
			_tag_slots.fill(0)
		&"ko", &"hit":
			var direction := 0.0
			for player: Fighter in series.fighters:
				if player.id == actor:
					direction = signf(at.x - player.pos.x)
			debris.burst(at, target, kind == &"ko", direction)
			if kind == &"ko":
				_tag_slots[target] = 0
				_flash = 0.22
				_point = at
		&"jump", &"flip", &"land", &"kick":
			debris.sparks(at, PAINT[actor], 5, 125)
		&"dash":
			debris.sparks(at - Vector2(0, 16), PAINT[actor], 10, 244)
		&"absorb", &"catch":
			debris.sparks(at, GOLD, 19, 300)
		&"pickup":
			debris.sparks(at, FAMILY_INK[Powers.family(value)], 14, 230)
		&"glass":
			for i: int in 8:
				debris.sparks(at + Vector2((i / 7.0 - 0.5) * value, 0), Color("a2d0ff"), 4, 133)


func tick(dt: float) -> void:
	time += dt
	_flash = maxf(0.0, _flash - dt)
	if series:
		debris.advance(dt, series.arena)
	queue_redraw()


func _draw() -> void:
	_weather()
	if not series:
		return
	_rails()
	for panel: Arena.Platform in series.arena.platforms:
		_platform(panel)
	_grid()
	debris.paint(self)
	for pad: Arena.Pickup in series.arena.pickups:
		_kiosk(pad)
	if _flash > 0:
		var f := _flash / 0.22
		halo(_point, 125, Color(1, 0.1, 0.29, f * 0.56))
		ring(_point, 14 + 50 * (1 - f), Color(1, 0.76, 0.62, f), 2)
	var labels := _tethers()
	for shot: Cast.Pulse in series.pulses:
		_pulse(shot)
	for body: Fighter in series.fighters:
		if body.hp > 0:
			_fighter(body)
	_tags(labels)


func _weather() -> void:
	if city.route != Arena.Route.CANYON:
		_train()
	for i: int in 132:
		var t := time * (170 + i % 4 * 48)
		var y := fposmod(i * 131.0 + t, 724)
		var x := fposmod(i * 307.0 - t * 0.24, 1280)
		draw_line(Vector2(x, y), Vector2(x - 2, y + 8 + i % 6), Color("b6caff20"), 1)
	if city.route == Arena.Route.STAIRS and fmod(time, 1.5) < 0.36:
		halo(Vector2(1048, 54), 23, Color("ff3a6594"))


func _train() -> void:
	var car := fposmod(time * 108 + 258, 1830) - 534
	for i: int in 4:
		var x := car + i * 108
		box(x, 496, 104, 28, Color("21192f"))
		box(x + 5, 498, 94, 2, Color("764060"))
		for j: int in 6:
			box(x + 5 + j * 16, 504, 10, 8, Color("885872") if j != 3 else Color("352442"))
		box(x, 519, 104, 2, Color("503553"))


func _rails() -> void:
	for x: int in [0, 1266]:
		box(x, 94, 14, 585, INK)
		box(x + 4, 96, 6, 574, Color("384265"))
		for y: int in range(112, 661, 46):
			box(x + 4, y, 6, 24, Color("8798b8"))
			box(x + 6, y + 1, 2, 18, Color("b4f3f2"))
			box(x, y - 2, 14, 3, Color("485574"))
	for y: int in range(274, 594, 12):
		box(637, y, 6, 5, Color("8fc7e23b"))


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
		var tint := GOLD if warn else Color("9ad6ff")
		box(x - 2, y - 2, w + 4, 14, Color("080d25af"))
		box(x, y, w, 3, tint)
		box(x, y + 4, w, 7, Color(tint, 0.22))
		for i: int in range(4, int(w) - 10, 18):
			draw_line(Vector2(x + i, y + 10), Vector2(x + i + 7, y + 3), tint, 2)
		for end: float in [x, x + w - 6]:
			box(end, y - 1, 6, 15, tint)
		if p.timer > 0:
			box(x, y + 11, w * p.timer / Arena.GLASS_WARNING, 3, ROSE)
		return
	if p.kind == Arena.Kind.LIFT:
		plate(x - 4, y - 2, w + 8, 24, INK)
		box(x, y, w, 4, MINT)
		box(x + 6, y + 6, w - 12, 13, Color("174753"))
		var sign_y := 1 if p.pos.y > p.last_y else -1
		for k: int in [-1, 0, 1]:
			var a := p.pos.x + k * 23
			var b := y + 12
			draw_polyline(PackedVector2Array([Vector2(a - 6, b - sign_y * 3), Vector2(a, b + sign_y * 3),
				Vector2(a + 6, b - sign_y * 3)]), MINT, 3)
		for tip: float in [x + 12, x + w - 12]:
			halo(Vector2(tip, y + 16), 29, Color("43fcec68"))
			box(tip - 3, y + 9, 6, 7, PAPER)
		return
	var floor_panel := p == series.arena.floor_panel
	var deep := 48 if floor_panel else 24
	box(x - 3, y - 3, w + 6, deep + 7, INK)
	box(x, y, w, deep, Color("20263d"))
	box(x, y, w, 4, Color("bccadd"))
	box(x, y + 4, w, 4, Color("536187"))
	box(x, y + 9, w, 3, Color("111426"))
	for i: int in range(8, int(w) - 22, 28):
		box(x + i, y + 14, 21, 6, Color("101327"))
		box(x + i, y + 14, 14, 2, Color("293653"))
		box(x + i + 18, y + 18, 3, 2, Color("5a6479"))
	for i: int in range(0, int(w) - 16, 52):
		box(x + i, y + 3, 2, 6, Color("253552"))
	if floor_panel:
		text("BF // " + DISTRICTS[series.arena.route], 24, y + 27, 2, Color("7586aa"))
		text("SEED  %06d" % series.arena.map_seed, 1254, y + 27, 2, Color("7586aa"), RIGHT)
		for i: int in range(350, 930, 24):
			box(i, y + 31, 14, 3, Color("414c68"))
	else:
		for tip: float in [x, x + w - 26]:
			box(tip - 2, y + 3, 28, 19, Color("14182d"))
			box(tip, y, 26, 3, PAPER)
			for k: int in 3:
				var stripe := tip + 4 + k * 8
				draw_line(Vector2(stripe, y + 15), Vector2(stripe + 4, y + 8), Color("cc9252"), 4)
		box(x + 22, y + 24, w - 44, 6, INK)
		box(x + 44, y + 26, w - 89, 2, Color("60476e"))
		var light := Vector2(x + w * 0.5, y + 18)
		halo(light, 26, Color("f8915488"))
		box(light.x - 10, light.y - 3, 20, 3, Color("ffad6f"))


func _grid() -> void:
	if series.edge <= 0:
		return
	var limit := minf(640, series.edge)
	var opacity := 0.12 + sin(series.elapsed * 10.3) * 0.035
	box(0, 82, limit, 592, Color(1, 0.12, 0.24, opacity))
	box(1280 - limit, 82, limit, 592, Color(1, 0.12, 0.24, opacity))
	for x: float in [limit, 1280 - limit]:
		for y: int in range(90, 674, 24):
			box(x - 2, y, 4, 16, ROSE)


func _kiosk(pad: Arena.Pickup) -> void:
	var family := Powers.family(pad.power)
	var color: Color = FAMILY_INK[family]
	var x := pad.pos.x
	var y := pad.pos.y
	box(x - 17, y - 4, 34, 5, INK)
	if pad.cooldown > 0:
		box(x - 14, y - 3, 28 * (1.0 - pad.cooldown / Arena.PAD_RECHARGE), 2, color)
		return
	var center := Vector2(x, roundf(y - 27 + sin(time * 3.4 + x * 0.026) * 3))
	box(x - 14, y - 3, 28, 3, color)
	halo(center, 53, Color(color, 0.48))
	kite(center, 21, INK)
	kite(center, 18, color)
	kite(center, 15, Color("141229"))
	emblem(family, center, color)
	var pattern := Powers.pattern(pad.power)
	_pattern_mark(x, y, pattern, color)
	if series.phase == Series.Phase.READY:
		plate(x - 41, y - 74, 82, 21, INK, 3)
		text(Powers.PATTERNS[pattern], x, y - 70, 2, color, MID)
	if sin(time * 5 + x) > 0.4:
		cross_at(center + Vector2(-14, -12), 3, PAPER)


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


func _pulse(p: Cast.Pulse) -> void:
	var color: Color = PAINT[p.caster.id]
	var accent: Color = FAMILY_INK[p.family]
	var at := p.pos.round()
	if p.age < 0:
		kite(at, 4, Color(color, 0.72))
		return
	if p.family == Family.LAG and not p.burst:
		ring(p.zone, 71, Color(color, 0.45))
		draw_arc(p.zone, 71, -PI * 0.5, -PI * 0.5 + TAU * p.age / 0.76, 28, color, 3)
		cross_at(p.zone, 8, color)
		draw_dashed_line(at, p.zone, Color(color, 0.5), 1.0, 6)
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
	var size := 1.24 if p.damage == 2 else 1.0
	if p.family == Family.SKIP and p.velocity.x < 0:
		twist = PI
	draw_circle(at, 9 * size, INK)
	ring(at, 10 * size, color, 2)
	emblem(p.family, at, accent if p.power else color, size, twist)


func _fighter(body: Fighter) -> void:
	var at := body.center().round()
	var tint: Color = PAINT[body.id]
	var pose := Pose.IDLE
	var family := Powers.family(body.power)
	var flash := body.protection > 0.24 and int(time * 35) % 2 == 0
	halo(at, 46, Color(tint, 0.30))
	if body.ground:
		box(at.x - 15, body.pos.y - 2, 30, 4, Color(INK, 0.76))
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
	elif not body.ground:
		pose = Pose.LEAP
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
	worker(body.pos, body.id, family, body.facing, pose, 2, flash)
	if body.protection > 0:
		ring(at, 20, Color(PAPER, body.protection * 1.9))


func _tag_spot(id: int, used: Array[Rect2]) -> Vector2:
	var point := used[id].get_center()
	# Only return from a side slot when there's room to stay overhead.
	var previous := _tag_slots[id]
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
		var label := (point + offset).clamp(Vector2(18, 105), Vector2(1262, 658))
		var space := Rect2(label - Vector2(15, 15), Vector2(30, 30))
		var clearance := space.grow(8) if retry and i == 0 else space
		var midpoint := point.lerp(label, 0.6)
		var free := true
		var clear := true
		for j: int in used.size():
			if used[j].intersects(space if j == id else clearance):
				free = false
				break
			if j != id and used[j].has_point(midpoint):
				clear = false
		if free:
			if clear or i >= TAG_SLOTS.size():
				_tag_slots[id] = i if i < TAG_SLOTS.size() else 0
				return label
			if not retry and fallback == Vector2.ZERO:
				fallback = label
				_tag_slots[id] = i
	return fallback


func _tethers() -> Array[Vector2]:
	var labels: Array[Vector2] = []
	labels.resize(4)
	var used: Array[Rect2] = []
	used.resize(4)
	for body: Fighter in series.fighters:
		if body.hp > 0:
			used[body.id] = Rect2(body.center().round() - Vector2(23, 21), Vector2(46, 42))
	for actor: Fighter in series.fighters:
		if actor.hp <= 0:
			continue
		var point := actor.center().round()
		var label := _tag_spot(actor.id, used)
		labels[actor.id] = label
		used.append(Rect2(label - Vector2(15, 15), Vector2(30, 30)))
		if label != point - Vector2(0, 39):
			draw_line(label, point, INK, 4)
			draw_line(label, point, PAINT[actor.id], 2)
	return labels


func _tags(labels: Array[Vector2]) -> void:
	for actor: Fighter in series.fighters:
		if actor.hp <= 0:
			continue
		var color: Color = PAINT[actor.id]
		var label := labels[actor.id]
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
