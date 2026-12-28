extends Node3D
## How a match ended: a column of rock for each side, as high as its score, with its fighters on top.
## The columns come out of the ledge band by band, the winner's stands last, and then a carved word drops in.

const Canyon = preload("res://game/ui/canyon.gd")
const Carve = preload("res://game/ui/carve.gd")
const Cast = preload("res://game/ui/cast.gd")
const Confetti = preload("res://game/ui/confetti.gd")
const Letters = preload("res://game/ui/letters.gd")
const Look = preload("res://game/view/look.gd")
const Plinth = preload("res://game/ui/plinth.gd")
const Stage = preload("res://game/view/stage.gd")
const Act = Cast.Act

# In units: how wide a column is for one fighter and for a team, its cap in the side's colour, the
# pale line under that, one of its four bands, and the foot that stays in the ledge.
const WIDE := 5.0
const SHARED := 11.0
const CAP := 0.5
const LINE := 0.16
const BAND := 0.72
const FOOT := 1.2
const TALL := CAP + LINE + BAND * 4.0 + FOOT
const BANDS := [Look.MAGENTA, Look.BUTTER, Look.ORANGE, Look.TEAL]
# How high the top of a hidden column is, and what its upper corners lose.
const HIDDEN := -0.3
const CORNER := 0.35
# In pixels: how tall fighters are, and how far two of a team stand from the middle of their column.
const WINNER := 168.0
const OTHER := 140.0
const ASIDE := 88.0
# In seconds: when the caps come out, how long each band after them takes, when the highest column
# stands, how long the word drops and how long everything takes to go.
const WAIT := 0.25
const STEP := 0.17
const STANDS := WAIT + STEP * 4.7
const DROPS := 0.3
const SINK := 0.3
# The word: how many units tall it looks, the row its foot is on, how far behind the columns it hangs, the
# letters it can need, and its layers in shares of its height.
const WORD := 2.2
const BASE := 90.0
const BEHIND := 2.5
const LETTERS := "WINERS!DA"
const STRATA := [[0.3, Look.CLOUD], [0.26, Look.BUTTER], [0.26, Look.ORANGE], [0.5, Look.MAGENTA]]
# How many pixels wide the winner's sign beside the word is, and the gap between them.
const CREST := 64.0
const GAP := 14.0
# The sun comes up behind whoever won. How far below its place it starts, in the sky's own units, and how
# many seconds it takes.
const NIGHT := 340.0
const DAWN := STANDS + 0.15


# One side of the match: a fighter or a team.
class Party extends RefCounted:
	# Its number in the match, its fighters from left to right, and its team if there are two of them.
	var number := 0
	var ids: Array[int] = []
	var team := -1
	var score := 0
	var won := false
	# The middle of its column in pixels, how high that gets as a share of the highest, and how many
	# units it is above the ledge now.
	var x := 640.0
	var share := 0.0
	var high := HIDDEN

	func goal() -> float:
		return CAP + LINE + BAND * 4.0 * share

	func tones() -> Array:
		return Look.TEAM[team] if team >= 0 else Look.CREW[ids[0]]


# The lobby sets these: canyon and cast once, then whether the page is up.
var canyon: Canyon
var cast: Cast
var up := false
var sides: Array[Party] = []
var confetti := Confetti.new()
# One for each fighter, then one for each team.
var _columns: Array[Node3D] = []
var _letters: Dictionary[String, ArrayMesh] = {}
var _word := Node3D.new()
var _spelt := ""
# How many units above its place the word is.
var _above := 0.0
var _clock := 0.0
# How much of it all is out of the ledge. It goes when the page does.
var _share := 0.0
# How far the sky has moved to take the sun there.
var sky := Vector3.ZERO


func _init() -> void:
	add_child(confetti)
	_word.visible = false
	# It looks as big as it would beside the columns.
	_word.scale = Vector3.ONE * (Canyon.AWAY + BEHIND) / Canyon.AWAY
	add_child(_word)


# What has to be made, in steps small enough for one tick each.
func chores() -> Array[Callable]:
	var list: Array[Callable] = []
	for i: int in 6:
		list.append(_column.bind(i))
	for letter: String in LETTERS:
		list.append(_letter.bind(letter))
	list.append(confetti.build)
	return list


# A match has just ended this way. Everything starts below the ledge.
func award(list: Array[Party]) -> void:
	sides = list
	_clock = 0.0
	_share = 1.0
	confetti.visible = false
	for column: Node3D in _columns:
		column.visible = false


# The side that won, or null for a draw.
func victor() -> Party:
	for side: Party in sides:
		if side.won:
			return side
	return null


# Whether the word has come.
func called() -> bool:
	return up and _word.visible


# The score to show by now. It counts up with the column.
func tally(side: Party) -> int:
	if side.share <= 0.0:
		return side.score
	return floori(side.score * clampf((side.high - CAP - LINE) / (BAND * 4.0 * side.share), 0.0, 1.0) + 0.01)


# The middle of the winner's sign beside the word, in pixels.
func crest() -> Vector2:
	return Vector2(640.0 - (GAP + _width()) * 0.5, BASE - (WORD * 0.5 + _above) * Stage.UNIT)


# Where the camera leans: a little towards whoever won.
func lean() -> Vector2:
	var best := victor()
	return Vector2(_across(best.x) * 0.15 if best else 0.0, 0)


func tick(dt: float, still: bool) -> void:
	_share = (1.0 if up else 0.0) if still else move_toward(_share, 1.0 if up else 0.0, dt / SINK)
	visible = _share > 0.0
	sky = Vector3.ZERO
	if not visible:
		return
	var before := _clock
	_clock = maxf(_clock, STANDS + DROPS) if still else _clock + dt
	var gone := ease(1.0 - _share, 2.0)
	var best := victor()
	for side: Party in sides:
		var goal := side.goal()
		var high := _height(goal)
		if not still and side.high < goal - 0.001 and high >= goal - 0.001:
			canyon.crumble(Vector3(_across(side.x), 0, 0.3), _wide(side) * 0.5, 5, true)
		side.high = high
		var column := _columns[4 + side.team if side.team >= 0 else side.ids[0]]
		column.visible = true
		column.position = Vector3(_across(side.x), high - TALL - (high + 0.6) * gone, 0)
		if up:
			_stand(side, best)
	var sun: Vector3 = Look.hour.sun_at
	sky.x = _across(best.x if best else 640.0) * -sun.z / Canyon.AWAY - sun.x
	sky.y = -NIGHT * (1.0 - smoothstep(0.0, DAWN, _clock))
	sky *= 1.0 - gone
	if still:
		confetti.visible = false
	elif best and before < STANDS and _clock >= STANDS:
		_party(best)
	confetti.tick(dt, 1.0 - gone)
	_call(best, gone)


# The fighters of a side ride up on its column. Once the highest stands, they show how they take it.
func _stand(side: Party, best: Party) -> void:
	var act := Act.IDLE
	if best and _clock >= STANDS:
		act = Act.BOAST if side.won else Act.SULK
	var size := WINNER if side.won or not best else OTHER
	for k: int in side.ids.size():
		var x := side.x + (0.0 if side.ids.size() == 1 else (k * 2 - 1) * ASIDE)
		cast.ask(side.ids[k], 2000 + side.ids[k], Vector3(_across(x), maxf(side.high, 0.0), -0.6), size, act,
			1.0 if side.x <= 640.0 else -1.0)


# Paper flies: half of it in the winner's colours, and the rest in ones that show on any sky.
func _party(best: Party) -> void:
	var tones := best.tones()
	var paper: Array[Color] = [tones[0], Look.CLOUD, tones[1], Look.GOLD[1], tones[0], Look.MAGENTA, tones[1], Look.POOL]
	var tops: Array[Vector3] = []
	for side: Party in sides:
		var half := _wide(side) * 0.5 - 0.3
		tops.append(Vector3(_across(side.x) - half, _across(side.x) + half, side.goal()))
	confetti.burst(Vector3(_across(best.x), 0, 0), _wide(best) * 0.5 + 0.5, paper, tops)


# The word drops in, goes a little too far and settles.
func _call(best: Party, gone: float) -> void:
	var line := "DRAW!" if not best else "WINNERS!" if best.ids.size() > 1 else "WINNER!"
	if line != _spelt:
		_spell(line)
	var t := clampf((_clock - STANDS) / DROPS, 0.0, 1.0) - 1.0
	_word.visible = t > -1.0
	_above = 4.5 * (gone - 2.7 * t * t * t - 1.7 * t * t)
	var middle := 640.0 + ((CREST + GAP) * 0.5 if best else 0.0)
	_word.position = Canyon.behind(Vector2(middle, BASE - _above * Stage.UNIT), Canyon.AWAY + BEHIND)


func _spell(line: String) -> void:
	_spelt = line
	for part: Node in _word.get_children():
		part.free()
	var unit := WORD / 100.0
	var pens := Letters.layout(line, 4.0)
	for k: int in line.length():
		var corner := Vector3((pens[k] - pens[-1] * 0.5) * unit, 0, 0)
		canyon.add(_letters[line[k]], corner, canyon.rock, _word)
		for piece: Letters.Piece in Letters.glyph(line[k]).pieces:
			canyon.add(Canyon.edge(piece, unit, 5.0, Look.INK), corner - Vector3(0, 0, 0.1), canyon.rock, _word)


# How many pixels wide the word is.
func _width() -> float:
	return Letters.layout(_spelt, 4.0)[-1] * WORD / 100.0 * Stage.UNIT


# How far a column has come out: first its cap, then one band after the other up to its own height.
func _height(goal: float) -> float:
	var steps := (_clock - WAIT) / STEP
	var high := HIDDEN + (CAP + LINE - HIDDEN) * smoothstep(0.0, 0.7, steps)
	for i: int in 4:
		high += BAND * smoothstep(0.0, 0.7, steps - i - 1)
	return minf(high, goal)


func _wide(side: Party) -> float:
	return SHARED if side.team >= 0 else WIDE


static func _across(x: float) -> float:
	return (x - Canyon.ORIGIN.x) / Stage.UNIT


func _column(i: int) -> void:
	var wide := WIDE if i < 4 else SHARED
	var tone: Color = Look.CREW[i][0] if i < 4 else Look.TEAM[i - 4][0]
	var unit := TALL / 100.0
	var w := wide / unit
	var cut := CORNER / unit
	var outline := Letters.piece(PackedVector2Array([Vector2(0, cut), Vector2(cut, 0), Vector2(w - cut, 0),
		Vector2(w, cut), Vector2(w, 100), Vector2(0, 100)]))
	var layers := [[CAP, tone], [LINE, Look.CREAM]]
	for band: Color in BANDS:
		layers.append([BAND, band])
	# The layers repeat, so the foot is thicker than it has to be.
	layers.append([FOOT * 2.0, Look.PLUM])
	var column := Node3D.new()
	canyon.add(Plinth.hew(outline, Vector2(wide, TALL), layers, 430 + i, false), Vector3.ZERO, canyon.rock, column)
	column.visible = false
	add_child(column)
	_columns.append(column)


func _letter(letter: String) -> void:
	var cut := Carve.new(440 + letter.unicode_at(0))
	cut.layers = STRATA.map(func(layer: Array) -> Array: return [layer[0] * WORD, layer[1]])
	cut.top = WORD
	cut.sway = 0.08
	cut.letter(Letters.glyph(letter), Vector3.ZERO, WORD, WORD * 0.42, 3.6, 8.0)
	_letters[letter] = cut.mesh()

