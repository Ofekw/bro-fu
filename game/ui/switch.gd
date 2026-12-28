extends RefCounted
## The picture of a switch between two guns. The lit one is what everybody will get, and both show every way their
## shots go. The knob is the stone of whoever is choosing.

const Badge = preload("res://game/ui/badge.gd")
const Bindings = preload("res://game/bindings.gd")
const Cast = preload("res://game/cast.gd")
const Controls = preload("res://game/controls.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Powers = preload("res://game/powers.gd")
const Reel = preload("res://game/ui/reel.gd")
const Type = preload("res://game/ui/type.gd")
const Family = Powers.Family

# One gun's plate, the room between the two, the knob in it and how far that slides towards the lit one.
const PLATE := Vector2(100, 50)
const GAP := 44.0
const STONE := 15.0
const SLIDE := 5.0
const EDGE := 2.5
# How far the bright card under the lit plate and the knob reaches past them, and how big the other plate is.
const RIM := 6.0
const OFF := 0.94
# Room for the picture on a plate, what its ends need for the gun's sign or for a point, and that sign.
const ROOM := Vector2(84, 40)
const END := 7.5
const SIGN := 15.0
# How thick the way of a shot is, how long and half as wide its point is, and the smallest shot.
const WIDE := 3.6
const POINT := Vector2(9, 6.5)
const LEAST := 3.6
const HEAVY := 1.5
# How many times taller than life the ways are drawn at most, by power family, where the plate has the room.
const TALLER := [1.0, 1.6, 1.0, 1.1, 1.0, 2.2, 6.0, 1.0, 1.0]
# How much of a blast is drawn.
const BLAST := 0.85
# The tag on a gun that fires twice.
const TWICE := Vector2(25, 13)
# It comes and goes within this time, the knob slides over in this, and a comet flies up to it from where its owner went down
# in this.
const OPEN := 0.12
const FLICK := 0.09
const FLY := 0.45
# How much of that flight its tail lags, how wide that gets, how big its head is, against the knob, and how much bigger the knob
# is for a moment as it comes in.
const LAGS := 0.5
const TAIL := 5.0
const HEAD := 0.6
const POP := 0.25
# One frame of the pictures, for when nothing should move.
const FROZEN := 16


# One gun's picture: the ways of all its shots, drawn once, and what turns its arena into the plate.
class Plate:
	var reel: Reel
	var ways: ArrayMesh
	var zoom: Vector2
	var gun: Vector2

	func _init(power: int) -> void:
		reel = Reel.new(power)
		var box := Rect2()
		for way: Reel.Way in reel.ways:
			for i: int in way.points.size():
				box = box.merge(Rect2(way.points[i], Vector2.ZERO).grow(way.sizes[i] if _grows() else 0.0))
			box = box.merge(Rect2(way.points[-1], Vector2.ZERO).grow(way.blast * BLAST))
		zoom.x = (ROOM.x - END * 2.0) / box.size.x
		zoom.y = minf((ROOM.y - LEAST * 2.0) / maxf(box.size.y, 1.0), zoom.x * TALLER[reel.family])
		gun = -box.get_center() * zoom
		var sheet := Pen.Sheet.new()
		if reel.family == Family.CASH:
			var y := gun.y + reel.floor_at * zoom.y + LEAST
			sheet.line(PackedVector2Array([Vector2(-ROOM.x * 0.5, y), Vector2(ROOM.x * 0.5, y)]), [1.4], Color.WHITE)
		for way: Reel.Way in reel.ways:
			_trace(sheet, way)
		ways = sheet.bake()

	func size(real: float) -> float:
		return maxf(LEAST * (HEAVY if _heavy() else 1.0), real * zoom.y)

	func _grows() -> bool:
		return reel.family == Family.HYPE

	func _heavy() -> bool:
		return reel.pattern == Powers.Pattern.HEAVY

	func _trace(sheet: Pen.Sheet, way: Reel.Way) -> void:
		var points := PackedVector2Array()
		for at: Vector2 in way.points:
			points.append(gun + at * zoom)
		var last := points[-1]
		var bold := HEAVY if _heavy() else 1.0
		if way.blast:
			sheet.fill(Pen.star(last, way.blast * BLAST * zoom.y), [Color.WHITE])
		if reel.family == Family.SKIP:
			for at: Vector2 in points:
				sheet.fill(Pen.disc(at, size(way.sizes[0]) * 0.8), [Color.WHITE])
			return
		var wide := PackedFloat32Array([WIDE * bold])
		if _grows():
			wide.clear()
			for real: float in way.sizes:
				wide.append(real * zoom.y * 2.0)
			sheet.fill(Pen.disc(last, wide[-1] * 0.5), [Color.WHITE])
		sheet.line(points, wide, Color.WHITE)
		if way.blast or _grows():
			return
		var along := points[maxi(0, points.size() - 4)].direction_to(last) * POINT.x * bold
		var aside := along.normalized().orthogonal() * POINT.y * bold
		var foot := last - along * 0.35
		sheet.fill(PackedVector2Array([foot + aside, foot + along, foot - aside]), [Color.WHITE])


# Who is choosing, or -1.
var who := -1
# 0 while the first gun is lit and 1 while the second is.
var side := 0.0
# Where its owner went down, seen from the middle of the switch, and how far the comet from there has got.
var from := Vector2.ZERO
var flown := 1.0
# What the comet passes behind, seen from the middle as well.
var blocked: Array[Rect2] = []
# How much of the time to choose is left.
var left := 1.0
# What there is to press, if anything, and how tall the letters on it are.
var key: Menu.Cap
var letters := 13.0
var _plates: Array[Plate] = []


# How much room it takes, without the key.
static func room() -> Vector2:
	return Vector2(PLATE.x * 2.0 + GAP, PLATE.y) + Vector2.ONE * (RIM + EDGE) * 2.0


# What a player presses to flick it, or null for a computer. A seat nobody has taken yet goes by the keyboard.
static func press(seat: Controls.Seat) -> Menu.Cap:
	if seat.source == Controls.CPU:
		return null
	var on := Bindings.Side.PAD if seat.source >= 0 else Bindings.Side.DESK
	for slot: int in Bindings.SLOTS[on]:
		var input := seat.layout.code(on, Bindings.ACTIONS.find(Controls.DODGE), slot)
		if input != Bindings.NONE:
			return Menu.Cap.new(Bindings.describe(on, input), on == Bindings.Side.PAD)
	return null


func load_guns(guns: Array[int], still: bool) -> void:
	_plates = [Plate.new(guns[0]), Plate.new(guns[1])]
	if still:
		_roll(FROZEN)


func tick(dt: float) -> void:
	_roll(1, dt)


func _roll(ticks: int, dt := 1.0 / 60) -> void:
	for plate: Plate in _plates:
		for i: int in ticks:
			plate.reel.tick(dt)


# Draws it round the middle of the canvas. The lit plate and the knob share one bright card, which goes along to the
# other plate with them. It has a hole where the plate is: only what lies side by side can fade as one.
func draw(on: CanvasItem) -> void:
	var step := (PLATE.x + GAP) * 0.5
	var home := Vector2(lerpf(-SLIDE, SLIDE, side), 0)
	var near := (GAP + PLATE.y * Pen.LEAN) * 0.5
	var far := near + PLATE.x - PLATE.y * Pen.LEAN
	var a := lerpf(-far, home.x - STONE, side)
	var b := lerpf(home.x + STONE, far, side)
	var sheet := Pen.Sheet.new(on)
	sheet.frame(_card(a, b, RIM + EDGE), Look.INK, EDGE)
	sheet.frame(_card(a, b, RIM), Look.PAPER, RIM)
	sheet.fill(_card(maxf(a, -near), minf(b, near), 0.7), [Look.PAPER])
	sheet.draw(on)
	show_gun(on, _plates[0], Vector2(-step, 0), 1.0 - side)
	show_gun(on, _plates[1], Vector2(step, 0), side)
	sheet = Pen.Sheet.new(on)
	if flown < 1.0:
		_comet(sheet, home)
	# The number is there from the start, so nobody has to wait for the comet to see whose switch it is.
	Badge.put(sheet, who, home, STONE * (1.0 + POP * sin(PI * smoothstep(0.8, 1.0, flown))))
	if left < 1.0:
		var line := Vector2(PLATE.x * 2.0 + GAP, 3.0)
		var y := room().y * 0.5 + 4.0
		sheet.fill(Pen.bar(Vector2(0, y), line), [Look.INK], EDGE * 0.5)
		sheet.fill(Pen.bar(Vector2(0, y), Vector2(maxf(line.x * left, 2.0), line.y)), [Look.PAPER])
	sheet.draw(on)
	# The comet comes from below, so what flicks it waits for that.
	if key and flown == 1.0:
		Menu.cap(on, key, Vector2(0, room().y * 0.5 + 6.0 + letters), letters)


# The comet from where its owner went down to the knob: a thin streak that passes behind everyone in its way.
func _comet(sheet: Pen.Sheet, home: Vector2) -> void:
	var first := smoothstep(LAGS, 1.0, flown)
	var last := smoothstep(0.0, 1.0, flown)
	var pieces := open_ways(from, home, first, last, blocked)
	for tint: Color in [Look.INK, Look.CREW[who][0]]:
		var edge := EDGE if tint == Look.INK else 0.0
		for piece: Vector2 in pieces:
			sheet.line(PackedVector2Array([from.lerp(home, piece.x), from.lerp(home, piece.y)]),
				[TAIL * inverse_lerp(first, last, piece.x) + edge * 2.0, TAIL * inverse_lerp(first, last, piece.y) + edge * 2.0], tint)
		if pieces and is_equal_approx(pieces[-1].y, last):
			sheet.fill(Badge.ring(who, from.lerp(home, last), STONE * HEAD), [tint], edge)


# What's left to see of the way from one point to another between these shares of it, without all that lies in front of it.
static func open_ways(start: Vector2, end: Vector2, first: float, last: float, spaces: Array[Rect2]) -> Array[Vector2]:
	var pieces: Array[Vector2] = [Vector2(first, last)]
	var way := end - start
	for space: Rect2 in spaces:
		var enters := -INF
		var leaves := INF
		for axis: int in 2:
			if is_zero_approx(way[axis]):
				if start[axis] < space.position[axis] or start[axis] > space.end[axis]:
					enters = INF
				continue
			var one := (space.position[axis] - start[axis]) / way[axis]
			var other := (space.end[axis] - start[axis]) / way[axis]
			enters = maxf(enters, minf(one, other))
			leaves = minf(leaves, maxf(one, other))
		if enters >= leaves:
			continue
		var rest: Array[Vector2] = []
		for piece: Vector2 in pieces:
			rest.append(Vector2(piece.x, minf(piece.y, enters)))
			rest.append(Vector2(maxf(piece.x, leaves), piece.y))
		pieces = rest.filter(func(piece: Vector2) -> bool: return piece.y > piece.x)
	return pieces.filter(func(piece: Vector2) -> bool: return piece.y > piece.x)


# A slab as tall as a plate that runs from "a" to "b" halfway down, "more" bigger all round.
func _card(a: float, b: float, more: float) -> PackedVector2Array:
	var tall := PLATE.y + more * 2.0
	return Pen.bar(Vector2((a + b) * 0.5, 0), Vector2(b - a + more * 2.0 + tall * Pen.LEAN, tall))


# The sign of the lit gun by itself, this tall, for when it goes to everybody.
func chip(sheet: Pen.Sheet, at: Vector2, tall: float) -> void:
	var family := _plates[roundi(side)].reel.family
	var plate := Pen.bar(at, Vector2(tall * 1.3, tall))
	sheet.fill(plate, [Look.INK], EDGE)
	sheet.fill(plate, [Look.POWER[family]])
	sheet.type(Icon.POWERS[family], at - Vector2(0, tall * 0.3), tall * 0.6, Look.INK, Type.MID)


# One plate. The lit one is filled with the gun's color and everything on it is dark. The other is dark and a little smaller,
# and everything on it is bright, because it can still be chosen.
func show_gun(on: CanvasItem, plate: Plate, at: Vector2, lit: float) -> void:
	var big := lerpf(OFF, 1.0, lit)
	var gun := at + plate.gun * big
	var reel := plate.reel
	var tint: Color = Look.POWER[reel.family]
	var ground := Look.NAVY.lerp(tint, lit)
	var ink := Look.PAPER.lerp(tint, 0.35).lerp(Look.INK, lit)
	var sheet := Pen.Sheet.new(on)
	var edge := lerpf(EDGE, 1.5, lit)
	sheet.frame(Pen.bar(at, PLATE * big + Vector2.ONE * edge * 2.0), Look.INK, edge)
	sheet.fill(Pen.bar(at, PLATE * big), [ground])
	sheet.draw(on)
	on.draw_mesh(plate.ways, null, Transform2D(0.0, Vector2.ONE * big, 0.0, at), ink)
	sheet = Pen.Sheet.new(on)
	sheet.type(Icon.POWERS[reel.family], gun - Vector2(0, SIGN * big * 0.5), SIGN * big, ink, Type.MID, 1.6, ground)
	for shot: Cast.Pulse in reel.shots:
		if shot.age < 0.0 or shot.hidden:
			continue
		var spot := gun + reel.spot(shot) * plate.zoom * big
		var shape := Pen.star(spot, shot.radius * plate.zoom.y * big) if shot.burst else Pen.disc(spot, plate.size(shot.radius) * big)
		sheet.fill(shape, [Look.INK], 1.4)
		sheet.fill(shape, [Look.PAPER])
	# The same shot twice in a row can't be told from its way.
	if reel.pattern == Powers.Pattern.ECHO:
		var corner := at + Vector2(PLATE.x * 0.5 - TWICE.x * 0.3, PLATE.y * -0.5) * big
		var tag := Pen.bar(corner, TWICE)
		sheet.fill(tag, [Look.INK], EDGE)
		sheet.fill(tag, [Look.PAPER])
		sheet.type("X2", corner - Vector2(0, TWICE.y * 0.35), TWICE.y * 0.7, Look.INK, Type.MID)
	sheet.draw(on)
