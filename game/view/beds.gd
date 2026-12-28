extends Node3D
## Where somebody lies whose partner can bring them back by standing on them: a bar in the ground in their own colour, just as wide as what
## counts. It fills up while the partner stands there, and stays as full as it is if they have to leave. On the canyon's back it
## lies right under their feet.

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
# In how many seconds it comes and in how many it's gone once they're up, and how long it takes to get as short as the ground that's
# left when a cut takes some of it. Then how fast it breathes while nobody stands there, and in how many seconds it lights up once
# somebody does.
const COMES := 0.2
const GOES := 0.1
const SETTLES := 0.12
const BREATHES := 5.0
const LIGHTS := 0.08
# How much nearer to the eye than the rock it is: in front of everybody and of the shells round them.
const AHEAD := 5.5
# If somebody else lies this close by, to the side and up or down, the second bar is this far below the first one.
const NEXT_TO := Vector2(110.0, 24.0)
const ROW := 26.0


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
		transform = Hang.ahead(AHEAD, eye)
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
	bed.there = move_toward(bed.there, float(waits), dt / (COMES if waits else GOES))
	bed.lit = move_toward(bed.lit, float(waits and body.lifted), dt / LIGHTS)
	if waits:
		bed.at = middle(body, _series)
		var wide := 1.0 if _series.arena.lies else body.berth / Series.BESIDE.x
		bed.wide = lerpf(wide, bed.wide, exp(-dt / SETTLES)) if bed.there > dt / COMES else wide
		bed.full = 1.0 - body.return_in / _series.rules.revive
	elif bed.there <= 0.0:
		_beds.erase(body.id)
		return
	elif body.hp > 0:
		bed.full = 1.0
	var size := Series.BESIDE.x * ROOM
	for at: Vector2 in _flat.spots(bed.at, size):
		_part.put(Hang.at(Basis.from_scale(Vector3(bed.wide, 1, 1)), size, at), Color(Look.CREW[body.id][0], bed.there), Color(bed.full, bed.lit, 0.5 + 0.5 * sin(_time * BREATHES)))


## Where the middle of their bar is drawn on the map.
static func middle(body: Fighter, series: Series) -> Vector2:
	var at := _under(body)
	for other: Fighter in series.fighters:
		if other == body:
			break
		var gap := series.arena.delta(_under(other), at)
		if series.waits(other) and absf(gap.x) < NEXT_TO.x and absf(gap.y) < NEXT_TO.y:
			at.y += ROW * body.stage.down - gap.y
	return at


# The same as if there were nobody else.
static func _under(body: Fighter) -> Vector2:
	var arena := body.stage
	if not arena.lies:
		return body.pos + Vector2(0, BELOW * arena.down)
	return body.center() + Vector2(0, BELOW - Relief.RISE * arena.relief.under(body.center()))


static func _square() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		tool.set_color(Color.WHITE)
		tool.set_uv(Vector2(corner.x + 1.0, 1.0 - corner.y) * 0.5)
		tool.add_vertex(Vector3(corner.x, corner.y, 0))
	return tool.commit()
