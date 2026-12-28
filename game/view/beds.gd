extends Node3D
## Where somebody lies whose partner can bring them back by standing on them: a bar in the ground in their own colour, just as wide as what
## counts. It fills up while the partner stands there, and stays as full as it is if they have to leave. On the canyon's back it
## lies right under their feet.

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const Hang = preload("res://game/view/hang.gd")
const Look = preload("res://game/view/look.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Part = preload("res://game/view/props/part.gd")
const Relief = preload("res://game/relief.gd")
const Series = preload("res://game/series.gd")

# How thick the bar is for its length, and how far below their feet its middle is, in pixels.
const THIN := 0.26
const BELOW := 12.0
# How many times its size the square is that it's drawn on.
const ROOM := 1.1
# In how many seconds it comes and goes, how fast it breathes while nobody stands there, and in how many seconds it lights up once
# somebody does.
const COMES := 0.2
const BREATHES := 5.0
const LIGHTS := 0.08
# How much nearer to the eye than the rock it lies while the canyon stands. On its back it's right on the rock, under everybody.
const AHEAD := 1.2


# What's shown of one of them.
class Bed extends RefCounted:
	var at: Vector2
	var wide := 1.0
	var there := 0.0
	var lit := 0.0
	var full := 0.0


var _part: Part
var _flat: Overlay
var _series: Series
var _time := 0.0
var _beds: Dictionary[int, Bed] = {}


func _init() -> void:
	var ink := Look.bed()
	ink.set_shader_parameter(&"room", ROOM)
	ink.set_shader_parameter(&"thin", THIN)
	_part = Part.new(_square(), 8, ink, true)
	add_child(_part)


func show_match(flat: Overlay) -> void:
	_flat = flat
	_series = flat.series
	_beds.clear()


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	if _series:
		_time += dt
		transform = Hang.ahead(lerpf(AHEAD, Hang.BEHIND, _series.arena.leant), eye)
		for body: Fighter in _series.fighters:
			_lay(body, dt)
	_part.finish()


func _lay(body: Fighter, dt: float) -> void:
	# While the rock goes round there's no telling where they'll lie.
	var waits := _series.waits(body) and not _series.arena.turn
	if waits and body.id not in _beds:
		_beds[body.id] = Bed.new()
	var bed: Bed = _beds.get(body.id)
	if not bed:
		return
	bed.there = move_toward(bed.there, float(waits), dt / COMES)
	bed.lit = move_toward(bed.lit, float(waits and body.lifted), dt / LIGHTS)
	if waits:
		bed.at = body.pos
		bed.wide = 1.0 if _series.arena.lies else body.berth / Series.BESIDE.x
		bed.full = 1.0 - body.return_in / _series.rules.revive
	elif bed.there <= 0.0:
		_beds.erase(body.id)
		return
	elif body.hp > 0:
		bed.full = 1.0
	var wide := Series.BESIDE.x * ROOM
	for at: Vector2 in _flat.spots(middle(bed.at, _series.arena), wide):
		_part.put(Hang.at(Basis.from_scale(Vector3(bed.wide, 1, 1)), wide, at), Color(Look.CREW[body.id][0], bed.there), Color(bed.full, bed.lit, 0.5 + 0.5 * sin(_time * BREATHES)))


## Where the middle of the bar is drawn on the map for somebody who lies here.
static func middle(at: Vector2, arena: Arena) -> Vector2:
	if not arena.lies:
		return at + Vector2(0, BELOW * arena.down)
	var ground := at - Vector2(0, Fighter.HALF_HEIGHT * arena.down)
	return ground + Vector2(0, BELOW - Relief.RISE * arena.relief.under(ground))


static func _square() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		tool.set_color(Color.WHITE)
		tool.set_uv(Vector2(corner.x + 1.0, 1.0 - corner.y) * 0.5)
		tool.add_vertex(Vector3(corner.x, corner.y, 0))
	return tool.commit()
