extends Node2D
## The HUD over a 3D match, in two layers: marks pinned to the fight, and the score, which also does the talking.

const Arena = preload("res://game/arena.gd")
const Board = preload("res://game/ui/board.gd")
const Fighter = preload("res://game/fighter.gd")
const Marks = preload("res://game/ui/marks.gd")
const Series = preload("res://game/series.gd")

var series: Series
var marks := Marks.new()
var board := Board.new()
var _arena: Arena


func _init() -> void:
	add_child(marks)
	add_child(board)


# Everything moves in match time, so a pause holds it and a replay repeats it.
func refresh(dt: float, game: Series, paused: bool, still: bool) -> void:
	if series != game:
		if series:
			series.event.disconnect(_hear)
		series = game
		_arena = null
		marks.show_match(series)
		board.show_match(series)
		if series:
			series.event.connect(_hear)
	visible = series != null and series.phase != Series.Phase.DONE
	if not visible:
		return
	marks.still = still
	board.still = still
	if _arena != series.arena:
		_arena = series.arena
		marks.open_map()
		board.open_map()
	if paused:
		return
	marks.tick(dt)
	var area := board.area().grow(12.0)
	board.covering = series.fighters.any(func(body: Fighter) -> bool:
		return body.hp > 0 and area.has_point(marks.pin(body.center())))
	board.tick(dt)
	marks.ring = board.ring_at()
	# Nothing covers the markers during a fight. Between maps the board comes down in front of them.
	move_child(marks, int(board.focus == 0.0))


func _hear(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	marks.hear(kind, actor, target, at, value)
	board.hear(kind, value)
