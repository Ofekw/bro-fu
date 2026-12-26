extends Node2D
## The switch between the next map's two guns, right under the score. Whoever was out first has it.

const Board = preload("res://game/ui/board.gd")
const Fighter = preload("res://game/fighter.gd")
const Series = preload("res://game/series.gd")
const Switch = preload("res://game/ui/switch.gd")

# How big it is during a fight and once that is decided, how fast it gets there, and how far below the score.
const SMALL := 1.0
const LARGE := 1.9
const GROW := 0.15
const APART := 4.0
# How long the knob takes to fly there from where its owner went down. Its sound and its rumble go by that too.
const FLY := Switch.FLY
# How much of it shows while someone fights behind it.
const BEHIND := 0.8
# The letters on the key that works it, during a fight and between maps, on screen.
const LETTERS := Vector2(13, 22)

var still := false
var _remote: Series.Remote
var _switch := Switch.new()
# Where its owner went down on screen, because that's where everyone was looking.
var _from := Vector2.ZERO
var _open := 0.0
var _large := 0.0
var _clear := 1.0


func close() -> void:
	_remote = null
	_open = 0.0
	_large = 0.0
	visible = false


# "crowded" is whether someone fights behind it.
func tick(dt: float, series: Series, board: Board, crowded: bool) -> void:
	var remote := series.remote
	var shown := remote != null and remote.holder >= 0 and series.phase in [Series.Phase.PLAY, Series.Phase.RESULT]
	if shown:
		if _remote != remote:
			_remote = remote
			_switch.load_guns(remote.guns, still)
			_switch.side = remote.pick
			_switch.who = -1
		if _switch.who != remote.holder:
			_switch.who = remote.holder
			_switch.key = Switch.press(series.controls.seats[remote.holder])
			_switch.flown = 0.0
			for body: Fighter in series.fighters:
				if body.id == remote.holder:
					_from = series.arena.on_screen(body.head.pos if body.head else body.center())
		if remote.pressed:
			_switch.key = null
	_open = move_toward(_open, float(shown), 1.0 if still else dt / Switch.OPEN)
	visible = _open > 0.0
	if not visible:
		return
	if not still:
		_switch.tick(dt)
	if _remote == remote:
		_switch.side = move_toward(_switch.side, remote.pick, 1.0 if still else dt / Switch.FLICK)
	_switch.flown = move_toward(_switch.flown, 1.0, 1.0 if still else dt / FLY)
	_switch.left = 1.0 - series.clock / series.intermission if series.phase == Series.Phase.RESULT else 1.0
	_clear = move_toward(_clear, BEHIND if crowded and board.focus == 0.0 else 1.0, dt / 0.15)
	modulate.a = _open * _clear
	# It is large before the score is, because there isn't much time left to choose.
	_large = move_toward(_large, float(series.phase == Series.Phase.RESULT), 1.0 if still else dt / GROW)
	var large := smoothstep(0.0, 1.0, _large)
	scale = Vector2.ONE * lerpf(SMALL, LARGE, large)
	var under := Board.TALL * 0.5 + (0.0 if series.mode == Series.Mode.LAST else 12.0)
	position = board.position + Vector2(0, under * board.scale.y + (APART + Switch.room().y * 0.5) * scale.y)
	_switch.from = (_from - position) / scale
	_switch.letters = lerpf(LETTERS.x, LETTERS.y, large) / scale.y
	queue_redraw()


# Its own space on screen.
func area() -> Rect2:
	var size := Switch.room() * scale
	return Rect2(position - size * 0.5, size) if visible else Rect2()


func _draw() -> void:
	if _switch.who >= 0:
		_switch.draw(self)
