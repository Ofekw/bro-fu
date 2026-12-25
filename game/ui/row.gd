extends Node3D
## A row of carved blocks, one for each thing a page offers. The page draws the names under them
## and takes the clicks, so where they stand is worked out in pixels.

const Canyon = preload("res://game/ui/canyon.gd")
const Plinth = preload("res://game/ui/plinth.gd")
const Stage = preload("res://game/view/stage.gd")

# A block's size in pixels, how deep it stands in the ledge until it is chosen, how far apart the
# middles are, and which pieces of rock it is cut from.
const MODES := {block = Vector2(150, 182), sunk = 32.0, apart = 224.0, key = 300}
const WORLDS := {block = Vector2(120, 156), sunk = 26.0, apart = 152.0, key = 320}
# The row of pixels where blocks meet the ledge, and where the names under them end.
const FOOT := 480.0
const NAMES := 526.0
# How long the first one waits for whatever stood here before, and each after it for its neighbour.
const WAIT := 0.2
const APART := 0.05

var up := false
var chosen := 0
# One bit for each block whose sign is lit.
var lit := 0
var blocks: Array[Plinth] = []
var _canyon: Canyon
var _icons: Array = []
var _layout := MODES
var _clock := 0.0
var _was_up := false


func setup(canyon: Canyon, icons: Array, layout: Dictionary) -> void:
	_canyon = canyon
	_icons = icons
	_layout = layout


func count() -> int:
	return _icons.size()


# The middle of a block across the screen.
static func middle(i: int, count: int, layout: Dictionary) -> float:
	return 640.0 + (i - (count - 1) * 0.5) * layout.apart


# What a click on a block may hit: all that shows of it, and its name below.
static func box(i: int, count: int, layout: Dictionary) -> Rect2:
	var size: Vector2 = layout.block
	var top: float = FOOT - size.y + layout.sunk
	return Rect2(middle(i, count, layout) - size.x * 0.5, top, size.x, NAMES - top)


# Makes the next block of the row.
func carve() -> void:
	var i := blocks.size()
	var block := Plinth.new()
	add_child(block)
	block.position.x = (middle(i, _icons.size(), _layout) - Canyon.ORIGIN.x) / Stage.UNIT
	block.build(_canyon, _icons[i], _layout.block / Stage.UNIT, _layout.sunk / Stage.UNIT, _layout.key + i)
	blocks.append(block)


# How far a block has come out of the ledge, from 0 to 1.
func risen(i: int) -> float:
	return blocks[i].risen if i < blocks.size() else 0.0


func tick(dt: float, still: bool) -> void:
	if up != _was_up:
		_was_up = up
		_clock = 0.0
	_clock += dt
	for i: int in blocks.size():
		var block := blocks[i]
		if still or _clock >= (WAIT if up else 0.0) + i * APART:
			block.up = up
		block.chosen = up and i == chosen
		block.on = lit & (1 << i) != 0
		block.tick(dt, still)
