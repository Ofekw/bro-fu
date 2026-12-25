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
	var at := Vector2.ZERO
	# Half its size, without anything that hangs on it.
	var half := Vector2.ZERO
	# How far it reaches up and down from "at" with everything on it.
	var above := 0.0
	var below := 0.0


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
				shift[i] -= way * push
				shift[j] += way * push
	for i: int in many:
		var row := _order[i]
		row.at.x = clampf(row.at.x + shift[i], row.half.x + SIDE, screen.x - row.half.x - SIDE)
	# How much of the way each pair has to stack.
	var share := func(i: int, j: int) -> float:
		var slide := _slide(_order[i], _order[j])
		return maxf(clampf(over[i * many + j] / slide * 2.0 - 1.0, 0.0, 1.0), clampf(_crossed(_order[i], _order[j]) / SIDE, 0.0, 1.0))
	for turn: int in 2:
		for j: int in many:
			for i: int in j:
				_order[j].at.y += rise * maxf(0.0, _short(_order[i], _order[j], rise)) * share.call(i, j)
	# A stack that runs off the screen comes back from the edge.
	for i: int in range(many - 1, -1, -1):
		var row := _order[i]
		row.at.y = maxf(row.at.y, row.above + EDGE) if rise < 0.0 else minf(row.at.y, screen.y - row.below - EDGE)
		for j: int in range(i + 1, many):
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


# How far two rows overlap from side to side, counting the air between them.
static func _crossed(a: Row, b: Row) -> float:
	return a.half.x + b.half.x + SIDE - absf(a.at.x - b.at.x)


# How much farther the higher row has to climb to clear the lower one.
static func _short(low: Row, high: Row, rise: float) -> float:
	var need := low.above + high.below if rise < 0.0 else low.below + high.above
	return need + GAP - (high.at.y - low.at.y) * rise


static func _slide(a: Row, b: Row) -> float:
	return minf(SLIDE, (a.half.x + b.half.x + SIDE) * 0.5)
