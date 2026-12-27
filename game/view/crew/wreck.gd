extends Node3D

# One fighter in pieces. Each piece is thrown, bounces, topples over and comes to rest in the
# simulation's pixels, y down, with depth toward the camera on top. Some bodies carry on for a moment
# before they notice. The body's one mesh follows the pieces through its bones, so the whole wreck is
# still a single draw call.

const Model := preload("res://game/view/crew/fighter_model.gd")
const Physique := preload("res://game/view/crew/physique.gd")
const Surfaces := preload("res://game/view/crew/surfaces.gd")
const Relief := preload("res://game/relief.gd")

# The ways to go. BURST: blown apart. HEADLESS: the body runs on without its head. HALVED: only the
# legs do. STOMP: squashed flat, and the head pops off. PUNCH: the whole body flies until it hits
# something. BEAM: caught between two fighters doing a Bro-Fu, and not one joint holds.
enum Style { BURST, HEADLESS, HALVED, STOMP, PUNCH, BEAM }

const RESTITUTION := 0.28
# Slower than this on landing, a piece stays down.
const QUIET := 105.0
# Pieces fly up at their own pace and drop like stones, because a second after a knockout everybody
# has to be able to follow the fight again. By then they've sunk into the background too: this many
# seconds after it all came apart they start to shrink, darken and soak in blood, and then they're done.
const PLUNGE := 1.7
const FADE_FROM := 0.45
const FADE_TO := 1.0
# How dull they are before that, next to anybody alive.
const DULL := 0.25
# Faster than this, a running body doesn't stay on its feet. And nothing falls any faster than that.
const STUMBLE := 900.0
const FASTEST := 950.0
const STAY := 5.0
const SINK := 0.9
# On the canyon's back they lie on bright ground, where nothing dark would sink into the background. So they go sooner.
const STAY_THERE := 2.2
# How long after the last piece came to rest its cloth has settled too.
const SETTLE := 1.5
# In pixels: how far back a flying piece may drift, because the rock is right behind the fight.
const BEHIND := 12.0


# A raw end that bleeds: on which bone, where, and which way it points.
class Spout:
	var bone: int
	var at: Vector3
	var out: Vector3
	var wide: float
	var joint: int
	var born: float
	var due := 0.0


class Piece:
	# Which part of the body it is, by the lowest-numbered of the joined parts.
	var part := 0
	var bones: Array[int] = []
	# The point of the body that "at" follows, and the axes of the box around it, as they were when
	# the piece came off.
	var home: Vector3
	var frame := Basis.IDENTITY
	# Half the box, in pixels.
	var half := Vector3.ONE * 6.0
	var core := 5.0
	# How large it's drawn against the body it came off. It grows to its full size as it flies off,
	# because a head is only a dozen pixels across.
	var born := 0.0
	var small := 1.0
	var size := 1.0
	var full := 1.0
	var at: Vector2
	var depth := 0.0
	# Pixels a second, y down and z toward the camera.
	var go: Vector3
	var turn := Basis.IDENTITY
	var spin := Vector3.ZERO
	# How far it's drawn below where it is, to smooth out steps.
	var lag := 0.0
	# Squashed along the world's axes.
	var crushed := false
	var press := Vector3.ONE
	# 1 rolls like a ball, 0 topples like a box.
	var ball := 0.0
	# How much the air holds it back: cloth floats down.
	var float_down := 0.0
	# Loose cloth is only a knot, with this streaming behind it.
	var trail: Physique.Trail
	var lying := false
	var flat := false
	var ledge: Surfaces.Ledge
	var toppling := 0.0
	# How far it has dropped since it last touched anything, and whether that was too far: the world
	# wraps, so a shaft without a floor has no end.
	var fell := 0.0
	var gone := false
	# The copy of it that was nearest the middle of the picture when it was last drawn.
	var drawn := Vector2.INF
	# Whether it has made the sound of coming down.
	var heard := false
	# Over the lying canyon: the line of the map it's over, how high it is above the lowest ground, and how fast it rises. "at" is
	# where it shows then, and go.z how fast it goes down the map.
	var over := 0.0
	var high := 0.0
	var rising := 0.0

	# How far it sticks out along a direction, in pixels.
	func reach(way: Vector3) -> float:
		var axes := turn * frame
		var box := absf(axes.x.dot(way)) * half.x + absf(axes.y.dot(way)) * half.y + absf(axes.z.dot(way)) * half.z
		return lerpf(box, (half.x + half.y + half.z) / 2.6, ball * 0.7) * size

	func girth() -> float:
		return maxf(4.0, (half.x + half.y + half.z) / 3.0) * size


var player := 0
var style := Style.BURST
var clock := 0.0
var pieces: Array[Piece] = []
var spouts: Array[Spout] = []
# For the gore to read each tick. Landings: [where, which way the surface faces, platform or null,
# how hard]. Bodies that came apart after all: [where, which way they were going, how bloodily, which
# way the surface faces that they hit, or zero]. And what can be heard: [where, how hard, whether it
# was a head].
var thuds: Array[Array] = []
var bursts: Array[Array] = []
var slaps: Array[Array] = []
var severed := 0
var root: Vector2
# Where the trickster's eyes were when he went to pieces, until the gore has taken them.
var face := Vector2.INF
# The line of the map its body is over, while the canyon lies on its back.
var over := 0.0

var _id := 0
var _place: Vector3
var _size := 1.0
var _ppu := 32.0
var _back: Transform3D
var _still: Array[Transform3D] = []
var _rows := PackedVector4Array()
var _material: ShaderMaterial
# The gun and the device, or null. They come off with the rest.
var _kit: ArrayMesh
var _bodies: Array[MeshInstance3D] = []
var _stance: Transform3D
var _surfaces: Surfaces
var _dice: RandomNumberGenerator
var _figure: Physique
# Its head is still in play, so the wreck has to do without.
var _headless := false
# How far above its place the body was drawn when it fell, and -1 if it was mirrored.
var _lift := 0.0
var _hand := 1.0
var _owners: PackedInt32Array
var _parents: PackedInt32Array
var _boxes: Array[AABB]
var _wounds: Array
# The piece each bone went with.
var _of: Array[Piece] = []
# The way the last blow went.
var _shove: Vector2
# The part of the body that carries on, who moves it, and for how long.
var _puppet: Piece
var _driver: Model
var _footing := false
var _fuse := 0.0
var _broke := 0.0
# How far it has sunk into the background, from 0 to 1.
var _faded := 0.0
var _down := 1.0
var _down_for := 0.0
# The ground wants it back, see bury().
var _wanted := false
# The middle of the picture and how close it was when this was last drawn.
var _seen := Vector3.INF
# Whether the canyon lay on its back when it fell, how far its body leaned back there, and which way it keeps turning as it runs.
var _lies := false
var _stay := STAY
var _leant := Transform3D.IDENTITY
var _veer := 0.0
# A bro, who has nothing in common with the fighter that player had before.
var _bro := false


func _init(left: Model.Remains, size: float, surfaces: Surfaces, dice: RandomNumberGenerator, how: Style) -> void:
	player = left.player
	style = how
	_id = left.id
	_surfaces = surfaces
	_down = surfaces.down
	_dice = dice
	_size = size
	_ppu = Model.UNIT * size
	_place = left.place
	root = Vector2(left.place.x, -left.place.y) * Model.UNIT
	_lies = left.lies
	if _lies:
		_stay = STAY_THERE
	over = left.over
	_leant = Transform3D(Basis(Vector3.RIGHT, left.lean))
	_bro = left.material.shader == Model.NATURAL
	_stance = left.stance
	_back = _stance.affine_inverse()
	_hand = signf(_stance.basis.determinant())
	_lift = left.lift
	_figure = left.figure
	_headless = left.headless
	_owners = left.figure.pieces()
	_parents = left.figure.parents()
	var boxes: Array[AABB] = left.mesh.get_meta(&"boxes")
	_boxes = boxes.duplicate()
	_kit = left.kit
	if _kit:
		boxes = _kit.get_meta(&"boxes")
		_boxes.append_array(boxes.slice(_boxes.size()))
		if not left.figure.armed:
			# Thrown away already.
			for bone: int in range(Physique.GUN, mini(Physique.PACK, _boxes.size())):
				_boxes[bone] = AABB()
	_wounds = left.mesh.get_meta(&"wounds")
	_shove = left.impact.normalized()
	for bone: Transform3D in left.figure.bones:
		_still.append(_stance * bone)
	_rows.resize(_still.size() * 3)
	_material = left.material
	paint(&"wash", Vector4(1.0, 0.9, 0.86, 1.0))
	# Only the living have a bright line. A bold dark one finds the pieces in all that red.
	paint(&"halo", 0.0)
	paint(&"moon", Vector4.ZERO)
	paint(&"fine", 1.6)
	_fade(0.0)
	if player == 1 and _material.get_shader_parameter(&"flag") != null:
		# Rose is the colour of blood, so his go paler.
		for ink: StringName in [&"flag", &"flag_low", &"flag_far"]:
			paint(ink, Vector3(_material.get_shader_parameter(ink)).lerp(Vector3(1.0, 0.80, 0.84), 0.28))
	var whole := Piece.new()
	for bone: int in _boxes.size():
		whole.bones.append(bone)
		_of.append(whole)
	whole.home = _middle()
	whole.at = root - Vector2(0, whole.home.y * _ppu)
	whole.go = Vector3(left.velocity.x, left.velocity.y, left.velocity.y if _lies else 0.0) * 0.35
	pieces.append(whole)
	if _headless:
		whole = _spare_head(whole)
	match style:
		Style.BURST:
			_unmask(whole)
			_scatter(_break(whole, _joints()), 1.0)
		Style.HEADLESS: _behead(whole, left)
		Style.HALVED: _halve(whole, left)
		Style.STOMP: _flatten(whole, left)
		Style.PUNCH: _launch(whole, left)
		Style.BEAM:
			_unmask(whole)
			_scatter(_break(whole, ~1), 1.3)
	_bodies.append(_copy(left.mesh))
	place_at(1.0, Vector3.ZERO)
	_pose()


func paint(parameter: StringName, value: Variant) -> void:
	_material.set_shader_parameter(parameter, value)


func _fade(share: float) -> void:
	_faded = share
	paint(&"cold", 0.0 if _lies else lerpf(DULL, 1.0, share))
	paint(&"gore", lerpf(0.10, 0.5, share))


func _copy(mesh: ArrayMesh) -> MeshInstance3D:
	var body := _part(mesh)
	body.transform = _stance
	add_child(body)
	if _kit:
		body.add_child(_part(_kit))
	return body


func _part(mesh: ArrayMesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The pieces end up far from where the body stood.
	part.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	return part


# The middle of a standing body. The feet are at the origin whichever way is down.
func _middle() -> Vector3:
	return Vector3(0, Model.MIDDLE * _surfaces.down * _leant.basis.y.y, 0)


# --- Coming apart ------------------------------------------------------------------------------


# The joints that give way when a body is blown apart.
func _joints() -> int:
	var cuts := 1 << Physique.SKULL
	for pair: Array in [[Physique.GUN_ARM, Physique.GUN_FORE], [Physique.FREE_ARM, Physique.FREE_FORE], [Physique.LEG, Physique.CALF], [Physique.FAR_LEG, Physique.FAR_CALF]]:
		var roll := _dice.randf()
		if roll < 0.75:
			cuts |= 1 << int(pair[0])
		if roll > 0.45:
			cuts |= 1 << int(pair[1])
	if _dice.randf() < 0.6:
		cuts |= 1 << Physique.RIBS
	# Half of them never let go of their gun.
	if _dice.randf() < 0.5:
		cuts |= 1 << Physique.HELD
	return cuts | _cloth([Physique.PELVIS, Physique.RIBS, Physique.SKULL])


# The loose cloth and bags that hang from some parts.
func _cloth(parts: Array) -> int:
	var cuts := 0
	for part: int in range(Physique.LOOSE, 31):
		if _parents[part] in parts:
			cuts |= 1 << part
	return cuts


# Cuts joints and returns what the piece falls into. Parts whose joint held stay together.
func _break(piece: Piece, joints: int) -> Array[Piece]:
	var inside := 0
	for bone: int in piece.bones:
		inside |= 1 << _owners[bone]
	joints &= inside & ~severed
	severed |= joints
	paint(&"severed", severed)
	_broke = clock
	for wound: Array in _wounds:
		if (joints >> int(wound[4])) & 1:
			var spout := Spout.new()
			spout.bone = wound[0]
			spout.at = wound[1]
			spout.out = wound[2]
			spout.wide = wound[3]
			spout.joint = wound[4]
			spout.born = clock
			spouts.append(spout)
	var found := {}
	for bone: int in piece.bones:
		var part := _owners[bone]
		while part and not (severed >> part) & 1:
			part = _parents[part]
		if part not in found:
			found[part] = Piece.new()
			found[part].part = part
		found[part].bones.append(bone)
	pieces.erase(piece)
	var made: Array[Piece] = []
	for one: Piece in found.values():
		one.born = clock
		one.small = piece.size
		one.size = piece.size
		one.turn = piece.turn
		one.go = piece.go
		if not _untie(one, piece) and not _fit(one):
			continue
		for bone: int in one.bones:
			_of[bone] = one
		var arm := piece.turn * (one.home - piece.home) * piece.size * _ppu
		one.depth = piece.depth + arm.z
		one.at = _carry(piece.at, Vector2(arm.x, -arm.y), one.core)
		pieces.append(one)
		made.append(one)
	return made


# Takes the head and all that hangs from it out of the wreck, and returns the rest of the body.
func _spare_head(whole: Piece) -> Piece:
	var rest := whole
	for piece: Piece in _break(whole, 1 << Physique.SKULL | _cloth([Physique.SKULL])):
		if piece.part == Physique.PELVIS:
			rest = piece
			continue
		pieces.erase(piece)
		for bone: int in piece.bones:
			_ride(bone, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -900, 0)))
		for i: int in range(spouts.size() - 1, -1, -1):
			if _of[spouts[i].bone] == piece:
				spouts.remove_at(i)
	return rest


# Cloth that comes away on its own keeps flapping. False if this is anything else.
func _untie(one: Piece, piece: Piece) -> bool:
	for trail: Physique.Trail in _figure.trails:
		if not trail.loose or _owners[trail.first] != one.part:
			continue
		# From now on the wreck moves it instead of the body.
		_figure.trails.erase(trail)
		one.trail = trail
		one.home = trail.cut(piece.turn.scaled(Vector3.ONE * piece.size)) + _middle() + Vector3(0, _lift, 0)
		one.turn = Basis.IDENTITY
		one.half = Vector3(5, 3, 4)
		one.core = 3.0
		one.small = 1.0
		one.size = 1.0
		return true
	return false


# Boxes a piece in. False if there's nothing to it.
func _fit(piece: Piece) -> bool:
	var largest := -1.0
	for bone: int in piece.bones:
		var volume := _boxes[bone].get_volume()
		if volume > largest:
			largest = volume
			piece.frame = _still[bone].basis.orthonormalized()
	var into := piece.frame.transposed()
	var low := Vector3.INF
	var high := -Vector3.INF
	for bone: int in piece.bones:
		var box := _boxes[bone]
		if not box.has_volume() and not box.has_surface():
			continue
		for corner: int in 8:
			var point := into * (_still[bone] * box.get_endpoint(corner))
			low = low.min(point)
			high = high.max(point)
	if low.x > high.x:
		return false
	piece.home = piece.frame * ((low + high) * 0.5)
	# Corners stick out further than what's inside them.
	piece.half = (high - low) * 0.5 * _ppu * 0.9
	piece.core = clampf(minf(piece.half.x, minf(piece.half.y, piece.half.z)), 2.0, 7.0)
	piece.ball = 1.0 if piece.part == Physique.SKULL and (player != 2 or _bro) else 0.0
	return true


# A limb may be through a wall when it comes off, so it's carried there from the middle of the body.
func _carry(from: Vector2, step: Vector2, core: float) -> Vector2:
	var ground := _surfaces.arena.ground
	if _lies or not ground:
		return from + step
	core = _surfaces.clear(from, core)
	var box := Rect2(from - Vector2.ONE * core, Vector2.ONE * core * 2.0)
	box.position.y += ground.reach_y(box, step.y)
	box.position.x += ground.reach_x(box, step.x)
	return box.get_center()


# Throws pieces away from the middle of the body, and the way it was hit. A body blown apart is
# "wild" by 1, and one that drops where it stands by much less.
func _scatter(parts: Array[Piece], wild: float) -> void:
	if _lies:
		_strew(parts, wild)
		return
	var up := -_surfaces.down
	for piece: Piece in parts:
		var out := piece.turn * (piece.home - _middle())
		var way := Vector2(out.x, -out.y).normalized()
		var push := way * _dice.randf_range(90, 210)
		if style != Style.STOMP:
			push += _shove * _dice.randf_range(330, 620)
		if style == Style.BEAM and _dice.randf() < 0.5:
			# It came from both sides.
			push -= _shove * 2.0 * push.dot(_shove)
		push.y += up * _dice.randf_range(200, 400)
		var twist := _dice.randf_range(7, 15)
		piece.full = 1.3
		if piece.trail:
			# Up over everything else, and then it takes its time coming down.
			piece.full = 1.0
			piece.float_down = 8.0
			push = _shove * _dice.randf_range(160, 320) + Vector2(_dice.randf_range(-60, 60), up * _dice.randf_range(520, 700))
			twist = 0.0
		elif piece.part == Physique.SKULL:
			piece.full = 2.0
			push = _shove * _dice.randf_range(420, 600) + Vector2(_dice.randf_range(-90, 90), up * _dice.randf_range(430, 560))
			if absf(_shove.x) < 0.3:
				push.x += _dice.randf_range(180, 300) * (1.0 if _dice.randf() < 0.5 else -1.0)
			twist = _dice.randf_range(9, 16)
		elif piece.part == Physique.PELVIS or piece.part == Physique.RIBS:
			piece.full = 1.1
			push *= 0.72
			twist *= 0.55
		elif piece.part >= Physique.LOOSE:
			# A bag drops like a sack.
			piece.float_down = 1.0
			push *= 0.8
			twist *= 0.5
		piece.go += Vector3(push.x, push.y, _dice.randf_range(-130, 170)) * wild
		_tumble(piece, twist * lerpf(0.4, 1.0, wild))


# Mostly end over end, the way it's thrown, with a wobble.
func _tumble(piece: Piece, twist: float) -> void:
	piece.spin = Vector3(_dice.randf_range(-0.45, 0.45), _dice.randf_range(-0.45, 0.45), -signf(piece.go.x + 0.01)).normalized() * twist


# --- Carrying on --------------------------------------------------------------------------------


# The body runs on, arms up, while its head goes the way of the shot.
func _behead(whole: Piece, left: Model.Remains) -> void:
	var parts := _break(whole, 1 << Physique.SKULL | _cloth([Physique.SKULL]))
	_scatter(_without_body(parts, left), 1.0)
	_fuse = _dice.randf_range(0.6, 0.9)
	_run_on(left)


# The legs run on. The rest turns over in the air above them.
func _halve(whole: Piece, left: Model.Remains) -> void:
	var cuts := 1 << Physique.RIBS | _cloth([Physique.RIBS, Physique.SKULL])
	if _dice.randf() < 0.35:
		cuts |= 1 << Physique.SKULL
	var parts := _without_body(_break(whole, cuts), left)
	_scatter(parts, 1.0)
	for piece: Piece in parts:
		if piece.part == Physique.RIBS:
			piece.go = Vector3(left.velocity.x * 0.3 + _shove.x * _dice.randf_range(230, 340), -_surfaces.down * _dice.randf_range(420, 520), _dice.randf_range(-60, 60))
			if _lies:
				piece.go.z += left.velocity.y * 0.3 + _shove.y * _dice.randf_range(230, 340)
				piece.rising = _dice.randf_range(480, 600)
				_show(piece, 0.0)
			_tumble(piece, _dice.randf_range(8, 11))
	_fuse = _dice.randf_range(0.5, 0.8)
	_run_on(left)


# Hands the part with the hips to a driver, and returns the others.
func _without_body(parts: Array[Piece], left: Model.Remains) -> Array[Piece]:
	var others: Array[Piece] = []
	for piece: Piece in parts:
		if piece.part == Physique.PELVIS:
			_puppet = piece
		else:
			others.append(piece)
	_puppet.home = _middle()
	_puppet.at = root - Vector2(0, _puppet.home.y * _ppu)
	_puppet.depth = 0.0
	_puppet.core = 5.0
	_puppet.lag = -left.lift * _ppu
	_lift = 0.0
	_driver = Model.revive(left)
	add_child(_driver)
	return others


# The way it was going, or else the way it faces, unless there's a wall there.
func _run_on(left: Model.Remains) -> void:
	if _lies:
		_set_off(left)
		return
	var way := signf(left.velocity.x) if absf(left.velocity.x) > 120.0 else left.hand * left.down
	var ground := _surfaces.arena.ground
	if ground:
		var box := Rect2(_puppet.at - Vector2.ONE * 5.0, Vector2.ONE * 10.0)
		if absf(ground.reach_x(box, way * 90.0)) < 60.0:
			way = -way
	_footing = left.grounded
	_puppet.go = Vector3(way * _dice.randf_range(220, 300), left.velocity.y * 0.5, 0)
	_drive(Model.Act.RUN if _footing else Model.Act.FALL, 1.0 / 60.0)


func _walk(dt: float) -> void:
	var piece := _puppet
	var down := _surfaces.down
	var expected := piece.at.y
	var step := Vector2(piece.go.x * dt, 9.0 * down)
	if _footing:
		if piece.ledge:
			step.x += piece.ledge.slide
			expected += piece.ledge.shift * down
	else:
		# Heavier than the pieces: it falls the way a fighter does.
		piece.go.y = down * minf((piece.go.y + _surfaces.pull * 1.6 * dt) * down, FASTEST)
		step.y = piece.go.y * dt
	var to := _surfaces.move(piece.at, step, Model.MIDDLE * _ppu, piece.core)
	# What it has run into or fallen on, as the way that faces.
	var against := Vector2.ZERO
	if _surfaces.wall:
		against = Vector2(_surfaces.wall, 0)
		thuds.append([to - against * piece.core, against, null, 420.0])
		slaps.append([to, 420.0, false])
		_shove = against
		piece.go.x = 0.0
	if _surfaces.landed:
		if _footing:
			piece.lag = clampf(piece.lag + expected - to.y, -12.0, 12.0)
		elif piece.go.y * down > STUMBLE:
			against = Vector2(0, -down)
			thuds.append([to + Vector2(0, Model.MIDDLE * _ppu * down), against, _surfaces.ledge, piece.go.y * down])
			slaps.append([to, piece.go.y * down, false])
		piece.ledge = _surfaces.ledge
		piece.go.y = 0.0
		_footing = true
	else:
		if _footing:
			# Over an edge. That step down was only to look for the ground.
			to.y = piece.at.y
		if _surfaces.bumped:
			piece.go.y = 0.0
		piece.ledge = null
		_footing = false
	piece.at = _surfaces.arena.wrap_point(to)
	piece.lag *= exp(-22.0 * dt)
	var act: Model.Act = Model.Act.RUN
	if not _footing:
		act = Model.Act.LEAP if piece.go.y * down < -60.0 else Model.Act.FALL
	_drive(act, dt)
	_fuse -= dt * (1.0 if _footing else 0.3)
	if against or _fuse < 0.0 and (_footing or clock > 2.5):
		if not against:
			_shove = Vector2(signf(piece.go.x), 0)
		piece.go *= 0.7
		_collapse(0.4, 0.45, against)


# Punched: the whole body flies end over end, flailing, until it hits something.
func _launch(whole: Piece, left: Model.Remains) -> void:
	_without_body([whole], left)
	_puppet.go = Vector3(_shove.x, _shove.y, 0) * 820.0 + Vector3(0, -160.0 * _surfaces.down, 0)
	_puppet.spin = Vector3(0, 0, -15.0 * signf(_shove.x + 0.01))
	_fuse = 0.55
	_drive(Model.Act.HURT, 1.0 / 60.0)


func _hurtle(dt: float) -> void:
	var piece := _puppet
	piece.go.y += _surfaces.pull * 0.25 * dt
	var spun := Basis(Vector3.BACK, piece.spin.z * dt)
	piece.turn = (spun * piece.turn).orthonormalized()
	for trail: Physique.Trail in _figure.trails:
		trail.swing(spun.transposed())
	piece.lag *= exp(-22.0 * dt)
	piece.at = _surfaces.arena.wrap_point(_surfaces.move(piece.at, Vector2(piece.go.x, piece.go.y) * dt, 12.0, 7.0))
	_drive(Model.Act.HURT, dt)
	_fuse -= dt
	var out := Vector2.ZERO
	if _surfaces.wall:
		out = Vector2(_surfaces.wall, 0)
	elif _surfaces.landed or _surfaces.bumped:
		out = Vector2(0, -_surfaces.down if _surfaces.landed else _surfaces.down)
	if out:
		thuds.append([piece.at - out * (12.0 if _surfaces.landed else 7.0), out, _surfaces.ledge, 1000.0])
		slaps.append([piece.at, 1000.0, false])
		# Back off the surface, and on along it.
		_shove = (_shove - out * _shove.dot(out) + out * 0.6).normalized()
	elif _fuse > 0.0:
		return
	piece.go *= 0.12
	_collapse(1.0, 1.15, out)


func _drive(act: Model.Act, dt: float) -> void:
	_puppet.home = _middle()
	# The way it goes, as seen by a body that may be tumbling.
	var way := Vector2(_puppet.go.x, _puppet.go.y).rotated(atan2(_puppet.turn.x.y, _puppet.turn.x.x))
	if _lies:
		way = Vector2(_puppet.go.x, _puppet.go.z)
	_driver.stagger(act, dt, way * dt / Model.UNIT, 0.5 + 0.9 * sin(clock * 13.0), _surfaces.down)
	_read()


func _read() -> void:
	for bone: int in _puppet.bones:
		_still[bone] = _leant * _driver.limb(bone)


# It has noticed. "off" is the way a surface faces that it hit, or zero.
func _collapse(wild: float, share: float, off := Vector2.ZERO) -> void:
	var piece := _puppet
	_figure.wreck()
	_read()
	if style == Style.PUNCH:
		_unmask(piece)
	bursts.append([piece.at, _shove, share, off, over])
	_puppet = null
	_driver.queue_free()
	_driver = null
	if _lies:
		piece.go *= 0.4
	_scatter(_break(piece, _joints()), wild)


# The trickster's eyes stay behind for a moment, with nobody behind them. See scraps.gd.
func _unmask(piece: Piece) -> void:
	if player != 1 or _headless or _bro:
		return
	var eyes := _spot(piece, _still[Physique.FACE] * Vector3(0.082, 0.0735, 0))
	face = Vector2(eyes.x, eyes.y)
	# The ones on his head go inside it.
	_still[Physique.FACE] *= Transform3D(Basis.IDENTITY, Vector3(-0.06, 0, 0))


# The map has turned to its other side. What's inside rock now is gone, and the rest falls.
func uproot() -> void:
	if not stays():
		# There's air now where the ground was, or the other way round.
		if _puppet:
			_collapse(0.4, 0.0)
		for piece: Piece in pieces:
			if not piece.gone:
				_lose(piece)
		return
	if _puppet and _surfaces.buried(_puppet.at):
		_collapse(0.4, 0.0)
	if _puppet:
		_puppet.ledge = null
	for piece: Piece in pieces:
		if piece == _puppet or piece.gone:
			continue
		if _surfaces.buried(piece.at):
			_lose(piece)
		elif piece.lying:
			_drop(piece)


# Whether the ground it fell on is still the ground.
func stays() -> bool:
	return _lies == _surfaces.arena.lies


func _lose(piece: Piece) -> void:
	piece.gone = true
	piece.small = piece.size
	piece.full = 0.0
	piece.born = clock


# The head pops up off a body that's suddenly very flat. From under a rock it can only get out sideways.
func _flatten(whole: Piece, left: Model.Remains) -> void:
	for piece: Piece in _break(whole, 1 << Physique.SKULL | _cloth([Physique.PELVIS, Physique.RIBS, Physique.SKULL])):
		if piece.part == Physique.PELVIS:
			piece.crushed = true
			piece.frame = Basis.IDENTITY
			piece.half = Vector3(15, 5, 9)
			piece.core = 3.0
			piece.full = 1.15
			piece.go.y = 0.0
			piece.at = root - Vector2(0, 5.0 * _surfaces.down)
			piece.depth = 0.0
			_squash(piece)
			continue
		_scatter([piece], 0.8)
		if piece.part == Physique.SKULL:
			piece.go = Vector3(_dice.randf_range(-70, 70), -_surfaces.down * _dice.randf_range(620, 720), 40)
			if left.how == &"rock":
				piece.go = Vector3(signf(piece.go.x) * 480.0, -_surfaces.down * 180.0, 40)
			elif left.how == &"roll":
				# Off ahead of the stone, and faster than it rolls.
				piece.go = Vector3(_shove.x * 760.0, -_surfaces.down * 260.0, 40)


# How flat it is by now, with a quiver. Its underside stays on the floor.
func _squash(piece: Piece) -> void:
	var age := clock - piece.born
	var done := 1.0 - exp(-40.0 * age)
	var quiver := exp(-7.0 * age) * sin(38.0 * age)
	piece.press = Vector3(lerpf(1.0, 1.7, done) * (1.0 - 0.10 * quiver), lerpf(1.0, 0.24, done) * (1.0 + 0.6 * quiver), lerpf(1.0, 1.5, done))
	piece.home = Vector3(0, piece.half.y * _surfaces.down / (piece.press.y * _ppu), 0)


# If this was them, the ground swallows all of it. They're about to come up out of it again, and there'd be two of
# them, or two heads once they lose theirs.
func bury(who: int) -> void:
	_wanted = _wanted or who == _id


# --- Every tick ---------------------------------------------------------------------------------


# False once there's nothing left to see.
func tick(dt: float) -> bool:
	clock += dt
	thuds.clear()
	bursts.clear()
	slaps.clear()
	if not _driver:
		_figure.clock += dt
	var moving := _puppet != null
	var stirring := moving or _down_for > _stay
	var fade := 0.0 if _puppet else smoothstep(FADE_FROM, FADE_TO, clock - _broke)
	if fade != _faded:
		_fade(fade)
	if _down != _surfaces.down:
		_down = _surfaces.down
		for piece: Piece in pieces:
			if piece.lying:
				_drop(piece)
	for piece: Piece in pieces:
		piece.size = lerpf(piece.small, piece.full * lerpf(1.0, 0.8, fade), 1.0 - pow(1.0 - minf(1.0, (clock - piece.born) / 0.16), 2.0))
		stirring = stirring or clock - piece.born < 0.2
		if piece == _puppet or piece.gone:
			continue
		if piece.crushed:
			_squash(piece)
		var from := piece.at
		var deep := piece.depth
		if _lies:
			_cross(piece, dt)
		elif piece.lying:
			_lie(piece, dt)
		else:
			_fly(piece, dt)
		var under := piece.ledge
		var settled := piece.flat and _down_for > SETTLE and not (under and (under.shift or under.slide))
		if piece.trail and not settled:
			_flap(piece, Vector3(piece.at.x - from.x, from.y - piece.at.y, piece.depth - deep), dt)
		var touched := _surfaces.landed or _surfaces.bumped or _surfaces.wall != 0.0
		piece.fell = 0.0 if _lies or piece.lying or touched else piece.fell + maxf(0.0, (piece.at.y - from.y) * _down)
		if piece.fell > _surfaces.arena.height:
			_lose(piece)
		moving = moving or not piece.flat
		stirring = stirring or not settled
		var wrapped := _surfaces.arena.wrap_point(piece.at)
		piece.over += wrapped.y - piece.at.y
		piece.at = wrapped
	if _puppet:
		if _lies:
			_roam(dt)
		elif style == Style.PUNCH:
			_hurtle(dt)
		else:
			_walk(dt)
	if _wanted and not _puppet:
		_down_for = maxf(_stay, _down_for) + dt * 2.0
	else:
		_down_for = 0.0 if moving and clock - _broke < 3.0 else _down_for + dt
	if clock < 0.2:
		paint(&"wash", Vector4(1.0, 0.9, 0.86, clampf(1.0 - clock / 0.07, 0.0, 1.0)))
	if stirring:
		_pose()
	else:
		_glance()
	return _down_for < _stay + SINK


func _fly(piece: Piece, dt: float) -> void:
	var down := _surfaces.down
	var pull := _surfaces.pull * (PLUNGE if piece.go.y * down > 0.0 else 1.0)
	piece.go.y = down * minf((piece.go.y + pull * dt) * down, FASTEST)
	if piece.float_down > 0.0:
		var hold := exp(-piece.float_down * dt)
		piece.go.x = piece.go.x * hold + sin(clock * 7.0 + piece.part) * 420.0 * dt
		piece.go.y *= hold
	piece.go.z += (-piece.depth * 26.0 - piece.go.z * 2.6) * dt
	piece.depth += piece.go.z * dt
	if piece.depth < -BEHIND:
		piece.depth = -BEHIND
		piece.go.z *= -0.5
	if piece.spin.length() > 0.01:
		piece.turn = (Basis(piece.spin.normalized(), piece.spin.length() * dt) * piece.turn).orthonormalized()
	var core := minf(8.0, piece.core * piece.size)
	piece.at = _surfaces.move(piece.at, Vector2(piece.go.x, piece.go.y) * dt, piece.reach(Vector3.UP), core)
	if _surfaces.wall:
		if absf(piece.go.x) > 160.0:
			thuds.append([piece.at - Vector2(_surfaces.wall * core, 0), Vector2(_surfaces.wall, 0), null, absf(piece.go.x)])
		piece.go.x *= -0.42
		piece.spin *= 0.7
	if _surfaces.bumped:
		piece.go.y *= -0.3
	if not _surfaces.landed:
		return
	piece.ledge = _surfaces.ledge
	var ride := _surfaces.ledge.shift / dt if _surfaces.ledge else 0.0
	var speed := piece.go.y * down - ride
	# A squashed body lands on whatever it was squashed against.
	var hard := 1000.0 if piece.crushed else speed
	thuds.append([piece.at + Vector2(0, piece.reach(Vector3.UP) * down), Vector2(0, -down), _surfaces.ledge, hard])
	if not piece.heard and not piece.trail:
		piece.heard = true
		slaps.append([piece.at, hard, piece.part == Physique.SKULL])
	piece.go.x *= 0.66 if piece.ball < 0.5 else 0.8
	# The ground catches the lower edge, so it rolls the way it's going.
	piece.spin = piece.spin * 0.35 + Vector3(0, 0, -piece.go.x * down / piece.girth()) * 0.6
	var bounce := RESTITUTION * (1.15 if piece.ball > 0.5 else 1.0)
	if speed * bounce < QUIET or piece.float_down > 0.0 or piece.crushed:
		piece.go.y = 0.0
		piece.lying = true
		piece.flat = false
		piece.toppling = 1.5
	else:
		piece.go.y = -down * (speed * bounce - ride)


func _lie(piece: Piece, dt: float) -> void:
	var down := _surfaces.down
	if piece.ledge:
		# Its platform may have moved, or shattered.
		if not piece.ledge.panel.solid or piece.at.x < piece.ledge.left or piece.at.x > piece.ledge.right:
			_drop(piece)
			return
	elif piece.flat:
		var ground := _surfaces.arena.ground
		var under := piece.at + Vector2(0, (piece.reach(Vector3.UP) + 3.0) * down)
		if not ground.at(under):
			# Its middle hangs over an edge, so it slips off, or the rock was shot away.
			piece.go.x = 70.0 if ground.at(under - Vector2(piece.core * piece.size + 2.0, 0)) else -70.0
			_drop(piece)
			return
	piece.depth *= exp(-1.5 * dt)
	if not piece.flat:
		var rolling := piece.ball > 0.5 and absf(piece.go.x) > 26.0
		piece.go.x = move_toward(piece.go.x, 0.0, (170.0 if rolling else 900.0) * dt)
		if rolling:
			piece.turn = (Basis(Vector3.BACK, -piece.go.x * down / piece.girth() * dt) * piece.turn).orthonormalized()
		else:
			# Until it's done shrinking, it has to be kept down on what it lies on.
			piece.flat = _topple(piece, dt) and absf(piece.go.x) < 1.0 and _faded >= 1.0
	var core := minf(8.0, piece.core * piece.size)
	if piece.ledge:
		var goal := Vector2(piece.at.x + piece.go.x * dt + piece.ledge.slide, (piece.ledge.face - piece.reach(Vector3.UP)) * down)
		var step := _surfaces.arena.delta(piece.at, goal)
		var made := _surfaces.along(piece.at, step, core)
		if made.x != step.x:
			piece.go.x *= -0.4
		piece.at += made
	elif not piece.flat:
		piece.at = _surfaces.move(piece.at, Vector2(piece.go.x * dt, 4.0 * down), piece.reach(Vector3.UP), core)
		if _surfaces.wall:
			piece.go.x *= -0.4
		if _surfaces.landed:
			piece.ledge = _surfaces.ledge
		else:
			_drop(piece)


# What streams behind a knot that has just moved so many pixels, y up.
func _flap(piece: Piece, moved: Vector3, dt: float) -> void:
	var trail := piece.trail
	piece.turn = Basis.IDENTITY
	piece.spin = Vector3.ZERO
	trail.weight = absf(trail.weight) * _surfaces.down
	if _lies and piece.lying:
		# It lies on the ground there, and doesn't hang down the screen.
		trail.weight *= exp(-9.0 * dt)
	if piece.lying:
		# Out of the wind, it crumples and goes still, half on its side.
		var hush := exp(-7.0 * dt)
		trail.flutter *= hush
		trail.sweep *= hush
		trail.face = lerpf(0.9, trail.face, hush)
	trail.step(Vector3.ZERO, Vector3.RIGHT, moved / _ppu, Vector3.ZERO, _figure.clock, dt)
	for i: int in range(1, trail.spots.size()):
		var spot := trail.spots[i]
		var at := piece.at + Vector2(spot.x, -spot.y) * _ppu
		var held := _held_up(piece, at)
		if held != at:
			trail.pin(i, Vector3(held.x - piece.at.x, piece.at.y - held.y, spot.z * _ppu) / _ppu)


# Where a point of some cloth ends up: on top of what it would sink into.
func _held_up(piece: Piece, at: Vector2) -> Vector2:
	if _lies:
		return at
	var down := _surfaces.down
	var ledge := piece.ledge
	if ledge:
		var sunk := at.y * down - ledge.face + 3.0
		var x := wrapf(at.x, 0.0, _surfaces.arena.width)
		# Over the end of a platform it just hangs.
		if sunk > 0.0 and sunk < 14.0 and x > ledge.left and x < ledge.right:
			at.y -= minf(sunk, 7.0) * down
		return at
	var ground := _surfaces.arena.ground
	if not ground:
		return at
	var y := at.y + 3.0 * down
	for climb: int in 2:
		if not ground.at(Vector2(at.x, y)):
			return Vector2(at.x, y - 2.5 * down) if climb else at
		# Just above the cell it's in.
		var row := floorf((y - ground.origin.y) / Surfaces.CELL) + (0.0 if down > 0.0 else 1.0)
		y = ground.origin.y + row * Surfaces.CELL - 0.5 * down
	# Up against a wall, it bunches up. The knot is never inside one.
	return at.lerp(piece.at, 0.35)


func _drop(piece: Piece) -> void:
	piece.lying = false
	piece.flat = false
	piece.ledge = null
	piece.go.y = 0.0
	piece.spin = Vector3.ZERO if piece.crushed else Vector3(0, 0, -signf(piece.go.x + 0.01) * 4.0)


# Falls over onto the nearest broad side, slowly and then all at once. True once it's down.
func _topple(piece: Piece, dt: float) -> bool:
	var axes := piece.turn * piece.frame
	var up := Surfaces.SKY if _lies else Vector3.UP
	var axis := up
	var most := -1.0
	for i: int in 3:
		# Anything twice as tall as it is wide goes over, even if it landed dead upright.
		var share := (absf(axes[i].dot(up)) + 1.0) / maxf(0.5, piece.half[i])
		if share > most:
			most = share
			axis = axes[i]
	var goal := up * signf(axis.dot(up) + 0.0001)
	var angle := axis.angle_to(goal)
	if angle < 0.012:
		return true
	piece.toppling += 34.0 * dt
	piece.turn = (Basis(axis.cross(goal).normalized(), minf(angle, piece.toppling * dt)) * piece.turn).orthonormalized()
	return false


# --- On the back of the canyon ------------------------------------------------------------------


# They fly up and come down somewhere on the map, most of them the way the blow went.
func _strew(parts: Array[Piece], wild: float) -> void:
	for piece: Piece in parts:
		var push := Vector2(piece.home.x * 160.0, 0) + Vector2.from_angle(_dice.randf() * TAU) * _dice.randf_range(40, 120)
		var lift := _dice.randf_range(250, 460)
		var twist := _dice.randf_range(7, 15)
		piece.full = 1.3
		if piece.trail:
			piece.full = 1.0
			piece.float_down = 8.0
			push = push * 0.5 + _shove * _dice.randf_range(160, 320)
			lift = _dice.randf_range(520, 700)
			twist = 0.0
		elif piece.part == Physique.SKULL:
			piece.full = 1.7
			push = push * 0.4 + _shove * _dice.randf_range(110, 190)
			lift = _dice.randf_range(430, 560)
			twist = _dice.randf_range(9, 16)
		else:
			push += _shove * _dice.randf_range(70, 230)
			if piece.part == Physique.PELVIS or piece.part == Physique.RIBS:
				piece.full = 1.1
				push *= 0.6
				lift *= 0.75
				twist *= 0.55
			elif piece.part >= Physique.LOOSE:
				piece.float_down = 1.0
				push *= 0.8
				twist *= 0.5
		push = push * wild + Vector2(piece.go.x, piece.go.z)
		piece.over = over
		piece.high = (over - piece.at.y) / Relief.RISE
		piece.rising = lift * lerpf(0.55, 1.0, wild)
		piece.go = Vector3(push.x, 0, push.y)
		piece.spin = _axis(push).rotated(Surfaces.SKY, _dice.randf_range(-0.5, 0.5)) * twist * lerpf(0.4, 1.0, wild)
		_show(piece, 0.0)


# What something turns about as it rolls that way over the map.
static func _axis(way: Vector2) -> Vector3:
	return Surfaces.SKY.cross(Vector3(way.x, 0, 0) + Surfaces.SOUTH * way.y).normalized()


# Where it shows follows from the line of the map it's over and how high it is. It lies on ground that's drawn flat, so all of
# it has to be in front of that.
func _show(piece: Piece, dt: float) -> void:
	piece.at.y = piece.over - Relief.RISE * piece.high
	piece.go.y = piece.go.z - Relief.RISE * piece.rising
	piece.depth = lerpf(piece.depth, 0.15 * piece.high + 0.8 * piece.reach(Vector3.BACK) + 2.0, 1.0 - exp(-14.0 * dt))


# Flying, bouncing off cliffs, and coming to rest.
func _cross(piece: Piece, dt: float) -> void:
	var here := Vector2(piece.at.x, piece.over)
	var ground := _surfaces.floor_at(here)
	var reach := piece.reach(Surfaces.SKY)
	if piece.flat:
		# It sinks into any hole that's cut under it.
		piece.high = move_toward(piece.high, ground + reach, 300.0 * dt)
		_show(piece, dt)
		return
	var run := Vector2(piece.go.x, piece.go.z)
	var rolls := piece.ball > 0.5
	if not piece.lying:
		piece.rising = maxf(piece.rising - absf(_surfaces.pull) * (PLUNGE if piece.rising < 0.0 else 1.0) * dt, -FASTEST)
		if piece.float_down > 0.0:
			var hold := exp(-piece.float_down * dt)
			run *= hold
			run.x += sin(clock * 7.0 + piece.part) * 420.0 * dt
			piece.rising *= hold
		if piece.spin.length() > 0.01:
			piece.turn = (Basis(piece.spin.normalized(), piece.spin.length() * dt) * piece.turn).orthonormalized()
		piece.high += piece.rising * dt
	elif rolls and run.length() > 26.0:
		# Downhill it doesn't stop.
		run -= _surfaces.arena.relief.slope(_surfaces.arena.wrap_point(here)).limit_length(1.0) * 700.0 * dt
		run = run.move_toward(Vector2.ZERO, 300.0 * dt)
		if run:
			piece.turn = (Basis(_axis(run), run.length() / piece.girth() * dt) * piece.turn).orthonormalized()
	else:
		run = run.move_toward(Vector2.ZERO, 900.0 * dt)
		piece.flat = _topple(piece, dt) and run.length() < 1.0 and _faded >= 1.0
		reach = piece.reach(Surfaces.SKY)
	var next := here + run * dt
	var bed := _surfaces.floor_at(next)
	var low := piece.high - reach
	if bed > ground + 5.0 and bed > low + 8.0:
		if run.length() > 160.0:
			thuds.append([here, -run.normalized(), null, run.length()])
		run *= -0.42
		piece.spin *= 0.7
		next = here
		bed = ground
	piece.at.x = next.x
	piece.over = next.y
	if piece.lying:
		if bed < low - 10.0:
			# Over the edge of a cliff.
			piece.lying = false
			piece.flat = false
			piece.spin = _axis(run) * 4.0
		else:
			piece.high = bed + reach
	elif piece.rising <= 0.0 and low <= bed:
		var speed := -piece.rising
		piece.high = bed + reach
		thuds.append([next, Vector2.UP, null, speed])
		if not piece.heard and not piece.trail:
			piece.heard = true
			slaps.append([piece.at, speed, piece.part == Physique.SKULL])
		run *= 0.8 if rolls else 0.66
		piece.spin = piece.spin * 0.35 + _axis(run) * run.length() / piece.girth() * 0.6
		piece.rising = speed * RESTITUTION * (1.15 if rolls else 1.0)
		if piece.rising < QUIET or piece.float_down > 0.0:
			piece.rising = 0.0
			piece.lying = true
			piece.toppling = 1.5
	piece.go = Vector3(run.x, 0, run.y)
	_show(piece, dt)


# The way it was going, or else the way it faces, unless there's a cliff.
func _set_off(left: Model.Remains) -> void:
	var way := left.velocity.normalized() if left.velocity.length() > 120.0 else Vector2.from_angle(left.front)
	var here := Vector2(_puppet.at.x, over)
	for side: int in 3:
		if _surfaces.floor_at(here + way * 50.0) < _surfaces.floor_at(here) + 14.0:
			break
		way = way.orthogonal()
	_puppet.over = over
	_puppet.high = (over - root.y) / Relief.RISE
	_puppet.go = Vector3(way.x, way.y, way.y) * _dice.randf_range(230, 300)
	_footing = left.grounded
	_veer = _dice.randf_range(2.4, 3.6) * (1.0 if _dice.randf() < 0.5 else -1.0)
	_fuse = _dice.randf_range(0.9, 1.3)
	_drive(Model.Act.RUN if _footing else Model.Act.FALL, 1.0 / 60.0)


# There's nobody left to see where it's going, so it runs in circles until it has noticed, or until a cliff is in the way.
func _roam(dt: float) -> void:
	var piece := _puppet
	var run := Vector2(piece.go.x, piece.go.z)
	if _footing:
		run = run.rotated(_veer * (1.0 + 0.7 * sin(clock * 6.0)) * dt)
	var here := Vector2(piece.at.x, over)
	var next := here + run * dt
	var bed := _surfaces.floor_at(next)
	var against := Vector2.ZERO
	if bed > piece.high + 10.0:
		against = -run.normalized()
		thuds.append([here, against, null, 420.0])
		slaps.append([piece.at, 420.0, false])
		_shove = against
		run = Vector2.ZERO
		next = here
		bed = _surfaces.floor_at(here)
	if _footing and bed > piece.high - 12.0:
		piece.high = bed
	else:
		_footing = false
		piece.rising -= absf(_surfaces.pull) * 1.6 * dt
		piece.high += piece.rising * dt
		if piece.high <= bed:
			piece.high = bed
			piece.rising = 0.0
			_footing = true
	var shows := Vector2(next.x, next.y - Relief.RISE * piece.high - _middle().y * _ppu)
	piece.at = _surfaces.arena.wrap_point(shows)
	over = next.y + piece.at.y - shows.y
	piece.over = over
	piece.go = Vector3(run.x, run.y - Relief.RISE * piece.rising, run.y)
	piece.depth = 0.15 * piece.high + 2.0
	piece.lag *= exp(-22.0 * dt)
	_drive(Model.Act.RUN if _footing else Model.Act.FALL, dt)
	_fuse -= dt * (1.0 if _footing else 0.3)
	if against or _fuse < 0.0 and (_footing or clock > 2.5):
		if not against:
			_shove = run.normalized()
		piece.go *= 0.7
		_collapse(0.4, 0.45, against)


# The canyon falls over or gets up, and takes nothing along that lies about: it's gone before that shows.
func vanish(dt: float) -> void:
	clock += dt
	thuds.clear()
	bursts.clear()
	slaps.clear()
	for piece: Piece in pieces:
		piece.size = lerpf(piece.small, piece.full, minf(1.0, (clock - piece.born) / 0.16))
	_pose()


# --- Where things are ---------------------------------------------------------------------------


# A point of the body as it stood, now that its piece has moved, in pixels with depth.
func _spot(piece: Piece, point: Vector3) -> Vector3:
	var arm := piece.press * (piece.turn * (point - piece.home)) * piece.size * _ppu
	return Vector3(piece.at.x + arm.x, piece.at.y + piece.lag - arm.y, piece.depth + arm.z)


func mouth(spout: Spout) -> Vector3:
	return _spot(_of[spout.bone], _still[spout.bone] * spout.at)


func facing(spout: Spout) -> Vector3:
	return (_of[spout.bone].turn * (_still[spout.bone].basis * spout.out)).normalized()


func drift(spout: Spout) -> Vector3:
	return _of[spout.bone].go


# The line of the map it bleeds over.
func line(spout: Spout) -> float:
	return _of[spout.bone].over


# Whether it's on the part that hasn't noticed yet.
func pumping(spout: Spout) -> bool:
	return _puppet != null and _of[spout.bone] == _puppet


# A body that's flying off a fist, or null.
func missile() -> Piece:
	return _puppet if style == Style.PUNCH else null


# Where its head is while that flies, or Vector2.INF.
func skull() -> Vector2:
	for piece: Piece in pieces:
		if piece.part == Physique.SKULL and not piece.gone and not piece.lying:
			return piece.at
	return Vector2.INF


# Where the body came apart, or its chest if it didn't.
func gash() -> Vector2:
	for spout: Spout in spouts:
		if style != Style.BURST and _of[spout.bone].part == Physique.PELVIS:
			var at := mouth(spout)
			return Vector2(at.x, at.y)
	return root - Vector2(0, 24.0 * _surfaces.down)


func _pose() -> void:
	var arena := _surfaces.arena
	var middle := _surfaces.middle()
	var sunk := smoothstep(_stay, _stay + SINK, _down_for)
	for piece: Piece in pieces:
		var here := middle + arena.delta(middle, piece.at)
		piece.drawn = here
		# What lies on something shrinks down onto it.
		var lower := piece.lag + (sunk * piece.reach(Vector3.UP) * _surfaces.down if piece.lying else 0.0)
		var now := Vector3(here.x - root.x, root.y - here.y - lower, piece.depth) / _ppu
		var turn := piece.turn.scaled(piece.press * maxf(0.001, piece.size * (1.0 - sunk)))
		if piece.trail:
			# It hangs in the world, whichever way the body was turned when it fell. A mirrored body
			# needs mirrored cloth, or it would show its back.
			_figure.hang_trail(piece.trail)
			var knot := _back * Transform3D(turn, now)
			for bone: int in piece.bones:
				var link := _figure.bones[bone]
				link.basis.x *= _hand
				_ride(bone, knot * link)
			continue
		var lay := _back * Transform3D(turn, now - turn * piece.home)
		for bone: int in piece.bones:
			_ride(bone, lay * _still[bone])
	paint(&"bones", _rows)
	_repeat(middle)


# When all of it lies still, nothing changes until the picture has slid so far that some other copy of a
# piece is nearer.
func _glance() -> void:
	var arena := _surfaces.arena
	var middle := _surfaces.middle()
	if Vector3(middle.x, middle.y, arena.view.x.x * 640.0).distance_squared_to(_seen) < 100.0:
		return
	for piece: Piece in pieces:
		if not piece.drawn.is_equal_approx(middle + arena.delta(middle, piece.at)):
			_pose()
			return
	_repeat(middle)


func _ride(bone: int, to: Transform3D) -> void:
	var x := to.basis.x
	var y := to.basis.y
	var z := to.basis.z
	var o := to.origin
	var row := bone * 3
	_rows[row] = Vector4(x.x, y.x, z.x, o.x)
	_rows[row + 1] = Vector4(x.y, y.y, z.y, o.y)
	_rows[row + 2] = Vector4(x.z, y.z, z.z, o.z)


# The world wraps, so the wreck is drawn again wherever one of its pieces shows twice.
func _repeat(middle: Vector2) -> void:
	var arena := _surfaces.arena
	_seen = Vector3(middle.x, middle.y, arena.view.x.x * 640.0)
	var across := maxf(0.0, 640.0 / arena.view.x.x - arena.width * 0.5) + 50.0
	var offsets := {}
	for piece: Piece in pieces:
		var way := arena.delta(middle, piece.at)
		if absf(way.x) > arena.width * 0.5 - across:
			offsets[Vector2(-signf(way.x) * arena.width, 0)] = true
		if absf(way.y) > arena.height * 0.5 - 50.0:
			offsets[Vector2(0, -signf(way.y) * arena.height)] = true
	var i := 1
	for offset: Vector2 in offsets:
		if i >= _bodies.size():
			_bodies.append(_copy(_bodies[0].mesh))
		_bodies[i].visible = true
		_bodies[i].transform = _stance.translated(Vector3(offset.x, -offset.y, 0) / _ppu)
		i += 1
	for spare: int in range(i, _bodies.size()):
		_bodies[spare].visible = false


# How far from the eye it stands, against the fight's distance. It looks the same size either way.
func place_at(share: float, eye: Vector3) -> void:
	position = eye.lerp(_place, share)
	scale = Vector3.ONE * _size * share


# In units: how far in front of the fight the first fighter's pieces lie, and how much further each
# of the others' do.
func lane(eye: Vector3, first: float, apart: float) -> void:
	place_at(1.0 - (first + _id * apart) / eye.z, eye)
