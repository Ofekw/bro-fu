extends Node3D
## The bang of a bundle of dynamite. It bursts out white, then fire fills the ring for exactly as long as it hurts:
## white-hot in the middle, and the colour of whoever lit it all the way out. The moment it's harmless it blows away as
## smoke, so the hole it made is there to see. The rock out of that hole flies off in lumps, along with splinters of the
## sticks, and everyone it throws trails smoke for as long as they fly. All of it lies behind the fighters.

const Arena = preload("res://game/arena.gd")
const Blast = preload("res://game/blast.gd")
const Blows = preload("res://game/view/blows.gd")
const Charges = preload("res://game/view/props/charges.gd")
const Debris = preload("res://game/debris.gd")
const Fighter = preload("res://game/fighter.gd")
const Forms = preload("res://game/view/shot_models.gd")
const Look = preload("res://game/view/look.gd")
const Models = preload("res://game/view/blow_models.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Part = preload("res://game/view/props/part.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Shape = preload("res://game/view/shape.gd")
const Shots = preload("res://game/view/shots.gd")
const Layer = Forms.Layer

# In front of the marks on the rock, the light round them and the stones that fly out of the hole.
const AHEAD := 0.6
# How long the white burst is all there is, and how long the fire takes to push all the way out after it.
const FLASH := 0.03
const GROWS := 0.06
# How long the smoke takes to go once it has stopped hurting, how far up it gets and how far its puffs are blown
# apart, next to the ring.
const COOLS := 0.17
const RISE := 0.25
const PARTS := 0.6
# How far the outline sticks out, and how far behind the rest it lies, in pixels.
const EDGE := 3.0
const UNDER := -20.0
# How large the lumps are, next to the ring. Those at the rim touch it, in any order. The others lie in front of them.
const RIM := [0.5, 0.2, 0.42, 0.26, 0.46, 0.3, 0.18]
const INSIDE := [0.46, 0.34, 0.4]
const CORE := 0.5
# Anything smaller than this has fewer facets.
const SMALL := 0.31
# The lumps of rock, by their size in pixels, and how fast the smallest and the largest fly.
const LUMPS := [21.0, 17.0, 17.0, 13.0, 13.0, 13.0, 9.0, 9.0, 9.0, 7.0, 7.0, 7.0]
const SPEED := Vector2(760, 420)
# How far apart the puffs behind someone who's flying are, how large they start and how long they last.
const GAP := 9.0
const PUFF := 6.0
const LINGER := 0.45
# The tips of the burst, and how deep it's cut between them.
const TIPS := 12
const DENT := 0.62


# A lump of fire, and of smoke afterwards.
class Lump extends RefCounted:
	# From the middle of the blast, and how large it is, both next to the ring.
	var at: Vector2
	var size: float
	# How far it comes out of the rock, in pixels.
	var lift: float
	# The way its facets lie, and what it rolls round.
	var pose: Basis
	var axle: Vector3
	# How much of the smoke's time it lasts.
	var lasts: float


class Fire extends RefCounted:
	var blast: Blast
	var turn: float
	var lumps: Array[Lump] = []
	# Seconds since it stopped hurting.
	var cooled := 0.0
	# Where there was rock inside the ring before it went off.
	var rock: Array[Vector2] = []


var _parts: Array[Part] = []
var _heat := _fire()
var _lumps := _part(_ball(1, 0.16, Layer.OWNER), 128, _heat)
var _chunks := _part(_ball(0, 0.25, Layer.OWNER), 96, _heat)
var _puffs := _part(_ball(1, 0.05, Layer.OWNER), 256, _heat)
var _lump_edges := _part(_ball(1, 0.16, Layer.INK), 128, Look.blow())
var _chunk_edges := _part(_ball(0, 0.25, Layer.INK), 96, Look.blow())
var _bursts := _part(_burst(Layer.OWNER), 32, Look.blow())
var _burst_edges := _part(_burst(Layer.INK), 16, Look.blow())
var _splinters := _part(Models.shard(), 64, Look.blow(), 44.0)
var _sparks := _part(Models.chip(), 96, Look.blow(), 46.0)
var _stones := _part(_stone(3), 64, Look.blow(), 36.0)
var _trails := _part(Models.puff(), 384, Look.blow())
var _flat: Overlay
var _series: Series
var _arena: Arena
var _fires: Array[Fire] = []
var _pieces: Array[Blows.Piece] = []
# Everyone a blast has thrown who hasn't come down yet, and where their last puff is.
var _flyers: Dictionary[Fighter, Vector2] = {}
var _dice := RandomNumberGenerator.new()


func _part(shape: ArrayMesh, most: int, ink: ShaderMaterial, lift := 0.0) -> Part:
	var made := Part.new(shape, most, ink, true)
	made.position.z = lift / Shots.UNIT
	add_child(made)
	_parts.append(made)
	return made


static func _fire() -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = preload("res://game/view/blast.gdshader")
	var shades := PackedVector3Array()
	for own: Array in Look.CREW:
		for shade: Color in own:
			shades.append(_rgb(shade))
	made.set_shader_parameter(&"crew", shades)
	made.set_shader_parameter(&"hot", _rgb(Look.HOT))
	made.set_shader_parameter(&"plum", _rgb(Look.PLUM))
	made.set_shader_parameter(&"ink", _rgb(Look.INK))
	made.set_shader_parameter(&"depth", Shots.DEPTH)
	made.set_shader_parameter(&"reach", Blast.REACH / Shots.UNIT)
	return made


static func _rgb(tint: Color) -> Vector3:
	return Vector3(tint.r, tint.g, tint.b)


# A rough ball with a radius of 1. Without a round it has 20 facets, and with one it has 80.
static func _ball(rounds: int, rough: float, layer: int) -> ArrayMesh:
	var form := Forms.Form.new()
	var ball := Shape.sphere(rounds, rough, 7)
	for i: int in range(0, ball.size(), 3):
		form.tri(ball[i], ball[i + 1], ball[i + 2], layer)
	return form.mesh()


# A lump of rock with a radius of 1. It only ever turns like a wheel, so its outline can be a flat sheet behind it.
static func _stone(key: int) -> ArrayMesh:
	var form := Forms.Form.new()
	var ball := Shape.sphere(0, 0.5, key)
	var corners := PackedVector2Array()
	for i: int in range(0, ball.size(), 3):
		form.tri(ball[i], ball[i + 1], ball[i + 2], Layer.OWNER)
	for corner: Vector3 in ball:
		corners.append(Vector2(corner.x, corner.y))
	var rim := Geometry2D.convex_hull(corners)
	# It ends where it starts.
	rim.resize(rim.size() - 1)
	form.plate(rim, 0.18, -1.0, Layer.INK)
	return form.mesh()


# A flat star with uneven tips, the longest of them 1 from the middle.
static func _burst(layer: int) -> ArrayMesh:
	var form := Forms.Form.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var rim: Array[Vector3] = []
	for i: int in 2 * TIPS:
		var way := Vector2.from_angle(PI * (i + dice.randf_range(-0.3, 0.3)) / TIPS)
		way *= DENT if i % 2 else dice.randf_range(0.88, 1.0)
		rim.append(Vector3(way.x, way.y, 0))
	for i: int in rim.size():
		form.tri(Vector3.ZERO, rim[i], rim[i - 1], layer, Vector3.BACK)
	return form.mesh()


func show_match(flat: Overlay) -> void:
	if _series and _series.event.is_connected(_event):
		_series.event.disconnect(_event)
	_flat = flat
	_series = flat.series
	_arena = flat.arena
	_clear()
	if _series:
		_series.event.connect(_event)


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	# It takes up the same part of the picture as it would right on the rock.
	var share := 1.0 - AHEAD / eye.z
	transform = Transform3D(Basis.from_scale(Vector3(share, share, share * Shots.DEPTH)), eye * (1.0 - share))
	_trail()
	visible = not _fires.is_empty() or not _pieces.is_empty()
	if not visible:
		return
	# Drawn first, so the picture of the bang itself shows all of it.
	for fire: Fire in _fires:
		var since := fire.blast.age - Blast.FUSE
		if not (fire.blast.live() and fire.blast in _series.pulses):
			_billow(fire, Blast.LASTS + fire.cooled, -fire.cooled / COOLS)
			fire.cooled += dt
		elif since < FLASH:
			_flash(fire)
		else:
			_billow(fire, since, maxf(0.01, 1.0 - since / Blast.LASTS))
	_fires = _fires.filter(func(fire: Fire) -> bool: return fire.cooled < COOLS)
	for piece: Blows.Piece in _pieces:
		for spot: Vector2 in _flat._images(piece.at, 40):
			piece.part.put(Shots._at(piece.pose(), 1.0, spot), piece.tint, piece.dark)
		piece.advance(dt)
	_pieces = _pieces.filter(func(piece: Blows.Piece) -> bool: return piece.age < piece.life)
	for part: Part in _parts:
		part.finish()


func _clear() -> void:
	_fires.clear()
	_pieces.clear()
	_flyers.clear()
	_dice.seed = _arena.map_seed if _arena else 1


func _event(kind: StringName, _actor: int, target: int, at: Vector2, value: int) -> void:
	match kind:
		&"map":
			_arena = _series.arena
			_clear()
		&"world" when Rules.turns(value):
			_clear()
		&"blast":
			_go_off(_series.cause as Blast)
		&"dig" when _fires and _series.cause == _fires[-1].blast:
			_break_out(_fires[-1])
		&"fling":
			_flyers[_series.fighters[_series.players.find(target)]] = at


func _go_off(blast: Blast) -> void:
	if not blast:
		return
	var fire := Fire.new()
	fire.blast = blast
	fire.turn = _dice.randf_range(0, TAU)
	# Each gets as much of the way round as it asks for with its size.
	var whole := 0.0
	var sizes: Array[float] = []
	for size: float in RIM:
		whole += size
		sizes.insert(_dice.randi_range(0, sizes.size()), size)
	var angle := fire.turn
	for size: float in sizes:
		angle += PI * size / whole
		var lump := _lump(angle, 1.0 - size, size, _dice.randf_range(-7, 7) - 14.0 * size, _dice.randf_range(0.7, 1.0))
		fire.lumps.append(lump)
		angle += PI * size / whole
	# The middle clears first, so everyone sees at once where they can go again.
	for size: float in INSIDE:
		angle += TAU / INSIDE.size()
		fire.lumps.append(_lump(angle, 0.36, size, 18.0, 0.3))
	fire.lumps.append(_lump(angle, 0.05, CORE, 28.0, 0.2))
	for i: int in 3 * LUMPS.size():
		var spot := blast.pos + Vector2.from_angle(i * 2.4 + fire.turn) * Blast.REACH * sqrt((i + 0.5) / (3 * LUMPS.size()))
		if _arena.ground.at(spot):
			fire.rock.append(spot)
	_fires.append(fire)
	_scatter(blast)


# The hole is there now. The rock that's gone flies out of it, each lump in the colour of its layer. They only go
# where there's air, so none of them comes through a wall.
func _break_out(fire: Fire) -> void:
	var blast := fire.blast
	var left := fire.rock.filter(func(spot: Vector2) -> bool: return not _arena.ground.at(spot))
	var soil: Callable = _flat.soil
	for size: float in LUMPS:
		if not left:
			break
		var from: Vector2 = left.pop_at(_dice.randi_range(0, left.size() - 1))
		var way := Vector2(blast.way).rotated(_dice.randf_range(-0.6, 0.6))
		for i: int in 6:
			var other := (from - blast.pos).rotated(_dice.randf_range(-0.9, 0.9)).normalized()
			if _arena.ground.open(blast.pos, other * 1.6 * Blast.REACH):
				way = other
				break
		var tones := Debris.light(Debris.tint_of(from, soil))
		var speed := lerpf(SPEED.x, SPEED.y, inverse_lerp(LUMPS[-1], LUMPS[0], size)) * _dice.randf_range(0.7, 1.15)
		var stone := _throw(_stones, blast.pos + (from - blast.pos) * 0.7, way * speed - Vector2(0, 110 * _arena.down),
				Vector2(size, size * _dice.randf_range(0.72, 0.95)), [tones[0][0], Color(tones[2][0], 1)], _dice.randf_range(0.6, 0.9))
		stone.weight = 1500.0 * _arena.down
		stone.drag = 0.6
		stone.turn = _dice.randf_range(0, TAU)
		stone.spin = _dice.randf_range(5, 14) * (1 if _dice.randf() < 0.5 else -1)


func _lump(angle: float, out: float, size: float, lift: float, lasts: float) -> Lump:
	var lump := Lump.new()
	lump.at = Vector2.from_angle(angle) * out
	lump.size = size
	lump.lift = lift
	lump.lasts = lasts
	lump.pose = Basis.from_euler(Vector3(_dice.randf_range(0, TAU), _dice.randf_range(0, TAU), _dice.randf_range(0, TAU)))
	lump.axle = Vector3(_dice.randf_range(-1, 1), _dice.randf_range(-1, 1), 0.4).normalized()
	return lump


# Sparks go every way, and splinters of the sticks mostly away from the rock.
func _scatter(blast: Blast) -> void:
	var own: Array = Look.CREW[blast.caster.id]
	for i: int in 14:
		var way := Vector2.from_angle(_dice.randf_range(0, TAU))
		var spark := _throw(_sparks, blast.pos + way * 44, way * _dice.randf_range(320, 820), Vector2(1.7, 1.5),
				[own[0], Color(own[1], 0.3)], _dice.randf_range(0.18, 0.36))
		spark.drag = 5.0
	for i: int in 9:
		var way := Vector2(blast.way).rotated(_dice.randf_range(-1.5, 1.5))
		var tint: Color = Charges.PAPER if i % 3 else Look.CREAM
		var splinter := _throw(_splinters, blast.pos + way * 14, way * _dice.randf_range(230, 620) - Vector2(0, 160 * _arena.down),
				Vector2(0.72, 0.62) * _dice.randf_range(0.75, 1.2), [tint, Color(tint.lerp(Look.PLUM, 0.55), 1)], _dice.randf_range(0.34, 0.5))
		splinter.weight = 1500.0 * _arena.down
		splinter.turn = way.angle()
		splinter.spin = _dice.randf_range(-16, 16)


func _throw(part: Part, at: Vector2, velocity: Vector2, size: Vector2, inks: Array[Color], life: float) -> Blows.Piece:
	var piece := Blows.Piece.new(part, at, velocity, size, inks, life)
	_pieces.append(piece)
	return piece


# White, with a pale border.
func _flash(fire: Fire) -> void:
	var pale: Color = Look.CREW[fire.blast.caster.id][0].lerp(Look.HOT, 0.75)
	var pose := Basis(Vector3.BACK, fire.turn)
	for spot: Vector2 in _flat._images(fire.blast.pos, Blast.REACH + EDGE):
		_burst_edges.put(Shots._at(pose, Blast.REACH + EDGE, spot, -4.0), Look.INK, Color(Look.INK, 1))
		_bursts.put(Shots._at(pose, Blast.REACH, spot), pale, pale)
		_bursts.put(Shots._at(pose, 0.82 * Blast.REACH, spot, 4.0), Look.HOT, Look.HOT)


# The same smoke the fire turns into, hanging in the air along the way they've come. Puffs of one size in a neat row
# look like beads.
func _trail() -> void:
	for body: Fighter in _flyers.keys():
		if not body.flung or body.hp <= 0:
			_flyers.erase(body)
			continue
		var way := _arena.delta(_flyers[body], body.center())
		for i: int in int(way.length() / GAP):
			_flyers[body] = _arena.wrap_point(_flyers[body] + way.normalized() * GAP)
			var aside := Vector2.from_angle(_dice.randf_range(0, TAU))
			var puff := _throw(_trails, _flyers[body] + aside * 5.0, aside * 26.0 - Vector2(0, 18 * body.down),
					Vector2.ONE * PUFF * _dice.randf_range(0.4, 1.6), [Look.PLUM.lerp(Look.HOT, 0.2), Look.PLUM.lerp(Look.INK, 0.6)],
					LINGER * _dice.randf_range(0.6, 1.3))
			puff.swell = 10.0


# The same lumps burn and are then blown away as smoke. How hot they are goes from 1 at the bang to 0 when it stops
# hurting, and on to -1 when the last is gone. Smoke is round and loses its outline, because anything rough with an
# outline looks like a rock that's about to fall on someone.
func _billow(fire: Fire, since: float, heat: float) -> void:
	var gone := maxf(0.0, -heat)
	var out := lerpf(0.8, 1.0, _slows(minf(1.0, (since - FLASH) / GROWS))) * (1.0 + PARTS * _slows(gone))
	var roll := 0.0 if _flat.still else since * 3.2
	var line := EDGE * (1.0 - 6.0 * gone)
	for lump: Lump in fire.lumps:
		var left := pow(maxf(0.0, 1.0 - gone / lump.lasts), 1.3)
		if not left:
			continue
		var at := lump.at * out - Vector2(0, RISE * (0.6 + lump.size) * _slows(gone) * _arena.down)
		var size := lump.size * left * Blast.REACH
		var pose := Basis(lump.axle, roll) * lump.pose
		var small := lump.size < SMALL
		var ball := _puffs if heat <= 0 else _chunks if small else _lumps
		var edge := _chunk_edges if small else _lump_edges
		var whose := Color(fire.blast.caster.id, 0, 0)
		# All the outlines lie behind all the lumps, so they run round the whole of it instead of round each.
		for spot: Vector2 in _flat._images(fire.blast.pos + at * Blast.REACH, size + EDGE):
			ball.put(Shots._at(pose, size, spot, lump.lift), Color(at.x, -at.y, heat), whose)
			if line > 0:
				edge.put(Shots._at(Basis.from_scale(Vector3(1, 1, 0.02)) * pose, size + line, spot, UNDER), Look.INK, Color(Look.INK, 1))


# Fast at first, and at rest by the end.
static func _slows(t: float) -> float:
	return 1.0 - (1.0 - t) * (1.0 - t)
