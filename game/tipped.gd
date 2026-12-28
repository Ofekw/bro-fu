## A canyon tipped a quarter turn onto its side. The square in the middle is the very rock everyone
## was fighting over. What stood either side of it has gone off the top and bottom, and rock that
## was out of sight above and below it has come in from the sides. The layers all stand on end.
extends "res://game/canyon.gd"

const LEDGE := 7

var _level: Ground
var _done := 0


## Level is the rock before it was tipped, and way is 1 for right or -1 for left. Nothing's there
## until grow() has done all its work.
func _init(key: int, board: Ground, twin: RefCounted, level: Ground, way: int) -> void:
	_level = level
	if absi(way) == 2:
		board.upended = true
	else:
		board.tipped = way
	super(key, twin.shape, board, twin)
	# Its cliffs run along the layers, not across them, so none are cut back.
	_cut = PackedInt32Array()
	_cut.resize(strata.size())


func _build() -> void:
	pass


## Do the next bit of work. Returns whether there's any left.
func grow() -> bool:
	if ground.upended:
		_upend()
		return false
	_done += 1
	match _done:
		1:
			_tip()
		2:
			_fill_wings()
		3:
			_trim()
		4, 5:
			_smooth()
		6:
			_weather()
		7:
			_harden()
	return _done < 7


# Put it on its head. Half a turn leaves the base rock where it is, so all of it fits and nothing has to grow.
func _upend() -> void:
	ground.cells = _upended(_level.cells)
	ground.back = _upended(_level.back)
	ground.scars = _upended(_level.scars)
	for hole: Ground.Hole in _level.holes:
		ground.holes.append_array(ground.tipped_over(hole, 2))


func _upended(grid: PackedByteArray) -> PackedByteArray:
	var turned := grid.duplicate()
	turned.reverse()
	var whole := turned.slice(ground.columns)
	whole.append_array(turned.slice(0, ground.columns))
	return whole


# Turn the square. Its base rock was only ever for the bottom edge, and the lip that left along the
# top goes too.
func _tip() -> void:
	var cells := _level.cells.duplicate()
	var columns := ground.columns
	for column: int in columns:
		if cells[column] == Ground.BEDROCK and not cells[(BASE - 1) * columns + column]:
			for row: int in BASE - 1:
				cells[row * columns + column] = Ground.AIR
	for material: int in [Ground.ROCK, Ground.BEDROCK]:
		var index := cells.find(material)
		while index >= 0:
			cells[index] = Ground.DIRT
			index = cells.find(material, index)
	ground.cells = _tipped(cells)
	ground.back = _tipped(_level.back)
	ground.scars = _tipped(_level.scars)
	for hole: Ground.Hole in _level.holes:
		ground.holes.append_array(ground.tipped_over(hole, ground.tipped))


func _tipped(grid: PackedByteArray) -> PackedByteArray:
	var rows := ground.rows
	var picture := Image.create_from_data(ground.columns, rows, false, Image.FORMAT_L8, grid)
	var square := picture.get_region(Rect2i(ground.wing, 0, rows, rows))
	square.rotate_90(CLOCKWISE if ground.tipped > 0 else COUNTERCLOCKWISE)
	picture.fill(Color.BLACK)
	picture.blit_rect(square, Rect2i(0, 0, rows, rows), Vector2i(ground.wing, 0))
	return picture.get_data()


# The two wings meet round the back, so they're one stretch of open air. The square's own rock runs
# on into it from both sides, and one arrangement of new rock stands in what's left.
func _fill_wings() -> void:
	var rows := ground.rows
	var from := ground.wing + rows
	var left := from + _run_on(from - 1, 1)
	var wide := from + ground.wing * 2 - _run_on(ground.wing, -1) - left
	var middle := left + wide * 0.5
	var lean := 1 if _rng.randi() & 1 else -1
	var plans: Array[Callable] = [_lookout, _stairs, _stack]
	if wide >= 30:
		plans.append(_gate)
	if wide >= 34:
		plans.append(_hollow)
	if wide >= 42:
		plans.append(_twins)
	plans[_rng.randi_range(0, plans.size() - 1)].call(middle, wide, lean)


# Rock cut off by the edge of the square carries on for a few cells, then ends in a cliff that's
# undercut. Returns how far the longest bit gets.
func _run_on(edge: int, out: int) -> int:
	var cells := ground.cells
	var columns := ground.columns
	var rows := ground.rows
	var furthest := 0
	var row := 0
	while row < rows:
		if not cells[row * columns + edge]:
			row += 1
			continue
		var top := row
		while row < rows and cells[row * columns + edge]:
			row += 1
		var tall := row - top
		var deep := clampf(tall * 0.35, 1, 9 * _fit.x)
		var steps := maxi(2, tall / 7)
		var face := PackedFloat32Array()
		for i: int in steps + 1:
			face.append(deep * _rng.randf_range(0.6, 1.0))
		if top:
			face[0] = deep * 0.9
		if row < rows:
			face[steps] = deep * 0.15
		for y: int in tall:
			var along := float(y) / maxi(1, tall - 1) * steps
			var i := mini(steps - 1, int(along))
			var reach := roundi(lerpf(face[i], face[i + 1], along - i))
			furthest = maxi(furthest, reach)
			for x: int in range(1, reach + 1):
				cells[(top + y) * columns + posmod(edge + out * x, columns)] = Ground.DIRT
	ground.cells = cells
	return furthest


# What stands in the wings ------------------------------------------------------------------------

# A stack, with an island over one shoulder.
func _lookout(middle: float, wide: float, lean: int) -> void:
	_bored(middle + lean * wide * 0.15, _part(0.54, 0.68), clampf(wide * _rng.randf_range(0.36, 0.46), 12, 24))
	_island(middle - lean * wide * 0.2, _part(0.24, 0.34), clampf(wide * _rng.randf_range(0.38, 0.46), 12, 24), _part(0.14, 0.2))


# Islands in a stair.
func _stairs(middle: float, wide: float, lean: int) -> void:
	var count := 3 if wide >= 40 else 2
	for i: int in count:
		var along := (i + 0.5) / count
		_island(middle + lean * wide * (along - 0.5) * 0.94, _part(0.06, 0.14) + ground.rows * lerpf(0.72, 0.1, along),
			wide / count * _rng.randf_range(0.82, 0.98), _part(0.11, 0.17))


# One broad stack.
func _stack(middle: float, wide: float, _lean: int) -> void:
	_bored(middle, _part(0.34, 0.48), clampf(wide * _rng.randf_range(0.5, 0.62), 16, 34))


# A deck on two legs, with a doorway through each, one of them higher up.
func _gate(middle: float, wide: float, lean: int) -> void:
	var half := clampf(wide * _rng.randf_range(0.34, 0.4), 12, 20)
	var top := _part(0.36, 0.5)
	var base := ground.rows + 1.0
	_mass([
		_skyline(middle - half, top + _whole(0, 1), middle + half, top + _whole(0, 1)),
		PackedVector2Array([Vector2(middle + half, top + 6), Vector2(middle + half - 2, base), Vector2(middle - half + 2, base), Vector2(middle - half, top + 6)]),
	])
	var leg := maxf(5, half * 0.42)
	_paint([Vector2(middle - half + leg, base), Vector2(middle - half + leg, top + 14), Vector2(middle - half + leg + 3, top + 9),
		Vector2(middle + half - leg - 3, top + 9), Vector2(middle + half - leg, top + 14), Vector2(middle + half - leg, base)], Ground.AIR)
	for side: int in [-1, 1]:
		var door := middle + side * (half - leg * 0.5)
		var deck := roundf(lerpf(top + 14, ground.rows, 0.45 if side == lean else 0.75))
		_tunnel([Vector2(door - leg, deck), Vector2(door + leg, deck)])


# One great island with a tunnel right through it.
func _hollow(middle: float, wide: float, _lean: int) -> void:
	var size := clampf(wide * _rng.randf_range(0.58, 0.68), 20, 38)
	var top := _part(0.26, 0.38)
	_island(middle, top, size, maxf(23, _part(0.34, 0.42)))
	var deck := top + _whole(14, 15)
	_tunnel([Vector2(middle - size * 0.5, deck), Vector2(middle + size * 0.5, deck)])


# Two stacks, one taller than the other.
func _twins(middle: float, wide: float, lean: int) -> void:
	var cap := clampf(wide * _rng.randf_range(0.3, 0.36), 12, 20)
	_bored(middle - lean * wide * 0.25, _part(0.34, 0.44), cap)
	_bored(middle + lean * wide * 0.25, _part(0.58, 0.72), cap * _rng.randf_range(0.8, 1.1))


# A stack with a hole blasted clean through it about halfway down, so nobody has to go all the way round. Low ones do without.
func _bored(middle: float, top: float, cap: float) -> void:
	_pillar(middle, top, cap)
	if ground.rows - top < 24:
		return
	var deck := roundf(lerpf(top, ground.rows, _rng.randf_range(0.5, 0.6)))
	if cap >= 18:
		_room(middle, deck, 6.5)
	_tunnel([Vector2(middle - cap * 0.6, deck), Vector2(middle + cap * 0.6, deck)])


# Somewhere between two shares of the way down.
func _part(low: float, high: float) -> float:
	return roundf(_rng.randf_range(low, high) * ground.rows)


# Paper -------------------------------------------------------------------------------------------

# A cliff makes a rough floor. Fill dips a cell deep and take off bumps a cell high, where they're
# too short to stand on.
func _smooth() -> void:
	var cells := ground.cells
	var columns := ground.columns
	for row: int in range(1, ground.rows - 1):
		var line := row * columns
		for material: int in 2:
			# Runs of air first. Doubled up, so a run can cross the seam.
			var run := cells.slice(line, line + columns)
			var start := run.find(1 - run[0])
			if start < 0:
				break
			var end := start + columns
			run.append_array(run)
			var over := cells.slice(line - columns, line)
			over.append_array(over)
			var under := cells.slice(line + columns, line + columns * 2)
			under.append_array(under)
			while start < end:
				var next := run.find(1 - run[start], start)
				if run[start] == material and next - start < LEDGE and _clear(under, Ground.AIR, start, next):
					if not material or (_clear(over, Ground.DIRT, start, next) and (under[start - 1] or under[next])):
						for i: int in range(start, next):
							cells[line + i % columns] = 1 - material
				start = next
	ground.cells = cells


# Whether there's none of something in part of a line.
func _clear(line: PackedByteArray, material: int, start: int, end: int) -> bool:
	var found := line.find(material, start)
	return found < 0 or found >= end


# The tough layer stands on end too. Whatever touches the top or bottom edge gets base rock there.
func _harden() -> void:
	var cells := ground.cells
	var columns := ground.columns
	var rows := ground.rows
	var soft := strata[hard + 1] if hard + 1 < strata.size() else rows
	for column: int in columns:
		var layer := ground.layer(column, 0)
		if layer >= strata[hard] and layer < soft:
			for index: int in range(column, cells.size(), columns):
				if cells[index]:
					cells[index] = Ground.ROCK
		if cells[column] or cells[(rows - 1) * columns + column]:
			for row: int in range(-BASE, BASE - 1):
				cells[posmod(row, rows) * columns + column] = Ground.BEDROCK
	ground.cells = cells
