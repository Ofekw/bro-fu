extends Node3D
## A row of carved blocks, one for each thing a page offers. The page draws the names under them
## and takes the clicks, so where they stand is worked out in pixels.

const Canyon = preload("res://game/ui/canyon.gd")
const Plinth = preload("res://game/ui/plinth.gd")
const Stage = preload("res://game/view/stage.gd")

# A block's size in pixels, how deep it stands in the ledge until it is chosen, how far apart the middles are, and which pieces of
# rock it is cut from.
const BLOCK := Vector2(150, 182)
const SUNK := 32.0
const SPREAD := 224.0
const KEY := 300
# The row of pixels where blocks meet the ledge, and where the names under them end.
const FOOT := 480.0
const NAMES := 526.0
# How long the first one waits for whatever stood here before, and each after it for its neighbour.
const WAIT := 0.2
const APART := 0.05

var up := false
var chosen := 0
var blocks: Array[Plinth] = []
var _canyon: Canyon
var _icons: Array = []
var _clock := 0.0
var _was_up := false


func setup(canyon: Canyon, icons: Array) -> void:
	_canyon = canyon
	_icons = icons


func count() -> int:
	return _icons.size()


# The middle of a block across the screen.
static func middle(i: int, count: int) -> float:
	return 640.0 + (i - (count - 1) * 0.5) * SPREAD


# What a click on a block may hit: all that shows of it, and its name below.
static func box(i: int, count: int) -> Rect2:
	const TOP := FOOT - BLOCK.y + SUNK
	return Rect2(middle(i, count) - BLOCK.x * 0.5, TOP, BLOCK.x, NAMES - TOP)


# Makes the next block of the row.
func carve() -> void:
	var i := blocks.size()
	var block := Plinth.new()
	add_child(block)
	block.position.x = (middle(i, _icons.size()) - Canyon.ORIGIN.x) / Stage.UNIT
	block.build(_canyon, _icons[i], BLOCK / Stage.UNIT, SUNK / Stage.UNIT, KEY + i)
	blocks.append(block)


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
		block.on = i == chosen
		block.tick(dt, still)
