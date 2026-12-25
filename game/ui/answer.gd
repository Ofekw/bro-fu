extends RefCounted
## The sign over someone whose teammate has an arm up for The Bro-Fu: a fist in that teammate's color, and the
## button that answers it. The button goes down and fills up for as long as it has to be held, over and over.

const Badge = preload("res://game/ui/badge.gd")
const Bindings = preload("res://game/bindings.gd")
const BroFu = preload("res://game/bro_fu.gd")
const Controls = preload("res://game/controls.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Type = preload("res://game/ui/type.gd")

# How tall the fist, the button and the letters on it are, the gap between things and the dark edge around them.
const FIST := 25.0
const TALL := 28.0
const LETTERS := 16.0
const APART := 9.0
const EDGE := 2.6
# How far the button stands out while it's up, and how far the fist goes up with it down.
const LIP := 4.0
const PUMP := 3.0
# Half the height of the player's own stone, for someone who has no marker.
const STONE := 12.5
# One beat takes this long, and the button is up for the first part of it.
const BEAT := 1.0
const UP := 0.2
# It comes and goes within this time.
const BLINK := 0.06

var who: int
# Whose arm is up, and what this player presses to answer.
var by := -1
var button := ""
var pad := false
# Whether it also needs the player's own stone, because no marker does that.
var alone := false
var at := Vector2.ZERO
# From where it belongs to where it is. Only that part is eased.
var hang := Vector2.ZERO
# How far it has come in, how long it has been there and how solid what's around it lets it be.
var open := 0.0
var age := 0.0
var whole := 1.0


func _init(player: int) -> void:
	who = player


# The button that raises this player's arm. With more than one, it's the one with the shortest name.
static func pick(seat: Controls.Seat) -> String:
	var side := Bindings.Side.DESK if seat.source == Controls.WASD else Bindings.Side.PAD
	var row := Bindings.ACTIONS.find(Controls.BRO)
	var best := ""
	for slot: int in Bindings.SLOTS[side]:
		var input := seat.layout.code(side, row, slot)
		if input != Bindings.NONE:
			var name := Bindings.describe(side, input)
			if not best or name.length() < best.length():
				best = name
	return best


# "caller" is whose arm is up and waits for this player's, or -1.
func tick(dt: float, caller: int, seat: Controls.Seat, still: bool) -> void:
	if caller >= 0 and (by != caller or open <= 0.0):
		by = caller
		button = pick(seat)
		pad = seat.source != Controls.WASD
		age = 0.0
		whole = 1.0
	age += dt
	open = move_toward(open, float(caller >= 0 and button != ""), 1.0 if still else dt / BLINK)


func half() -> Vector2:
	var wide := Type.width(Icon.ARM, FIST) + APART + _wide()
	if alone:
		wide += STONE * 2.0 + APART
	return Vector2(wide, TALL + LIP) * 0.5 + Vector2.ONE * EDGE


func box() -> Rect2:
	return Rect2(at - half(), half() * 2.0)


func _wide() -> float:
	return maxf(Type.width(button, LETTERS) + LETTERS, TALL)


func draw(on: CanvasItem, seen: float, still: bool) -> void:
	seen *= open
	if seen <= 0.0:
		return
	var tint := Color(Look.CREW[by][0], seen)
	var ink := Color(Look.INK, seen)
	var beat := fmod(age, BEAT)
	var down := still or beat >= UP
	var zoom := 1.0 if still else 1.0 + 0.6 * exp(-age * 22.0)
	var sheet := Pen.Sheet.new(on)
	var x := EDGE - half().x
	if alone:
		Badge.put(sheet, who, Vector2(x + STONE, 0), STONE, seen)
		x += STONE * 2.0 + APART
	var pump := PUMP if still else PUMP * (smoothstep(UP, UP + 0.08, beat) - smoothstep(BEAT - 0.08, BEAT, beat))
	sheet.type(Icon.ARM, Vector2(x, 1.0 - FIST * 0.5 - pump), FIST, tint, Type.LEFT, EDGE, ink)
	x += Type.width(Icon.ARM, FIST) + APART
	var key := Rect2(x, -(TALL + LIP) * 0.5, _wide(), TALL)
	var cut := TALL * (0.31 if pad and button in Menu.ROUND else 0.19)
	var side := Pen.chip(Rect2(key.position + Vector2(0, LIP), key.size), cut)
	var top := side if down else Pen.chip(key, cut)
	for ring: PackedVector2Array in [side, top]:
		sheet.fill(ring, [ink], EDGE)
	sheet.fill(side, [Color(Look.CLOUD_SHADE, seen)])
	sheet.fill(top, [Color(Look.CLOUD, seen)])
	if down:
		var full := 1.0 if still else clampf((beat - UP) / BroFu.HUM_TIME, 0.0, 1.0)
		var pool := Rect2(key.position, Vector2(key.size.x * full, key.size.y + LIP))
		for part: PackedVector2Array in Geometry2D.intersect_polygons(top, Pen.chip(pool, 0.0)):
			if Geometry2D.is_polygon_clockwise(part):
				part.reverse()
			sheet.fill(part, [tint])
	sheet.type(button, Vector2(key.get_center().x, key.get_center().y - LETTERS * 0.5 + (LIP if down else 0.0)), LETTERS, ink, Type.MID)
	on.draw_set_transform(at, 0.0, Vector2(zoom, zoom))
	sheet.draw(on)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)
