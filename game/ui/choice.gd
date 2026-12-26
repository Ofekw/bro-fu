extends Node2D
## The switch between the next map's two guns. Whoever was out first has it. It hangs beside the score, and between maps under it.

const Board = preload("res://game/ui/board.gd")
const Fighter = preload("res://game/fighter.gd")
const Series = preload("res://game/series.gd")
const Switch = preload("res://game/ui/switch.gd")

# How big it is during a fight and once that is decided, how long it takes to get there, and how far below the score it then is.
const SMALL := 1.0
const LARGE := 1.9
const GROW := 0.2
const APART := 4.0
# Where it hangs during a fight: this far to the side of the middle and this far down. Hardly anyone gets there, and the longest
# words on the score don't reach it.
const BESIDE := Vector2(445, 38)
# How long the comet takes to fly there from where its owner went down. Its sound and its rumble go by that too.
const FLY := Switch.FLY
# While the world turns it leaves with the score. It hangs lower, key and all, so it goes farther.
const ABOVE := 120.0
# How much room the comet leaves around where its owner went down, because that's where everyone is.
const NEAR := 70.0
# How much of it shows while someone fights behind it.
const BEHIND := 0.3
# The letters on the key that works it, during a fight and between maps, on screen.
const LETTERS := Vector2(17, 22)

var still := false
# Set while someone fights behind it.
var covering := false
var _remote: Series.Remote
var _switch := Switch.new()
# Where its owner went down on screen, because that's where everyone was looking.
var _from := Vector2.ZERO
# The side of the score it hangs on, which is the one its owner's score is on.
var _way := -1.0
var _open := 0.0
var _large := 0.0
var _clear := 1.0


func close() -> void:
	_remote = null
	_open = 0.0
	_large = 0.0
	visible = false


# "busy" returns everything the comet passes behind.
func tick(dt: float, series: Series, board: Board, busy: Callable) -> void:
	var remote := series.remote
	var shown := remote != null and remote.holder >= 0 and series.phase in [Series.Phase.PLAY, Series.Phase.RESULT]
	if shown:
		if _remote != remote:
			_remote = remote
			_large = 0.0
			_switch.load_guns(remote.guns, still)
			_switch.side = remote.pick
			_switch.who = -1
		if _switch.who != remote.holder:
			_switch.who = remote.holder
			_switch.key = Switch.press(series.controls.seats[remote.holder])
			_switch.flown = 0.0
			_way = -1.0 if series.side_of(remote.holder) * 2 < series.sides.size() else 1.0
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
	_clear = move_toward(_clear, BEHIND if covering and board.focus == 0.0 else 1.0, dt / 0.15)
	modulate.a = _open * _clear
	# It is large before the score is, because there isn't much time left to choose. Then it fades from there.
	if shown:
		_large = move_toward(_large, float(series.phase == Series.Phase.RESULT), 1.0 if still else dt / GROW)
	var large := smoothstep(0.0, 1.0, _large)
	scale = Vector2.ONE * lerpf(SMALL, LARGE, large)
	var beside := Vector2(Board.TOP.x + BESIDE.x * _way, BESIDE.y - ABOVE * smoothstep(0.0, 1.0, board.away))
	var below := (Board.TALL * 0.5 + (0.0 if series.mode == Series.Mode.LAST else 12.0)) * board.scale.y
	var under := board.position + Vector2(0, below + (APART + Switch.room().y * 0.5) * LARGE)
	position = beside.lerp(under, large)
	_switch.from = (_from - position) / scale
	_switch.blocked.clear()
	if _switch.flown < 1.0:
		var spaces: Array[Rect2] = busy.call()
		spaces.append(Rect2(_from, Vector2.ZERO).grow(NEAR))
		for space: Rect2 in spaces:
			_switch.blocked.append(Rect2((space.position - position) / scale, space.size / scale))
	_switch.letters = lerpf(LETTERS.x, LETTERS.y, large) / scale.y
	queue_redraw()


# Its own space on screen.
func area() -> Rect2:
	var size := Switch.room() * scale
	return Rect2(position - size * 0.5, size) if visible else Rect2()


func _draw() -> void:
	if _switch.who >= 0:
		_switch.draw(self)
