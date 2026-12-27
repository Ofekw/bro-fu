extends RefCounted
## The game's own alphabet: every letter is a few straight cuts through a slab of rock.

const Icon = preload("res://game/ui/icons.gd")

# Cap height is 100 units with y pointing down. ";" starts a separate piece and "|" a hole.
const CUTS := {
	"A": "27,0 61,0 88,100 58,100 54,83 34,83 30,100 0,100|44,30 50,61 38,61",
	"B": "0,0 59,0 77,14 77,36 66,48 81,61 81,86 63,100 0,100|28,22 45,22 50,31 45,40 28,40|28,59 48,59 54,69 48,79 28,79",
	"C": "20,0 77,0 70,26 36,26 28,36 28,64 36,74 70,74 77,100 20,100 0,82 0,18",
	"D": "0,0 58,0 84,24 84,76 58,100 0,100|28,25 46,25 56,42 56,58 46,75 28,75",
	"E": "0,0 68,0 62,24 28,24 28,38 58,38 53,61 28,61 28,76 62,76 68,100 0,100",
	"F": "0,0 67,0 61,25 28,25 28,42 57,42 52,66 28,66 28,100 0,100",
	"G": "20,0 78,0 71,26 36,26 28,36 28,64 36,74 54,74 54,65 41,65 47,44 82,44 82,100 20,100 0,82 0,18",
	"H": "0,0 28,0 28,37 54,37 54,0 82,0 82,100 54,100 54,62 28,62 28,100 0,100",
	"I": "0,0 28,0 28,100 0,100",
	"J": "39,0 67,0 67,82 48,100 0,100 7,74 32,74 39,66",
	"K": "0,0 28,0 28,36 49,0 83,0 56,46 85,100 53,100 36,67 28,78 28,100 0,100",
	"L": "0,0 28,0 28,75 58,75 65,100 0,100",
	"M": "0,0 32,0 52,43 72,0 104,0 104,100 77,100 77,48 60,82 44,82 27,48 27,100 0,100",
	"N": "0,0 30,0 58,50 58,0 86,0 86,100 56,100 28,50 28,100 0,100",
	"Ñ": "0,0 30,0 58,50 58,0 86,0 86,100 56,100 28,50 28,100 0,100;21,-27 71,-27 65,-9 15,-9",
	"O": "21,0 65,0 86,20 86,80 65,100 21,100 0,80 0,20|43,23 58,40 58,60 43,77 28,60 28,40",
	"P": "0,0 60,0 79,16 79,50 60,67 28,67 28,100 0,100|28,23 45,23 52,33 45,43 28,43",
	"Q": "21,0 65,0 86,20 86,74 79,82 92,100 61,100 21,100 0,80 0,20|43,23 58,40 58,60 43,77 28,60 28,40",
	"R": "0,0 60,0 79,16 79,46 66,59 84,100 53,100 39,66 28,66 28,100 0,100|28,23 45,23 52,33 45,43 28,43",
	"S": "18,0 74,0 67,24 34,24 28,31 34,38 60,38 77,53 77,83 59,100 0,100 7,76 43,76 49,69 43,62 17,62 0,47 0,16",
	"T": "0,0 76,0 70,26 52,26 52,100 24,100 24,26 6,26",
	"U": "0,0 28,0 28,66 36,76 47,76 55,66 55,0 83,0 83,82 65,100 18,100 0,82",
	"V": "0,0 31,0 43,62 55,0 86,0 59,100 27,100",
	"W": "0,0 29,0 38,58 49,10 69,10 80,58 89,0 118,0 99,100 71,100 59,52 47,100 19,100",
	"X": "0,0 33,0 43,25 53,0 86,0 61,49 86,100 53,100 43,74 33,100 0,100 25,49",
	"Y": "0,0 32,0 42,29 52,0 84,0 56,62 56,100 28,100 28,62",
	"Z": "5,0 75,0 75,23 38,75 69,75 75,100 0,100 0,77 37,25 0,25",
	"0": "20,0 63,0 83,20 83,80 63,100 20,100 0,80 0,20|35,23 48,23 56,34 56,66 48,77 35,77 27,66 27,34",
	"1": "18,0 46,0 46,100 18,100 18,33 0,38 0,13",
	"2": "5,0 57,0 76,17 76,42 63,55 38,75 70,75 76,100 0,100 0,72 42,44 48,34 42,25 0,25",
	"3": "5,0 58,0 75,14 75,36 64,48 77,61 77,86 60,100 0,100 7,76 43,76 49,68 43,60 20,60 20,39 41,39 47,32 41,24 0,24",
	"4": "40,0 67,0 67,58 81,58 81,80 67,80 67,100 40,100 40,80 0,80 0,61|40,33 40,58 24,58",
	"5": "5,0 71,0 65,24 30,24 29,37 58,37 76,53 76,83 58,100 0,100 7,76 42,76 48,68 42,60 1,60",
	"6": "20,0 69,0 62,24 35,24 27,33 27,39 60,39 77,54 77,83 59,100 20,100 0,82 0,18|27,60 44,60 50,69 44,78 33,78 27,71",
	"7": "0,0 73,0 73,22 43,100 12,100 41,25 6,25",
	"8": "19,0 59,0 76,14 76,37 66,48 78,60 78,85 60,100 18,100 0,85 0,60 12,48 2,37 2,14|39,19 50,29 39,40 28,29|39,58 52,69 39,81 26,69",
	"9": "57,100 8,100 15,76 42,76 50,67 50,61 17,61 0,46 0,17 18,0 57,0 77,18 77,82|50,40 33,40 27,31 33,22 44,22 50,29",
	"!": "0,0 31,0 24,63 7,63;4,74 27,74 27,100 4,100",
	"?": "5,0 53,0 70,16 70,40 56,54 44,60 44,67 17,67 17,46 36,38 42,31 36,24 0,24;18,76 44,76 44,100 18,100",
	".": "0,75 25,75 25,100 0,100",
	",": "0,75 25,75 25,98 11,117 0,117",
	":": "0,22 25,22 25,47 0,47;0,71 25,71 25,96 0,96",
	"'": "0,0 25,0 19,33 6,33",
	"-": "5,39 47,39 42,62 0,62",
	"+": "20,23 42,23 42,41 62,41 62,62 42,62 42,81 20,81 20,62 0,62 0,41 20,41",
	"=": "5,28 57,28 52,47 0,47;5,58 57,58 52,77 0,77",
	"×": "0,51 14,37 31,54 48,37 62,51 45,68 62,85 48,99 31,82 14,99 0,85 17,68",
	"/": "35,0 60,0 25,100 0,100",
	"<": "33,10 60,10 30,50 60,90 33,90 0,50",
	">": "0,10 27,10 60,50 27,90 0,90 30,50",
	"(": "17,-6 40,-6 27,24 27,76 40,106 17,106 0,78 0,22",
	")": "0,-6 23,-6 40,22 40,78 23,106 0,106 13,76 13,24",
	"[": "0,-6 40,-6 36,14 24,14 24,86 36,86 40,106 0,106",
	"]": "0,-6 40,-6 40,106 0,106 4,86 16,86 16,14 4,14",
	"|": "0,-6 20,-6 20,106 0,106",
	"#": "20,0 42,0 40,22 51,22 53,0 75,0 73,22 84,22 82,43 71,43 70,57 81,57 79,78 68,78 66,100 44,100 46,78 35,78 33,100 11,100 13,78 2,78 4,57 15,57 16,43 5,43 7,22 18,22|38,43 37,57 48,57 49,43",
	"&": "19,0 55,0 69,14 69,33 53,46 64,58 72,46 96,46 80,74 98,100 64,100 57,91 46,100 18,100 0,84 0,62 17,48 6,34 6,14|38,19 46,27 38,36 30,27|37,59 47,72 39,80 27,72",
	"%": "14,0 34,0 48,14 48,36 34,50 14,50 0,36 0,14|24,16 32,25 24,34 16,25;66,0 88,0 34,100 12,100;66,50 86,50 100,64 100,86 86,100 66,100 52,86 52,64|76,66 84,75 76,84 68,75",
	"*": "28,20 56,50 28,80 0,50",
}
const SPACE := 34.0
const TRACK := 9.0
# How far a gap between two letters can open before it stops counting towards kerning.
const GAP_REACH := 34.0
const RUNGS := 25


# One solid piece of a letter: an outline and its holes, wound so rock is always on the same side.
class Piece extends RefCounted:
	var rings: Array[PackedVector2Array] = []
	# Per ring vertex, the outward step that moves both neighbouring edges out by one unit.
	var miters: Array[PackedVector2Array] = []
	# Triangles, indexing the rings' vertices joined end to end.
	var faces := PackedInt32Array()


class Glyph extends RefCounted:
	var pieces: Array[Piece] = []
	var width := 0.0
	# Empty space on each side of the letter at a ladder of heights, for kerning.
	var left := PackedFloat32Array()
	var right := PackedFloat32Array()


static var _glyphs: Dictionary[String, Glyph] = {}
static var _kerns: Dictionary[String, float] = {}


# An unknown character is as blank as a space.
static func glyph(letter: String) -> Glyph:
	if _glyphs.has(letter):
		return _glyphs[letter]
	var made := Glyph.new()
	_glyphs[letter] = made
	# Some signs are others in a mirror.
	var twin: String = Icon.LEFT.find_key(letter) if letter in Icon.LEFT.values() else ""
	var across := glyph(twin).width if twin else 0.0
	var cuts: String = CUTS.get(letter, Icon.CUTS.get(twin if twin else letter, ""))
	if not cuts:
		made.width = SPACE
		return made
	for source: String in cuts.split(";"):
		var piece := Piece.new()
		for contour: String in source.split("|"):
			var ring := PackedVector2Array()
			for pair: String in contour.split(" ", false):
				var at := Vector2(pair.get_slice(",", 0).to_float(), pair.get_slice(",", 1).to_float())
				if twin:
					at.x = across - at.x
				ring.append(at)
				made.width = maxf(made.width, at.x)
			# Godot tests this with y up. Outlines run clockwise on screen and holes the other way.
			if Geometry2D.is_polygon_clockwise(ring) == piece.rings.is_empty():
				ring.reverse()
			piece.rings.append(ring)
			piece.miters.append(miters(ring))
		piece.faces = _triangulate(piece.rings)
		made.pieces.append(piece)
	_measure(made)
	return made


# Where each letter starts, then where the text ends. In units, with kerning applied.
static func layout(text: String, track := TRACK) -> PackedFloat32Array:
	var pens := PackedFloat32Array()
	var pen := 0.0
	for i: int in text.length():
		if i:
			pen += track + kern(text[i - 1], text[i])
		pens.append(pen)
		pen += glyph(text[i]).width
	pens.append(pen)
	return pens


static func width(text: String, size: float, track := TRACK) -> float:
	return layout(text, track)[-1] * size / 100.0


# Pulls open pairs such as "LT" together until the space between them looks even.
static func kern(a: String, b: String) -> float:
	if not CUTS.has(a) or not CUTS.has(b):
		return 0.0
	var pair := a + b
	if _kerns.has(pair):
		return _kerns[pair]
	var first := glyph(a)
	var second := glyph(b)
	var open := 0.0
	var nearest := INF
	for i: int in RUNGS:
		var gap := first.right[i] + second.left[i]
		nearest = minf(nearest, gap)
		open += minf(gap, GAP_REACH)
	_kerns[pair] = -minf(open / RUNGS * 0.62, nearest + TRACK * 0.5)
	return _kerns[pair]


# A plain shape to cut with, given as one outline running clockwise on screen.
static func piece(ring: PackedVector2Array) -> Piece:
	var made := Piece.new()
	made.rings.append(ring)
	made.miters.append(miters(ring))
	return made


# Per corner, the outward step that moves both edges beside it out by one unit.
static func miters(ring: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in ring.size():
		var before := (ring[i] - ring[i - 1]).normalized()
		var after := (ring[(i + 1) % ring.size()] - ring[i]).normalized()
		var a := Vector2(before.y, -before.x)
		var b := Vector2(after.y, -after.x)
		var mid := (a + b).normalized()
		# The floor keeps very sharp corners from growing spikes.
		out.append(mid / maxf(mid.dot(a), 0.4))
	return out


# Cuts a seam from the outline to each hole, which leaves one ring to triangulate.
static func _triangulate(rings: Array[PackedVector2Array]) -> PackedInt32Array:
	var points := rings[0].duplicate()
	var ids := PackedInt32Array(range(points.size()))
	var base := points.size()
	for hole: PackedVector2Array in rings.slice(1):
		var best := INF
		var from := 0
		var to := 0
		for i: int in points.size():
			# Two seams from one corner would cross.
			if ids.count(ids[i]) > 1:
				continue
			for j: int in hole.size():
				var gap := points[i].distance_squared_to(hole[j])
				if gap < best and not _blocked(points[i], hole[j], rings):
					best = gap
					from = i
					to = j
		var ring := points.slice(0, from + 1)
		var ring_ids := ids.slice(0, from + 1)
		for k: int in hole.size() + 1:
			ring.append(hole[(to + k) % hole.size()])
			ring_ids.append(base + (to + k) % hole.size())
		ring.append_array(points.slice(from))
		ring_ids.append_array(ids.slice(from))
		points = ring
		ids = ring_ids
		base += hole.size()
	var faces := PackedInt32Array()
	for corner: int in Geometry2D.triangulate_polygon(points):
		faces.append(ids[corner])
	return faces


static func _blocked(a: Vector2, b: Vector2, rings: Array[PackedVector2Array]) -> bool:
	for ring: PackedVector2Array in rings:
		for i: int in ring.size():
			var c := ring[i]
			var d := ring[(i + 1) % ring.size()]
			if c == a or c == b or d == a or d == b:
				continue
			if Geometry2D.segment_intersects_segment(a, b, c, d) != null:
				return true
	return false


static func _measure(made: Glyph) -> void:
	for rung: int in RUNGS:
		var y := 100.0 * (rung + 0.5) / RUNGS
		var low := INF
		var high := -INF
		for piece: Piece in made.pieces:
			var ring := piece.rings[0]
			for i: int in ring.size():
				var a := ring[i]
				var b := ring[(i + 1) % ring.size()]
				if (a.y <= y) == (b.y <= y):
					continue
				var x := lerpf(a.x, b.x, (y - a.y) / (b.y - a.y))
				low = minf(low, x)
				high = maxf(high, x)
		made.left.append(GAP_REACH if low == INF else low)
		made.right.append(GAP_REACH if high == -INF else made.width - high)
