extends Node2D
## A switch between the next map's two guns, right under the score. The lit one is what everybody will get, and both
## show how they fire. The knob is the stone of whoever is choosing.

const Badge = preload("res://game/ui/badge.gd")
const Bindings = preload("res://game/bindings.gd")
const Board = preload("res://game/ui/board.gd")
const Cast = preload("res://game/cast.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Reel = preload("res://game/ui/reel.gd")
const Series = preload("res://game/series.gd")
const Type = preload("res://game/ui/type.gd")

# One gun's plate, the room between the two, the knob in it and how far that slides towards the lit one.
const PLATE := Vector2(84, 32)
const GAP := 32.0
const STONE := 12.0
const SLIDE := 6.0
const EDGE := 2.5
# How big it is during a fight and between maps, and how far below the score.
const SMALL := 0.8
const LARGE := 2.3
const APART := 7.0
# The gun's sign, and the pictures: how big an arena pixel is, where the muzzle is and the smallest shot.
const SIGN := 17.0
const SIGN_AT := -29.0
const UNIT := 0.1
const MUZZLE := -10.0
const LEAST := 2.0
# Room for the shots on a plate, left and right of its middle. They fade over the last bit of it.
const LEFT := -17.0
const RIGHT := 36.0
const FADE := 7.0
# The letters on the key that works it, during a fight and between maps, on screen.
const LETTERS := Vector2(13, 22)
# It comes and goes within this time, and the knob slides over in this.
const OPEN := 0.12
const FLICK := 0.09
# The knob flies up from where its owner went down, because that's where everyone was looking.
const FLY := 0.45
# One frame of the pictures, for when nothing should move.
const FROZEN := 16

var still := false
var _remote: Series.Remote
var _who := -1
var _reels: Array[Reel] = []
# 0 while the first gun is lit and 1 while the second is.
var _side := 0.0
var _from := Vector2.ZERO
var _flown := 1.0
var _open := 0.0
var _clear := 1.0
# How much of the break is left, and 1 while the score is in the middle of the screen.
var _left := 1.0
var _focus := 0.0
# What the one who has it can press, until they have.
var _key: Menu.Cap


func close() -> void:
	_remote = null
	_open = 0.0
	visible = false


# "crowded" is whether someone fights behind it.
func tick(dt: float, series: Series, board: Board, crowded: bool) -> void:
	var remote := series.remote
	var shown := remote != null and remote.holder >= 0 and series.phase in [Series.Phase.PLAY, Series.Phase.RESULT]
	if shown:
		if _remote != remote:
			_remote = remote
			_reels = [Reel.new(remote.guns[0]), Reel.new(remote.guns[1])]
			_side = remote.pick
			_who = -1
			if still:
				_roll(FROZEN)
		if _who != remote.holder:
			_who = remote.holder
			_key = _cap(series.controls.seats[_who])
			_flown = 0.0
			for body: Fighter in series.fighters:
				if body.id == _who:
					_from = series.arena.on_screen(body.head.pos if body.head else body.center())
		if remote.pressed:
			_key = null
	_open = move_toward(_open, float(shown), 1.0 if still else dt / OPEN)
	visible = _open > 0.0
	if not visible:
		return
	if not still:
		_roll(1, dt)
	if _remote == remote:
		_side = move_toward(_side, remote.pick, 1.0 if still else dt / FLICK)
	_flown = move_toward(_flown, 1.0, 1.0 if still else dt / FLY)
	_clear = move_toward(_clear, 0.3 if crowded and board.focus == 0.0 else 1.0, dt / 0.15)
	modulate.a = _open * _clear
	_left = 1.0 - series.clock / series.intermission if series.phase == Series.Phase.RESULT else 1.0
	_focus = smoothstep(0.0, 1.0, board.focus)
	scale = Vector2.ONE * lerpf(SMALL, LARGE, _focus)
	var under := Board.TALL * 0.5 + (0.0 if series.mode == Series.Mode.LAST else 12.0)
	position = board.position + Vector2(0, under * board.scale.y + (APART + PLATE.y * 0.5) * scale.y)
	queue_redraw()


# Its own space on screen.
func area() -> Rect2:
	var size := (Vector2(PLATE.x * 2.0 + GAP, PLATE.y) + Vector2.ONE * EDGE * 2.0) * scale
	return Rect2(position - size * 0.5, size) if visible else Rect2()


func _roll(ticks: int, dt := 1.0 / 60) -> void:
	for reel: Reel in _reels:
		for i: int in ticks:
			reel.tick(dt)


# What a player presses to flick it, or null for a computer.
static func _cap(seat: Controls.Seat) -> Menu.Cap:
	if seat.source == Controls.CPU:
		return null
	var side := Bindings.Side.DESK if seat.source == Controls.WASD else Bindings.Side.PAD
	for slot: int in Bindings.SLOTS[side]:
		var input := seat.layout.code(side, Bindings.ACTIONS.find(Controls.DODGE), slot)
		if input != Bindings.NONE:
			return Menu.Cap.new(Bindings.describe(side, input), side == Bindings.Side.PAD)
	return null


func _draw() -> void:
	if _who < 0:
		return
	var sheet := Pen.Sheet.new(self)
	var step := (PLATE.x + GAP) * 0.5
	_plate(sheet, _reels[0], -step, 1.0 - _side)
	_plate(sheet, _reels[1], step, _side)
	var home := Vector2(lerpf(-SLIDE, SLIDE, _side), 0)
	Badge.put(sheet, _who, ((_from - position) / scale).lerp(home, smoothstep(0.0, 1.0, _flown)), STONE)
	if _left < 1.0:
		var line := Vector2(PLATE.x * 2.0 + GAP, 3.0)
		var y := PLATE.y * 0.5 + 6.0
		sheet.fill(Pen.bar(Vector2(0, y), line), [Look.INK], EDGE * 0.5)
		sheet.fill(Pen.bar(Vector2(0, y), Vector2(maxf(line.x * _left, 2.0), line.y)), [Look.PAPER])
	sheet.draw(self)
	if _key:
		var letters := lerpf(LETTERS.x, LETTERS.y, _focus) / scale.y
		Menu.cap(self, _key, Vector2(0, PLATE.y * 0.5 + 10.0 + letters), letters)


# The lit one is filled with the gun's color and everything on it is dark. The other is the other way round.
func _plate(sheet: Pen.Sheet, reel: Reel, x: float, lit: float) -> void:
	var tint: Color = Look.POWER[reel.family]
	var ink := tint.lerp(Look.INK, lit)
	var plate := Pen.bar(Vector2(x, 0), PLATE)
	if lit > 0.0:
		sheet.glow(plate, Color(tint, 0.7 * lit), 9.0)
	sheet.fill(plate, [Look.INK], EDGE)
	sheet.fill(plate, [Look.NAVY.lerp(tint, lit)])
	sheet.type(Icon.POWERS[reel.family], Vector2(x + SIGN_AT, -SIGN * 0.5), SIGN, ink, Type.MID)
	for shot: Cast.Pulse in reel.shots:
		var at := Vector2(MUZZLE, 0) + reel.spot(shot) * UNIT
		var seen := minf(1.0, minf(at.x - LEFT, RIGHT - at.x) / FADE)
		if shot.age >= 0.0 and not shot.hidden and seen > 0.0:
			var size := Vector2.ONE * maxf(LEAST, shot.radius * UNIT)
			sheet.fill(Pen.pill(Rect2(Vector2(x, 0) + at - size, size * 2.0)), [Color(ink, seen)])
