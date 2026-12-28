extends Node3D
## Words in the game's own alphabet that stand in the canyon as solid letters, and can be cut in two like everybody else in there.
##
## A word is hung up where it shows at a point of the 1280 x 720 screen, that far behind the fight, and stays there while the camera
## moves on. Everything is a pure function of how long it has been there, so a picture can be made again.

const Canyon = preload("res://game/ui/canyon.gd")
const Carve = preload("res://game/ui/carve.gd")
const Herald = preload("res://game/ui/herald.gd")
const Letters = preload("res://game/ui/letters.gd")
const Look = preload("res://game/view/look.gd")
const Solid = preload("res://game/view/props/solid.gd")
const Hilts = preload("res://game/view/crew/hilts.gd")

const FAR := 4000.0
const GRAVITY := 26.0

static var _rock: Shader
static var _shine: Shader


# One letter or half of one.
class Bit:
	var node: MeshInstance3D
	var home: Vector3
	var upper := false
	var index := 0
	# Where its middle is, in units of the word, to turn about.
	var hub: Vector3
	var spin: Vector3
	var push: Vector3


class Word:
	var node := Node3D.new()
	var bits: Array[Bit] = []
	var halves: Array[Bit] = []
	var born := 0.0
	var gone := INF
	var enters := "slam"
	var cut := INF
	var along := Vector2.RIGHT
	var line: MeshInstance3D
	var chips: Array[Array] = []
	var ink: ShaderMaterial
	var wide := 0.0
	var glow: ShaderMaterial
	var slides := 0.22
	var falls := true
	var step := 1.0


var words: Array[Word] = []
var random := RandomNumberGenerator.new()


func _init() -> void:
	random.seed = 11


static func rock() -> Shader:
	if not _rock:
		_rock = Canyon.shader(Canyon.ROCK_CODE)
		_shine = Canyon.shader(Canyon.GLOW_CODE)
	return _rock


## Hangs a word up. "spec" has text, sx, sy, high, z, style, tones, enters, cut (seconds after it came), angle, off, tint.
func hang(spec: Dictionary, camera: Camera3D, reach: float, now: float) -> Word:
	rock()
	var word := Word.new()
	word.born = now
	word.enters = spec.get("enters", "slam")
	word.step = spec.get("step", 1.0)
	var text: String = spec.text
	var spot := Vector2(spec.get("sx", 640.0), spec.get("sy", 360.0))
	var high: float = spec.get("high", 120.0)
	var deep: float = reach - float(spec.get("z", -2.0))
	var middle := camera.project_position(spot, deep)
	var top := camera.project_position(spot - Vector2(0, high * 0.5), deep)
	var unit := (top - middle).length() * 2.0 / 100.0 # Of a letter 100 high.
	var across := (camera.project_position(spot + Vector2(10, 0), deep) - middle).normalized()
	var up := (top - middle).normalized()
	if spec.has("x"):
		# A place in the canyon instead: x, y and how tall it is in pixels of the map, square to the fight.
		middle = Vector3(spec.x / 32.0, -spec.y / 32.0, spec.get("z", -2.0))
		unit = float(spec.tall) / 3200.0
		across = Vector3.RIGHT
		up = Vector3.UP
	word.node.transform = Transform3D(Basis(across, up, across.cross(up)), middle)
	if spec.has("turn"):
		word.node.rotate_object_local(Vector3.UP, deg_to_rad(spec.turn))
	add_child(word.node)
	word.ink = ShaderMaterial.new()
	word.ink.shader = _rock
	word.ink.set_shader_parameter(&"glow", Color(spec.get("tint", "ff5cf0")))
	word.ink.set_shader_parameter(&"hot", Look.HOT)
	word.ink.set_shader_parameter(&"power", 0.0)
	word.ink.set_shader_parameter(&"air", Color(spec.get("air", "ab86ee00")))
	var pens := Letters.layout(text, spec.get("track", 9.0))
	word.wide = pens[-1]
	var slice := spec.has("cut")
	var angle := deg_to_rad(spec.get("angle", -12.0))
	word.along = Vector2.from_angle(angle)
	var through := Vector2(pens[-1] * 0.5, 100.0 * float(spec.get("off", 0.5)))
	if slice:
		word.cut = float(spec.cut)
	for i: int in text.length():
		if text[i] == " ":
			continue
		var glyph := Letters.glyph(text[i])
		var at := Vector3((pens[i] - pens[-1] * 0.5) * unit, -50.0 * unit, 0)
		word.bits.append(_bit(word, spec, glyph, at, unit, i, false))
		if slice:
			for upper: bool in [true, false]:
				var part := _sliced(glyph, through - Vector2(pens[i], 0), word.along, upper)
				if part.pieces:
					word.halves.append(_bit(word, spec, part, at, unit, i, upper))
	if slice:
		_draw_line(word, unit, Color(spec.get("tint", "ff5cf0")), through)
		_break(word, unit, through)
	words.append(word)
	return word


func _bit(word: Word, spec: Dictionary, glyph: Letters.Glyph, at: Vector3, unit: float, index: int, upper: bool) -> Bit:
	var bit := Bit.new()
	bit.index = index
	bit.upper = upper
	bit.home = at
	var low := Vector2(INF, INF)
	var most := -low
	for piece: Letters.Piece in glyph.pieces:
		for corner: Vector2 in piece.rings[0]:
			low = low.min(corner)
			most = most.max(corner)
	var middle := (low + most) * 0.5
	bit.hub = Vector3(middle.x * unit, (100.0 - middle.y) * unit, 0)
	bit.spin = Vector3(random.randf_range(-0.5, 0.5), random.randf_range(-0.4, 0.4), random.randf_range(-1.2, -0.2) if upper else random.randf_range(-0.2, 0.2))
	bit.push = Vector3(random.randf_range(0.6, 1.2), random.randf_range(0.0, 0.7), random.randf_range(0.0, 0.8))
	bit.node = MeshInstance3D.new()
	bit.node.mesh = _solid(glyph, unit) if spec.get("style", "white") == "white" else _carved(glyph, unit, index + hash(spec.text) % 97, spec)
	bit.node.material_override = word.ink
	bit.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bit.node.extra_cull_margin = 50.0
	word.node.add_child(bit.node)
	return bit


# The way the game's own signs are cut: a white face, a slope round it and dark round everything. Here its bottom left corner is at 0.
static func _solid(glyph: Letters.Glyph, unit: float) -> ArrayMesh:
	var solid := Solid.new()
	for piece: Letters.Piece in glyph.pieces:
		Herald._carve(solid, piece, glyph.width)
	for i: int in solid.points.size():
		var at := solid.points[i]
		solid.points[i] = Vector3((at.x + glyph.width * 0.5) * unit, (at.y + 50.0) * unit, (at.z - 2.0) * unit * 9.0)
	return solid.mesh()


# The way the name on the title is cut: out of layers of rock.
static func _carved(glyph: Letters.Glyph, unit: float, key: int, spec: Dictionary) -> ArrayMesh:
	var carve := Carve.new(key)
	carve.top = 100.0 * unit
	carve.grain = unit * float(spec.get("grain", 12.0))
	carve.sway = unit * 4.0
	carve.letter(glyph, Vector3.ZERO, 100.0 * unit, unit * float(spec.get("deep", 45.0)), 3.6, 8.0)
	# The dark line round it that keeps it clear of whatever is behind it.
	var rim: float = spec.get("rim", 5.0)
	if rim > 0.0:
		for piece: Letters.Piece in glyph.pieces:
			var board := PackedVector3Array()
			for ring: int in piece.rings.size():
				for k: int in piece.rings[ring].size():
					var corner := piece.rings[ring][k] + piece.miters[ring][k] * rim
					board.append(Vector3(corner.x * unit, (100.0 - corner.y) * unit, -6.0 * unit))
			for i: int in range(0, piece.faces.size(), 3):
				var a := board[piece.faces[i]]
				var b := board[piece.faces[i + 1]]
				var c := board[piece.faces[i + 2]]
				if (b - a).cross(c - a).z > 0.0:
					var other := b
					b = c
					c = other
				carve.shape.tri(a, b, c, Look.INK)
	return carve.mesh()


# What's left of a letter on one side of a line.
static func _sliced(glyph: Letters.Glyph, through: Vector2, along: Vector2, upper: bool) -> Letters.Glyph:
	var side := Vector2(along.y, -along.x) if upper else Vector2(-along.y, along.x)
	var half := PackedVector2Array([through - along * FAR, through + along * FAR, through + along * FAR + side * FAR, through - along * FAR + side * FAR])
	var out := Letters.Glyph.new()
	out.width = glyph.width
	for piece: Letters.Piece in glyph.pieces:
		var outers: Array[PackedVector2Array] = Geometry2D.intersect_polygons(piece.rings[0], half)
		var holes: Array[PackedVector2Array] = []
		for hole: PackedVector2Array in piece.rings.slice(1):
			var next: Array[PackedVector2Array] = []
			for outer: PackedVector2Array in outers:
				for found: PackedVector2Array in Geometry2D.clip_polygons(outer, hole):
					if Geometry2D.is_polygon_clockwise(found):
						holes.append(found)
					else:
						next.append(found)
			outers = next
		for outer: PackedVector2Array in outers:
			var made := Letters.Piece.new()
			made.rings.append(outer)
			for hole: PackedVector2Array in holes:
				if Geometry2D.is_point_in_polygon(hole[0], outer):
					made.rings.append(hole)
			for ring: PackedVector2Array in made.rings:
				made.miters.append(Letters.miters(ring))
			made.faces = Letters._triangulate(made.rings)
			out.pieces.append(made)
	return out


# The line of light the blade leaves, a little longer than the word.
func _draw_line(word: Word, unit: float, tint: Color, through: Vector2) -> void:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var along := Vector3(word.along.x, -word.along.y, 0)
	var side := Vector3(-along.y, along.x, 0)
	var middle := Vector3((through.x - word.wide * 0.5) * unit, (50.0 - through.y) * unit, unit * 14.0)
	var long := (word.wide * 0.5 + 60.0) * unit
	for layer: Array in [[16.0, Color(tint, 0.0), Color(tint, 0.85)], [4.0, Color(1, 1, 1, 0.0), Color.WHITE]]:
		for turn: float in [-1.0, 1.0]:
			var edge: Vector3 = side * turn * float(layer[0]) * unit
			for half: float in [-1.0, 1.0]:
				var tip := middle + along * long * half
				points.append_array([middle, middle + edge, tip])
				colors.append_array([layer[2], layer[1], layer[1]])
	word.line = MeshInstance3D.new()
	word.line.mesh = Canyon._sheet(points, colors)
	word.glow = ShaderMaterial.new()
	word.glow.shader = _shine
	word.line.material_override = word.glow
	word.line.visible = false
	word.line.extra_cull_margin = 50.0
	word.node.add_child(word.line)


# Chips that fly off along the cut.
func _break(word: Word, unit: float, through: Vector2) -> void:
	for i: int in 26:
		var stone := Carve.new(200 + i)
		stone.top = random.randf_range(0.0, 60.0) * unit
		stone.grain = unit * 12.0
		stone.bleached = false
		var size := unit * random.randf_range(1.5, 5.0)
		stone.stone(Vector3.ZERO, Vector3(size * 1.2, size, size), 0, 0.3)
		var node := MeshInstance3D.new()
		node.mesh = stone.mesh()
		node.material_override = word.ink
		node.visible = false
		word.node.add_child(node)
		var share := random.randf_range(-0.5, 0.5)
		var at := Vector3(share * word.wide * unit, 0, unit * 8.0)
		at.y = (50.0 - through.y) * unit - word.along.y / word.along.x * share * word.wide * unit
		var go := Vector3(random.randf_range(-0.6, 1.6), random.randf_range(0.4, 2.4), random.randf_range(0.2, 1.8)) * unit * 90.0
		word.chips.append([node, at, go, Vector3(random.randf(), random.randf(), random.randf()).normalized(), random.randf_range(4.0, 14.0), share + 0.5])


## Puts everything where it is by "now", in seconds.
func tick(now: float) -> void:
	_move(now)
	for word: Word in words:
		var age := now - word.born
		word.node.visible = age >= 0.0 and now < word.gone
		if not word.node.visible:
			continue
		var past := age - word.cut
		for bit: Bit in word.bits:
			bit.node.visible = past < 0.0
			if past < 0.0:
				_enter(word, bit, age)
		for bit: Bit in word.halves:
			bit.node.visible = past >= 0.0
			if past >= 0.0:
				_part(word, bit, past)
		if word.line:
			word.line.visible = past >= 0.0 and past < 0.30
			word.glow.set_shader_parameter(&"power", clampf(1.0 - past / 0.30, 0.0, 1.0))
		word.ink.set_shader_parameter(&"power", clampf(1.0 - past / 0.35, 0.0, 1.0) if past >= 0.0 and past < 0.35 else 0.0)
		for chip: Array in word.chips:
			var since := past - float(chip[5]) * 0.06
			var node: MeshInstance3D = chip[0]
			node.visible = since > 0.0 and since < 1.2
			if node.visible:
				var go: Vector3 = chip[2]
				node.position = chip[1] + go * since + Vector3(0, -0.5 * go.length() * 2.2 * since * since, 0)
				node.basis = Basis(chip[3], float(chip[4]) * since).scaled(Vector3.ONE * (1.0 - smoothstep(0.7, 1.2, since)))


func _enter(word: Word, bit: Bit, age: float) -> void:
	var late := age - bit.index * 0.018 * word.step
	var at := bit.home
	var size := 1.0
	var turn := 0.0
	match word.enters:
		"slam":
			# From close to the camera onto its place, a little too far, and back.
			var share := clampf(age / 0.10, 0.0, 1.0)
			size = lerpf(2.6, 1.0, 1.0 - pow(1.0 - share, 2.4)) if share < 1.0 else 1.0 + 0.06 * sin((age - 0.10) * 40.0) * exp(-(age - 0.10) * 16.0)
			bit.node.visible = share > 0.02
			# The whole word grows about its own middle.
			bit.node.transform = Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(at.x * size, at.y * size, 0))
			return
		"drop":
			var share := clampf(late / 0.12, 0.0, 1.0)
			bit.node.visible = late > 0.0
			at.y += (1.0 - share * share) * bit.hub.y * 7.0 * float(share < 1.0)
			if share >= 1.0:
				at.y += absf(sin((late - 0.12) * 22.0)) * exp(-(late - 0.12) * 14.0) * bit.hub.y * 0.3
		"rise":
			var share := clampf(late / 0.22, 0.0, 1.0)
			bit.node.visible = late > 0.0
			at.y -= pow(1.0 - share, 3.0) * bit.hub.y * 4.0
		"pop":
			var share := clampf(late / 0.12, 0.0, 1.0)
			bit.node.visible = late > 0.0
			size = maxf(0.001, smoothstep(0.0, 1.0, share) * (1.0 + 0.45 * sin(PI * share)))
	bit.node.transform = Transform3D(Basis(Vector3.BACK, turn).scaled(Vector3.ONE * size), at + bit.hub * (1.0 - size))


# After the cut: the upper halves slide off along it and come down, and the lower ones stay a moment longer.
func _part(word: Word, bit: Bit, past: float) -> void:
	var along := Vector3(word.along.x, -word.along.y, 0)
	var off := Vector3(-along.y, along.x, 0)
	var tall := absf(bit.home.y) * 2.0
	var late := maxf(0.0, past - bit.index * 0.012)
	var slid := 1.0 - exp(-late * 9.0)
	var at := bit.home
	var turn := Vector3.ZERO
	if bit.upper:
		at += (along * 0.20 + off * 0.10) * tall * slid * (word.slides / 0.22)
		var falling := maxf(0.0, late - 0.34 - bit.index * 0.02)
		if word.falls:
			at += bit.push * tall * falling * 0.9 + Vector3(0, -0.5 * tall * 9.0 * falling * falling, 0)
			turn = bit.spin * falling * 3.0 + Vector3(0, 0, -0.05 * slid)
	else:
		at -= off * 0.03 * tall * slid
		var falling := maxf(0.0, late - 0.62 - bit.index * 0.02)
		if word.falls:
			at += Vector3(0, -0.5 * tall * 9.0 * falling * falling, 0)
			turn = bit.spin * falling * 1.5
	bit.node.transform = Transform3D(Basis.IDENTITY, at + bit.hub) * Transform3D(Basis.from_euler(turn), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -bit.hub)


# --- A sword on its own -----------------------------------------------------------------------------------------------------------


# One that flies in and stays, for the hyphen.
class Prop:
	var node := Node3D.new()
	var light: Node3D
	var born := 0.0
	var gone := INF
	var home := Vector3.ZERO
	var from := Vector3.ZERO
	var takes := 0.2
	var turn := 0.0
	var turns := 0.0
	var size := 1.0


var props: Array[Prop] = []


## A sword at a place in the canyon: x and y in pixels of the map, z in units, how long from pommel to tip in pixels of the map, whose
## hilt it is, its color, and where it comes from.
func lay(spec: Dictionary, now: float) -> void:
	var prop := Prop.new()
	prop.born = now
	prop.home = Vector3(spec.x / 32.0, -spec.y / 32.0, spec.get("z", 0.0))
	prop.from = prop.home + Vector3(spec.get("dx", -400.0) / 32.0, -spec.get("dy", 0.0) / 32.0, spec.get("dz", 0.0))
	prop.takes = spec.get("takes", 0.2)
	prop.turn = deg_to_rad(spec.get("angle", 0.0))
	prop.turns = spec.get("turns", 0.0)
	prop.size = float(spec.long) / 32.0 / (Hilts.REACH + 2.0 * Hilts.MOUTH)
	var hilt := Hilts.build(int(spec.get("hilt", 0)))
	prop.light = Hilts.beam(Color(spec.get("ink", "ff2f58")), [])
	prop.light.transform = Hilts.mouth()
	prop.node.add_child(hilt)
	prop.node.add_child(prop.light)
	add_child(prop.node)
	props.append(prop)


func _move(now: float) -> void:
	for prop: Prop in props:
		var age := now - prop.born
		prop.node.visible = age >= 0.0 and now < prop.gone
		var share := clampf(age / prop.takes, 0.0, 1.0)
		var past := maxf(0.0, age - prop.takes)
		# It stops dead, and what's left of its speed makes it hum like a ruler on the edge of a desk.
		var shakes := 0.10 * sin(past * 95.0) * exp(-past * 9.0) if share >= 1.0 else 0.0
		var angle := prop.turn + shakes + prop.turns * TAU * (1.0 - share)
		var middle := Vector3((Hilts.REACH) * 0.5, 0, 0)
		var form := Transform3D(Basis(Vector3.BACK, angle) * Basis.from_scale(Vector3.ONE * prop.size), prop.from.lerp(prop.home, share))
		prop.node.transform = form * Transform3D(Basis.IDENTITY, -middle)
