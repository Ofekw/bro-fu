extends SceneTree

const Ground = preload("res://game/ground.gd")
const CELL := Ground.CELL

var failures := 0


func _initialize() -> void:
	_check_holes()
	_check_seams()
	_check_hardness()
	_check_changes()
	_check_moves()
	_check_lines()
	print("Ground checks finished with %d failure(s)" % failures)
	quit(failures)


# A solid slab with open air above and below, wide enough to wrap a hole around the seam.
func _slab(material := Ground.DIRT) -> Ground:
	var ground := Ground.new(Vector2(0, 88), 40, 30)
	ground.fill(Rect2i(0, 10, 40, 10), material)
	ground.changes.clear()
	return ground


func _check_holes() -> void:
	var ground := _slab()
	var centre := Vector2(163, 88 + 119)
	var before := ground.cells.duplicate()
	var gone := ground.dig(centre, 27)
	var opened := 0
	for row: int in ground.rows:
		for column: int in ground.columns:
			var middle := ground.corner(column, row) + Vector2(4, 4)
			var was := before[row * ground.columns + column]
			var now := ground.value(column, row)
			var expected := Ground.AIR if middle.distance_to(centre) <= 27 else was
			if now != expected:
				_fail("Cell %d,%d is %d after the blast, expected %d" % [column, row, now, expected])
			opened += int(was != now)
	if gone != opened or gone < 30:
		_fail("The blast reported %d cells and removed %d" % [gone, opened])
	if ground.dig(centre, 27) != 0:
		_fail("Blasting an open hole again must remove nothing")


func _check_seams() -> void:
	# A blast at the corner of the map opens the same hole as one in the middle of it.
	var middle := Ground.new(Vector2(0, 88), 40, 30)
	middle.fill(Rect2i(0, 0, 40, 30), Ground.DIRT)
	var gone := middle.dig(Vector2(160, 208), 30)
	for spot: Vector2 in [Vector2(0, 88), Vector2(320, 88), Vector2(0, 328), Vector2(320, 328), Vector2(0, 208), Vector2(160, 88)]:
		var ground := Ground.new(Vector2(0, 88), 40, 30)
		ground.fill(Rect2i(0, 0, 40, 30), Ground.DIRT)
		if ground.dig(spot, 30) != gone:
			_fail("A blast on the seam at %s lost part of its hole" % spot)
		if ground.hits(Rect2(spot - Vector2(6, 16), Vector2(12, 32))):
			_fail("A fighter must fit in the hole on the seam at %s" % spot)
	# Rock on the far side of the seam is solid to a box or shot that crosses it.
	var wall := Ground.new(Vector2(0, 88), 40, 30)
	wall.fill(Rect2i(0, 0, 1, 30), Ground.DIRT)
	if not wall.hits(Rect2(315, 100, 12, 32)) or wall.hits(Rect2(308, 100, 12, 32)):
		_fail("The seam must be as solid as the rock on it, and no more")
	if wall.reach_x(Rect2(300, 100, 12, 32), 30) != 8 or wall.reach_x(Rect2(12, 100, 12, 32), -30) != -4:
		_fail("A step across the seam must stop at the rock")
	var met := wall.sweep(Vector2(300, 120), Vector2(30, 0), Vector2(5, 5))
	if not is_equal_approx(met.x, 0.5) or met.y != -1 or met.z != 0:
		_fail("A shot across the seam should stop halfway on the left face, got %s" % met)


func _check_hardness() -> void:
	var soft := _slab().dig(Vector2(160, 208), 28)
	var hard := _slab(Ground.ROCK).dig(Vector2(160, 208), 28)
	if hard <= 0 or hard * 2 > soft:
		_fail("Hard rock should give up a much smaller hole: soft %d, hard %d" % [soft, hard])
	if _slab(Ground.BEDROCK).dig(Vector2(160, 208), 500) != 0:
		_fail("Bedrock must survive any blast")


func _check_changes() -> void:
	# The view redraws only what changes lists, so every edited cell has to be in there.
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var ground := Ground.new(Vector2(0, 88), 40, 30)
	for trial: int in 200:
		if trial % 20 == 0:
			ground.fill(Rect2i(0, 0, 40, 30), Ground.DIRT)
		ground.changes.clear()
		var before := ground.cells.duplicate()
		ground.dig(Vector2(dice.randf_range(-40, 360), dice.randf_range(40, 370)), dice.randf_range(4, 60))
		var listed := PackedByteArray()
		listed.resize(before.size())
		for area: Rect2i in ground.changes:
			if not Rect2i(0, 0, 40, 30).encloses(area):
				_fail("Changed area %s leaves the grid" % area)
				return
			for row: int in range(area.position.y, area.end.y):
				for column: int in range(area.position.x, area.end.x):
					listed[row * 40 + column] = 1
		for i: int in before.size():
			if before[i] != ground.cells[i] and not listed[i]:
				_fail("Cell %d changed without being listed" % i)
				return


func _check_moves() -> void:
	# Every fast check has to agree with walking the same move in tiny steps.
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var met := 0
	var ground: Ground
	for trial: int in 3000:
		if trial % 100 == 0:
			ground = Ground.new(Vector2(0, 88), 24, 18)
			for spot: int in 60:
				ground.fill(Rect2i(dice.randi_range(0, 23), dice.randi_range(0, 17), 1, 1), Ground.DIRT)
		var half := Vector2(dice.randf_range(1, 9), dice.randf_range(1, 17))
		var start := Vector2(dice.randf_range(0, 192), dice.randf_range(88, 232))
		var box := Rect2(start - half, half * 2)
		if ground.hits(box):
			continue
		var travel := Vector2(dice.randf_range(-70, 70), dice.randf_range(-70, 70))
		var fraction := minf(1, ground.sweep(start, travel, half).x)
		met += int(fraction < 1)
		if not _agrees(ground, start, travel, half, fraction) \
				or not _agrees(ground, start, Vector2(travel.x, 0), half, ground.reach_x(box, travel.x) / travel.x) \
				or not _agrees(ground, start, Vector2(0, travel.y), half, ground.reach_y(box, travel.y) / travel.y):
			_fail("Trial %d: a move from %s by %s disagrees with walking it" % [trial, start, travel])
			return
		# A quick look can miss the tip of a corner on a slant, and nothing at all on the level.
		var speck := start.floor() + Vector2(0.4, 0.4)
		for way: Vector2 in [travel, Vector2(travel.x, 0), Vector2(0, travel.y)]:
			var clear := ground.sweep(speck, way, Vector2.ZERO).x > 1
			if ground.open(speck, way) != clear and (clear or way != travel):
				_fail("Trial %d: a quick look from %s by %s says the way is %s" % [trial, speck, way, "blocked" if clear else "open"])
				return
	if met < 500:
		_fail("Only %d sweeps met rock, too few to prove anything" % met)
	# A perfect diagonal meets the corner cell rather than slipping between two faces.
	var lone := Ground.new(Vector2(0, 88), 24, 18)
	lone.fill(Rect2i(5, 5, 1, 1), Ground.DIRT)
	if lone.sweep(Vector2(20, 88 + 20), Vector2(60, 60), Vector2(4, 4)).x > 1:
		_fail("A diagonal shot slipped through the corner of a cell")
	# Standing on rock is not being inside it.
	if lone.hits(Rect2(38, 88 + 8, 12, 32)) or lone.reach_y(Rect2(38, 88 + 8, 12, 32), 20) != 0:
		_fail("Feet resting on a face must be clear of it and go no further")


# On flat ground a fighter's middle sits exactly between two rows, and lines of sight have no thickness.
func _check_lines() -> void:
	for turned: bool in [false, true]:
		for way: int in [1, -1]:
			for both: bool in [false, true]:
				var ground := Ground.new(Vector2(0, 88), 30, 30)
				var size := Vector2i(4, 2 if both else 1)
				var corner := Vector2i(13, 14)
				ground.fill(Rect2i(Vector2i(corner.y, corner.x), Vector2i(size.y, size.x)) if turned else Rect2i(corner, size), Ground.DIRT)
				# Along the lower edge of the first row of rock.
				var middle := Vector2(120, 120)
				var travel := Vector2(100 * way, 0)
				var start := middle - travel * 0.5
				if turned:
					start = Vector2(start.y, start.x)
					travel = Vector2(travel.y, travel.x)
				var met := ground.sweep(start + ground.origin, travel, Vector2.ZERO).x
				if met != (0.34 if both else INF) and not is_equal_approx(met, 0.34 if both else INF):
					_fail("A line along an edge with rock on %s, way %d, turned %s, met %f" % ["both sides" if both else "one side", way, turned, met])
				if ground.hits(Rect2(middle + ground.origin, Vector2.ZERO)) != both:
					_fail("A point on an edge is inside rock only when both sides are, both=%s turned=%s" % [both, turned])


# A slightly bigger box must stop no later, and a slightly smaller one no earlier. That
# leaves room for a graze thinner than one step without hiding a real miss.
func _agrees(ground: Ground, start: Vector2, travel: Vector2, half: Vector2, fraction: float) -> bool:
	var slack := 0.1 / travel.length()
	return fraction >= _walk(ground, start, travel, half + Vector2(0.1, 0.1)) - slack \
		and fraction <= _walk(ground, start, travel, half - Vector2(0.1, 0.1)) + slack


func _walk(ground: Ground, start: Vector2, travel: Vector2, half: Vector2) -> float:
	var steps := maxi(1, ceili(travel.length() / 0.05))
	for i: int in range(1, steps + 1):
		if ground.hits(Rect2(start + travel * i / steps - half, half * 2)):
			return float(i - 1) / steps
	return 1.0

func _fail(message: String) -> void:
	failures += 1
	push_error(message)
