extends SceneTree

# The lines the 3D rock is built on, traced from cells laid out by hand and at random.

const Outline = preload("res://game/view/outline.gd")
const CELL := 8.0
const WIDE := 34
const TALL := 30

var failures := 0
var met := 0


func _initialize() -> void:
	_check_slab()
	_check_blast()
	_check_dug_corner()
	for seed_value: int in 12:
		_check_neighbours(seed_value)
		_check_areas(seed_value)
	_check(met > 12, "Neighbouring blocks have something to meet with")
	print("Outline checks finished with %d failure(s)" % failures)
	quit(failures)


# The floor has to be exactly where fighters stand on it.
func _check_slab() -> void:
	var cells := _air()
	_fill(cells, Rect2i(0, 12, WIDE, TALL - 12), Outline.INSIDE)
	var edges := Outline.trace(cells, WIDE, Vector2(80.0, 40.0))
	_check(edges.size() == 1, "A flat floor is one line")
	for i: int in edges[0].points.size():
		_check(is_equal_approx(edges[0].points[i].y, 40.0 + 12 * CELL), "A flat floor stays level")
		_check(edges[0].outward[i].is_equal_approx(Vector2.UP), "The way out of a floor is up")
	_check(edges[0].points[0].x < edges[0].points[-1].x, "Rock is on the right of its line")


func _check_blast() -> void:
	for radius: float in [22.0, 26.0, 30.0, 58.0]:
		var centre := Vector2(133.0, 118.0)
		var cells := _air()
		cells.fill(Outline.INSIDE)
		_dig(cells, centre, radius)
		var edges := Outline.trace(cells, WIDE, Vector2.ZERO, [Vector3(centre.x, centre.y, radius)])
		_check(edges.size() == 1, "A blast in solid rock leaves one line")
		_check(edges[0].marks.size() >= 12, "A bore has enough sides to look round")
		for i: int in edges[0].points.size():
			var gap := edges[0].points[i] - centre
			_check(absf(gap.length() - radius) < 3.0, "A bore is round, %.1f px off" % (gap.length() - radius))
			_check(edges[0].outward[i].dot(gap) < 0.0, "The way out of a bore is toward its middle")


# Only the edges a blast made count as dug, and the floor beside them doesn't move.
func _check_dug_corner() -> void:
	var cells := _air()
	_fill(cells, Rect2i(0, 12, WIDE, TALL - 12), Outline.INSIDE)
	var centre := Vector2(140.0, 100.0)
	_dig(cells, centre, 28.0)
	var dug := 0
	for edge: Outline.Edge in Outline.trace(cells, WIDE, Vector2.ZERO, [Vector3(centre.x, centre.y, 28.0)]):
		for i: int in edge.marks.size():
			var middle := (edge.points[i] + edge.points[i + 1]) * 0.5
			if edge.marks[i] & Outline.DUG:
				dug += 1
				_check(middle.distance_to(centre) < 34.0, "Nothing far from a blast is dug")
			else:
				_check(is_equal_approx(middle.y, 12 * CELL), "A blast leaves the floor beside it level")
	_check(dug > 4, "A blast in the floor leaves a dug edge")


# Each half is traced alone, so whatever one leaves on their border the other has to pick up.
func _check_neighbours(seed_value: int) -> void:
	var blasts: Array[Vector3] = []
	var cells := _random(seed_value, blasts)
	var half := WIDE / 2
	var seen: Array[Dictionary] = []
	for side: int in 2:
		var part := PackedByteArray()
		var wide := half + 1 - side
		for row: int in TALL:
			var from := row * WIDE + side * half
			part.append_array(cells.slice(from, from + wide))
		var ends := {}
		for edge: Outline.Edge in Outline.trace(part, wide, Vector2(side * half * CELL, 0.0), blasts):
			if edge.points[0].is_equal_approx(edge.points[-1]):
				continue
			for i: int in [0, edge.points.size() - 1]:
				var at := edge.points[i]
				# Only the ends on the border between the two, not those at the top and bottom.
				if absf(at.x - (half + 0.5) * CELL) < 6.0 and at.y > 10.0 and at.y < TALL * CELL - 10.0:
					ends[at.snappedf(0.01)] = [edge.outward[i].snappedf(0.01), edge.bits[i]]
		seen.append(ends)
	_check(seen[0] == seen[1], "Neighbouring blocks meet, seed %d: %s %s" % [seed_value, seen[0], seen[1]])
	met += seen[0].size()


# Loops go clockwise round rock and the other way round holes, and enclose what the cells do.
func _check_areas(seed_value: int) -> void:
	var blasts: Array[Vector3] = []
	var cells := _random(seed_value, blasts)
	for i: int in WIDE:
		for at: int in [i, (TALL - 1) * WIDE + i, (i % TALL) * WIDE, (i % TALL) * WIDE + WIDE - 1]:
			cells[at] = 0
	var inside := 0
	for cell: int in cells:
		inside += cell & Outline.INSIDE
	var area := 0.0
	var length := 0.0
	for edge: Outline.Edge in Outline.trace(cells, WIDE, Vector2.ZERO, blasts):
		_check(edge.points[0].is_equal_approx(edge.points[-1]), "A line that never leaves the block is a loop")
		for i: int in edge.marks.size():
			area += edge.points[i].cross(edge.points[i + 1]) * 0.5
			length += edge.points[i].distance_to(edge.points[i + 1])
			var out := edge.outward[i].length()
			_check(out > 0.98 and out < Outline.MITRE + 0.01, "The way out has a sensible length, not %.2f" % out)
	var gap := absf(area - inside * CELL * CELL)
	_check(gap < length * 1.5, "Lines enclose the rock, seed %d: %.0f px² out over %.0f px" % [seed_value, gap, length])


func _air() -> PackedByteArray:
	var cells := PackedByteArray()
	cells.resize(WIDE * TALL)
	return cells


func _fill(cells: PackedByteArray, area: Rect2i, value: int) -> void:
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			cells[row * WIDE + column] = value


func _dig(cells: PackedByteArray, centre: Vector2, radius: float) -> void:
	for i: int in cells.size():
		var at := (Vector2(i % WIDE, i / WIDE) + Vector2(0.5, 0.5)) * CELL
		if cells[i] & Outline.INSIDE and at.distance_to(centre) < radius:
			cells[i] = Outline.DUG


func _random(seed_value: int, blasts: Array[Vector3]) -> PackedByteArray:
	var generator := RandomNumberGenerator.new()
	generator.seed = seed_value
	var cells := _air()
	for i: int in 5:
		var size := Vector2i(generator.randi_range(4, 16), generator.randi_range(3, 12))
		var at := Vector2i(generator.randi_range(0, WIDE - size.x), generator.randi_range(0, TALL - size.y))
		_fill(cells, Rect2i(at, size), Outline.INSIDE)
	# One slab right across the middle, so there's always an edge to follow over the border.
	_fill(cells, Rect2i(0, 14, WIDE, 4), Outline.INSIDE)
	for i: int in 4:
		var blast := Vector3(generator.randf_range(0.0, WIDE * CELL), generator.randf_range(0.0, TALL * CELL), 26.0 + i * 4.0)
		blasts.append(blast)
		_dig(cells, Vector2(blast.x, blast.y), blast.z)
	return cells


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
