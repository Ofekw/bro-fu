extends Node3D
## The shield of whoever is far behind: a shell of light round them in their own colour. The first hit cracks it, and then it flies apart
## (see blows.gd for the pieces).

const Fall = preload("res://game/view/fall.gd")
const Fighter = preload("res://game/fighter.gd")
const Hang = preload("res://game/view/hang.gd")
const Look = preload("res://game/view/look.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Part = preload("res://game/view/props/part.gd")
const Series = preload("res://game/series.gd")

# How far it goes up from its middle, in pixels, and how far that is over the middle of a body, because bodies are drawn taller than
# they are: standing, and on the canyon's back. Then how wide it is for that. It's a close fit, so a sword that goes through it has as
# good as hit whoever is inside. And how many times its size the square is that it's drawn on.
const RADIUS := Vector2(41.0, 47.0)
const LIFT := Vector2(15.0, 19.0)
const SLIM := 0.76
const ROOM := 1.6
# How much nearer to the eye than the rock it hangs: in front of everybody.
const AHEAD := 5.0
# In how many seconds it comes up, in how many it's gone once it has been hit, and how fast the light on it goes round.
const GROWS := 0.35
const BURSTS := 0.4
const RUNS := 2.6


# One that has burst.
class Rest extends RefCounted:
	var id := 0
	var at: Vector2
	var hit := 0.0
	var age := 0.0


var _part: Part
var _flat: Overlay
var _series: Series
var _time := 0.0
# How long everybody has had theirs.
var _ages: Dictionary[int, float] = {}
var _rests: Array[Rest] = []


func _init() -> void:
	var ink := Look.bubble()
	ink.set_shader_parameter(&"room", ROOM)
	_part = Part.new(_square(), 24, ink, true)
	add_child(_part)


func show_match(flat: Overlay) -> void:
	if _series and _series.event.is_connected(_event):
		_series.event.disconnect(_event)
	_flat = flat
	_series = flat.series
	_ages.clear()
	_rests.clear()
	if _series:
		_series.event.connect(_event)


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	transform = Hang.ahead(AHEAD, eye)
	if _series:
		_time += dt
		for body: Fighter in _series.fighters:
			if body.shielded and body.hp > 0:
				_ages[body.id] = _ages.get(body.id, 0.0) + dt
				_bubble(body, _ages[body.id])
			else:
				_ages.erase(body.id)
		for rest: Rest in _rests:
			_put(rest.at, 1.0, rest.id, clampf(rest.age / BURSTS, 0.001, 1.0), rest.hit)
			rest.age += dt
		_rests = _rests.filter(func(rest: Rest) -> bool: return rest.age < BURSTS)
	_part.finish()


func _event(kind: StringName, _actor: int, target: int, _at: Vector2, _value: int) -> void:
	match kind:
		&"burst":
			var rest := Rest.new()
			rest.id = target
			var body := _series.fighters[_series.players.find(target)]
			rest.at = middle(body)
			# On the side the blow came from. In the picture y goes up.
			rest.hit = (-body.impact * Vector2(1, -1)).angle()
			_rests.append(rest)
		&"map":
			_ages.clear()
			_rests.clear()


# It springs up, and breathes a little.
func _bubble(body: Fighter, age: float) -> void:
	var share := minf(1.0, age / GROWS)
	var size := 1.0 + pow(1.0 - share, 2.0) * (2.2 * share - 1.0) + 0.02 * sin(_time * 5.0 + body.id)
	_put(middle(body), size, body.id, 0.0)


## Where the middle of somebody's shield is drawn.
static func middle(body: Fighter) -> Vector2:
	return body.center() + Vector2(0, body.settle - lerpf(LIFT.x, LIFT.y, body.stage.leant) * body.down) + Fall.shift(body)


## How far that goes to the side, and up.
static func radius(body: Fighter) -> Vector2:
	return Vector2(SLIM, 1.0) * lerpf(RADIUS.x, RADIUS.y, body.stage.leant)


func _put(at: Vector2, size: float, id: int, gone: float, hit := 0.0) -> void:
	var wide := lerpf(RADIUS.x, RADIUS.y, _series.arena.leant) * ROOM
	for spot: Vector2 in _flat.spots(at, wide):
		_part.put(Hang.at(Basis.from_scale(Vector3(SLIM, 1, 1)), wide * size, spot), Look.CREW[id][0], Color(gone, _time * RUNS + id, hit, 0))


static func _square() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		tool.set_color(Color.WHITE)
		tool.set_uv(Vector2(corner.x + 1.0, 1.0 - corner.y) * 0.5)
		tool.add_vertex(Vector3(corner.x, corner.y, 0))
	return tool.commit()
