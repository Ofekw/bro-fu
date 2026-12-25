extends Node2D
## What the HUD pins to the fight: everyone's marker, where their next shot goes, and signs
## for whatever is worth running to.
##
## It draws again every tick, so shapes that don't change are cut once and kept.

const Arena = preload("res://game/arena.gd")
const Badge = preload("res://game/ui/badge.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Marker = preload("res://game/ui/marker.gd")
const Objective = preload("res://game/objective.gd")
const Pen = preload("res://game/ui/pen.gd")
const Powers = preload("res://game/powers.gd")
const Series = preload("res://game/series.gd")
const Spread = preload("res://game/ui/spread.gd")
const Type = preload("res://game/ui/type.gd")

const SCREEN := Vector2(1280, 720)
# Where the score sits during a fight. Signs hang below it, and nobody's skull lands on it.
const SCORE := Rect2(330, 0, 620, 57)
# From the feet to just over the tallest fighter's head, in world pixels, and what that is for a head
# hopping about on its own.
const HEAD := 46.0
const BALL := 26.0
# From there to the near edge of a marker, on screen.
const LIFT := 6.0
# A marker's size with the camera all the way back, and its stone's while a fight or a return begins.
const FAR := 0.8
const BIG := 1.6
# How long a marker stays where its fighter went down, how far it may move from there so it hides
# nobody who is still fighting, and the gap it leaves beside them.
const DOWN := 1.1
const ASIDE := 110.0
const CLEAR := 6.0
# How solid a kit stays over a shot or another fighter, and a skull over someone still fighting.
const HIDDEN := 0.75
const GHOST := 0.55
# How far out the aim dart flies: past the fighter in world pixels, then a gap on screen. It goes
# around the marker with this much air, and a shot knocks it back.
const ARM := 24.0
const REACH := 30.0
const AROUND := 9.0
const RECOIL := 10.0
# How long a power takes from the gong to its new holder.
const FLIGHT := 0.24
const FLIER := 18.0
# A world prize that's about to hit. How long its sign takes to reach whoever took it, how long it stays
# there, how long it takes on to its ring on the board, and how big it is over their head.
const JUMP := 0.16
const STAY := 0.08
const LEAP := 0.26
const CARRIED := 1.4
# How far the ring around someone who can catch a hopping head is from their middle, in world pixels.
const CATCH := 34.0
# Signs, how long the gong rings, how far over the piñata its sign hangs and how big the sign is once the
# prize is flying about.
const STONE := 16.0
const POINT := 10.0
const RING := 0.7
const OVER := 5.0
const LOOSE := 1.25
# How much of a sign goes when a marker is in front of it. The loose prize stays plain, because that's when
# everyone is after it.
const FADE := 0.65
const FADE_LOOSE := 0.25


# A marker, and what it takes to hang it over its fighter.
class Mark extends Marker:
	# Where they stand in the arena, which way is down for them and how far up their marker starts.
	var feet := Vector2.ZERO
	var down := 1
	var tall := HEAD
	var head := Vector2.ZERO
	# From the head to where the marker hangs when nobody else is near. Only this part is eased.
	var home := Vector2.ZERO
	# Hanging beyond the feet, because the screen ends over the head.
	var low := false
	# Which way is out, away from the fighter: -1 is up the screen.
	var out := -1
	var placed := false
	# How long their gun takes to recover, and the time since it did.
	var reload := 1.0
	var armed := 0.0
	# Where the dart is, and how far it's out of its usual place to clear the marker.
	var dart := Vector2.ZERO
	var past := 0.0
	var dart_seen := 1.0
	# Time since they took their power, and where on screen they took it from.
	var held := INF
	var held_from := Vector2.ZERO
	# Counts down while their stone is big.
	var named := 0.0
	# Time since they went down, and where their marker moved to for it.
	var gone := INF
	var aside := Vector2.ZERO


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
# Where the board shows a world effect.
var ring := Vector2(SCREEN.x * 0.5, 24)
var _marks: Array[Mark] = []
var _spread := Spread.new()
var _puffs: Array[Puff] = []
# Rings opening where a gong has just rung or a piñata has burst, and the time since the prize's sign jumped.
var _rung := 0.0
var _rung_at := Vector2.ZERO
var _jolt := INF
# Where the prize's sign hangs. By the time anyone hears who took the prize, it has moved on.
var _hung := Vector2.ZERO
# Who took the world prize that's about to hit, and where its sign was hanging.
var _bringer := 0
var _brought_from := Vector2.ZERO
# How far beyond a head a sign hangs, so a marker fits under it.
var _room := 0.0
var _darts: Array[ArrayMesh] = []
var _dart_core: ArrayMesh
var _arrow: ArrayMesh
var _arrow_edge: ArrayMesh
var _stone: ArrayMesh
var _stone_edge: ArrayMesh
var _stone_rim: ArrayMesh
var _stone_lit: ArrayMesh
var _bar: ArrayMesh


func _init() -> void:
	var dart := PackedVector2Array([Vector2(8, 0), Vector2(-5, 6.6), Vector2(-2, 0), Vector2(-5, -6.6)])
	for id: int in 4:
		_marks.append(Mark.new(id))
		_darts.append(_cut(dart, Look.CREW[id][0], 2.0))
	_dart_core = _cut(Transform2D(0, Vector2(0.5, 0.42), 0, Vector2(0.8, 0)) * dart, Look.PAPER)
	var arrow := PackedVector2Array([Vector2(-STONE * 0.5, STONE - 1.0), Vector2(STONE * 0.5, STONE - 1.0), Vector2(0, STONE + POINT)])
	_arrow = _cut(arrow, Color.WHITE)
	_arrow_edge = _cut(arrow, Color(Look.INK, 0.0), 2.4)
	var stone := Badge.ring(1, Vector2.ZERO, STONE)
	_stone = _cut(stone, Look.NAVY)
	_stone_edge = _cut(stone, Color(Look.INK, 0.0), 2.4)
	var rim := Pen.Sheet.new()
	rim.frame(stone, Color.WHITE, 2.8)
	_stone_rim = rim.bake()
	var lit := Pen.Sheet.new()
	lit.gem(stone, Color.WHITE, Color(0.72, 0.72, 0.86))
	_stone_lit = lit.bake()
	var gold := Pen.Sheet.new()
	Marker.put_gold(gold, 13.5)
	_bar = gold.bake()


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
	_jolt = INF
	for body: Fighter in series.fighters:
		_enter(body, series.queue_opens_at() + 0.3)


func hear(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	match kind:
		&"return":
			_enter(_body(actor), 1.0)
		&"cast":
			_marks[actor].reload = maxf(_body(actor).cooldown, 0.05)
		&"pickup":
			# The gong still holds what they're taking. It's cleared right after this.
			var prize := arena.special()
			if prize.power:
				_marks[actor].held = 0.0
				_marks[actor].held_from = _source()
			if prize.shield:
				_puff(Icon.SHIELD, Look.PAPER, 20.0, at, 0.7, actor)
		&"omen":
			# Nobody brings the end of an effect. The board warns of that one.
			if actor >= 0:
				_bringer = actor
				_brought_from = _source()
		&"ko":
			_fall(_marks[target], at)
			# With nobody left to catch it, their teammate's head is out too.
			for body: Fighter in series.fighters:
				if body.head and not _in_play(body):
					_fall(_marks[body.id], body.head.pos)
		&"pop":
			# Their head comes off and hops on, so they need their marker back.
			_enter(_body(actor), 1.1)
		&"fizzle":
			_fall(_marks[actor], at)
		&"point":
			if series.mode == Series.Mode.RUN:
				_puff("+1", Look.CREW[actor][0], 20.0, at, 0.7)
		&"gong":
			_ring_out(at if series.pinata else at - Vector2(0, 28))
		&"whack":
			_jolt = 0.0
			if not value:
				_ring_out(at)


# Where on screen a prize comes from: out of its piñata, or from the sign over its gong.
func _source() -> Vector2:
	return pin(series.pinata.pos) if series.pinata else _hung


# The prize is there to be had, from here.
func _ring_out(at: Vector2) -> void:
	_rung = 1.0
	_rung_at = at
	_jolt = 0.0


# A new marker for someone who joins the fight, its stone big for this long.
func _enter(body: Fighter, big: float) -> void:
	var mark := Mark.new(body.id)
	mark.named = big
	_marks[body.id] = mark


# Whoever goes down leaves their marker behind for a moment, with a skull in place of their shots.
# It hangs over them, or in the nearest spot where it hides nobody.
func _fall(mark: Mark, middle: Vector2) -> void:
	mark.feet = middle + Vector2(0, 16 * mark.down)
	mark.holds = Marker.Holds.SKULL
	mark.gone = 0.0
	mark.power = ""
	mark.opened = 0.0
	mark.rim = true
	mark.named = 0.0
	mark.bump = 0.6
	mark.seen = 1.0
	_size(mark)
	var hang := _hang(mark)
	mark.out = 1 if hang.y > 1.0 else -1
	_put_down(mark, hang)
	var taken := _taken(mark.id)
	taken.append(SCORE)
	var box := mark.box()
	# It can slip past anything in its way to the left, to the right or away from the ground.
	var across := [0.0]
	var up := [0.0]
	for space: Rect2 in taken:
		across.append_array([space.position.x - CLEAR - box.end.x, space.end.x + CLEAR - box.position.x])
		up.append(minf(0.0, space.position.y - CLEAR - box.end.y) if mark.out < 0 else maxf(0.0, space.end.y + CLEAR - box.position.y))
	var steps: Array[Vector2] = []
	for x: float in across:
		for y: float in up:
			if maxf(absf(x), absf(y)) <= ASIDE:
				steps.append(Vector2(x, y))
	steps.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length_squared() < b.length_squared())
	var least := INF
	for step: Vector2 in steps:
		_put_down(mark, hang + step)
		var hidden := 0.0
		for space: Rect2 in taken:
			hidden += mark.box().intersection(space).get_area()
		if hidden < least:
			least = hidden
			mark.aside = step
		if not hidden:
			break


# The parts of the screen a knocked-out player's marker should leave alone: everyone still
# fighting, their markers, and the markers of the others who are out.
func _taken(id: int, others_out := true) -> Array[Rect2]:
	var spaces: Array[Rect2] = []
	for other: Fighter in series.fighters:
		if other.id == id:
			continue
		var theirs := _marks[other.id]
		if _in_play(other):
			spaces.append(_space(other))
		if theirs.placed and (_in_play(other) or (others_out and theirs.gone < DOWN)):
			spaces.append(theirs.box())
	return spaces


# Hangs a marker this far from its head, kept on screen, without moving anyone else's.
func _put_down(mark: Mark, hang: Vector2) -> void:
	var edge := mark.half + Vector2.ONE * Spread.EDGE
	mark.home = hang
	mark.placed = true
	mark.at = (mark.head + hang).clamp(edge, SCREEN - edge)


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


func _human(body: Fighter) -> bool:
	return series.controls.seats[body.id].source != Controls.CPU


# Up and fighting, or down to a head that somebody can still catch.
func _in_play(body: Fighter) -> bool:
	return body.hp > 0 or (body.head != null and series.teammate(body) != null)


# Where a point in the arena is on screen.
func pin(point: Vector2) -> Vector2:
	return arena.on_screen(point)


# How much of the screen a fighter covers, or their head if that's all there is.
func _space(body: Fighter) -> Rect2:
	var half := arena.view.basis_xform(Vector2(13, 13 if body.head else 20)).abs()
	return Rect2(pin(body.head.pos if body.head else body.center()) - half, half * 2.0)


# Whether anyone still in the fight, or their marker, is in this part of the screen.
func anyone_in(area: Rect2) -> bool:
	return series.fighters.any(func(body: Fighter) -> bool:
		return _in_play(body) and (area.intersects(_space(body)) or area.intersects(_marks[body.id].box())))


func tick(dt: float) -> void:
	time += dt
	_rung = maxf(0.0, _rung - dt / RING)
	_jolt += dt
	for puff: Puff in _puffs:
		puff.age += dt
	_puffs = _puffs.filter(func(puff: Puff) -> bool: return puff.age < puff.life)
	for body: Fighter in series.fighters:
		var mark := _marks[body.id]
		mark.tick(dt, still)
		if body.hp > 0:
			_follow(body, mark, dt)
		elif _in_play(body):
			_follow_head(body.head, mark, dt)
		else:
			mark.gone += dt
	_place(dt)
	if arena.special():
		_hung = _over_prize()
	queue_redraw()


# Before the controls open. It's the time to find yourself and see which gun this map gives everyone.
func _waiting() -> bool:
	return series.phase == Series.Phase.READY and series.clock < series.queue_opens_at()


# Everything the marker of a living fighter shows.
func _follow(body: Fighter, mark: Mark, dt: float) -> void:
	var waiting := _waiting()
	mark.feet = body.pos + Vector2(0, body.settle)
	mark.down = body.down
	mark.capacity = body.capacity
	mark.take(body.ammo)
	var bare := not body.ammo and series.rules.fists
	if bare and mark.holds == Marker.Holds.SHOTS and not still:
		mark.bump = 0.6
	mark.holds = Marker.Holds.GOLD if series.carrying(body) else Marker.Holds.FISTS if bare else Marker.Holds.SHOTS
	if body.windup > 0.0:
		# The raised fist and the arrowheads in front of it say the rest.
		mark.holds = Marker.Holds.NOTHING
	mark.gun_left = not body.unarmed
	mark.armed = mark.armed + dt if series.shot_ready(body) else 0.0
	mark.named = maxf(0.0, mark.named - dt)
	var landed := mark.held < FLIGHT
	mark.held += dt
	if mark.held >= FLIGHT or still:
		# In the fight, only a gun the others don't have is news.
		mark.power = Icon.POWERS[Powers.family(body.power)] if waiting or (body.power != series.gun and not bare) else ""
		if landed:
			mark.bump = 0.5
	# Only people need to know when they can dash again.
	var ready := body.recharge <= 0.0 or not _human(body)
	if ready and not mark.rim:
		mark.flash = Marker.FLASH
	mark.rim = ready


# A head keeps its owner's marker, big at first so they find themselves again, and nothing beside it.
func _follow_head(head: Fighter.Head, mark: Mark, dt: float) -> void:
	mark.down = int(head.down)
	mark.feet = head.pos + Vector2(0, Fighter.Head.HALF.y * head.down)
	mark.tall = BALL
	mark.holds = Marker.Holds.NOTHING
	mark.named = maxf(0.0, mark.named - dt)


# How close the camera is, from 0 to 1. Markers get a little smaller as it pulls back, though never
# as fast as the fighters.
func _near() -> float:
	return clampf(inverse_lerp(0.5, 1.0, arena.view.get_scale().x), 0.0, 1.0)


func _size(mark: Mark, dt := INF) -> void:
	mark.zoom = lerpf(FAR, 1.0, _near())
	mark.grow = lerpf(1.0, BIG, smoothstep(0.0, 0.16, mark.named))
	mark.measure(dt)


# How far from the head a marker hangs when nobody is near: beyond it, or beyond the feet where
# the screen ends over the head.
func _hang(mark: Mark) -> Vector2:
	var way := arena.view.basis_xform(Vector2(0, -mark.down)).normalized()
	mark.head = pin(mark.feet - Vector2(0, mark.tall * mark.down))
	var goal := way * lerpf(LIFT + mark.half.y, mark.half.x + 8.0, absf(way.x))
	var tip := mark.head.y + goal.y + signf(way.y) * mark.half.y
	var edge := Spread.EDGE + (10.0 if mark.low else 0.0)
	mark.low = tip < edge or tip > SCREEN.y - edge
	return pin(mark.feet) - way * (LIFT + mark.half.y) - mark.head if mark.low else goal


# Hangs the marker of everyone still in the fight beyond their head, then keeps those off each other. The
# markers of whoever is out fit in around them, so they never push a living one away.
func _place(dt: float) -> void:
	_room = LIFT + Marker.TALL * lerpf(FAR, 1.0, _near()) + 3.0
	var rows: Array[Spread.Row] = []
	for body: Fighter in series.fighters:
		if not _in_play(body):
			continue
		var mark := _marks[body.id]
		_size(mark, dt)
		mark.home = mark.home.lerp(_hang(mark), 1.0 if still or not mark.placed else 1.0 - exp(-dt * 22.0))
		mark.placed = true
		mark.at = mark.head + mark.home
		mark.out = 1 if mark.home.y > 1.0 else -1
		rows.append(mark)
	_spread.settle(rows, -arena.down, SCREEN)
	for body: Fighter in series.fighters:
		var mark := _marks[body.id]
		var hides := false
		if body.hp > 0:
			# Only the kit gets out of the way of a shot in flight or another fighter. The shots
			# everyone fires before the controls open hurt nobody.
			var kit := mark.kit()
			hides = not _waiting() and series.pulses.any(func(shot: Series.Cast.Pulse) -> bool: return shot.live() and kit.grow(10.0).has_point(pin(shot.pos))) \
				or series.fighters.any(func(other: Fighter) -> bool: return other != body and _in_play(other) and kit.intersects(_space(other)))
			mark.dart = _aim(body, mark, dt)
			var crowded := series.fighters.any(func(other: Fighter) -> bool: return other != body and other.hp > 0 and _space(other).has_point(mark.dart))
			mark.dart_seen = move_toward(mark.dart_seen, 0.6 if crowded else 1.0, dt / 0.12)
		elif mark.gone < DOWN:
			_size(mark, dt)
			var hang := _hang(mark)
			mark.out = 1 if hang.y > 1.0 else -1
			_put_down(mark, hang + mark.aside)
			# Shots don't dim a skull. The one that made it is often still passing.
			var box := mark.box()
			hides = _taken(mark.id, false).any(func(space: Rect2) -> bool: return box.intersects(space))
		var least := HIDDEN if body.hp > 0 else GHOST
		mark.seen = move_toward(mark.seen, least if hides else 1.0, dt / 0.12)


# Where the dart is. It slides out as the gun recovers, and around the marker when they aim over it.
func _aim(body: Fighter, mark: Mark, dt: float) -> Vector2:
	var middle := pin(body.center() + Vector2(0, body.settle))
	var way := arena.view.basis_xform(body.aim)
	var away := way.length() * ARM + REACH
	way = way.normalized()
	var past := 0.0
	var box := mark.box().grow(AROUND)
	if box.has_point(middle + way * away):
		# Out to where this way leaves the marker.
		var corner := Vector2(box.end.x if way.x > 0.0 else box.position.x, box.end.y if way.y > 0.0 else box.position.y) - middle
		past = minf(corner.x / way.x if way.x else INF, corner.y / way.y if way.y else INF) - away
	mark.past = past if still else lerpf(mark.past, past, 1.0 - exp(-dt * 22.0))
	away += mark.past - RECOIL * clampf(body.cooldown / mark.reload, 0.0, 1.0)
	return (middle + way * away).clamp(Vector2(12, 12), SCREEN - Vector2(12, 12))


# A power's color, lifted where it's too deep to read over dark rock.
static func _tint(family: int) -> Color:
	var deep: Color = Look.POWER[family]
	return deep.lerp(Look.PAPER, maxf(0.0, 0.62 - deep.get_luminance()) * 1.7)


func _draw() -> void:
	if not series or not arena:
		return
	_signs()
	for body: Fighter in series.fighters:
		if not _in_play(body):
			continue
		if body.head:
			_catch(body)
		if _human(body):
			_arrival(body)
			if body.hp > 0 and body.windup <= 0.0:
				_dart(body, _marks[body.id])
	for puff: Puff in _puffs:
		_float(puff)
	for body: Fighter in series.fighters:
		var mark := _marks[body.id]
		if not _in_play(body) and mark.gone < DOWN:
			mark.draw(self, 1.0 - smoothstep(0.6, 1.0, mark.gone / DOWN))
	_omen()
	# Last, so nothing ever hides the marker of someone still in the fight.
	for body: Fighter in series.fighters:
		if _in_play(body):
			_marks[body.id].draw(self)
			_fly(body, _marks[body.id])


func _float(puff: Puff) -> void:
	var share := puff.age / puff.life
	var seen := 1.0 - smoothstep(0.6, 1.0, share)
	var rise := 0.0 if still else 1.0 - pow(1.0 - share, 3.0)
	var zoom := 1.0 if still else 1.0 + 0.6 * exp(-puff.age * 22.0)
	var at := pin(puff.at) - Vector2(0, 40.0 + 30.0 * rise)
	if puff.who >= 0 and _marks[puff.who].placed:
		var mark := _marks[puff.who]
		at = mark.at + Vector2(0, mark.out * (mark.half.y + puff.size * 0.5 + 5.0 + 4.0 * rise))
	var half := Type.width(puff.words, puff.size) * 0.5 + 6.0
	at.x = clampf(at.x, half, SCREEN.x - half)
	at.y = clampf(at.y, puff.size, SCREEN.y - puff.size)
	draw_set_transform_matrix(Transform2D(Vector2(zoom, 0), Vector2(-Pen.LEAN * zoom, zoom), at))
	Type.draw(self, puff.words, Vector2(0, -puff.size * 0.5), puff.size, Color(puff.tint, seen), Type.MID,
		maxf(2.2, puff.size * 0.12), Color(Look.INK, seen))
	draw_set_transform_matrix(Transform2D.IDENTITY)


# A power on its way from the gong to its place beside the stone of whoever took it.
func _fly(body: Fighter, mark: Mark) -> void:
	if still or mark.held >= FLIGHT or not body.power:
		return
	var share := mark.held / FLIGHT
	var zoom := 1.0 + 0.5 * sin(PI * share)
	draw_set_transform(mark.held_from.lerp(mark.gun(), share * share * (3.0 - 2.0 * share)), 0.0, Vector2(zoom, zoom))
	var family := Powers.family(body.power)
	Type.draw(self, Icon.POWERS[family], Vector2(0, -FLIER * 0.5), FLIER, _tint(family), Type.MID, 2.2, Look.INK)
	draw_set_transform_matrix(Transform2D.IDENTITY)


# Who can catch a hopping head. The ring around them fills as its owner winds up a leap, and once it's
# full, letting go sends the head flying to them.
func _catch(body: Fighter) -> void:
	var mate := series.teammate(body)
	var tint: Color = Look.CREW[body.id][0]
	if body.head.windup >= 1.0 and not still:
		tint = tint.lerp(Look.HOT, 0.5 + 0.5 * sin(time * 20.0))
	var at := pin(mate.center() + Vector2(0, mate.settle))
	var reach := arena.view.basis_xform(Vector2(CATCH, 0)).length()
	var sheet := Pen.Sheet.new(self)
	sheet.arc(at, reach + 1.5, 7.0, 1.0, Color(Look.INK, 0.55))
	sheet.arc(at, reach, 4.0, 1.0, Color(tint, 0.3))
	sheet.arc(at, reach, 4.0, body.head.windup, tint)
	sheet.draw(self)


# The sign of a world prize that's about to hit. It jumps from the gong to whoever took it, so everyone
# sees who and what, then flies into its ring on the board. That ring fills until the world changes.
func _omen() -> void:
	var since := Series.HEADS_UP - series.coming_in
	var leap := clampf((since - JUMP - STAY) / LEAP, 0.0, 1.0)
	if not series.coming or series.phase != Series.Phase.PLAY or leap >= 1.0:
		return
	var mark := _marks[_bringer]
	var reach := STONE * CARRIED + 6.0
	var at := mark.at + Vector2(0, mark.out * (mark.half.y + reach))
	if not Rect2(Vector2.ZERO, SCREEN).grow(-reach).has_point(at):
		# The screen ends there, so it goes beside their marker.
		at = mark.at + Vector2((mark.half.x + reach) * (1.0 if mark.at.x < SCREEN.x * 0.5 else -1.0), 0)
	var zoom := CARRIED
	if not still:
		var jump := smoothstep(0.0, JUMP, since)
		at = _brought_from.lerp(at, jump).lerp(ring, leap * leap)
		zoom = lerpf(lerpf(1.0, CARRIED, jump), 1.1, leap * leap)
	_stone_at(at, Vector2.ZERO, Icon.world(series.coming), Look.NEON_PINK, 1.0, -1.0, zoom, true)


# Which way the next shot goes. White at its heart means the gun is ready.
func _dart(body: Fighter, mark: Mark) -> void:
	if series.phase > Series.Phase.PLAY or _waiting() or series.carrying(body):
		return
	var ready := series.shot_ready(body)
	var zoom := 1.0 + 0.6 * exp(-mark.armed * 16.0) if ready and not still else 1.0
	# A punch or a thrown gun goes where it points too.
	var seen := mark.dart_seen * (1.0 if ready else 0.6 if body.ammo or series.rules.fists else 0.4)
	var spot := Transform2D(arena.view.basis_xform(body.aim).angle(), Vector2(zoom, zoom), 0, mark.dart)
	draw_mesh(_darts[body.id], null, spot, Color(1, 1, 1, seen))
	if ready:
		draw_mesh(_dart_core, null, spot, Color(1, 1, 1, seen))


# Your own shape closes in on your fighter and lands as the controls open, or on your head if that's all
# that is left of you.
func _arrival(body: Fighter) -> void:
	var share := -1.0
	var from := 190.0
	var to := 34.0
	var middle := body.center() + Vector2(0, body.settle)
	if body.head:
		share = (Fighter.Head.LIFE - body.head.left) / Fighter.Head.LOOSE
		from = 120.0
		to = 22.0
		middle = body.head.pos
	elif series.phase == Series.Phase.READY:
		share = series.clock / series.queue_opens_at()
	elif body.entry > 0.0:
		share = 1.0 - body.entry / Fighter.ENTRY_TIME
	elif series.phase == Series.Phase.PLAY and series.elapsed < 0.25:
		share = 1.0 + series.elapsed
	if share < 0.0 or share > 1.25 or still:
		return
	var at := pin(middle)
	var closing := minf(share, 1.0)
	var size := lerpf(from, to, 1.0 - pow(1.0 - closing, 2.2))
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
	# Until a world prize hits, the sign to watch is the one with whoever took it.
	if prize and not series.coming:
		_prize(prize)
	var job := series.job
	if not job:
		return
	match series.mode:
		Series.Mode.PAY:
			if not job.carrier:
				_sign(job.cash, _perch(job.cash, 14.0, 5.0), Icon.GOLD, Look.GOLD[1])
		Series.Mode.RUN:
			_sign(job.target, _perch(job.target, Objective.GATE_HEIGHT, 5.0), Icon.GATE, Look.GOOD)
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
			_sign(job.target, _perch(job.target, HEAD, _room), Icon.CLASH if job.owner == Objective.CONTESTED else Icon.ROCK, tint, job.remaining / Objective.CHANGE)
			if job.remaining <= 1.5:
				_preview(job.preview, Icon.ROCK)


# What the prize is. The sign is up while it charges, small and dark, so everyone can see what is coming
# and where. Its rim fills until the gong rings, then it jumps to full size and lights up. For a piñata the
# rim is in pieces, one for each hit it takes, and once it has burst the sign flies along with the prize.
func _prize(prize: Arena.Pickup) -> void:
	var family := Powers.family(prize.power)
	var tint: Color = Look.NEON_PINK if prize.world else _tint(family) if prize.power else Look.PAPER
	var words: String = Icon.world(prize.world) if prize.world else Icon.POWERS[family] if prize.power else Icon.SHIELD
	var hung := series.pinata
	var at := hung.pos if hung else prize.pos
	# A piñata carries its own sign, so it only needs one here when that's out of sight.
	if hung and Rect2(Vector2.ZERO, SCREEN).has_point(pin(at)) and not SCORE.has_point(pin(at)):
		if hung.hanging() and not still:
			_waves(tint)
		return
	if prize.cooldown > 0.0:
		_sign(at, _hung, words, tint, 1.0 - prize.cooldown / prize.charge_time, 0.8)
		return
	var flies := hung and hung.loose
	var zoom := LOOSE if flies else 1.0
	if not still:
		zoom += 0.6 * exp(-_jolt * 14.0) + (0.1 * sin(time * 12.0) if zoom > 1.0 else 0.0)
		_waves(tint)
	if hung and not flies:
		_sign(at, _hung, words, tint, float(hung.bands) / Series.Pinata.BANDS, zoom, true, Series.Pinata.BANDS)
	else:
		_sign(at, _hung, words, tint, -1.0, zoom, true, 1, FADE_LOOSE if flies else FADE)


# Rings opening from where the prize has just become there for the taking.
func _waves(tint: Color) -> void:
	if _rung <= 0.0:
		return
	var sheet := Pen.Sheet.new(self)
	for k: int in 2:
		var wave := clampf((1.0 - _rung) * 1.4 - k * 0.25, 0.0, 1.0)
		if wave > 0.0:
			sheet.frame(Badge.ring(1, pin(_rung_at), 26.0 + 110.0 * wave), Color(tint, pow(1.0 - wave, 1.5)), 6.0 * (1.0 - wave) + 1.0)
	sheet.draw(self)


# Where the prize's sign hangs: over the gong, or over the piñata wherever that swings or flies.
func _over_prize() -> Vector2:
	if series.pinata:
		return _perch(series.pinata.pos, Series.Pinata.RADIUS, OVER)
	return _perch(arena.special().pos, HEAD, _room)


# A sign for something at this spot in the arena. It hangs where _perch puts it and points at that thing,
# which may be off the screen or behind the score. "fade" is how much of it goes behind a marker.
func _sign(at: Vector2, held: Vector2, words: String, tint: Color, share := -1.0, zoom := 1.0, lit := false, pieces := 1, fade := FADE) -> void:
	var stop := pin(at)
	var way := arena.view.basis_xform(Vector2(0, arena.down)).normalized()
	if not Rect2(Vector2.ZERO, SCREEN).has_point(stop) or way.dot(stop - held) < -STONE:
		way = held.direction_to(stop)
	# It gets out of the way of any marker in front of it.
	var space := Rect2(held, Vector2.ZERO).grow(STONE)
	var hidden := 0.0
	for body: Fighter in series.fighters:
		if _in_play(body):
			hidden += space.intersection(_marks[body.id].box()).get_area()
	_stone_at(held, way, words, tint, 1.0 - fade * clampf(hidden / 260.0, 0.0, 1.0), share, zoom, lit, pieces)


# Where on screen the sign for something hangs. "top" is how tall that thing is in world pixels, and "clear"
# the gap above it on screen. Near the edge of the screen the sign waits there.
func _perch(at: Vector2, top: float, clear: float) -> Vector2:
	var rise := arena.view.basis_xform(Vector2(0, -arena.down))
	return _off_score(pin(at) + rise * top + rise.normalized() * (clear + STONE + POINT), STONE, 14.0)


# Keeps something round this far from the edges of the screen, and below the score.
func _off_score(at: Vector2, size: float, edge: float) -> Vector2:
	var margin := Vector2.ONE * (size + edge)
	at = at.clamp(margin, SCREEN - margin)
	if SCORE.grow(size).has_point(at):
		at.y = SCORE.end.y + size + 2.0
	return at


# A stone with an icon on it, dark unless "lit", and a pointer if it has a way to point. "share" fills its
# rim clockwise, in this many pieces. It grows from the tip of its pointer, and only bobs at full size.
func _stone_at(at: Vector2, way: Vector2, words: String, tint: Color, seen := 1.0, share := -1.0, zoom := 1.0, lit := false, pieces := 1) -> void:
	at += way * (STONE + POINT) * (1.0 - zoom)
	if not still and zoom >= 1.0:
		at -= way * (1.5 + 1.5 * sin(time * 5.0))
	var arrow := Transform2D(way.angle() - PI * 0.5, Vector2.ZERO)
	var plain := Color(1, 1, 1, seen)
	var strong := Color(tint, seen)
	draw_set_transform(at, 0.0, Vector2(zoom, zoom))
	if way:
		draw_mesh(_arrow_edge, null, arrow, plain)
	draw_mesh(_stone_edge, null, Transform2D.IDENTITY, plain)
	if way:
		draw_mesh(_arrow, null, arrow, strong)
	draw_mesh(_stone_lit if lit else _stone, null, Transform2D.IDENTITY, strong if lit else plain)
	var rim := Look.PAPER if lit else tint
	draw_mesh(_stone_rim, null, Transform2D.IDENTITY, Color(rim, 0.35 * seen if share >= 0.0 else seen))
	if share >= 0.0:
		var sheet := Pen.Sheet.new(self)
		var gap := 0.05 if pieces > 1 else 0.0
		for k: int in pieces:
			var from := float(k) / pieces
			sheet.arc(Vector2.ZERO, STONE * 1.02, 3.4, clampf(share - from, 0.0, 1.0 / pieces) - gap, Color(rim, seen), from + gap * 0.5)
		sheet.draw(self)
	if words == Icon.GOLD:
		draw_mesh(_bar, null, Transform2D.IDENTITY, plain)
	else:
		Type.draw(self, words, Vector2(0, -STONE * 0.49), STONE * 0.98, Color(Look.INK, seen) if lit else strong, Type.MID)
	draw_set_transform_matrix(Transform2D.IDENTITY)


# Where the target goes next: small and see-through, so it never looks like the real one.
func _preview(at: Vector2, words: String) -> void:
	var rise := arena.view.basis_xform(Vector2(0, -arena.down))
	var held := _off_score(pin(at) + rise * 8.0 + rise.normalized() * 24.0, STONE * 0.7, 12.8)
	var small := Transform2D(0, Vector2(0.7, 0.7), 0, held)
	draw_mesh(_stone_edge, null, small, Color(1, 1, 1, 0.5))
	draw_mesh(_stone_rim, null, small, Color(Look.GOOD, 0.7))
	Type.draw(self, words, held - Vector2(0, 5.4), 10.8, Color(Look.GOOD, 0.7), Type.MID)
