extends RefCounted
## Each player's mark: their number on a cut stone. Every stone has its own outline, so
## nobody has to tell players apart by color alone. Their shots are slivers of that stone.

const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Pen = preload("res://game/ui/pen.gd")
const Type = preload("res://game/ui/type.gd")

# One outline per player, clockwise on screen and about one unit from the middle.
const CUTS := [
	[Vector2(-0.74, -0.94), Vector2(1.12, -0.94), Vector2(0.74, 0.94), Vector2(-1.12, 0.94)],
	[Vector2(-0.42, -1.02), Vector2(0.42, -1.02), Vector2(1.02, -0.42), Vector2(1.02, 0.42),
		Vector2(0.42, 1.02), Vector2(-0.42, 1.02), Vector2(-1.02, 0.42), Vector2(-1.02, -0.42)],
	[Vector2(-0.64, -0.96), Vector2(0.64, -0.96), Vector2(1.18, 0.94), Vector2(-1.18, 0.94)],
	[Vector2(-1.02, -0.94), Vector2(1.02, -0.94), Vector2(1.02, 0.20), Vector2(0, 1.16), Vector2(-1.02, 0.20)],
]
# How far down each outline is widest, as a share of half its height. Whatever lies on it goes there.
const MIDDLE := [0.0, 0.0, 0.08, -0.10]
# How much room each outline needs on either side of its middle, as a share of half its height, and
# its sliver half of that. The slab needs less than it reaches, because its neighbors lean the same way.
const ROOM := [0.93, 1.02, 1.12, 1.02]
# The same four outlines, slim enough to stand nine in a row.
const SHARDS := [
	[Vector2(-0.22, -1.0), Vector2(0.66, -1.0), Vector2(0.22, 1.0), Vector2(-0.66, 1.0)],
	[Vector2(-0.20, -1.0), Vector2(0.20, -1.0), Vector2(0.46, -0.6), Vector2(0.46, 0.6),
		Vector2(0.20, 1.0), Vector2(-0.20, 1.0), Vector2(-0.46, 0.6), Vector2(-0.46, -0.6)],
	[Vector2(-0.26, -1.0), Vector2(0.26, -1.0), Vector2(0.56, 1.0), Vector2(-0.56, 1.0)],
	[Vector2(-0.48, -0.95), Vector2(0.48, -0.95), Vector2(0.48, 0.3), Vector2(0, 1.15), Vector2(-0.48, 0.3)],
]


static func ring(id: int, at: Vector2, size: float) -> PackedVector2Array:
	return Transform2D(0, Vector2(size, size), 0, at) * PackedVector2Array(CUTS[id])


static func shard(id: int, at: Vector2, size: float) -> PackedVector2Array:
	return Transform2D(0, Vector2(size, size), 0, at) * PackedVector2Array(SHARDS[id])


static func draw(on: CanvasItem, id: int, at: Vector2, size: float, seen := 1.0, face := "") -> void:
	var sheet := Pen.Sheet.new(on)
	put(sheet, id, at, size, seen, face)
	sheet.draw(on)


# "size" is half the height, and "face" goes on the stone instead of the number.
static func put(sheet: Pen.Sheet, id: int, at: Vector2, size: float, seen := 1.0, face := "") -> void:
	var tones: Array = Look.CREW[id]
	var stone := ring(id, at, size)
	var ink := Color(Look.INK, seen)
	sheet.fill(stone, [ink], size * 0.18)
	sheet.gem(stone, Color(tones[0], seen), Color(tones[1], seen))
	var tall := size * 1.12
	sheet.type(face if face else str(id + 1), Vector2(at.x, at.y + size * MIDDLE[id] - tall * 0.5), tall, ink, Type.MID)


# The mark of a player who is out but has yet to come up as a zombie: only the outline is left, and a hand.
static func put_buried(sheet: Pen.Sheet, id: int, at: Vector2, size: float) -> void:
	var tone: Color = Look.CREW[id][0]
	var stone := ring(id, at, size)
	sheet.fill(stone, [Look.INK], size * 0.18)
	sheet.frame(stone, tone, size * 0.13)
	var tall := size * 1.2
	sheet.type(Icon.HAND, Vector2(at.x, at.y + size * MIDDLE[id] - tall * 0.5), tall, tone, Type.MID)


# The mark of a player who is out. "back" fills it up again from 0 to 1 as they return. "named" keeps their number on it.
static func put_out(sheet: Pen.Sheet, id: int, at: Vector2, size: float, back := 0.0, named := false) -> void:
	var tones: Array = Look.CREW[id]
	var stone := ring(id, at, size)
	sheet.fill(stone, [Look.INK], size * 0.18)
	if back > 0.0:
		var level := at.y + size * lerpf(1.2, -1.1, back)
		var pool := PackedVector2Array([Vector2(at.x - size * 2, level), Vector2(at.x + size * 2, level),
			Vector2(at.x + size * 2, at.y + size * 2), Vector2(at.x - size * 2, at.y + size * 2)])
		for part: PackedVector2Array in Geometry2D.intersect_polygons(stone, pool):
			if Geometry2D.is_polygon_clockwise(part):
				part.reverse()
			sheet.fill(part, [tones[2]])
	sheet.frame(stone, tones[1], size * 0.13)
	var tall := size * (1.12 if named else 0.92)
	var middle: float = at.y + (size * MIDDLE[id] if named else 0.0)
	sheet.type(str(id + 1) if named else Icon.CROSS, Vector2(at.x, middle - tall * 0.5), tall, tones[0], Type.MID)
