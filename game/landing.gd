## What a turn of the rock means for everybody who's at the controls, in their own colour. A ring on the ground is where it puts them,
## from the warning until they're down. During the warning an arrow beside them goes the way the canyon is about to, and once that turns,
## another one points down at their ring. Computers know anyway.
extends RefCounted

const Arena = preload("res://game/arena.gd")
const Blueprint = preload("res://game/blueprint.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Ink = preload("res://game/ink.gd")
const Look = preload("res://game/view/look.gd")
const Relief = preload("res://game/relief.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")

# How fast a mark runs to the next ledge when somebody moves on, so that the eye can follow it.
const HURRY := 22.0
const FADE := 0.12
# How long it stays for somebody who doesn't come down once the rock has turned.
const LINGERS := 0.8
# How far apart two of them stay that come down in the same place.
const APART := 46.0
# How far the ring reaches to either side, how flat it looks from the front, and how thick it is.
const REACH := 21.0
const FLAT := 0.4
const THICK := 6.5
# How far the arrow stays above the ring, how far it bobs, and how far below somebody's feet it is if nothing stops them.
const ABOVE := 9.0
const BOB := 5.0
const FALLS := 44.0
const RIM := 4.0
# From where to where an arrow goes round somebody, in radians, and how far from their middle. For a Roll it tips over beside them,
# clear of their body and their number. For a Swing it goes round in front of their feet.
const TIPS := Vector2(0.3, 1.5)
const TIPPED := 46.0
const TURNS := Vector2(-1.15, 1.15)
const TURNED := Vector2(34, 14)
# How often it sets off again in a second, and how far it goes each time.
const SWEEPS := 2.0
const SWEEP := 0.35
# How wide it is, how far its tip reaches to either side, and where along its line that begins.
const BAND := 3.8
const WING := 11.5
const NECK := 14
const POINTS := 20


## One person's.
class Mark:
	var id: int
	var at: Vector2
	## The middle of the fighter it belongs to.
	var whose: Vector2
	## How far to the side it stands, to make room for another one.
	var aside := 0.0
	## Whether anything stops them. If not, it's only the way they go.
	var lands := true
	## Whether it's on the ground of a canyon that lies on its back, seen from above.
	var lies := false
	var shade := 0.0
	var late := 0.0


var marks: Dictionary[int, Mark] = {}
var _side: Arena.Slice
var _time := 0.0
# The turn that's about to come, which way it goes, and how plainly that shows.
var _kind := Rules.World.NORMAL
var _way := 1
var _warns := 0.0


func tick(dt: float, series: Series) -> void:
	_time += dt
	var next := Blueprint.coming(series)
	if next:
		_side = next
	var due := next != null and series.arena.turn == null
	if due:
		_kind = series.coming
		_way = series.arena.way
	_warns = move_toward(_warns, float(due), dt / FADE)
	for i: int in series.fighters.size():
		var id := series.fighters[i].id
		var mark := _place(series, i, next, dt)
		if mark:
			mark.shade = minf(1.0, mark.shade + dt / FADE)
			marks[id] = mark
		elif id in marks:
			marks[id].shade -= dt / FADE
			if marks[id].shade <= 0.0:
				marks.erase(id)
	_make_room(series.arena, dt)


# Somebody's mark, brought up to date, or null if there's nothing to mark.
func _place(series: Series, i: int, next: Arena.Slice, dt: float) -> Mark:
	var arena := series.arena
	var body := series.fighters[i]
	var mark: Mark = marks.get(body.id)
	if series.phase != Series.Phase.PLAY or body.hp <= 0 or series.controls.seats[body.id].source == Controls.CPU:
		return null
	# When it falls onto its back, it's the landing that throws them, and by then the ground is there as well.
	var thrown := arena.turn != null and arena.turn.kind == Rules.World.TILT and arena.lies and arena.tilt >= Arena.SLAM
	if next or thrown:
		if not mark:
			mark = Mark.new()
			mark.id = body.id
			mark.at = body.pos
		mark.late = 0.0
	elif not mark or body.ground or mark.late >= LINGERS or mark.lies != arena.lies:
		return null
	else:
		mark.late += dt
	mark.lies = arena.lies
	mark.whose = body.center()
	if mark.lies:
		mark.at = arena.wrap_point(arena.turn.hung[i] + arena.turn.aside[i] if thrown else body.center())
		return mark
	var middle := Blueprint.middle(next, series, i) if next else body.center()
	# In the middle of the rock it makes way for them, and they stay where they are.
	var fall := Blueprint.drop(_side, arena, middle) if middle.is_finite() else Arena.WAY_OUT - Fighter.HALF_HEIGHT
	mark.lands = is_finite(fall)
	var feet := (middle if middle.is_finite() else body.center()) + Vector2(0, Fighter.HALF_HEIGHT)
	var goal := arena.wrap_point(feet + Vector2(0, fall if mark.lands else FALLS))
	mark.at = arena.wrap_point(Vector2(goal.x, mark.at.y + arena.delta(mark.at, goal).y * (1.0 - exp(-HURRY * dt))))
	return mark


# Two people who come down in the same place still see one each, side by side.
func _make_room(arena: Arena, dt: float) -> void:
	var pushes: Dictionary[int, float] = {}
	for one: Mark in marks.values():
		for other: Mark in marks.values():
			var gap := arena.delta(one.at, other.at)
			if one.id < other.id and absf(gap.x) < APART and absf(gap.y) < REACH:
				var push := (APART - absf(gap.x)) * (0.5 if gap.x >= 0.0 else -0.5)
				pushes[one.id] = pushes.get(one.id, 0.0) - push
				pushes[other.id] = pushes.get(other.id, 0.0) + push
	for mark: Mark in marks.values():
		mark.aside = lerpf(pushes.get(mark.id, 0.0), mark.aside, exp(-HURRY * dt))


## "spots" gives every place where a point of the map shows.
func paint(canvas: Ink, arena: Arena, spots: Callable, still: bool) -> void:
	var bob := 0.0 if still else BOB * (1.0 + sin(_time * 14.0))
	var gone := 0.5 if still else 1.0 - pow(1.0 - fmod(_time * SWEEPS, 1.0), 3.0)
	for mark: Mark in marks.values():
		var tint := Color(Ink.PAINT[mark.id], mark.shade)
		var rim := Color(Look.INK, mark.shade)
		var high := Relief.RISE * arena.relief.at(mark.at) if mark.lies else 0.0
		for at: Vector2 in spots.call(mark.at + Vector2(mark.aside, -high), REACH * 3.0):
			if mark.lands:
				_ring(canvas, at, tint, rim, 1.0 if mark.lies else FLAT)
			# During the warning there's an arrow already.
			var seen := 1.0 - _warns if mark.lands else 1.0
			if seen > 0.0:
				_arrow(canvas, at - Vector2(0, ABOVE + bob), Color(tint, tint.a * seen), Color(rim, rim.a * seen))
		if _warns > 0.0:
			for at: Vector2 in spots.call(mark.whose, TIPPED * 1.5):
				_round(canvas, at, (gone - 0.5) * SWEEP, Color(tint, tint.a * _warns), Color(rim, rim.a * _warns))


# An arrow the way the canyon is about to go. It gets plainer towards its tip, so it moves even in a still picture.
func _round(canvas: Ink, at: Vector2, push: float, tint: Color, rim: Color) -> void:
	var line := PackedVector2Array()
	var rolls := _kind == Rules.World.ROLL
	var turns := TIPS if rolls else TURNS
	for i: int in POINTS + 1:
		var turned := lerpf(turns.x, turns.y, float(i) / POINTS) + push
		if rolls:
			line.append(at + Vector2(sin(turned) * _way, -cos(turned)) * TIPPED)
		else:
			line.append(at + Vector2(0, Fighter.HALF_HEIGHT) + Vector2(sin(turned) * _way, cos(turned)) * TURNED)
	for out: float in [RIM, 0.0]:
		var ink := rim if out else tint
		var edge := PackedVector2Array()
		var shades := PackedColorArray()
		for i: int in NECK + 1:
			var way := (line[i + 1] - line[maxi(i - 1, 0)]).normalized()
			var spot := line[i] - (way * out if i == 0 else Vector2.ZERO)
			edge.append(spot + way.orthogonal() * (BAND + out))
			edge.append(spot - way.orthogonal() * (BAND + out))
			shades.append(Color(ink, ink.a * smoothstep(-0.25, 0.6, float(i) / NECK)))
		for i: int in NECK:
			canvas.draw_primitive([edge[i * 2], edge[i * 2 + 2], edge[i * 2 + 3], edge[i * 2 + 1]],
				[shades[i], shades[i + 1], shades[i + 1], shades[i]], [])
		var on := (line[-1] - line[NECK]).normalized()
		var base := line[NECK] - on * out
		var side := on.orthogonal() * (WING + out * 1.8)
		canvas.draw_colored_polygon([base + side, line[-1] + on * out * 1.8, base - side], ink)

func _ring(canvas: Ink, middle: Vector2, tint: Color, rim: Color, flat: float) -> void:
	var edge := PackedVector2Array()
	for i: int in 33:
		edge.append(middle + Vector2.from_angle(TAU * i / 32.0) * Vector2(REACH, REACH * flat))
	canvas.draw_colored_polygon(edge.slice(1), Color(rim, rim.a * 0.55))
	canvas.draw_polyline(edge, rim, THICK + RIM * 1.5, true)
	canvas.draw_polyline(edge, tint, THICK, true)


func _arrow(canvas: Ink, tip: Vector2, tint: Color, rim: Color) -> void:
	for out: float in [RIM, 0.0]:
		var half := PackedVector2Array([Vector2(14.0 + out * 1.8, -15.0 - out), Vector2(6.0 + out, -15.0 - out), Vector2(6.0 + out, -29.0 - out)])
		var shape := PackedVector2Array([tip + Vector2(0, out * 1.6)])
		for corner: Vector2 in half:
			shape.append(tip + corner)
		for i: int in half.size():
			shape.append(tip + half[-1 - i] * Vector2(-1, 1))
		canvas.draw_colored_polygon(shape, rim if out else tint)
