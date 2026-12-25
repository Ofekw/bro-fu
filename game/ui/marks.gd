extends Node2D
## What the HUD pins to the fight: shots left over each fighter, the sight, who's who at
## the start, and signs for whatever is worth running to.
##
## It draws again every tick, so shapes that don't change are cut once and kept.

const Arena = preload("res://game/arena.gd")
const Badge = preload("res://game/ui/badge.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Objective = preload("res://game/objective.gd")
const Pen = preload("res://game/ui/pen.gd")
const Powers = preload("res://game/powers.gd")
const Series = preload("res://game/series.gd")
const Spread = preload("res://game/ui/spread.gd")
const Type = preload("res://game/ui/type.gd")

const SCREEN := Vector2(1280, 720)
# From the feet to just over the tallest fighter's head, in world pixels.
const HEAD := 46.0
# From there to the near edge of the row, on screen.
const LIFT := 6.0
const ROW_TALL := 15.0
# Half the height of one shot, the room each gets, and the most a full gun may take up.
const SHARD := 5.6
const SHARD_STEP := 7.6
const ROW_MOST := 64.0
# The dark edge around each shot, which keeps it readable over bright rock.
const RIM := 2.0
const EMPTY := Vector2(26, 12.5)
const DASH := Vector2(30, 2.6)
const BADGE := 12.0
const REACH := 68.0
const SPENT := 0.16
const LOADED := 0.30
# The power a fighter holds, worn over their shots, and how long it takes to get there.
const CROWN := 16.5
const FLIGHT := 0.24
# Signs. A sign hangs over a row of shots, so whoever stands under it can still count theirs.
const STONE := 16.0
const POINT := 10.0
const OVER_ROW := LIFT + ROW_TALL + 3.0


class Mark extends Spread.Row:
	var head := Vector2.ZERO
	# From the head to where the row hangs when nobody else is near. Only this part is eased.
	var home := Vector2.ZERO
	# Hanging beyond the feet, because the screen ends over the head.
	var low := false
	var ammo := 0
	# How far the row still has to slide to its middle after a shot.
	var shift := 0.0
	var spent := 0.0
	var loaded := 0.0
	# Shots before the last refill, so the new ones can pop.
	var kept := 0
	var reload := 1.0
	var dash := 0.0
	# Time since they took their power, and where on screen they took it from.
	var held := INF
	var held_from := Vector2.ZERO
	# Counts down while the number badge is up.
	var named := 0.0
	var faded := 1.0
	var placed := false

	# Which way on screen leads away from the fighter: -1 for up, 1 for down.
	func out() -> float:
		return 1.0 if home.y > 1.0 else -1.0

	# A spot this far beyond the row.
	func beyond(gap: float) -> Vector2:
		return at + Vector2(0, out() * (half.y + gap))


# Something short that floats up from where it happened, or stays with a fighter.
class Puff extends RefCounted:
	var who := -1
	var words := ""
	var tint := Color.WHITE
	var size := 0.0
	var at := Vector2.ZERO
	var age := 0.0
	var life := 0.0


var series: Series
var arena: Arena
var still := false
var time := 0.0
var _marks: Array[Mark] = []
var _spread := Spread.new()
var _puffs: Array[Puff] = []
# Rings opening around a gong that has just rung.
var _rung := 0.0
# Per player.
var _shards: Array[ArrayMesh] = []
var _wedges: Array[ArrayMesh] = []
# By player, capacity and shots left.
var _rows: Dictionary[Vector3i, ArrayMesh] = {}
var _bead: ArrayMesh
var _empty: ArrayMesh
var _empty_edge: ArrayMesh
var _dash: ArrayMesh
var _dash_edge: ArrayMesh
var _arrow: ArrayMesh
var _arrow_edge: ArrayMesh
var _stone: ArrayMesh
var _stone_edge: ArrayMesh
var _stone_rim: ArrayMesh
var _nugget: ArrayMesh


func _init() -> void:
	var wedge := PackedVector2Array([Vector2(0, 0), Vector2(8.5, -3.6), Vector2(8.5, 3.6)])
	for id: int in 4:
		_marks.append(Mark.new())
		_shards.append(_cut(Badge.shard(id, Vector2.ZERO, SHARD), Color.WHITE))
		_wedges.append(_cut(wedge, Look.CREW[id][0], 1.7))
	_bead = _cut(PackedVector2Array([Vector2(0, -3.4), Vector2(3.4, 0), Vector2(0, 3.4), Vector2(-3.4, 0)]), Look.PAPER, 1.6)
	_empty = _cut(Pen.bar(Vector2.ZERO, EMPTY), Color.WHITE)
	_empty_edge = _cut(Pen.bar(Vector2.ZERO, EMPTY), Color(Look.INK, 0.0), RIM)
	_dash = _cut(Pen.bar(Vector2(DASH.x * 0.5, 0), DASH), Color.WHITE)
	_dash_edge = _cut(Pen.bar(Vector2(DASH.x * 0.5, 0), DASH), Color(Look.INK, 0.0), 1.4)
	var arrow := PackedVector2Array([Vector2(-STONE * 0.5, STONE - 1.0), Vector2(STONE * 0.5, STONE - 1.0), Vector2(0, STONE + POINT)])
	_arrow = _cut(arrow, Color.WHITE)
	_arrow_edge = _cut(arrow, Color(Look.INK, 0.0), 2.4)
	var stone := Badge.ring(1, Vector2.ZERO, STONE)
	_stone = _cut(stone, Look.NAVY)
	_stone_edge = _cut(stone, Color(Look.INK, 0.0), 2.4)
	var rim := Pen.Sheet.new()
	rim.frame(stone, Color.WHITE, 2.8)
	_stone_rim = rim.bake()
	var gold := Pen.Sheet.new()
	gold.gem(Transform2D(0, Vector2(1.18, 1.18), 0, Vector2.ZERO) * PackedVector2Array([Vector2(-10, 1), Vector2(-7, -6),
		Vector2(-1, -8), Vector2(6, -7), Vector2(11, -1), Vector2(9, 6), Vector2(3, 8), Vector2(-6, 7)]), Look.GOLD[0], Look.GOLD[2])
	_nugget = gold.bake()


# A shape with a dark edge around it. A clear shape is all edge.
static func _cut(ring: PackedVector2Array, tint: Color, edge := 0.0) -> ArrayMesh:
	var sheet := Pen.Sheet.new()
	if edge:
		sheet.fill(ring, [Look.INK], edge)
	if tint.a:
		sheet.fill(ring, [tint])
	return sheet.bake()


func show_match(game: Series) -> void:
	series = game
	arena = game.arena if game else null
	_puffs.clear()


func open_map() -> void:
	arena = series.arena
	_puffs.clear()
	_rung = 0.0
	for id: int in 4:
		_marks[id] = Mark.new()
	for body: Fighter in series.fighters:
		_marks[body.id].ammo = body.ammo
		_marks[body.id].named = series.queue_opens_at() + 0.9


func hear(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	match kind:
		&"return":
			_marks[actor] = Mark.new()
			_marks[actor].ammo = _body(actor).ammo
			_marks[actor].named = 1.5
		&"cast":
			_marks[actor].reload = maxf(_body(actor).cooldown, 0.05)
		&"pickup":
			# The gong still holds what they're taking. It's cleared right after this.
			var prize := arena.special()
			if prize.power:
				_marks[actor].held = 0.0
				_marks[actor].held_from = _perch(prize.pos, HEAD, OVER_ROW)
			if prize.shield:
				_puff(Icon.SHIELD, Look.PAPER, 20.0, at, 0.7, actor)
		&"ko":
			# The skull is in the color of whoever did it.
			var tint: Color = Look.CREW[actor][0] if actor >= 0 else Look.PAPER
			_puff(Icon.SKULL, tint, 22.0, at if at else _body(target).center(), 0.9)
		&"point":
			if series.mode == Series.Mode.RUN:
				_puff("+1", Look.CREW[actor][0], 20.0, at, 0.7)
		&"gong":
			_rung = 1.0


func _puff(words: String, tint: Color, size: float, at: Vector2, life: float, who := -1) -> void:
	var puff := Puff.new()
	puff.who = who
	puff.words = words
	puff.tint = tint
	puff.size = size
	puff.at = at
	puff.life = life
	_puffs.append(puff)


func _body(id: int) -> Fighter:
	return series.fighters[series.players.find(id)]


# Where a point in the arena is on screen.
func pin(point: Vector2) -> Vector2:
	return arena.view * point


# How much of the screen a fighter covers.
func _space(body: Fighter) -> Rect2:
	var half := arena.view.basis_xform(Vector2(13, 20)).abs()
	return Rect2(pin(body.center()) - half, half * 2.0)


func tick(dt: float) -> void:
	time += dt
	_rung = maxf(0.0, _rung - dt / 0.7)
	for puff: Puff in _puffs:
		puff.age += dt
	_puffs = _puffs.filter(func(puff: Puff) -> bool: return puff.age < puff.life)
	for body: Fighter in series.fighters:
		if body.hp <= 0:
			continue
		var mark := _marks[body.id]
		mark.named = maxf(0.0, mark.named - dt)
		mark.spent = maxf(0.0, mark.spent - dt)
		mark.loaded = maxf(0.0, mark.loaded - dt)
		mark.held += dt
		if body.ammo < mark.ammo:
			mark.spent = SPENT
			# The shots that are left stay where they were, then close up.
			mark.shift -= _step(body) * 0.5 * (mark.ammo - body.ammo)
		elif body.ammo > mark.ammo:
			mark.kept = mark.ammo
			mark.loaded = LOADED
		mark.shift = 0.0 if still else mark.shift * exp(-dt * 25.0)
		mark.ammo = body.ammo
		mark.dash = 0.14 if body.recharge > 0.0 else maxf(0.0, mark.dash - dt)
	_place(dt)
	queue_redraw()


# Hangs each row beyond its fighter's head, then keeps them all off each other.
func _place(dt: float) -> void:
	var rows: Array[Spread.Row] = []
	for body: Fighter in series.fighters:
		if body.hp <= 0:
			continue
		var mark := _marks[body.id]
		var way := arena.view.basis_xform(Vector2(0, -body.down)).normalized()
		var feet := body.pos + Vector2(0, body.settle)
		mark.head = pin(feet - Vector2(0, HEAD * body.down))
		mark.half = _half(body)
		var near := mark.half.y + (POINT if series.carrying(body) else 0.0)
		var far := mark.half.y + _worn(body, mark) + 2.6 * BADGE * _named(mark)
		var goal := way * lerpf(LIFT + near, mark.half.x + 8.0, absf(way.x))
		var tip := mark.head.y + goal.y + signf(way.y) * far
		var edge := Spread.EDGE + (10.0 if mark.low else 0.0)
		mark.low = tip < edge or tip > SCREEN.y - edge
		if mark.low:
			goal = pin(feet) - way * (LIFT + near) - mark.head
		mark.home = mark.home.lerp(goal, 1.0 if still or not mark.placed else 1.0 - exp(-dt * 22.0))
		mark.placed = true
		mark.at = mark.head + mark.home
		mark.above = far if mark.out() < 0.0 else near
		mark.below = near if mark.out() < 0.0 else far
		rows.append(mark)
	_spread.settle(rows, -arena.down, SCREEN)
	for body: Fighter in series.fighters:
		if body.hp <= 0:
			continue
		var mark := _marks[body.id]
		var space := Rect2(mark.at - mark.half, mark.half * 2.0)
		# Never hide a round in flight or another fighter.
		var seen := 1.0
		if series.pulses.any(func(shot: Series.Cast.Pulse) -> bool: return shot.live() and space.grow(10.0).has_point(pin(shot.pos))):
			seen = 0.35
		elif series.fighters.any(func(other: Fighter) -> bool: return other != body and other.hp > 0 and space.intersects(_space(other))):
			seen = 0.7
		mark.faded = move_toward(mark.faded, seen, dt / 0.12)


func _half(body: Fighter) -> Vector2:
	if series.carrying(body):
		return Vector2(STONE, STONE)
	if not body.ammo:
		return EMPTY * 0.5 + Vector2(RIM, RIM)
	return Vector2(_step(body) * (body.ammo - 1) * 0.5 + SHARD * 0.66 + RIM, ROW_TALL * 0.5)


# The room a power takes over the row. It opens while the power is on its way.
func _worn(body: Fighter, mark: Mark) -> float:
	return 0.0 if not _crowned(body) else (CROWN + 5.0) * smoothstep(0.0, FLIGHT, mark.held)


func _crowned(body: Fighter) -> bool:
	return body.power and not series.carrying(body)


func _named(mark: Mark) -> float:
	return smoothstep(0.0, 0.16, mark.named)


# How far apart a fighter's shots stand.
func _step(body: Fighter) -> float:
	return minf(SHARD_STEP, ROW_MOST / body.capacity)


# A power's color, lifted where it's too deep to read over dark rock.
static func _tint(family: int) -> Color:
	var deep: Color = Look.POWER[family]
	return deep.lerp(Look.PAPER, maxf(0.0, 0.62 - deep.get_luminance()) * 1.7)


func _draw() -> void:
	if not series or not arena:
		return
	_signs()
	var alive := series.fighters.filter(func(body: Fighter) -> bool: return body.hp > 0)
	var people := alive.filter(func(body: Fighter) -> bool: return series.controls.seats[body.id].source != Controls.CPU)
	for body: Fighter in people:
		_arrival(body)
		_charge(body, _marks[body.id])
	for body: Fighter in alive:
		_row(body, _marks[body.id])
	for body: Fighter in people:
		_sight(body, _marks[body.id])
	for puff: Puff in _puffs:
		var share := puff.age / puff.life
		var seen := 1.0 - smoothstep(0.6, 1.0, share)
		var rise := 0.0 if still else 1.0 - pow(1.0 - share, 3.0)
		var zoom := 1.0 if still else 1.0 + 0.6 * exp(-puff.age * 22.0)
		var at := pin(puff.at) - Vector2(0, 40.0 + 30.0 * rise)
		if puff.who >= 0 and _marks[puff.who].placed:
			var mark := _marks[puff.who]
			var far := (mark.above if mark.out() < 0.0 else mark.below) - mark.half.y
			at = mark.beyond(far + puff.size * 0.5 + 5.0 + 4.0 * rise)
		var half := Type.width(puff.words, puff.size) * 0.5 + 6.0
		at.x = clampf(at.x, half, SCREEN.x - half)
		at.y = clampf(at.y, puff.size, SCREEN.y - puff.size)
		draw_set_transform_matrix(Transform2D(Vector2(zoom, 0), Vector2(-Pen.LEAN * zoom, zoom), at))
		Type.draw(self, puff.words, Vector2(0, -puff.size * 0.5), puff.size, Color(puff.tint, seen), Type.MID,
			maxf(2.2, puff.size * 0.12), Color(Look.INK, seen))
	draw_set_transform_matrix(Transform2D.IDENTITY)


# A row with this many shots left.
func _beads(body: Fighter) -> ArrayMesh:
	var key := Vector3i(body.id, body.capacity, body.ammo)
	if not _rows.has(key):
		var sheet := Pen.Sheet.new()
		for edge: float in [RIM, 0.0]:
			for i: int in body.ammo:
				sheet.fill(Badge.shard(body.id, _slot(body, i), SHARD), [Look.INK if edge else Look.CREW[body.id][0]], edge)
		_rows[key] = sheet.bake()
	return _rows[key]


# Where one shot stands in the row.
func _slot(body: Fighter, shot: int) -> Vector2:
	return Vector2(_step(body) * (shot - (body.ammo - 1) * 0.5), 0)


func _row(body: Fighter, mark: Mark) -> void:
	var seen := mark.faded
	if series.carrying(body):
		# Whoever holds the gold can't shoot, so its sign takes the place of their shots.
		_stone_at(mark.at, (pin(body.center()) - mark.at).normalized(), Icon.GOLD, Look.GOLD[1], seen)
	elif body.ammo:
		draw_mesh(_beads(body), null, Transform2D(0, mark.at + Vector2(mark.shift, 0)), Color(1, 1, 1, seen))
	else:
		var beat := 0.5 if still else 0.5 + 0.5 * sin(time * 11.0)
		var zoom := 1.0 if still else 1.0 + 0.3 * mark.spent / SPENT
		draw_set_transform(mark.at, 0.0, Vector2(zoom, zoom))
		draw_mesh(_empty_edge, null, Transform2D.IDENTITY, Color(1, 1, 1, seen))
		draw_mesh(_empty, null, Transform2D.IDENTITY, Color(Look.WARNING.lerp(Look.HOT, 0.22 * beat), seen))
		Type.draw(self, Icon.CROSS, Vector2(0, -4.4), 8.8, Color(Look.PAPER, seen), Type.MID)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	if not still and not series.carrying(body):
		if mark.spent > 0.0:
			var share := mark.spent / SPENT
			_pop(body, body.ammo, mark, 1.0 + 0.9 * (1.0 - share), share)
		if mark.loaded > 0.0:
			var share := mark.loaded / LOADED
			for i: int in range(mark.kept, body.ammo):
				_pop(body, i, mark, 1.0 + 0.7 * share * share, share)
	if _crowned(body):
		_crown(body, mark)
	if mark.named > 0.0:
		var size := BADGE * _named(mark)
		if size > 1.0:
			Badge.draw(self, body.id, mark.beyond(_worn(body, mark) + 1.25 * BADGE), size)


# One shot flashing as it's fired or loaded.
func _pop(body: Fighter, shot: int, mark: Mark, zoom: float, seen: float) -> void:
	var at := mark.at + _slot(body, shot) + Vector2(mark.shift, 0)
	draw_mesh(_shards[body.id], null, Transform2D(0, Vector2(zoom, zoom), 0, at), Color(Look.HOT, seen * mark.faded))


# The power they hold. It flies over from the gong and lands with a pop.
func _crown(body: Fighter, mark: Mark) -> void:
	var at := mark.beyond(3.0 + CROWN * 0.5)
	var zoom := 1.0
	var seen := mark.faded
	if not still and mark.held < FLIGHT:
		var share := mark.held / FLIGHT
		at = mark.held_from.lerp(at, share * share * (3.0 - 2.0 * share))
		zoom += 0.5 * sin(PI * share)
		seen = 1.0
	elif not still:
		zoom += 0.7 * exp((FLIGHT - mark.held) * 14.0)
	draw_set_transform(at, 0.0, Vector2(zoom, zoom))
	var family := Powers.family(body.power)
	Type.draw(self, Icon.POWERS[family], Vector2(0, -CROWN * 0.5), CROWN, Color(_tint(family), seen), Type.MID, 2.2, Color(Look.INK, seen))
	draw_set_transform_matrix(Transform2D.IDENTITY)


# A thin bar between the head and the row fills up while the dash comes back.
func _charge(body: Fighter, mark: Mark) -> void:
	if mark.dash <= 0.0:
		return
	var near := mark.below if mark.out() < 0.0 else mark.above
	var at := mark.head + mark.home - Vector2(0, mark.out() * (near + 4.0))
	at.x = clampf(at.x, DASH.x * 0.5 + 4.0, SCREEN.x - DASH.x * 0.5 - 4.0)
	var line := Transform2D(0, at - Vector2(DASH.x * 0.5, 0))
	var share := 1.0 - body.recharge / Fighter.DASH_COOLDOWN
	draw_mesh(_dash_edge, null, line, Color(1, 1, 1, 0.7 * mark.faded))
	draw_mesh(_dash, null, line.scaled_local(Vector2(share, 1)), Color(Look.HOT if body.recharge <= 0.0 else Look.CREW[body.id][0], mark.faded))


# The marks close in while the gun recovers and part again with each shot.
func _sight(body: Fighter, mark: Mark) -> void:
	var ready := series.phase == Series.Phase.PLAY or (series.phase == Series.Phase.READY and series.clock >= series.queue_opens_at())
	if not ready or series.carrying(body):
		return
	var at := pin(body.center() + Vector2(0, body.settle) + body.aim * REACH)
	at = at.clamp(Vector2(12, 12), SCREEN - Vector2(12, 12))
	var gap := 5.0 + 9.0 * clampf(body.cooldown / mark.reload, 0.0, 1.0)
	for k: int in 4:
		var turn := TAU * k / 4.0
		draw_mesh(_wedges[body.id], null, Transform2D(turn, at + Vector2(gap, 0).rotated(turn)), Color(1, 1, 1, 1.0 if body.ammo else 0.45))
	if not body.ammo:
		Type.draw(self, Icon.CROSS, at - Vector2(0, 5.5), 11.0, Look.WARNING, Type.MID, 1.8, Look.INK)
	elif series.shot_ready(body):
		draw_mesh(_bead, null, Transform2D(0, at))


# Your own shape closes in on your fighter and lands as the controls open.
func _arrival(body: Fighter) -> void:
	var share := -1.0
	if series.phase == Series.Phase.READY:
		share = series.clock / series.queue_opens_at()
	elif body.entry > 0.0:
		share = 1.0 - body.entry / Fighter.ENTRY_TIME
	elif series.phase == Series.Phase.PLAY and series.elapsed < 0.25:
		share = 1.0 + series.elapsed
	if share < 0.0 or still:
		return
	var at := pin(body.center() + Vector2(0, body.settle))
	var closing := minf(share, 1.0)
	var size := lerpf(190.0, 34.0, 1.0 - pow(1.0 - closing, 2.2))
	var seen := smoothstep(0.0, 0.25, share) * (1.0 - smoothstep(1.0, 1.25, share))
	if share > 1.0:
		size += 60.0 * (share - 1.0)
	var stone := Badge.ring(body.id, at, size)
	var wide := lerpf(3.0, 5.0, closing)
	var sheet := Pen.Sheet.new(self)
	sheet.frame(stone, Color(Look.INK, 0.7 * seen), wide + 3.0)
	sheet.frame(stone, Color(Look.CREW[body.id][0], seen), wide)
	sheet.draw(self)


func _signs() -> void:
	var prize := arena.special()
	if prize and prize.cooldown <= 0.0:
		var family := Powers.family(prize.power)
		var tint: Color = Look.NEON_PINK if prize.world else _tint(family) if prize.power else Look.PAPER
		var mark: String = Icon.world(prize.world) if prize.world else Icon.POWERS[family] if prize.power else Icon.SHIELD
		if _rung > 0.0 and not still:
			var sheet := Pen.Sheet.new(self)
			var at := pin(prize.pos + Vector2(0, -28))
			for k: int in 2:
				var wave := clampf((1.0 - _rung) * 1.4 - k * 0.25, 0.0, 1.0)
				if wave > 0.0:
					sheet.frame(Badge.ring(1, at, 26.0 + 110.0 * wave), Color(tint, pow(1.0 - wave, 1.5)), 6.0 * (1.0 - wave) + 1.0)
			sheet.draw(self)
		_sign(prize.pos, HEAD, OVER_ROW, mark, tint)
	var job := series.job
	if not job:
		return
	match series.mode:
		Series.Mode.PAY:
			if not job.carrier:
				_sign(job.cash, 14.0, 5.0, Icon.GOLD, Look.GOLD[1])
		Series.Mode.RUN:
			_sign(job.target, Objective.GATE_HEIGHT, 5.0, Icon.GATE, Look.GOOD)
			_preview(job.preview, Icon.GATE)
			for body: Fighter in series.fighters:
				# Standing in a gate as it opens doesn't count. Tell them to step out.
				if body.hp > 0 and job.inside & (1 << body.id):
					Type.draw(self, Icon.EXIT, pin(body.center()) - Vector2(-26, 8), 16.0, Look.PAPER, Type.MID, 2.4, Look.INK)
		Series.Mode.DESK:
			var tint := Look.GOOD
			if job.owner >= 0:
				tint = Look.TEAM[job.owner][0] if series.players.size() == 4 else Look.CREW[job.owner][0]
			elif job.owner == Objective.CONTESTED:
				tint = Look.WARNING
			_sign(job.target, HEAD, OVER_ROW, Icon.CROSS if job.owner == Objective.CONTESTED else Icon.ROCK, tint, job.remaining / Objective.CHANGE)
			if job.remaining <= 1.5:
				_preview(job.preview, Icon.ROCK)


# A sign floats over its place, or waits at the edge of the screen and points the way.
# "top" is how tall the thing under it is in world pixels, and "clear" the gap above that on screen.
func _sign(at: Vector2, top: float, clear: float, words: String, tint: Color, share := -1.0) -> void:
	var stop := pin(at)
	var held := _perch(at, top, clear)
	var inside := Rect2(Vector2.ZERO, SCREEN).has_point(stop)
	var way := arena.view.basis_xform(Vector2(0, arena.down)) if inside else stop - held
	_stone_at(held, way.normalized(), words, tint, 1.0, share)


# Where on screen a sign hangs.
func _perch(at: Vector2, top: float, clear: float) -> Vector2:
	var rise := arena.view.basis_xform(Vector2(0, -arena.down))
	var margin := Vector2(STONE, STONE) + Vector2(14, 14)
	return (pin(at) + rise * top + rise.normalized() * (clear + STONE + POINT)).clamp(margin, SCREEN - margin)


# A dark stone with an icon on it and a pointer. "share" fills its rim clockwise.
func _stone_at(at: Vector2, way: Vector2, words: String, tint: Color, seen := 1.0, share := -1.0) -> void:
	if not still:
		at -= way * (1.5 + 1.5 * sin(time * 5.0))
	var arrow := Transform2D(way.angle() - PI * 0.5, at)
	var stone := Transform2D(0, at)
	var plain := Color(1, 1, 1, seen)
	var lit := Color(tint, seen)
	draw_mesh(_arrow_edge, null, arrow, plain)
	draw_mesh(_stone_edge, null, stone, plain)
	draw_mesh(_arrow, null, arrow, lit)
	draw_mesh(_stone, null, stone, plain)
	draw_mesh(_stone_rim, null, stone, Color(tint, 0.35 * seen) if share >= 0.0 else lit)
	if share >= 0.0:
		var sheet := Pen.Sheet.new(self)
		sheet.arc(at, STONE * 1.02, 3.4, share, lit)
		sheet.draw(self)
	if words == Icon.GOLD:
		draw_mesh(_nugget, null, stone, plain)
	else:
		Type.draw(self, words, at - Vector2(0, STONE * 0.49), STONE * 0.98, lit, Type.MID)


# Where the target goes next: small and see-through, so it never looks like the real one.
func _preview(at: Vector2, words: String) -> void:
	var rise := arena.view.basis_xform(Vector2(0, -arena.down))
	var margin := Vector2(24, 24)
	var held := (pin(at) + rise * 8.0 + rise.normalized() * 24.0).clamp(margin, SCREEN - margin)
	var small := Transform2D(0, Vector2(0.7, 0.7), 0, held)
	draw_mesh(_stone_edge, null, small, Color(1, 1, 1, 0.5))
	draw_mesh(_stone_rim, null, small, Color(Look.GOOD, 0.7))
	Type.draw(self, words, held - Vector2(0, 5.4), 10.8, Color(Look.GOOD, 0.7), Type.MID)
