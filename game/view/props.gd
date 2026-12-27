extends Node3D
## The arena's props as solid models: launch pads, doors, spikes, ammo, the gong, the lift and
## glass. What works is bright and moves, and what is empty or asleep is dim and still.
##
## Everything is placed in pixels from where its prop stands: x to the right, y away from the
## ground and z from the face of the rock towards the viewer. Both sides of a map share the shapes,
## so a turn costs no more to draw than a still map.

const Arena = preload("res://game/arena.gd")
const Blast = preload("res://game/blast.gd")
const Cast = preload("res://game/cast.gd")
const Charges = preload("res://game/view/props/charges.gd")
const Fighter = preload("res://game/fighter.gd")
const Glass = preload("res://game/view/glass.gdshader")
const Heads = preload("res://game/view/props/heads.gd")
const Look = preload("res://game/view/look.gd")
const Models = preload("res://game/view/props/models.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Part = preload("res://game/view/props/part.gd")
const Powers = preload("res://game/powers.gd")
const Terrain = preload("res://game/view/terrain.gd")

const UNIT := 32.0
# How far a prop reaches sideways. One this near a seam shows at both ends of the map.
const REACH := 70.0
# How long a pad's kick and a door's flash last.
const KICK := 0.22
const FLASH := 0.24
# How far a pad's plank leans towards where it throws.
const LEAN := 0.22
# How far spikes stand out of the floor just before they shoot up and once they're out, and how deep their slot is.
const RISEN := 10.0
const OUT := 24.0
const SLOT := 14.0

# Neon cyan halfway to white, because glass is paler than ammo.
const PANE := Color("9beeff")
# Neon violet halfway to white, because the arrow under a door has to show on ink.
const DOOR := Color("d0a5ff")
# What a door keeps of its light while nobody is about, the colour of its arrows then, and how near somebody has
# to be for it to start to wake up and to be wide awake.
const DOZE := Color(0.62, 0.55, 0.78)
const ASLEEP := Color("8f6cf4")
const WAKES := Vector2(150, 70)
# How often a burning charge beats, and how much nearer than the fight it is, in units.
const BEATS := 5.0
const NEARER := 0.65
# Spikes at rest: sharp, but nowhere near white. White ones always hurt.
const STEEL := Color("9c88f4", 0)
# Anything asleep: violet and ink for white parts, and what painted parts keep of their colours.
const OFF := Color("3720a9")
const DIM := Color(0.5, 0.42, 0.75)
# These change the colours of a shape. A round that isn't ready is dull blue, a door that someone
# goes through turns white, and a shard with its red root turns into a mint flame.
const EMPTY := Color(0.35, 0.42, 0.75)
const FLARE := Color(6, 9, 3)
const FLAME := Color(0.3, 3.0, 2.0, 0)

var _parts: Array[Part] = []
var _blocks := _part(Models.block(), 96)
var _chevrons := _part(Models.chevron(), 32)
var _shards := _part(Models.shard(), 48)
var _pad_bases := _part(Models.pad_base(), 4)
var _pad_planks := _part(Models.pad_plank(), 4)
var _gates := _part(Models.gate(), 4)
var _swirls := _part(Models.swirl(), 4)
var _beds := _part(Models.bed(), 4)
var _blades := _part(Models.blade(), 20)
var _racks := _part(Models.rack(46), 4)
var _cells := _part(Models.cell(), 40)
var _gongs := _part(Models.gong(), 2)
var _hulls := _part(Models.hull(), 2)
var _panes := _part(Models.pane(), 64, _glazing())
var _straps := _part(Charges.strap(), 16)
var _sticks := _part(Charges.sticks(), 16)
var _cords := _part(Models.block(), 128)
var _heads := _part(Heads.face(false), 4)
var _headbands := _part(Heads.band(false), 4)
var _shades := _part(Heads.lenses(false), 4)

var _flat: Overlay
var _eye := Vector3.BACK
var _arena: Arena
# The side of the map being furnished, which is the arena or an Arena.Slice: they go by the same
# names. Then whether it's the one in play, where it stands and which stretch of it shows. Props in
# the square are folded, and this is how much of them is left.
var _side: Variant
var _home := true
var _base := Transform3D.IDENTITY
var _ends := Terrain.EVERYWHERE
var _square := Vector2.ZERO
var _grown := 1.0
# What moves by itself follows this. It stands still if the player wants the scenery to.
var _clock := 0.0
var _rise := 0.0
var _rounds := 0
var _rack_wide := 46.0
var _glass := PANE
var _frame := Look.PLUM
# The prop being placed: what it's measured from, where it stands, which way up is, and how that
# turns its shapes.
var _here := Transform3D.IDENTITY
var _foot := Vector3.ZERO
var _up := 1.0
var _turn := Basis.IDENTITY


func _init() -> void:
	# See-through things that share a priority are drawn from the farthest to the nearest. This puts
	# the glass before the sheet of shots in front of it, even while the world turns.
	_panes.sorting_offset = -1000.0


func dress(night: bool) -> void:
	_glass = Look.NEON_CYAN if night else PANE
	_frame = Look.VIOLET.lerp(Look.PAPER, 0.5) if night else Look.PLUM


## Once a tick: begin, then furnish each side that shows, then finish.
func begin(flat: Overlay, dt: float, eye: Vector3) -> void:
	_flat = flat
	_eye = eye
	_clock = 0.0 if flat.still else flat.time
	if flat.arena != _arena:
		_lay_out(flat.arena)
	if _arena:
		_rise = move_toward(_rise, _height_of_spikes(), dt * (400.0 if _arena.spikes_in <= 0.0 else 120.0))


## Put down everything fixed to one side of the map: the arena, or the side of it that isn't in play.
## What stands between the ends of the square is this much of its full size.
func furnish(side: Variant, base: Transform3D, ends: Vector2, square := Vector2.ZERO, grown := 1.0) -> void:
	_side = side
	_home = side.ground == _arena.ground
	_base = base
	_ends = ends
	_square = square
	_grown = grown
	_pads()
	_doors()
	_spikes()
	_charges()
	_stones()
	_caches()
	_gong()
	_lift()
	_bridges()


func finish() -> void:
	for part: Part in _parts:
		part.finish()


func _lay_out(arena: Arena) -> void:
	_arena = arena
	if not arena:
		return
	_rise = _height_of_spikes()
	_rounds = mini(arena.rules.cache_amount, arena.rules.ammo)
	var wide := maxf(46.0, _span(_rounds) + 14.0)
	if wide != _rack_wide:
		_rack_wide = wide
		_racks.multimesh.mesh = Models.rack(wide)


# A plank on a spring. It leans towards where it throws, and arrows fly off it that way.
func _pads() -> void:
	for i: int in _side.pods.size():
		var point: Vector2 = _side.pods[i]
		var throw: Vector2 = _side.throws[i]
		var works := _works(point)
		var side := signf(throw.x)
		var way := Vector2(throw.x * 1.7, throw.y).normalized()
		var kick := _flat._pod_kick[i] / KICK if works and _home else 0.0
		var bob := fmod(_clock * 11.0, 6.0) if works else 0.0
		var plank := Vector2(0, 15) + Vector2(sin(LEAN) * side, cos(LEAN)) * 10.0 * kick
		var gold := Color(Look.GOLD[1].lerp(Look.PAPER, kick), 0) if works else OFF
		var paper := Color(Look.PAPER, 0) if works else OFF
		for at: Vector2 in _places(point):
			_stand(at, _hangs(point))
			_put(_pad_bases, _foot, Basis.IDENTITY, Color.WHITE if works else DIM)
			_block(_spot(0, plank.y * 0.5 + 2.0, -20), Vector3(14, plank.y - 4.0, 14), Color(Look.GOLD[2], 0) if works else OFF)
			_put(_pad_planks, _spot(plank.x, plank.y, -20), Basis(Vector3.BACK, -LEAN * side * _up), gold)
			for k: int in 2:
				var tip := Vector2(0, 18) + way * (13.0 + bob + 12.0 * k + 20.0 * kick)
				_chevron(_spot(tip.x, tip.y, 3), way, 1.0, gold if k == 0 else paper)


# A round gate full of light that winds inwards. The arrows in it point to the other door. It's calm until
# somebody comes near.
func _doors() -> void:
	for i: int in _side.doors.size():
		var point: Vector2 = _side.doors[i]
		var works := _works(point)
		var side := 1.0 if _arena.delta(point, _side.doors[1 - i]).x >= 0.0 else -1.0
		var bob := fmod(_clock * 9.0, 5.0) if works else 0.0
		var awake := _company(point)
		var light := DOZE.lerp(Color.WHITE, awake).lerp(FLARE, _flat._door_flash / FLASH if _home else 0.0) if works else OFF
		var paper := Color(ASLEEP.lerp(Look.PAPER, awake), 0) if works else OFF
		var form := Basis.from_scale(Vector3(17.8, 24.8, 1)) * Basis(Vector3.BACK, _clock * 1.6 if works else 0.0)
		for at: Vector2 in _places(point):
			_stand(at, _hangs(point))
			_put(_gates, _foot, Basis.IDENTITY, Color.WHITE if works else DIM)
			_put(_swirls, _spot(0, 30, -12), form, light)
			for k: int in 2:
				_chevron(_spot((bob + 10.0 * k - 1.0) * side, 30, 1), Vector2(side, 0), 0.72, paper)
			_stand(at + point - _arena.mount(point), false)
			_press_down(Color(ASLEEP.lerp(DOOR, awake), 0) if works else OFF)


# How near the nearest fighter is to a door, from 0 to 1.
func _company(point: Vector2) -> float:
	var most := 0.0
	if _home and _flat.series:
		for body: Fighter in _flat.series.fighters:
			if body.hp > 0:
				most = maxf(most, smoothstep(WAKES.x, WAKES.y, _arena.delta(point, body.center()).length()))
	return most


# You go through a door by pressing down, so this points down even if the world is upside down.
func _press_down(tint: Color) -> void:
	_board(-12, 36)
	_block(_spot(0, -9.5, 4.5), Vector3(6, 10, 3), tint)
	_chevron(_spot(0, -19.5, 3.5), Vector2(0, -1), 0.75, tint)


# Dynamite. It's dark and still until somebody lights it, and then it has their colour.
func _charges() -> void:
	for charge: Arena.Charge in _side.charges:
		_charge(charge.pos, charge.way, -1, 0.0)
	if not _home or not _flat.series:
		return
	for charge: Arena.Charge in _arena.lit:
		_charge(charge.pos, charge.way, _arena.lit[charge], 0.0)
	for shot: Cast.Pulse in _flat.series.pulses:
		var blast := shot as Blast
		if blast and not blast.burst and not blast.dead:
			_charge(blast.pos, blast.way, blast.caster.id, blast.age / Blast.FUSE)


func _charge(point: Vector2, way: Vector2i, id: int, burnt: float) -> void:
	var lit := id >= 0
	var tint := Color.WHITE
	if lit:
		# It beats faster and faster, and swells just before it goes off.
		var beat := 0.0 if _flat.still else 0.5 - 0.5 * cos(TAU * BEATS * burnt * burnt)
		tint = Color(Look.along(Look.CREW[id], 0.6 * beat), 0)
	var side := -1.0 if way.x < 0 else 1.0
	var size := 1.0 + 0.3 * smoothstep(0.74, 1.0, burnt)
	for at: Vector2 in _copies(point, REACH):
		_stand(at, way.y > 0 or _arena.down < 0.0)
		if lit:
			# In front of the disc that fills its ring, but still over the same pixels.
			var share := 1.0 - NEARER / _eye.z
			_here = Transform3D(Basis.from_scale(Vector3.ONE * share), _eye * (1.0 - share)) * _here
		var form := Basis(Vector3.BACK, -Charges.LEAN * side * _up).scaled(Vector3.ONE * size)
		_put(_straps, _foot, form, Color.WHITE)
		_put(_sticks, _foot, form, tint if lit else Charges.PAPER)
		_fuse(1.0 - burnt, Vector2(side, 1) * size, lit)


# The round stones that nobody has sent rolling yet.
func _stones() -> void:
	for middle: Vector2 in _side.stones:
		for at: Vector2 in _copies(middle, REACH):
			_stand(at, false)
			_put(_heads, _foot, Basis.IDENTITY, Color.WHITE)
			_put(_headbands, _foot, Basis.IDENTITY, Look.TEAL)
			_put(_shades, _foot, Basis.IDENTITY, Color(Look.PLUM, 0))


# How much of it is left, with a spark at the end while it burns.
func _fuse(left: float, size: Vector2, burns: bool) -> void:
	var length := left * (Charges.FUSE.size() - 1)
	for i: int in Charges.FUSE.size() - 1:
		var share := clampf(length - i, 0, 1)
		if share <= 0.0:
			return
		var from := Charges.FUSE[i].rotated(-Charges.LEAN) * size
		var step := Charges.FUSE[i + 1].rotated(-Charges.LEAN) * size - from
		_cord(from + step * share * 0.5, step, step.length() * share + 1.5, 2.6, 2, Charges.CORD)
		if burns and length <= i + 1:
			var end := from + step * share
			for k: int in 3:
				_cord(end, Vector2.from_angle(_clock * 9.0 + TAU * k / 6.0), 13, 2.2, 6, Color(Look.GOLD[1], 0))


# One straight stretch, with a dark rim round it.
func _cord(middle: Vector2, way: Vector2, tall: float, wide: float, z: float, tint: Color) -> void:
	var turn := Basis(Vector3.BACK, atan2(way.y * _up, way.x))
	_add(_cords, Transform3D(turn * Basis.from_scale(Vector3(tall + 3.0, wide + 3.0, 1)), _spot(middle.x, middle.y, z - 1.5)), Color(Look.INK, 0))
	_add(_cords, Transform3D(turn * Basis.from_scale(Vector3(tall, wide, 1)), _spot(middle.x, middle.y, z)), tint)


# Steel blades that wait in an open housing. They're red while they warn and white-hot while they kill, and a plate
# with their timer closes the housing for that long.
func _spikes() -> void:
	var out := _arena.spikes_in <= 0.0
	var warned := not out and _arena.spikes_in <= Arena.SPIKE_WARNING
	var red := Color(Look.WARNING, 0)
	for point: Vector2 in _side.spikes:
		var works := _works(point)
		for at: Vector2 in _places(point):
			_stand(at, _hangs(point))
			_put(_beds, _foot, Basis.IDENTITY, Color.WHITE if works else DIM)
			if not works:
				_teeth(0.0, 0.0, OFF)
				continue
			_teeth(_rise, 0.8 if warned else 0.0, Color(Look.HOT, 0) if out else red if warned else STEEL)
			if not out and not warned:
				continue
			_block(_spot(0, 3, 0), Vector3(62, 3, 2.5), red)
			_block(_spot(0, -8, 7), Vector3(65, 13, 5), Color(Look.INK, 0))
			if out:
				_bar(-8, 10, 60, 1.0 + _arena.spikes_in / Arena.SPIKE_OUT, Look.WARNING)
			else:
				_bar(-8, 10, 60, 1.0 - _arena.spikes_in / Arena.SPIKE_WARNING, Look.GOLD[1])
				_exclaim(-23)
				_exclaim(23)


func _height_of_spikes() -> float:
	if _arena.spikes_in <= 0.0:
		return OUT
	return RISEN * maxf(0.0, 1.0 - _arena.spikes_in / Arena.SPIKE_WARNING)


# As long as they're put away, you see them through the front of their slot, cut short by its bottom.
func _teeth(tall: float, shiver: float, tint: Color) -> void:
	var long := minf(OUT, tall + SLOT)
	for i: int in 5:
		var x := (i - 2) * 12.4 + sin(_clock * 47.0 + i * 2.0) * shiver
		_put(_blades, _spot(x, tall - long, 4), Basis.from_scale(Vector3(1, long / OUT, 1)), tint)


# An exclamation mark. Its dot is always at the bottom, even when the bed hangs upside down.
func _exclaim(x: float) -> void:
	var hop := absf(sin(_clock * 8.0)) * 3.0
	var gold := Color(Look.GOLD[1], 0)
	_block(_spot(x, (28.5 if _up > 0.0 else 21.0) + hop, -4), Vector3(8, 13, 7), gold)
	_block(_spot(x, (17.0 if _up > 0.0 else 32.5) + hop, -4), Vector3(8, 5, 7), gold)


# A rack whose rounds rise out of it while it charges. When it's ready they light up and hover.
func _caches() -> void:
	for crate: Arena.Cache in _side.caches:
		var ready_now := crate.cooldown <= 0.0
		var charge := clampf(1.0 - crate.cooldown / _arena.rules.cache_delay, 0.0, 1.0)
		for at: Vector2 in _copies(_arena.face(crate.pos), REACH):
			_stand(at, _arena.down < 0.0)
			_put(_racks, _foot, Basis.IDENTITY, Color.WHITE)
			_bar(4.5, 1.5, _rack_wide - 8.0, charge, Look.NEON_CYAN)
			for i: int in _rounds:
				var x := _span(i + 1) - 5.0 - _span(_rounds) * 0.5
				var hover := sin(_clock * 4.0 - i) if ready_now else 0.0
				_put(_cells, _spot(x, 11.0 * charge - 1.0 + hover, -13), Basis.IDENTITY, Color(1, 1, 1, 0) if ready_now else EMPTY)


# A gong in a small temple gate. When it's worth hitting, it sways in front of a crown of rays.
func _gong() -> void:
	var prize := _arena.special() if _home and not _arena.rules.pinata else null
	if not prize:
		return
	var live := prize.cooldown <= 0.0
	var size := maxf(1.0, 0.8 / _arena.view.x.x)
	# The same colour as the sign over it.
	var tint: Color = Look.NEON_PINK if prize.world else Look.POWER[Powers.family(prize.power)] if prize.power else Look.PAPER
	var charge := clampf(1.0 - prize.cooldown / prize.charge_time, 0.0, 1.0)
	var sway := sin(_clock * 3.0) * 0.09 if live else 0.0
	for at: Vector2 in _copies(_arena.face(prize.pos), REACH * size):
		_stand(at, _arena.down < 0.0)
		for x: float in [-24.0, 24.0]:
			_block(_spot(x * size, 26.0 * size, -12.0 * size), Vector3(6, 56, 8) * size, _frame)
		_block(_spot(0, 48.0 * size, -12.0 * size), Vector3(56, 4, 5) * size, _frame)
		_block(_spot(0, 56.0 * size, -12.0 * size), Vector3(66, 6, 12) * size, _frame)
		var middle := _spot(sin(sway) * 19.0 * size, (48.0 - cos(sway) * 19.0) * size, -12.0 * size)
		_put(_gongs, middle, Basis(Vector3.BACK, sway * _up) * size, Color(tint, 0) if live else Look.PLUM.lerp(tint, 0.3 + 0.45 * charge))
		if live:
			_rays(middle + Vector3(0, 0, -8.0 * size) / UNIT, size, tint)


func _rays(middle: Vector3, size: float, tint: Color) -> void:
	for i: int in 8:
		var way := Basis(Vector3.BACK, TAU * i / 8 + _clock * 0.6)
		_add(_shards, Transform3D(way * Basis.from_scale(Vector3(0.9, 0.5, 0.9) * size), middle + way.y * 17.0 * size / UNIT), Color(tint.lerp(Look.HOT, 0.4), 0))


# A slab that hovers on two flames. Its lit edge is the side people stand on.
func _lift() -> void:
	var lift: Arena.Platform = _side.lift
	if not lift:
		return
	var way := -1.0 if lift.pos.y > lift.last_y else 1.0
	var deck := Vector2(lift.pos.x, lift.surface(_arena.down))
	for at: Vector2 in _copies(deck, lift.width * 0.5 + 10.0):
		_track(at.x, lift.home.y + 11.0, 2.0 * _side.lift_reach + 22.0)
		_stand(at, _arena.down < 0.0)
		var climbs := way * _up > 0.0
		_put(_hulls, _foot, Basis.IDENTITY, Color.WHITE)
		for k: int in 3:
			_chevron(_spot(23.0 * (k - 1), -4.5 if climbs else -13.5, 5), Vector2(0, way * _up), 0.6, Color(Models.MINT, 0))
		for x: float in [-36.0, 36.0]:
			var tall := (14.0 if climbs else 8.0) + sin(_clock * 31.0 + x) * 2.0
			_put(_shards, _spot(x, -22, -20), Basis(Vector3.BACK, PI) * Basis.from_scale(Vector3(0.9, tall / 24.0, 0.9)), FLAME)


# Two rails with a stop at each end, faint and well behind the lift.
func _track(x: float, middle: float, tall: float) -> void:
	var tint := Color(Models.MINT, 0.3)
	_stand(Vector2(x, middle), false)
	for side: float in [-0.5, 0.5]:
		_pane(_spot(32.0 * side, 0, -34), Vector3(3, tall, 3), 0.0, tint)
		_pane(_spot(0, tall * side, -34), Vector3(40, 3, 3), 0.0, tint)


func _bridges() -> void:
	for slab: Arena.Platform in _side.platforms:
		if slab.kind != Arena.Kind.GLASS:
			continue
		for at: Vector2 in _copies(Vector2(slab.pos.x, slab.surface(_arena.down)), slab.width * 0.5 + 10.0):
			_stand(at, _arena.down < 0.0)
			if slab.solid:
				_bridge(slab.width, slab.timer)
			else:
				_dashes(slab.width)


# Panes under a lit face, with a dark core. When someone lands, the core burns away from its ends
# like a fuse, and the panes it leaves behind fall.
func _bridge(wide: float, left: float) -> void:
	var cracked := left > 0.0
	var burnt := wide * 0.5 * (1.0 - left / Arena.GLASS_WARNING) if cracked else 0.0
	_block(_spot(0, -2, -20), Vector3(wide, 4, 41), Color(Look.PAPER if cracked else _glass, 0))
	_block(_spot(0, -8, -20), Vector3(wide - 8.0, 4, 10), Color(Look.WARNING, 0) if cracked else Look.NAVY)
	if cracked and wide - 8.0 > 2.0 * burnt:
		_block(_spot(0, -8, -20), Vector3(wide - 8.0 - 2.0 * burnt, 6, 12), Color(Look.GOLD[1], 0))
	for side: float in [-0.5, 0.5]:
		_block(_spot((wide - 5.0) * side, -9.5, -20), Vector3(5, 11, 40), Look.NAVY)
	var count := 2 * maxi(1, roundi(wide / 38.0))
	var span := wide / count
	for i: int in count:
		var split := maxf(0.0, burnt - span * mini(i, count - 1 - i)) / span
		if split < 1.0:
			var tint: Color = Look.GOLD[1].lerp(Look.WARNING, split) if cracked else _glass
			var drop := 20.0 * split * split
			# Turning every other pane over makes their facets meet in pairs.
			_pane(_spot(span * (i + 0.5) - wide * 0.5, -9.0 - drop, -20), Vector3(span - 2.0, 10, 34), PI * (i % 2) + split * 0.6, tint)


func _dashes(wide: float) -> void:
	var count := roundi(wide / 14.0)
	for i: int in count:
		_pane(_spot(wide * ((i + 0.5) / count - 0.5), -2, -20), Vector3(6, 3, 6), 0.0, Color(_glass, 0.35))


# Everything below puts things where they go.
func _part(shape: ArrayMesh, most: int, ink: Material = Look.paint()) -> Part:
	var part := Part.new(shape, most, ink)
	_parts.append(part)
	add_child(part)
	return part


static func _glazing() -> ShaderMaterial:
	var glazing := ShaderMaterial.new()
	glazing.shader = Glass
	# After the hush behind the fight, and before the sheet of shots in front of it.
	glazing.render_priority = 2
	return glazing


# In a world turned upside down, a fixed prop hangs under its slab. One on rock has nothing to
# hang from, so it stays where it is and stops working.
func _hangs(point: Vector2) -> bool:
	return _arena.mount(point) != point


func _works(point: Vector2) -> bool:
	return _arena.down > 0.0 or _hangs(point)


func _places(point: Vector2) -> Array[Vector2]:
	return _copies(_arena.mount(point), REACH)


# Everywhere something shows: at each repeat of the map, or just the once while that turns.
func _copies(point: Vector2, reach: float) -> Array[Vector2]:
	if _ends == Terrain.EVERYWHERE:
		return _flat._across(point, reach)
	var at := _arena.nearest(point)
	var places: Array[Vector2] = []
	if at.x >= _ends.x and at.x <= _ends.y and (_grown > 0.0 or not _folds(at)):
		places.append(at)
	return places


func _folds(at: Vector2) -> bool:
	return at.x > _square.x and at.x < _square.y


func _stand(at: Vector2, hangs: bool) -> void:
	_foot = Vector3(at.x, -at.y, 0) / UNIT
	_here = _base
	if _folds(at):
		_here *= Transform3D(Basis.from_scale(Vector3.ONE * _grown), _foot * (1.0 - _grown))
	_up = -1.0 if hangs else 1.0
	_turn = Basis(Vector3.BACK, PI) if hangs else Basis.IDENTITY


# Right stays right for a prop that hangs. Only its up and down swap.
func _spot(x: float, y: float, z: float) -> Vector3:
	return _foot + Vector3(x, y * _up, z) / UNIT


func _add(part: Part, place: Transform3D, tint: Color) -> void:
	part.put(_here * place, tint)


func _put(part: Part, spot: Vector3, form: Basis, tint: Color) -> void:
	_add(part, Transform3D(_turn * form, spot), tint)


func _block(spot: Vector3, size: Vector3, tint: Color) -> void:
	_add(_blocks, Transform3D(Basis.from_scale(size), spot), tint)


# A sign on the rock under a prop. Behind its bevelled edge the rock's face is 13 px back, so it reaches that far.
func _board(y: float, wide: float) -> void:
	_block(_spot(0, y, -5.5), Vector3(wide, 20, 17), Look.INK)


# A bar that fills from the left.
func _bar(y: float, z: float, wide: float, share: float, tint: Color) -> void:
	if share > 0.0:
		_block(_spot(wide * (share - 1.0) * 0.5, y, z), Vector3(wide * share, 5, 2), Color(tint, 0))


func _pane(spot: Vector3, size: Vector3, angle: float, tint: Color) -> void:
	_add(_panes, Transform3D(Basis(Vector3.BACK, angle) * Basis.from_scale(size), spot), tint)


# An arrowhead with its tip at a spot. Its way is measured like everything else, so y is away from the ground.
func _chevron(tip: Vector3, way: Vector2, size: float, tint: Color) -> void:
	_add(_chevrons, Transform3D(Basis(Vector3.BACK, atan2(way.y * _up, way.x)) * size, tip), tint)


# How wide so many shots are side by side. There's a wider gap after every third.
static func _span(count: int) -> int:
	return 10 + (count - 1) * 14 + floori((count - 1) / 3.0) * 4
