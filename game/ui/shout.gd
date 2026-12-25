extends Node2D
## One short message at a time under the score, thrown in fast and gone again.

const Badge = preload("res://game/ui/badge.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Pen = preload("res://game/ui/pen.gd")

const Series = preload("res://game/series.gd")
const Type = preload("res://game/ui/type.gd")

const IN := 0.10
const OUT := 0.14
const AT := Vector2(640, 118)

var series: Series
var still := false
var _words := ""
var _tint := Look.PAPER
var _size := 0.0
var _hold := 0.0
var _age := 0.0
# Players the message is about, shown as their badges in front of it.
var _crew: Array[int] = []
var _blackout := false


func show_match(game: Series) -> void:
	series = game
	_words = ""
	_blackout = false


func open_map() -> void:
	_blackout = false
	_words = ""
	queue_redraw()
	var ready := series.queue_opens_at()
	if series.map == 1:
		say(Icon.MODES[series.mode] + " " + Series.MODE_NAMES[series.mode], Look.PAPER, 40.0, ready)
	elif series.mode != Series.Mode.LAST:
		if series.map == series.map_limit:
			say("FINAL MAP", Look.PAPER, 48.0, ready)
	elif series.scores.max() == Series.TO_WIN - 1:
		var crew: Array[int] = []
		for id: int in series.players:
			if series.scores[series.side_of(id)] == Series.TO_WIN - 1:
				crew.append(id)
		say("MATCH POINT", Look.PAPER, 48.0, ready, crew)


func hear(kind: StringName) -> void:
	match kind:
		&"go":
			say("GO!", Look.PAPER, 84.0, 0.42)
		&"warning":
			say("LAST STAND", Look.WARNING, 40.0, 1.0)
		&"result":
			if series.mode == Series.Mode.LAST and series.round_winner < 0:
				say("WIPEOUT", Look.PAPER, 60.0, 1.1)


func say(words: String, tint: Color, size: float, hold: float, crew: Array[int] = []) -> void:
	_words = words
	_tint = tint
	_size = size
	_hold = hold
	_crew = crew
	_age = 0.0


func tick(dt: float) -> void:
	if not _blackout and not series.timed and series.elapsed >= Series.BLACKOUT:
		_blackout = true
		say("SUDDEN DEATH", Look.WARNING, 48.0, 1.2)
	if not _words:
		return
	_age += dt
	if _age > _hold + OUT:
		_words = ""
	queue_redraw()


func _draw() -> void:
	if not _words:
		return
	var enter := 1.0 if still else clampf(_age / IN, 0.0, 1.0)
	var leave := 0.0 if still else clampf((_age - _hold) / OUT, 0.0, 1.0)
	# Overshoots a little, like something thrown down on a table.
	var zoom := lerpf(1.7, 1.0, enter) if enter < 1.0 else 1.0 + 0.05 * exp(-(_age - IN) * 18.0)
	var slide := leave * leave * 160.0
	var seen := enter * (1.0 - leave)
	var middle := AT + Vector2(slide, _size * 0.5)
	var skew := Transform2D(Vector2(zoom, 0), Vector2(-Pen.LEAN * zoom, zoom), middle)
	var span := Type.width(_words, _size)
	var badges := _crew.size() * _size * 1.25
	draw_set_transform_matrix(skew)
	var pen := -(span + badges) * 0.5
	Type.draw(self, _words, Vector2(pen + badges, -_size * 0.5), _size, Color(_tint, seen), Type.LEFT, _size * 0.11, Color(Look.NAVY, seen))
	draw_set_transform_matrix(Transform2D(0, Vector2(zoom, zoom), 0, middle))
	for id: int in _crew:
		if seen > 0.5:
			Badge.draw(self, id, Vector2(pen + _size * 0.5, 0), _size * 0.48)
		pen += _size * 1.25
	draw_set_transform_matrix(Transform2D.IDENTITY)
