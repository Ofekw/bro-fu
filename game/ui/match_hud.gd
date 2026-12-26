extends Node2D
## The HUD over a 3D match: marks pinned to the fight, the score, which also does the talking, and right under that
## the choice of the next gun.

const Arena = preload("res://game/arena.gd")
const Board = preload("res://game/ui/board.gd")
const Choice = preload("res://game/ui/choice.gd")
const Marks = preload("res://game/ui/marks.gd")
const Series = preload("res://game/series.gd")

var series: Series
var marks := Marks.new()
var board := Board.new()
var choice := Choice.new()
var _arena: Arena


func _init() -> void:
	add_child(marks)
	add_child(board)
	add_child(choice)


# Everything moves in match time, so a pause holds it and a replay repeats it.
func refresh(dt: float, game: Series, paused: bool, still: bool) -> void:
	if series != game:
		if series:
			series.event.disconnect(_hear)
		series = game
		_arena = null
		marks.show_match(series)
		board.show_match(series)
		choice.close()
		if series:
			series.event.connect(_hear)
	visible = series != null and series.phase != Series.Phase.DONE
	if not visible:
		return
	marks.still = still
	board.still = still
	choice.still = still
	if _arena != series.arena:
		_arena = series.arena
		marks.open_map()
		board.open_map()
	# The score stays bright over a paused match.
	board.z_index = int(paused)
	if paused:
		board.step_aside()
		choice.visible = false
		return
	marks.panel = choice.area() if series.phase == Series.Phase.PLAY else Rect2()
	marks.tick(dt)
	# Once it has faded for someone, they have to get well clear before it comes back.
	board.covering = marks.anyone_in(board.area().grow(14.0 if board.covering else 5.0))
	board.tick(dt)
	marks.ring = board.ring_at()
	choice.covering = marks.anyone_in(choice.area().grow(14.0 if choice.covering else 5.0))
	choice.tick(dt, series, board, marks.busy)
	# Nothing covers the markers during a fight. Between maps the board comes down in front of them.
	move_child(marks, int(board.focus == 0.0))


func _hear(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	marks.hear(kind, actor, target, at, value)
	board.hear(kind, value)
