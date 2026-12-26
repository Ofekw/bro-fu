extends Node3D
## The shots fighters fire in the menus: short bars of energy that fly out of the picture, or into
## whatever stands in their way. One that was sent back is a ball.

const Canyon = preload("res://game/ui/canyon.gd")
const Carve = preload("res://game/ui/carve.gd")
const Letters = preload("res://game/ui/letters.gd")
const Look = preload("res://game/view/look.gd")
const Shape = preload("res://game/view/shape.gd")

const MANY := 4
const SPEED := 36.0
const REACH := 26.0
# The size of a letter unit: a bar is a hyphen.
const UNIT := 0.03

# How far out each layer of a ball gets, from its dark rim to its core, and how round it is.
const LAYERS := [1.24, 1.0, 0.66]
const CORNERS := 12
# How far out a ball gets while somebody has their hands on it, from the catch until it leaves, for a fighter at a
# scale of 1.
const SWELLS := Vector2(0.2, 0.26)

# A shot is gone once it's this far to the left: behind the panel, where there is one.
var left := -REACH
var _next := 0
# How fast each one goes, and how much further.
var _paces: Array[float] = []
var _ways: Array[float] = []
# Which ones a page has put somewhere since the last tick.
var _held: Array[bool] = []


func build(canyon: Canyon) -> void:
	var hyphen := Letters.glyph("-")
	var middle := Vector3(-hyphen.width * 0.5, -50, 0) * UNIT
	var bar := Carve.new(5)
	bar.bleached = false
	bar.sun = Vector3(0, 0.1, 1).normalized()
	bar.shade = [Look.GLOW, Look.HALO]
	bar.dye = func(_p: Vector3) -> Color: return Look.HOT
	bar.letter(hyphen, middle, UNIT * 100.0, 0.5, 4.0, 0.0)
	var core := bar.mesh()
	var glow := Canyon.halo(hyphen.pieces[0], UNIT, 38, Look.GLOW)
	var shine := ShaderMaterial.new()
	shine.shader = canyon.shine
	shine.set_shader_parameter(&"power", 0.9)
	for i: int in MANY:
		var bolt := Node3D.new()
		bolt.visible = false
		add_child(bolt)
		canyon.add(glow, middle - Vector3(0, 0, 0.3), shine, bolt)
		canyon.add(core, Vector3.ZERO, canyon.rock, bolt)
	for crew: Array in Look.CREW:
		add_child(_ball(canyon, crew[0]))
	_paces.resize(get_child_count())
	_ways.resize(get_child_count())
	_held.resize(get_child_count())


# One a player has sent back, in their colour. Its first part is the tail, one unit long.
static func _ball(canyon: Canyon, tint: Color) -> Node3D:
	var ball := Node3D.new()
	ball.visible = false
	var tail := Shape.new()
	var disc := Shape.new()
	var inks: Array[Color] = [Look.INK, tint, Look.HOT]
	for i: int in LAYERS.size():
		var far: float = LAYERS[i]
		var front := Vector3(0, 0, i * 0.05)
		if i < 2:
			tail.tri(front + Vector3(0, -far, -0.12), front + Vector3(-far, 0, -0.12), front + Vector3(0, far, -0.12), inks[i])
		for k: int in CORNERS:
			var from := Vector2.from_angle(TAU * k / CORNERS) * far
			var to := Vector2.from_angle(TAU * (k + 1) / CORNERS) * far
			disc.tri(front, front + Vector3(to.x, to.y, 0), front + Vector3(from.x, from.y, 0), inks[i])
	canyon.add(tail.mesh(), Vector3.ZERO, canyon.rock, ball)
	canyon.add(disc.mesh(), Vector3.ZERO, canyon.rock, ball)
	return ball


# Sends the next one off. "side" is 1 to the right and -1 to the left, and "way" is how far it gets.
func fire(at: Vector3, side: float, size := 1.0, pace := SPEED, way := REACH * 2.0) -> void:
	var bolt: Node3D = get_child(_next)
	_paces[_next] = pace
	_ways[_next] = way
	_next = (_next + 1) % MANY
	bolt.position = at + Vector3(side * 0.9 * size, 0, 0)
	# Bars lean the way they fly.
	bolt.scale = Vector3(side, 1, 1) * size
	bolt.visible = true


# Puts one somewhere, for a page that moves it itself. It goes as soon as the page stops asking for it.
func hold(which: int, at: Vector3, side: float, size: float) -> void:
	var bolt: Node3D = get_child(which)
	bolt.position = at
	bolt.scale = Vector3(side, 1, 1) * size
	bolt.visible = true
	_paces[which] = 0.0
	_ways[which] = 0.0
	_held[which] = true


# The same for a ball of this player's, with a tail this many times as long as the ball is high.
func hold_ball(id: int, at: Vector3, side: float, size: float, tail := 0.0) -> void:
	hold(MANY + id, at, side, size)
	(get_child(MANY + id).get_child(0) as Node3D).scale.x = maxf(tail * 2.0, 0.01)


# A shot this player has caught and sends back. It swells in the colour of whoever fired it until all of the wait
# is over ("held" goes from 0 to 1), and flies off in the colour of the one who caught it.
func send_back(id: int, at: Vector3, side: float, size: float, held: float, gone: float) -> void:
	var far := lerpf(SWELLS.x, SWELLS.y, minf(1.0, held)) * size
	hold_ball(id if gone else (id + 1) % 4, at + Vector3(side * gone, 0, 0), side, far / LAYERS[0], minf(1.4, gone))


func tick(dt: float) -> void:
	for i: int in get_child_count():
		var bolt: Node3D = get_child(i)
		if _held[i]:
			_held[i] = false
			continue
		bolt.position.x += signf(bolt.scale.x) * _paces[i] * dt
		_ways[i] -= _paces[i] * dt
		if bolt.position.x > REACH or bolt.position.x < left or _ways[i] <= 0.0:
			bolt.visible = false


func clear() -> void:
	for i: int in get_child_count():
		(get_child(i) as Node3D).visible = _held[i]
	_held.fill(false)
