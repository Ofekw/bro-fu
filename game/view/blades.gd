## Stand-in swords until the stage has real beams of light: lines in their owner's color over either view. In the 3D one
## the bros hold their own, and have an outline without it.
extends Node2D

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Look = preload("res://game/view/look.gd")
const Series = preload("res://game/series.gd")
const Sword = preload("res://game/sword.gd")
const SPARK := 0.2

var series: Series
var in_3d := false
# How much longer each one's sword lights up after they've called it, and where blades have just met.
var _flash: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _sparks: Array[Vector3] = []


func show_match(bout: Series) -> void:
	series = bout
	_flash.fill(0.0)
	_sparks.clear()
	if series and not series.event.is_connected(_event):
		series.event.connect(_event)
	queue_redraw()


func _event(kind: StringName, actor: int, _target: int, at: Vector2, _value: int) -> void:
	match kind:
		&"whistle":
			_flash[actor] = 0.5
		&"clash", &"parry":
			_sparks.append(Vector3(at.x, at.y, SPARK))


func _process(dt: float) -> void:
	if not series:
		return
	for i: int in _flash.size():
		_flash[i] = maxf(0.0, _flash[i] - dt)
	for i: int in range(_sparks.size() - 1, -1, -1):
		_sparks[i].z -= dt
		if _sparks[i].z <= 0.0:
			_sparks.remove_at(i)
	queue_redraw()


func _draw() -> void:
	if not series or not series.rules.swords:
		return
	var stage := series.arena
	var zoom := stage.view.get_scale().y
	for body: Fighter in series.fighters:
		if body.hp <= 0:
			continue
		if in_3d and FighterModel.bro_of(body.id) >= 0:
			pass
		elif body.sword.in_hand():
			_hold(stage, body)
		else:
			_outline(stage, body)
		if body.daze > 0.0:
			for i: int in 3:
				var turn := body.daze * 9.0 + TAU * i / 3.0
				var star := body.center() + Vector2(cos(turn) * 11.0, -24.0 * body.down + sin(turn) * 3.0)
				draw_circle(stage.on_screen(star), 2.5 * zoom, Color.WHITE)
	for sword: Sword in series.swords:
		if not sword.in_hand():
			_beam(stage, sword.owner, sword.pos - sword.way * sword.length * 0.5, sword.way * sword.length, _flash[sword.owner])
	for spark: Vector3 in _sparks:
		draw_circle(stage.on_screen(Vector2(spark.x, spark.y)), (6.0 + (SPARK - spark.z) * 160.0) * zoom, Color(1, 1, 1, spark.z / SPARK))


func _hold(stage: Arena, body: Fighter) -> void:
	var sword := body.sword
	if sword.state != Sword.State.SLASH:
		var grip := body.center() + Vector2(body.facing * 6.0, 2.0 * body.down)
		_beam(stage, body.id, grip, Vector2(body.facing * 0.55, -0.83 * body.down) * sword.length)
		return
	# It comes round from behind their shoulder and stays out there for a moment.
	var side := (signf(body.swing.x) if absf(body.swing.x) > 0.1 else float(body.facing)) * body.down
	var done := clampf(sword.age / Sword.LANDS, 0.0, 1.0)
	var from := body.swing.angle() - sword.arc * side
	var now := from + 2.0 * sword.arc * side * done
	if done > 0.1:
		var middle := stage.on_screen(body.center())
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i: int in 9:
			var ray := Vector2.from_angle(lerpf(from, now, i / 8.0))
			outer.append(middle + stage.view.basis_xform(ray * sword.reach))
			inner.append(middle + stage.view.basis_xform(ray * sword.reach * 0.45))
		inner.reverse()
		outer.append_array(inner)
		draw_colored_polygon(outer, Color(_color(body.id), 0.45 * clampf(1.0 - sword.age / Sword.SLASH_TIME, 0.0, 1.0)))
	_beam(stage, body.id, body.center(), Vector2.from_angle(now) * sword.reach)


# Whoever is without theirs can be seen from afar.
func _outline(stage: Arena, body: Fighter) -> void:
	var middle := stage.on_screen(body.center())
	var line := PackedVector2Array()
	for i: int in 25:
		line.append(middle + stage.view.basis_xform(Vector2.from_angle(TAU * i / 24.0) * Vector2(13, 22)))
	draw_polyline(line, _color(body.id), 2.5 * stage.view.get_scale().y, true)


func _beam(stage: Arena, id: int, from: Vector2, along: Vector2, flash := 0.0) -> void:
	var thick := stage.view.get_scale().y * (1.0 + flash * 2.0)
	var a := stage.on_screen(stage.wrap_point(from))
	var b := a + stage.view.basis_xform(along)
	var color := _color(id)
	for layer: Array in [[Color(color, 0.3), 12.0], [color, 6.5], [Color.WHITE, 2.5]]:
		draw_line(a, b, layer[0], layer[1] * thick)
		draw_circle(a, layer[1] * thick * 0.5, layer[0])
		draw_circle(b, layer[1] * thick * 0.5, layer[0])


func _color(id: int) -> Color:
	return Look.CREW[id][0]
