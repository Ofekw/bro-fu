extends "res://game/view/shape.gd"
## Builds closed solids for props out of outlines and rings. Sizes are in pixels with y up and
## z towards the viewer. Outlines run clockwise, seen from the front or from above.

# What glows takes no light, so its facets get theirs baked in. It comes from where the sun
# is by day, and what faces away from it keeps this much of its colour.
const SUN := Vector3(0.50, 0.65, 0.57)
const SHADE := Color(0.86, 0.55, 0.95)


# An outline standing at one depth.
static func at(outline: Array, z: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for corner: Vector2 in outline:
		ring.append(Vector3(corner.x, corner.y, z))
	return ring


# A ring standing at one depth. With 10 sides, its top and bottom are flat.
static func oval(sides: int, half: Vector2, middle: float, z: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for i: int in sides:
		var angle := TAU * (i + 0.5) / sides
		ring.append(Vector3(sin(angle) * half.x, middle + cos(angle) * half.y, z))
	return ring


# A ring lying flat at one height. The middle is its x and z.
static func level(sides: int, radius: float, y: float, turn := 0.0, middle := Vector2.ZERO) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for i: int in sides:
		var angle := turn + TAU * i / sides
		ring.append(Vector3(middle.x + cos(angle) * radius, y, middle.y + sin(angle) * radius))
	return ring


# The same outline with every side moved in.
static func inset(outline: Array, by: float) -> Array:
	var smaller := []
	for i: int in outline.size():
		var before: Vector2 = outline[i - 1]
		var corner: Vector2 = outline[i]
		var after: Vector2 = outline[(i + 1) % outline.size()]
		var one := _inward(corner - before)
		var other := _inward(after - corner)
		smaller.append(corner + (one + other) * by / (1.0 + one.dot(other)))
	return smaller


static func _inward(side: Vector2) -> Vector2:
	return Vector2(side.y, -side.x).normalized()


# The sides between two rings, the nearer or upper one first. The tones go round and round.
func walls(near: PackedVector3Array, far: PackedVector3Array, tones: Array) -> void:
	for i: int in near.size():
		var next := (i + 1) % near.size()
		quad(near[i], far[i], far[next], near[next], tones[i % tones.size()])


# Closes a ring at the near end, or at the far one.
func cap(ring: PackedVector3Array, tone: Color, far := false) -> void:
	for i: int in range(1, ring.size() - 1):
		if far:
			tri(ring[0], ring[i + 1], ring[i], tone)
		else:
			tri(ring[0], ring[i], ring[i + 1], tone)


# Rings from near to far with a band of walls between each two, closed at both ends.
func loft(rings: Array, near: Color, bands_between: Array, far: Color) -> void:
	cap(rings[0], near)
	for i: int in bands_between.size():
		walls(rings[i], rings[i + 1], bands_between[i])
	cap(rings[-1], far, true)


# A slab with its front and back edges cut off. Edges and sides are tones, in the order of the outline.
func plate(outline: Array, near: float, far: float, cut: float, face: Color, edges: Array, sides: Array) -> void:
	var smaller := inset(outline, cut)
	var rings := [at(smaller, near), at(outline, near - cut), at(outline, far + cut), at(smaller, far)]
	loft(rings, face, [edges, sides, edges], face)


# A closed tube. Its rings go round it once: out over the front, back along the outside,
# in over the back and forward along the inside.
func hoop(rings: Array, bands_between: Array) -> void:
	for i: int in rings.size():
		walls(rings[i], rings[(i + 1) % rings.size()], bands_between[i])


# Bakes light into everything, or only into what glows.
func shade(everything := true) -> void:
	for i: int in points.size():
		if everything or colors[i].a < 1.0:
			var lit := clampf(normals[i].dot(SUN) * 0.9 + 0.35, 0.0, 1.0)
			colors[i] *= SHADE.lerp(Color.WHITE, lit)


# The finished shape, in units.
func model() -> ArrayMesh:
	for i: int in points.size():
		points[i] /= 32.0
	return mesh()
