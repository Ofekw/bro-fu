extends Node3D
## The block of rock that both sides of a map are carved from. Just before the map turns it comes up
## behind the fight, column by column, so what swings round is one great mass with a corner to it.
## Then it sinks out of sight.
##
## Both sides have the same layers, so one set of columns does for either face. They're made one at
## a time, long before anyone needs them.

const Arena = preload("res://game/arena.gd")
const Ground = preload("res://game/ground.gd")
const Look = preload("res://game/view/look.gd")
const Terrain = preload("res://game/view/terrain.gd")

const UNIT := 32.0
## Seconds it takes to come up, and to go down again.
const RISE := 0.45
const SINK := 0.34
# The share of that each column takes. They follow one another the way the map is about to turn.
const EACH := 0.55
# Columns across one face. The first and last are the corners of the block. They come as far forward
# as the rock people fight on, and hide the far ends of its caves. The others stay behind it all.
const COLUMNS := 8
const CORNER := 2.8
const BACK := 5.4
# How far one column can reach past the next, so their edges don't line up all the way down.
const OVERLAP := 0.45
# How far down is out of sight, and how far the block runs on below the map. Its far ends show a
# long way down while it turns.
const SUNK := 27.0
const ROOTS := 26.0
# How much of the layers' colour the shade takes away behind the fight, so the rock in play stands out.
const COVER := 0.66
# How wide the line is that lights up along the corner while the block turns, on each of its faces.
const LINE := 0.1

## 0 is out of sight and 1 is in place.
var up := 0.0
var _rising := true
var _arena: Arena
var _wide := 1.0
var _key := 0
# Where the columns start and end, in units from the left of the map.
var _edges := PackedFloat32Array()
# The layer where everything steps forward onto the tier it all stands on.
var _foot := 0
var _made := 0
var _faces: Array[Array] = [[], []]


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
	if arena:
		_lay_out()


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


func _lay_out() -> void:
	_key = _arena.map_seed
	_wide = _arena.width / UNIT
	# Far enough down to stay off the screen until the map turns.
	_foot = _arena.strata.size() + 2
	var inner := COLUMNS - 2
	_edges = PackedFloat32Array([0.0])
	for i: int in inner + 1:
		var stray := Terrain._stray(hash(Vector2i(i, _key)), 0) * 0.35 if i > 0 and i < inner else 0.0
		_edges.append(CORNER + (_wide - CORNER * 2.0) * (i + stray) / inner)
	_edges.append(_wide)


# Where a layer starts, in pixels from the top of the map. They repeat above and below it.
func _start(layer: int) -> float:
	var count := _arena.strata.size()
	return (_arena.strata[posmod(layer, count)] + floori(float(layer) / count) * _arena.ground.rows) * Ground.CELL


# The layers a column's tiers start at, and the one it ends at. Between the corners the top is ragged.
func _tiers(corner: bool, key: int) -> PackedInt32Array:
	var layer := -1 if corner else key & 3
	var tiers := PackedInt32Array([layer])
	while _start(layer) < _arena.height + ROOTS * UNIT:
		var next := layer + 2 + hash(Vector2i(layer, key)) % 3
		layer = mini(next, _foot) if layer < _foot else next
		tiers.append(layer)
	return tiers


# How far behind the fight a tier stands. Neighbours never stand level where they overlap, and at the
# foot the corners are in front.
func _depth(i: int, corner: bool, low: bool, roll: int) -> float:
	if low:
		return 0.5 if corner else 0.66 + (roll & 3) * 0.16
	if corner:
		return 0.5 + (roll & 1) * 0.42
	return -Terrain.END + 0.2 + roll % 3 * 0.6 + (i & 1) * 0.3


# A stack of tiers with ledges between them. Nobody ever sees the back, so it has none.
func _column(i: int) -> ArrayMesh:
	var hour := Look.hour
	var last := COLUMNS - 1
	var corner := i == 0 or i == last
	# The two corners are alike, so faces always meet.
	var key := hash(Vector2i(0 if corner else i, _key))
	var tiers := _tiers(corner, key)
	var form := Terrain.Form.new()
	for t: int in tiers.size() - 1:
		var roll := hash(Vector2i(key, tiers[t]))
		var bare := corner or tiers[t] >= _foot
		var deep := _depth(i, corner, tiers[t] >= _foot, roll)
		var far := CORNER if corner else BACK
		var from := _edges[i]
		var to := _edges[i + 1]
		if not bare:
			from -= OVERLAP * (roll >> 4 & 15) / 15.0 if i > 1 else 0.0
			to += OVERLAP * (roll >> 8 & 15) / 15.0 if i < last - 1 else 0.0
		var high := _start(tiers[t])
		var low := _start(tiers[t + 1])
		var top := -(high + Arena.TOP) / UNIT
		var drop := Vector3(0, (high - low) / UNIT, 0)
		# At a corner of the block a face stops where the other one, just as deep, takes over.
		var a := Vector3(deep if i == 0 else from, top, -deep)
		var b := Vector3(_wide - deep if i == last else to, top, -deep)
		var far_a := Vector3(far if i == 0 else from, top, -far)
		var far_b := Vector3(_wide - far if i == last else to, top, -far)
		var tone := roll & 7
		var cave: Color = hour.cave[(roll >> 12) % hour.cave.size()]
		var shade := Color(cave, 0.0 if bare else COVER)
		if roll & 8:
			_facet(form, a, b, b + drop, roll, shade, high, high, low)
			_facet(form, a, b + drop, a + drop, roll >> 9, shade, high, low, low)
		else:
			_facet(form, a, b, a + drop, roll, shade, high, high, low)
			_facet(form, b, b + drop, a + drop, roll >> 9, shade, high, low, low)
		if corner:
			_tell(form, 1)
			# Clear of the rock, and past its edge by as much, so the lines of both faces meet.
			var off := Vector3(0.03 if i == last else -0.03, 0, 0.03)
			var rim := (b if i == last else a) + off
			var line := rim - Vector3(signf(off.x) * LINE, 0, 0)
			var ends := [line, rim] if i == last else [rim, line]
			form.quad(ends[0], ends[1], ends[1] + drop, ends[0] + drop, Vector3.BACK, Color(hour.crust, 2), tone, high, high, low, low)
			_tell(form, 0)
		var ledge: Color = hour.top[0] if corner else hour.top[2].lerp(cave, 0.35)
		form.quad(far_a, far_b, b, a, Vector3.UP, ledge, tone, high, high, high, high)
		form.quad(a + drop, b + drop, far_b + drop, far_a + drop, Vector3.DOWN,
				Color(hour.under, maxf(hour.under.a, shade.a)), tone, low, low, low, low)
		# The other face would see the inside of a flank that looks at the corner. The corner hides it here.
		var side: Color = hour.recede if bare else Color(cave.lerp(hour.recede, 0.4), COVER)
		if i > 1:
			var back := Vector3(a.x, top, -BACK)
			form.quad(back, a, a + drop, back + drop, Vector3.LEFT, side, tone, high, high, low, low)
		if i < last - 1:
			var back := Vector3(b.x, top, -BACK)
			form.quad(b, back, back + drop, b + drop, Vector3.RIGHT, side, tone, high, high, low, low)
	_tell(form, 1)
	var mesh := ArrayMesh.new()
	form.finish(mesh)
	return mesh


# Tell the shader what everything added since the last time is: 1 for rock in the shade, 0 for a line of light.
static func _tell(form: Terrain.Form, shaded: float) -> void:
	while form.hubs.size() < form.points.size():
		form.hubs.append(Vector2(shaded, 1))


# Half the front of a tier, tipped a little its own way.
static func _facet(form: Terrain.Form, a: Vector3, b: Vector3, c: Vector3, roll: int, color: Color, high_a: float, high_b: float, high_c: float) -> void:
	var normal := Vector3(Terrain._stray(roll, 2) * 0.28, Terrain._stray(roll, 10) * 0.28, 1.0).normalized()
	form.quad(a, b, c, c, normal, color, roll & 7, high_a, high_b, high_c, high_c)
