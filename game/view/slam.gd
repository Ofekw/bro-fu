extends Node3D
## The dust that rolls up behind the line where the ground ends for now, as the canyon lands on its back and as it gets up again,
## and the sand that slides off it then.
## Every piece has a place on the map and a height above it, so it goes along with the canyon however that leans.

const Arena = preload("res://game/arena.gd")
const Look = preload("res://game/view/look.gd")
const Models = preload("res://game/view/blow_models.gd")
const Part = preload("res://game/view/props/part.gd")

const UNIT := 32.0
const SCREEN := Vector2(1280, 720)
# The heaps of dust as it lands and as it gets up, one row behind the other: how many there are, how far each goes to either side,
# how high they are at least and at most, and how much further back they stand. All of these but the first are shares of how
# tall the map is. Then how high they are at the ends of a row for every one in its middle, how much paler they are, and how much of
# them is there at once.
const LANDS := [[6, 0.46, 0.38, 0.52, 0.2, 1.28, 0.0, 0.5], [8, 0.34, 0.18, 0.27, 0.0, 1.28, 0.0, 0.3]]
const RISES := [[11, 0.22, 0.175, 0.25, 0.08, 0.56, 0.0, 0.0], [15, 0.15, 0.075, 0.125, 0.0, 0.56, 0.1, 0.0]]
# How far a row goes to either side, as the same kind of share, and how much larger it gets for every map it's further away, so
# that it stays as large on the screen.
const BROAD := 1.5
const GROWS := 0.22
# As it lands: how many seconds the dust takes to come up, when it starts to go, how much later that is at the ends of a row,
# and how long it takes.
const COMES := 0.05
const HOLDS := 0.1
const PARTS := 0.03
const GOES := 0.16
# The first hit throws up a ridge that is pressed wide and low and still dark with earth: how much of the way to the side it
# reaches, how fast all that passes, and how much wider and how much lower the heaps are at first.
const HIT := Vector2(0.7, 20.0)
const PRESSED := Vector2(0.9, 0.3)
# It stays in one piece for so many seconds. Then the tall row breaks in the middle, and each side of it runs off as one large
# swell that leans the way it goes: how far they lean over for every pixel of height, and how fast they stand up again.
const STAYS := 0.02
const LEANS := Vector2(1.3, 3.0)
# How far the swell on the left and the one on the right go, as the same kind of share, and how fast they get there. Then where in
# its half the crest of it is, how broad that is and how high next to the ridge. They aren't alike, or it would look like a pattern.
const RUNS := [[2.6, 5.5, 0.5, 0.35, 1.3], [2.1, 4.8, 0.55, 0.3, 0.8]]
# How low everything beside a crest gets, and how fast.
const SINKS := Vector2(0.12, 20.0)
# The low row in front of it only gets pulled apart, into a thin strip that they leave behind: how high that is next to the ridge,
# how fast it gets there, how much wider its heaps are then, when it starts to go and how long that takes.
const STRIP := [0.3, 28.0, 1.4, 0.05, 0.09]
# How much faster sand runs after a second, in pixels.
const SLIDE := 900.0
# How long running sand is for every pixel it goes in a second, and at least and at most.
const POUR := 0.1
const LENGTH := Vector2(8, 110)
# How wide and how thick a small heap is next to how high it is.
const FLAT := Vector3(2.4, 1.0, 1.2)
# Seconds from one trickle to the next while it creaks.
const CREAK := 0.08
# The dust that somebody's feet throw up to either side at the bottom of a pit: how far out every lump of it starts and how far
# out it ends up, how big it is, all in pixels, and how long it lasts. It goes up by as much as it goes out.
const THUD: Array[Vector4] = [Vector4(5, 12, 5.5, 0.26), Vector4(8, 19, 8.0, 0.34), Vector4(12, 26, 5.0, 0.3)]


class Piece:
	var part: Part
	# Across the map, down it and up from it, in pixels.
	var at: Vector3
	var speed: Vector3
	var pull := Vector3.ZERO
	var size: float
	var life: float
	# Less than 0 until it sets off.
	var age: float
	# How a heap of dust differs from the others.
	var own := 0.0
	var inks: Array
	# How low a lump can get, and which share of its life it takes to shrink.
	var low := 0.0
	var goes := 0.17


## A heap of dust in one of the rows.
class Heap:
	# How far to the side it was thrown up, from -1 to 1, and how it differs from the others.
	var side: float
	var own: float
	# Whether it stands in the low row, in front of the others.
	var fore := false
	# How much of it has come up, and how much has settled.
	var up := 1.0
	var gone := 0.0
	# How far to the side it is by now, as a share of how tall the map is, and how high for every pixel it's meant to be.
	var out: float
	var high := 1.0
	# How wide it is once it's flat, for every pixel it's meant to be.
	var flat := 0.75
	# How much of the first hit is left, and how far it leans to its side for every pixel of height.
	var fresh := 0.0
	var leans := 0.0


var _pieces: Array[Piece] = []
var _dust := Part.new(Models.heap(), 40, Look.puffs(), true)
var _sand := Part.new(Models.stream(), 120, Look.blow(), true)
var _drops := Part.new(Models.puff(), 100, Look.blow(), true)
var _dice := RandomNumberGenerator.new()
var _next := 0.0


func _init() -> void:
	for part: Part in [_dust, _sand, _drops]:
		add_child(part)


## It's all gone at once.
func clear() -> void:
	# So that a match looks the same every time it's played again.
	_dice.seed = 7
	_pieces.clear()
	_finish()


## The canyon is about to go. "soon" goes from 0 to 1.
func creak(arena: Arena, soon: float, dt: float) -> void:
	_next -= dt * soon
	if _next <= 0.0:
		_next += CREAK
		_trickle(arena, _map(arena))


## Once a tick after it has landed so many seconds ago. A ridge stands along the line where the ground ends at once, so many maps
## from the near edge. It turns into two swells of dust that run off to either side and leave a thin strip behind. "frame" is how the
## ground lies there.
func wave(arena: Arena, frame: Transform3D, laps: float, since: float) -> void:
	_bank(arena, frame, laps, LANDS, func(heap: Heap) -> void:
		var far := absf(heap.side)
		var age := maxf(since - 0.008 * heap.own - 0.012 * far, 0.0)
		var loose := maxf(age - STAYS, 0.0)
		var run: Array = RUNS[0 if heap.side < 0.0 else 1]
		heap.up = clampf(age / COMES, 0.0, 1.0)
		heap.fresh = exp(-HIT.y * age)
		heap.leans = LEANS.x * clampf(heap.side * 3.0, -1.0, 1.0) * exp(-LEANS.y * age)
		var way := heap.side if heap.fore else signf(heap.side)
		heap.out = heap.side * HIT.x * BROAD + way * run[0] * (1.0 - exp(-run[1] * loose))
		if heap.fore:
			heap.high = lerpf(STRIP[0], 1.0, exp(-STRIP[1] * loose))
			heap.flat = STRIP[2]
			heap.gone = smoothstep(0.0, STRIP[4], age - STRIP[3])
		else:
			var swell := lerpf(SINKS.x, run[4], exp(-pow((far - run[2]) / run[3], 2.0)))
			heap.high = lerpf(swell, 1.0, exp(-SINKS.y * loose))
			heap.gone = smoothstep(0.0, GOES, age - HOLDS - PARTS * far)
		heap.high *= lerpf(0.8, 1.2, heap.own) * (1.0 - PRESSED.y * heap.fresh))


## Once a tick while it gets up. "up" is how much of the dust along that line has come up, and "gone" how much of it has settled.
func bank(arena: Arena, frame: Transform3D, laps: float, up: float, gone: float) -> void:
	_bank(arena, frame, laps, RISES, func(heap: Heap) -> void:
		heap.up = clampf(up * 1.4 - heap.own * 0.4, 0.0, 1.0)
		heap.gone = gone
		heap.out = heap.side * BROAD)


# Puts rows of heaps there. "state" says what each of them is like by now.
func _bank(arena: Arena, frame: Transform3D, laps: float, rows: Array, state: Callable) -> void:
	var box := _map(arena)
	var grown := box.size.y * (1.0 + GROWS * (laps - 1.0))
	# The same heaps every time.
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for row: Array in rows:
		var count: int = row[0]
		for i: int in count:
			var side := (i + dice.randf_range(0.25, 0.75)) / count * 2.0 - 1.0
			var wide: float = row[1] * dice.randf_range(0.85, 1.2) * grown
			var high: float = dice.randf_range(row[2], row[3]) * lerpf(1.0, row[5], absf(side)) * grown
			var heap := Heap.new()
			heap.side = side
			heap.own = dice.randf()
			heap.fore = row == rows[-1]
			state.call(heap)
			high *= heap.high
			wide *= (1.0 + PRESSED.x * pow(heap.fresh, 3.0)) * lerpf(heap.flat, 1.0, minf(heap.high, 1.0))
			# They stand upright right behind the edge, whichever way the ground leans.
			var foot := frame * (Vector3(box.get_center().x + heap.out * grown, box.size.y * laps - box.end.y, 0) / UNIT)
			foot -= Vector3(0, 0.08 * high, 0.4 * wide + row[4] * grown) / UNIT
			var form := Basis(Vector3(wide, 0, 0) / UNIT, Vector3(heap.leans * high, high, 0) / UNIT, Vector3(0, 0, wide * 0.5) / UNIT)
			_dust.put(Transform3D(form, foot), Color(1.0, 1.0 - smoothstep(0.2, 0.9, heap.fresh), 1.0),
					Color(heap.gone, lerpf(row[7], 1.0, 1.0 - pow(1.0 - heap.up, 3.0)), row[6], heap.own + laps * 0.35))


## It starts to get up, and everything loose slides off.
func shed(arena: Arena) -> void:
	var box := _map(arena)
	for i: int in 8:
		_trickle(arena, box, _dice.randf_range(0.0, 0.35))


## It stands again.
func lock(arena: Arena) -> void:
	var box := _map(arena)
	for i: int in 9:
		var foot := Vector2(box.position.x + box.size.x * (i + _dice.randf()) / 9.0, box.end.y)
		_piece(_dust, foot, Vector3.ZERO, _dice.randf_range(14, 38), _dice.randf_range(0.4, 0.5)).own = _dice.randf()
	for i: int in 6:
		_trickle(arena, box)


## Somebody's foot comes down in the river.
func splash(at: Vector2) -> void:
	for i: int in 5:
		var drop := _piece(_drops, at + Vector2(_dice.randf_range(-9, 9), _dice.randf_range(-4, 4)),
				Vector3(_dice.randf_range(-75, 75), _dice.randf_range(-35, 35), _dice.randf_range(130, 270)), _dice.randf_range(2.2, 4.0), 0.6)
		drop.inks = [Look.hour.lying.glint, Look.hour.lying.shallow]
		drop.pull.z = -1000.0


## Somebody has come down at the bottom of a pit, which is this high.
func thud(at: Vector2, low: float) -> void:
	var wall: Color = Look.hour.lying.chasm[0]
	for side: int in [-1, 1]:
		for one: Vector4 in THUD:
			var way := 2.0 * (one.y - one.x) / one.w
			var lump := _piece(_drops, at + Vector2(one.x * side, 3.0), Vector3(way * side, 0, way), one.z * _dice.randf_range(0.85, 1.15), one.w)
			# They shoot out and slow down until they're there.
			lump.pull = -lump.speed / one.w
			lump.low = low
			lump.at.z = low + lump.size * 0.6
			lump.goes = 0.7
			lump.inks = [Color(wall.lerp(Look.hour.lying.brink, 0.35), 1.0), Color(wall, 1.0)]


## Once a tick. "frame" is how the canyon leans, and "rise" and "nearer" are how far a pixel of height shows up the map
## and towards the eye.
func tick(dt: float, frame: Transform3D, rise := 0.0, nearer := 1.0) -> void:
	for piece: Piece in _pieces:
		piece.age += dt
		if piece.age <= 0.0 or piece.age >= piece.life:
			continue
		piece.speed += piece.pull * dt
		piece.at += piece.speed * dt
		var share := piece.age / piece.life
		var place := frame * (Vector3(piece.at.x, rise * piece.at.z - piece.at.y, nearer * piece.at.z) / UNIT)
		if piece.part == _dust:
			_dust.put(Transform3D(Basis.from_scale(FLAT * piece.size / UNIT), place), Color.WHITE, Color(share, smoothstep(0.0, 0.25, share), 0.1, piece.own))
		elif piece.part == _sand:
			var along := frame.basis * Vector3.DOWN * clampf(piece.speed.y * POUR, LENGTH.x, LENGTH.y) / UNIT
			var across := Vector3.RIGHT * piece.size * minf(1.0, (1.0 - share) * 3.0) / UNIT
			_sand.put(Transform3D(Basis(along, across, along.cross(across).normalized()), place), piece.inks[0], piece.inks[1])
		elif piece.at.z < piece.low:
			piece.age = piece.life
		else:
			var size := piece.size * minf(1.0, (1.0 - share) / piece.goes) / UNIT
			_drops.put(Transform3D(Basis.from_scale(Vector3.ONE * size), place), piece.inks[0], piece.inks[1])
	_pieces = _pieces.filter(func(piece: Piece) -> bool: return piece.age < piece.life)
	_finish()


func _finish() -> void:
	for part: Part in [_dust, _sand, _drops]:
		part.finish()


# The lap of the map in the middle of the view.
func _map(arena: Arena) -> Rect2:
	var middle := arena.view.affine_inverse() * (SCREEN * 0.5)
	return Rect2(middle.x - arena.width * 0.5, Arena.TOP, arena.width, arena.height)


# A little sand runs down from under a ledge, in one stream or a few that aren't alike.
func _trickle(arena: Arena, box: Rect2, late := 0.0) -> void:
	for i: int in 12:
		var at := box.position + box.size * Vector2(_dice.randf(), _dice.randf())
		if arena.ground.at(at) == Arena.Ground.AIR or arena.ground.at(at + Vector2(0, 16)) != Arena.Ground.AIR:
			continue
		var aside := 0.0
		for k: int in _dice.randi_range(1, 3):
			var stream := _piece(_sand, at + Vector2(aside, _dice.randf_range(6, 14)), Vector3(0, _dice.randf_range(20, 150), 0),
					_dice.randf_range(1.6, 5.4), _dice.randf_range(0.25, 0.6), late + _dice.randf_range(0.0, 0.14))
			aside = _dice.randf_range(4, 13) * (1 if k else -1)
			stream.at.z = 3.0
			stream.pull.y = SLIDE
			stream.inks = [Look.hour.slam[0].lerp(Look.hour.slam[1], 0.6), Look.hour.slam[1]]
		return


func _piece(part: Part, at: Vector2, speed: Vector3, size: float, life: float, late := 0.0) -> Piece:
	var piece := Piece.new()
	piece.part = part
	piece.at = Vector3(at.x, at.y, 0.0)
	piece.speed = speed
	piece.size = size
	piece.life = life
	piece.age = -late
	_pieces.append(piece)
	return piece
