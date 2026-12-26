extends Node3D
## The block of rock that both sides of a map are carved from. Just before the map turns it comes up
## behind the fight, column by column. While it turns its wall closes up to the rock people fight on, and
## the same broad bands run over both and round the corner, so what swings past is one great mass with
## ledges cut into it. Then it sinks out of sight.
##
## Both sides have the same layers, so one set of columns does for either face. They're made one at
## a time, long before anyone needs them.

const Arena = preload("res://game/arena.gd")
const Look = preload("res://game/view/look.gd")
const Terrain = preload("res://game/view/terrain.gd")

const UNIT := 32.0
## Seconds it takes to come up, and to go down again.
const RISE := 0.45
const SINK := 0.34
# The share of that each column takes. They follow one another the way the map is about to turn.
const EACH := 0.55
# Columns across one face. The first and last are the corners of the block, this wide.
const COLUMNS := 8
const CORNER := 2.8
# How far behind the fight it all stands while people fight, give or take: past the deepest caves, but for the corners.
const REST := Vector2(3.15, 0.35)
const REST_EDGE := 0.5
# The same while it turns, for the wall behind the ledges, for the corners and for the foot under the map. Nothing
# that's fixed to the rock reaches back as far as the wall.
const WALL := Vector2(1.2, 0.35)
const EDGE := Vector2(0.32, 0.05)
const FOOT := Vector2(0.45, 0.1)
# How far its sides and tops run back.
const BACK := 5.4
# How far apart the knots of its facets are, up and down, in pixels.
const PITCH := 104.0
# How far it stands out over the top of the map, and how far it runs on below. Its far ends show a long way
# down while it turns.
const OVER := 1.1
const ROOTS := 26.0
# How far down is out of sight.
const SUNK := 27.0
# How much of the layers' colour the shade takes away behind the fight, so the rock in play stands out.
const COVER := 0.66
# How wide the line is that lights up along the corner while the block turns, on each of its faces.
const LINE := 0.1

## 0 is out of sight and 1 is in place.
var up := 0.0
var _rising := true
var _arena: Arena
var _made := 0
var _faces: Array[Array] = [[], []]


# Where facets meet.
class Knot:
	# Where it is until the block turns, and how far it comes forward then.
	var at := Vector3.ZERO
	var ahead := 0.0
	# How high in the layers it is, in pixels from the top.
	var high := 0.0
	# How far forward the light thinks it is.
	var bump := 0.0


func _init() -> void:
	for face: Array in _faces:
		for i: int in COLUMNS:
			var column := MeshInstance3D.new()
			column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			column.visible = false
			add_child(column)
			face.append(column)


## Get ready for another map, or for none.
func show_map(arena: Arena) -> void:
	_arena = arena
	_made = 0
	up = 0.0
	_hide()


## Make one more column. False when they're all there.
func make_next() -> bool:
	if not _arena or _made == COLUMNS:
		return false
	var mesh := _column(_made)
	for face: Array in _faces:
		face[_made].mesh = mesh
	_made += 1
	return true


## Come up or go down a little more.
func tick(dt: float, wanted: bool) -> void:
	if up == 0.0 and not wanted:
		return
	# If it has to turn back halfway, it goes the way it came.
	if up == 0.0 or up == 1.0:
		_rising = wanted
	up = move_toward(up, float(wanted), dt / (RISE if wanted else SINK))
	while make_next():
		pass
	if up == 0.0:
		_hide()


## Put one of its two faces behind a side of the map. "left" is where that side starts, in units,
## and "way" the way the map turns.
func stand(face: int, side: Terrain, left: float, way: int) -> void:
	# A side gets thinner towards its edge, but the block never does.
	var place := Transform3D(side.basis.orthonormalized(), side.position)
	for i: int in COLUMNS:
		var column: MeshInstance3D = _faces[face][i]
		var order := i if (way > 0) == _rising else COLUMNS - 1 - i
		var share := clampf((up - (1.0 - EACH) * order / (COLUMNS - 1)) / EACH, 0.0, 1.0)
		column.visible = side.visible and share > 0.0
		if not column.visible:
			continue
		var off := share - 1.0
		# It shoots up a little too far and settles, and is slow to start sinking.
		var height := off * off * (1.0 + 2.0 * off) if _rising else -off * off
		column.transform = place * Transform3D(Basis.IDENTITY, Vector3(left, height * SUNK, 0))
		if column.material_override != side.paint:
			column.material_override = side.paint


func _hide() -> void:
	for face: Array in _faces:
		for column: MeshInstance3D in face:
			column.visible = false


# One of the knots along a line that runs from the top of the block down. Three lines make a column, and it shares the
# outer two with the columns beside it. The foot counts on from the wall above, so where they meet they only differ in
# how far they come forward.
func _knot(line: int, row: int, foot: bool) -> Knot:
	var last := COLUMNS * 2
	var wide := _arena.width / UNIT
	var walls := _rows(false)
	# Both ends of a face are the same corner, or two faces wouldn't meet there.
	var roll := hash(Vector3i(line % last, row + (walls if foot else 0), _arena.map_seed))
	var from_end := mini(line, last - line)
	var near := FOOT if foot else WALL
	var rest := REST.x + REST.y * Terrain._stray(roll, 0)
	var turned := near.x + near.y * Terrain._stray(roll, 8)
	var x := 0.0
	if from_end > 1:
		# What the columns share only strays a little. They'd come up with gaps between them.
		var stray := Terrain._stray(roll, 16) * (0.3 if line % 2 == 0 else 0.9)
		x = CORNER + (wide - CORNER * 2.0) * (line - 2) / (last - 4) + stray
	else:
		turned = EDGE.x + EDGE.y * Terrain._stray(roll, 8)
		rest = REST_EDGE
		x = turned
		if from_end == 1:
			x = CORNER * 0.5 + Terrain._stray(roll, 16) * 0.3
			turned = lerpf(turned, near.x, 0.4)
			rest = lerpf(rest, REST.x, 0.5)
		if line > 1:
			x = wide - x
	var rows := _rows(foot)
	var top := Arena.TOP + _arena.height if foot else Arena.TOP - OVER * UNIT
	var tall := ROOTS * UNIT if foot else _arena.height + OVER * UNIT
	var y := top + tall * row / rows
	if row > 0 and row < rows:
		y += Terrain._stray(roll, 20) * 0.24 * PITCH
	elif not foot and row == 0:
		y += Terrain._stray(roll, 20) * 0.3 * UNIT
	var knot := Knot.new()
	knot.at = Vector3(x, -y / UNIT, -rest)
	knot.ahead = rest - turned
	knot.high = Terrain._height(Vector2(x * UNIT if from_end else 0.0, y), _arena.width) + Terrain._stray(roll, 12) * 4.0
	knot.bump = Terrain._stray(roll, 4) * 0.8
	return knot


# How many rows of facets there are, from the top down to the foot or below that.
func _rows(foot: bool) -> int:
	return roundi((ROOTS * UNIT if foot else _arena.height + OVER * UNIT) / PITCH)


# A piece of the wall and of the foot below it. Nobody ever sees the back, so it has none.
func _column(i: int) -> ArrayMesh:
	var hour := Look.hour
	var last := COLUMNS - 1
	var form := Terrain.Form.new()
	# Where the wall ends and the foot begins.
	var step := []
	for foot: bool in [false, true]:
		var rows := _rows(foot)
		var lines := []
		for line: int in 3:
			var knots := []
			for row: int in rows + 1:
				knots.append(_knot(i * 2 + line, row, foot))
			lines.append(knots)
		var tops := lines.map(func(knots: Array) -> Knot: return knots[0])
		if foot:
			for half: int in 2:
				_flat(form, step[half], step[half + 1], tops[half + 1], tops[half], Vector3.UP, hour.top[0], 0)
		else:
			for half: int in 2:
				_flat(form, _behind(tops[half]), _behind(tops[half + 1]), tops[half + 1], tops[half], Vector3.UP, hour.top[2], 1)
		step = lines.map(func(knots: Array) -> Knot: return knots[-1])
		for row: int in rows:
			for half: int in 2:
				var roll := hash(Vector4i(i, half, row, _arena.map_seed + int(foot)))
				_facets(form, lines[half][row], lines[half + 1][row], lines[half + 1][row + 1], lines[half][row + 1], roll)
			var left: Knot = lines[0][row]
			var left_low: Knot = lines[0][row + 1]
			var right: Knot = lines[2][row]
			var right_low: Knot = lines[2][row + 1]
			# These show while the column beside it hasn't come up yet. The other face would see the inside of one that
			# looks at the corner, and there the corner hides it.
			var side := Color(hour.cave[row % hour.cave.size()].lerp(hour.recede, 0.4), COVER)
			if i > 1:
				_flat(form, _behind(left), left, left_low, _behind(left_low), Vector3.LEFT, side, 1)
			if i < last - 1:
				_flat(form, right, _behind(right), _behind(right_low), right_low, Vector3.RIGHT, side, 1)
			var line := Color(hour.crust, 2)
			if i == 0:
				_flat(form, _beside(left, -0.03), _beside(left, LINE - 0.03), _beside(left_low, LINE - 0.03), _beside(left_low, -0.03), Vector3.BACK, line, 0)
			elif i == last:
				_flat(form, _beside(right, 0.03 - LINE), _beside(right, 0.03), _beside(right_low, 0.03), _beside(right_low, 0.03 - LINE), Vector3.BACK, line, 0)
	var mesh := ArrayMesh.new()
	form.finish(mesh)
	return mesh


# The same place at the back of the block, which stays where it is.
static func _behind(knot: Knot) -> Knot:
	var far := Knot.new()
	far.at = Vector3(knot.at.x, knot.at.y, -BACK)
	far.high = knot.high
	return far


# For the line along the corner. It's clear of the rock, and reaches past the edge by as much, so the lines of both
# faces meet.
static func _beside(knot: Knot, off: float) -> Knot:
	var near := Knot.new()
	near.at = knot.at + Vector3(off, 0, 0.03)
	near.ahead = knot.ahead
	near.high = knot.high
	return near


# Two facets of the wall. They're caught by the light as if they were far bumpier than they are, and as if the whole
# wall stood upright.
static func _facets(form: Terrain.Form, a: Knot, b: Knot, c: Knot, d: Knot, roll: int) -> void:
	var caves: Array = Look.hour.cave
	for three: Array in ([[a, b, c], [a, c, d]] if roll & 1 else [[a, b, d], [b, c, d]]):
		roll >>= 8
		var bumps := three.map(func(knot: Knot) -> Vector3: return Vector3(knot.at.x, knot.at.y, knot.bump))
		var normal: Vector3 = (bumps[2] - bumps[0]).cross(bumps[1] - bumps[0]).normalized()
		_flat(form, three[0], three[1], three[2], three[2], normal, Color(caves[(roll >> 3) % caves.size()], COVER), 2, roll & 7)


# A face between four knots. "shade" is what terrain.gdshader takes in UV2.x.
static func _flat(form: Terrain.Form, a: Knot, b: Knot, c: Knot, d: Knot, normal: Vector3, color: Color, shade: int, tone := 0) -> void:
	form.quad(a.at, b.at, c.at, d.at, normal, color, tone, a.high, b.high, c.high, d.high)
	for knot: Knot in [a, b, c, d]:
		form.hubs.append(Vector2(shade, 1.0 + knot.ahead))
