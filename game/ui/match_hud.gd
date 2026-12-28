extends Node2D
## The HUD over a 3D match: marks pinned to the fight, and the score, which also does the talking. The most important signs hang
## in the world itself.

const Arena = preload("res://game/arena.gd")
const Board = preload("res://game/ui/board.gd")
const Herald = preload("res://game/ui/herald.gd")
const Marks = preload("res://game/ui/marks.gd")
const Series = preload("res://game/series.gd")

var series: Series
var marks := Marks.new()
var board := Board.new()
# The signs in there, once there's a world for them.
var herald: Herald
var _flat: Herald.Overlay
var _camera: Camera3D
var _arena: Arena


func _init() -> void:
	add_child(marks)
	add_child(board)


func enter(world: Node3D, flat: Herald.Overlay, camera: Camera3D) -> void:
	herald = Herald.new()
	herald.tag = marks.tag
	herald.skulls = marks.skulls
	world.add_child(herald)
	_flat = flat
	_camera = camera


# For whatever covers the whole match.
func hide_all() -> void:
	visible = false
	if herald:
		herald.visible = false


# Everything moves in match time, so a pause holds it and a replay repeats it.
func refresh(dt: float, game: Series, paused: bool, still: bool) -> void:
	if series != game:
		if series:
			series.event.disconnect(_hear)
		series = game
		_arena = null
		marks.show_match(series)
		board.show_match(series)
		if herald:
			herald.show_match(_flat)
		if series:
			series.event.connect(_hear)
	visible = series != null and series.phase != Series.Phase.DONE
	if herald:
		herald.visible = visible
	if not visible:
		return
	# Nothing lies over the cut that decides a round while everybody looks at it.
	modulate.a = 1.0 if paused else 1.0 - series.closeness()
	marks.still = still
	board.still = still
	if _arena != series.arena:
		_arena = series.arena
		marks.open_map()
		board.open_map()
		if herald:
			herald.clear()
	# The score stays bright over a paused match.
	board.z_index = int(paused)
	if paused:
		board.step_aside()
		return
	marks.tick(dt)
	# Once it has faded for someone, they have to get well clear before it comes back.
	board.covering = marks.anyone_in(board.area().grow(14.0 if board.covering else 5.0))
	board.tick(dt)
	if herald:
		herald.tick(dt, _camera.position)
	# Nothing covers the markers during a fight. Between maps the board comes down in front of them.
	move_child(marks, int(board.focus == 0.0))


func _hear(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	marks.hear(kind, actor, target, at)
	board.hear(kind, value)
	if herald:
		herald.hear(kind, actor, at, value)
