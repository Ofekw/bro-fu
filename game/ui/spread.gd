extends RefCounted
## Keeps the rows over the fighters' heads off each other: they slide apart while the
## fighters are side by side, and stack once one stands in front of another.
##
## Everything follows from where the heads are now, so no row ever crosses another on its
## way somewhere. All it remembers is who's on top.

# Air between two rows, beside and above each other.
const SIDE := 4.0
const GAP := 3.0
# The most two rows slide away from their fighters, both together, before one climbs.
const SLIDE := 16.0
# How far a row must pass another before they trade places.
const SWAP := 10.0
const EDGE := 2.0


class Row extends RefCounted:
	# Its middle, and half its size.
	var at := Vector2.ZERO
	var half := Vector2.ZERO
	# It stays where it is, and the others keep out of its way.
	var fixed := false


# Nearest the ground first.
var _order: Array[Row] = []


# Moves each row from over its own fighter's head to where it's clear of the others.
# "rise" is the way they stack on screen: -1 is up.
func settle(rows: Array[Row], rise: float, screen: Vector2) -> void:
	_rank(rows, rise)
	var many := _order.size()
	var over: Array[float] = []
	var shift: Array[float] = []
	over.resize(many * many)
	shift.resize(many)
	shift.fill(0.0)
	for j: int in many:
		for i: int in j:
			var low := _order[i]
			var high := _order[j]
			var crossed := _crossed(low, high)
			over[i * many + j] = crossed
			if crossed > 0.0:
				var near := clampf(_short(low, high, rise) / 6.0, 0.0, 1.0)
				var push := near * 0.5 * minf(crossed, maxf(0.0, 2.0 * _slide(low, high) - crossed))
				var way := 1.0 if high.at.x >= low.at.x else -1.0
				shift[i] -= way * push * _give(low, high)
				shift[j] += way * push * _give(high, low)
	for i: int in many:
		var row := _order[i]
		if not row.fixed:
			row.at.x = clampf(row.at.x + shift[i], row.half.x + SIDE, screen.x - row.half.x - SIDE)
	# How much of the way each pair has to stack.
	var share := func(i: int, j: int) -> float:
		var slide := _slide(_order[i], _order[j])
		return maxf(clampf(over[i * many + j] / slide * 2.0 - 1.0, 0.0, 1.0), clampf(_crossed(_order[i], _order[j]) / SIDE, 0.0, 1.0))
	for turn: int in 2:
		for j: int in many:
			var row := _order[j]
			if row.fixed:
				continue
			for i: int in many:
				var other := _order[i]
				# It also climbs past one that can't move, as soon as it reaches into that from below and if
				# there's room for it up there.
				if i < j or (other.fixed and _short(row, other, rise) > 0.0 and _fits(row, other, rise, screen)):
					row.at.y += rise * maxf(0.0, _short(other, row, rise)) * share.call(mini(i, j), maxi(i, j))
	# A stack that runs off the screen comes back from the edge.
	for i: int in range(many - 1, -1, -1):
		var row := _order[i]
		if row.fixed:
			continue
		row.at.y = maxf(row.at.y, row.half.y + EDGE) if rise < 0.0 else minf(row.at.y, screen.y - row.half.y - EDGE)
		for j: int in range(i + 1, many):
			if not _order[j].fixed:
				row.at.y -= rise * maxf(0.0, _short(row, _order[j], rise)) * share.call(i, j)


func _rank(rows: Array[Row], rise: float) -> void:
	_order = _order.filter(func(row: Row) -> bool: return row in rows)
	for row: Row in rows:
		if not row in _order:
			_order.append(row)
	var sorted := false
	while not sorted:
		sorted = true
		for i: int in range(1, _order.size()):
			if (_order[i].at.y - _order[i - 1].at.y) * rise < -SWAP:
				var low := _order[i]
				_order[i] = _order[i - 1]
				_order[i - 1] = low
				sorted = false


# How much of its half a row slides to get off another: nothing if it's fixed, and both halves if the other is.
static func _give(row: Row, other: Row) -> float:
	return 0.0 if row.fixed else 2.0 if other.fixed else 1.0


# How far two rows overlap from side to side, counting the air between them.
static func _crossed(a: Row, b: Row) -> float:
	return a.half.x + b.half.x + SIDE - absf(a.at.x - b.at.x)


# How much farther the higher row has to climb to clear the lower one.
static func _short(low: Row, high: Row, rise: float) -> float:
	return low.half.y + high.half.y + GAP - (high.at.y - low.at.y) * rise


# Whether a row still fits on the screen beyond another.
static func _fits(row: Row, other: Row, rise: float, screen: Vector2) -> bool:
	var end := other.at.y + rise * (other.half.y + GAP + 2.0 * row.half.y)
	return end >= EDGE and end <= screen.y - EDGE


static func _slide(a: Row, b: Row) -> float:
	return minf(SLIDE, (a.half.x + b.half.x + SIDE) * 0.5)
