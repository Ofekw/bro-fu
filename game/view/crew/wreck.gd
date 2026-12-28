extends Node3D

# One fighter in pieces. Each piece is thrown, bounces, topples over and comes to rest in the
# simulation's pixels, y down, with depth toward the camera on top. Some bodies carry on for a moment
# before they notice. The body's one mesh follows the pieces through its bones, so the whole wreck is
# still a single draw call, or two if somebody was cut in two.

const Model := preload("res://game/view/crew/fighter_model.gd")
const Physique := preload("res://game/view/crew/physique.gd")
const Bro := preload("res://game/view/crew/bro.gd")
const Look := preload("res://game/view/look.gd")
const Machine := preload("res://game/view/crew/bros/sunburn.gd")
const Surfaces := preload("res://game/view/crew/surfaces.gd")
const Encore := preload("res://game/view/crew/encore.gd")
const Crawl := preload("res://game/view/crew/crawl.gd")
const Fighter := preload("res://game/fighter.gd")
const Pancake := preload("res://game/view/crew/pancake.gd")
const Relief := preload("res://game/relief.gd")
const HALF := preload("res://game/view/crew/bro_cut.gdshader")

# The ways to go. BURST: blown apart. PUNCH: the whole body flies until it hits something. CUT: a sword went right through, and
# there are two halves. PANCAKE: trodden or rolled flat. All of him is still there, only flatter.
enum Style { BURST, PUNCH, CUT, PANCAKE }

const RESTITUTION := 0.28
# Slower than this on landing, a piece stays down.
const QUIET := 105.0
# Pieces fly up at their own pace and drop like stones, because a second after a knockout everybody
# has to be able to follow the fight again. By then they've sunk into the background too: this many
# seconds after it all came apart they start to shrink, darken and soak in blood, and then they're done.
const PLUNGE := 1.7
# Half of how wide, how high and how deep somebody is under a pair of boots, in pixels.
const SLAB := Vector3(28, 5, 14)
const FADE_FROM := 0.45
const FADE_TO := 1.0
# How dull they are before that, next to anybody alive.
const DULL := 0.25
# Nothing falls any faster than this.
const FASTEST := 950.0
const STAY := 5.0
const SINK := 0.9
# On the canyon's back they lie on bright ground, where nothing dark would sink into the background. So they go sooner.
const STAY_THERE := 2.2
# How much of the ground's colour they take on there once they're done.
const DUST := 0.42
# How long after the last piece came to rest its cloth has settled too.
const SETTLE := 1.5
# In pixels: how far back a flying piece may drift, because the rock is right behind the fight.
const BEHIND := 12.0
# Cut in two, he's still whole in the picture of the blow itself. Then the halves only slide apart while the picture stands
# still (see CUT_FREEZE in series.gd), because that's when everybody looks. They fly once it moves again. How many seconds they
# slide for, and how far apart they are after that, away from the cut and along it, in units.
const SLIDES := 0.1
const APART := Vector2(0.36, 0.14)
# How long halves keep their size, in seconds.
const POISED := 0.07
# Where the cut is, from the hips to the head, for each of the bros. The Officer has next to no waist, so it takes a slice off
# his chest plate.
const WAISTLINE := [0.36, 0.5, 0.36, 0.36]
# How steep it gets at most.
const STEEPEST := 0.6
# How low and how high up his trunk that can be, from his hips to his head. Higher up his arms would be in the way.
const LOWEST := 0.2
const HIGHEST := 0.54
# How far each side of it is turned to whoever watches. Seen edge on, it would only be a line. He can't sit on it like that, though.
const TURNED := 0.6
const SEATED := 0.3
# How long its edge glows, and how long legs that stood stay on their feet, in seconds.
const COOLS := 0.55
const STANDS := Vector2(0.3, 0.5)
# How often half of somebody slips off an edge before it stays where it is.
const SLIPS := 2
# Halves that go on as if nothing had happened don't fade all the way meanwhile. They're as dim as this many seconds after they came
# apart, up to that many seconds after the blow, so that nobody takes them for somebody who still plays.
const SHOWS := 0.72
const LATEST := 3.5
# How far whoever still moves may draw in what he stood on, in one tick, in pixels. Any more, and there's nothing under him.
const SINKS := 16.0
# When his legs march off past the rest of him, they do it behind him: from how near, and how far behind, in pixels.
const PAST := 60.0
const ASIDE := 26.0
# What there is to see in there, from the middle to the skin. The Officer and the Bro-800 are steel inside.
const FLESH := [Vector3(1.0, 0.93, 0.80), Vector3(0.58, 0.02, 0.10), Vector3(0.88, 0.10, 0.16)]
const STEEL := [Vector3(0.95, 0.99, 1.0), Vector3(0.40, 0.46, 0.58), Vector3(0.80, 0.05, 0.14)]
const MACHINES := [1, 3]
# How fast that place moves if his partner walks over to it, in pixels a second.
const SHIFTS := 500.0
# Whoever waits for his partner comes down this far beside where the rules have him, next to his legs. From any further than that he
# goes there by himself. How fast he gets there in the air and on the ground, and how quickly he's up a step.
const BESIDE := 24.0
const WITHIN := 32.0
const SWERVES := 400.0
const CATCHES := 120.0
const CLIMBS := 14.0
# How far his arms and what's left of his waist are from his middle there, in pixels.
const ENDS := 12.0
# After how many pixels he leaves blood on the ground again, and how fast he has to be to come down with a smack.
const SMEARS := 7.0
const SMACKS := 120.0
# What flies off a bro and was on his face until then, by his number: the glasses. See scraps.gd.
const SHED := {0: Physique.FACE}
# Where the limbs are that went with the other half.
const AWAY := Transform3D(Vector3(0.001, 0, 0), Vector3(0, 0.001, 0), Vector3(0, 0, 0.001), Vector3(0, -900, 0))


# A raw end that bleeds: on which bone, where, and which way it points.
class Spout:
	var bone: int
	var at: Vector3
	var out: Vector3
	var wide: float
	var joint: int
	var born: float
	var due := 0.0
	# The half it's on. The bone can't tell, because both have the trunk. Null for anybody who wasn't cut in two.
	var piece: Piece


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
	# Half of somebody has its own material and bones. It ends at a plane: a point of that, and the way from there into this half,
	# as they were when it came off. As long as the other half is still on it, that way is "flush" with the other's. Cloth ends at
	# the "hem", a plane that we see edge on.
	var ink: ShaderMaterial
	var rows: PackedVector4Array
	var cut: Vector3
	var inward: Vector3
	var flush: Vector3
	var hem: Vector3
	# What it looks like from the side, around its middle and in pixels, y up, and which way those sides of it face that it
	# can lie on. Two legs in a box would lie on nothing but air.
	var outline: PackedVector2Array
	var rests: PackedVector2Array
	# How much longer it stays on its feet, and which way it has to go over then: 1 is to the left, and 0 the nearest.
	var stands := 0.0
	var leans := 0.0
	# How often it has slipped off an edge.
	var slips := 0
	# Half of a bro may still be at it, see encore.gd. Its bones move then, and so does what it can touch: the corners of all that's
	# solid on it, around its middle and in pixels. How much longer it stays in the air, and how fast it moves along by itself, in
	# pixels a second over the ground.
	var acts := false
	var still: Array[Transform3D] = []
	var corners: PackedVector3Array
	var hangs := 0.0
	var tread := Vector2.ZERO
	# How its bones have been moved for good since it came off, because it has stopped being at it.
	var baked := Transform3D.IDENTITY

	# How far it sticks out along a direction, in pixels.
	func reach(way: Vector3) -> float:
		if corners:
			way = turn.transposed() * way
			var most := 0.0
			for corner: Vector3 in corners:
				most = maxf(most, corner.dot(way))
			return most * size
		if outline:
			way = turn.transposed() * way
			var most := 0.0
			for point: Vector2 in outline:
				most = maxf(most, point.x * way.x + point.y * way.y)
			return most * size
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
# Where he has just dragged his open end over the ground, and how fast.
var smears: Array[Array] = []
var severed := 0
var root: Vector2
# The line of the map its body is over, while the canyon lies on its back.
var over := 0.0
# The way the blood goes that a blade let out, in the picture and y down, or zero if none did.
var along := Vector2.ZERO
# The ways his blood still has to go. The gore lets it out once the picture moves, and nobody who was cut in two flies before that.
var ways: Array[Vector2] = []
# Which bro it was, and whether he still has on him what's going to fly out.
var bro := 0
var laden := true

var _id := 0
var _place: Vector3
var _size := 1.0
var _ppu := 32.0
var _back: Transform3D
var _still: Array[Transform3D] = []
var _rows := PackedVector4Array()
var _material: ShaderMaterial
var _bodies: Array[MeshInstance3D] = []
var _stance: Transform3D
var _surfaces: Surfaces
var _dice: RandomNumberGenerator
var _figure: Physique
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
# A body that flies off a fist, who moves it, and for how much longer.
var _puppet: Piece
var _driver: Model
var _fuse := 0.0
var _broke := 0.0
# How far it has sunk into the background, from 0 to 1.
var _faded := 0.0
var _down := 1.0
var _down_for := 0.0
# Somebody wants the ground back, see sink().
var _sinks := false
# The middle of the picture and how close it was when this was last drawn.
var _seen := Vector3.INF
# Whether the canyon lay on its back when it fell, and how far its body leaned back there.
var _lies := false
var _stay := STAY
var _leant := Transform3D.IDENTITY
# Whether he's in his own colours from the first moment, because that's the one everybody looks at.
var _vivid := false
# How bloody he was already, as the shader counts it.
var _smeared := 0.1
# A second material, for his lower half. The upper one keeps the body's.
var _other: ShaderMaterial
# Cut in two: which way the halves come apart and slide along each other in the picture, y down, how far that has got from 0
# to 1, whether it's all they do yet, and how fast they were.
var _opens := Vector2.ZERO
var _slips := Vector2.ZERO
var _slid := 0.0
var _holding := false
var _speed := Vector2.ZERO
# What he does then as if nothing had happened. What his upper half goes head over heels about, where
# the cut was on either half (see Piece), and which bones are his trunk and which are cloth or hair.
var _encore: Encore
# What he's like after somebody's boots have come down on his head, or null.
var _pancake: Pancake
var _over := Vector3.BACK
var _ends: Array[Vector3] = []
var _trunk: Array[int] = []
var _soft: Array[int] = []
# How every piece lay when they started to find each other: where, how near, how it was turned, how big and how squashed. Then how far
# from where he was cut they're going to.
var _strewn: Array[Array] = []
var _aside := Vector2.ZERO
# Who it was, while his partner can still bring him back, and how he drags himself there. Where the rules had him on the last tick, how
# far beside that he is and how high above it, how fast he's coming down from there, how fast he was falling, and how far he has gone
# since he last left some blood.
var _waits: Fighter
var _crawl: Crawl
var _stood := Vector2.ZERO
var _astray := Vector2.ZERO
var _above := INF
var _comes := 0.0
var _fell := 0.0
var _bled := 0.0
# How far along his partner was already when he came back to put him together. He starts from where they are by now.
var _began := 0.0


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
	bro = left.bro
	_stance = left.stance
	_back = _stance.affine_inverse()
	_hand = signf(_stance.basis.determinant())
	_lift = left.lift
	_figure = left.figure
	_owners = left.figure.pieces()
	_parents = left.figure.parents()
	var boxes: Array[AABB] = left.mesh.get_meta(&"boxes")
	_boxes = boxes.duplicate()
	_wounds = left.mesh.get_meta(&"wounds")
	_shove = left.impact.normalized()
	for bone: Transform3D in left.figure.bones:
		_still.append(_stance * bone)
	_rows.resize(_still.size() * 3)
	_material = left.material
	_vivid = style in [Style.CUT, Style.PANCAKE]
	if _vivid:
		var worn: Variant = _material.get_shader_parameter(&"gore")
		_smeared = maxf(0.04, worn if worn else 0.0)
	if style == Style.CUT:
		_material.shader = HALF
		_other = _material.duplicate()
	if not _vivid:
		paint(&"wash", Vector4(1.0, 0.9, 0.86, 1.0))
	_fade(0.0)
	var whole := Piece.new()
	for bone: int in _boxes.size():
		whole.bones.append(bone)
		_of.append(whole)
	whole.home = _middle()
	whole.at = root - Vector2(0, whole.home.y * _ppu)
	whole.go = Vector3(left.velocity.x, left.velocity.y, left.velocity.y if _lies else 0.0) * 0.35
	pieces.append(whole)
	match style:
		Style.BURST: _scatter(_break(whole, _joints()), 1.0)
		Style.PUNCH: _launch(whole, left)
		Style.CUT: _slice(whole, left)
		Style.PANCAKE: _press(whole, left)
	_bodies.append(_copy(left.mesh))
	place_at(1.0, Vector3.ZERO)
	_pose()


func paint(parameter: StringName, value: Variant) -> void:
	_material.set_shader_parameter(parameter, value)
	if _other:
		_other.set_shader_parameter(parameter, value)


func _fade(share: float) -> void:
	_faded = share
	# Some have to be known at once, and by more than their shape.
	paint(&"cold", 0.0 if _lies else lerpf(0.0 if _vivid else DULL, 1.0, share))
	if _lies:
		var ground := (Look.hour.lying.low as Color).darkened(0.2)
		paint(&"cutout", Vector4(ground.r, ground.g, ground.b, DUST * share))
	# And nobody gets any bloodier while he's only just being cut in two.
	if style != Style.CUT or _slid > 0.0:
		paint(&"gore", lerpf(_smeared, 0.5, share))


func _copy(mesh: ArrayMesh) -> MeshInstance3D:
	var body := _part(mesh, _material)
	body.transform = _stance
	add_child(body)
	if _other:
		body.add_child(_part(mesh, _other))
	return body


func _part(mesh: ArrayMesh, ink: ShaderMaterial) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = ink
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
	return cuts | _cloth([Physique.PELVIS, Physique.RIBS, Physique.SKULL])


# The loose cloth and bags that hang from some parts.
func _cloth(parts: Array) -> int:
	var cuts := 0
	for part: int in range(Physique.LOOSE, Physique.HELD):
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
	piece.ball = 1.0 if piece.part == Physique.SKULL else 0.0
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
		push += _shove * _dice.randf_range(330, 620)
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


# --- Cut in two ---------------------------------------------------------------------------------


# A sword went right through him. Each half is the whole mesh again with the other's limbs put away. The trunk is in both, and
# so is a coat that hangs from it: the shader ends them at the cut. That goes across him, tilted the way of the blade.
func _slice(whole: Piece, left: Model.Remains) -> void:
	_shove = _shove if _shove else Vector2.RIGHT
	var hips := _still[Physique.HIPS].origin
	var spine := _still[Physique.HEAD].origin - hips
	var up := spine.normalized()
	var across := up.cross(Vector3.BACK).normalized()
	if not across:
		across = Vector3.RIGHT
	var middle: Vector3 = hips + spine * WAISTLINE[left.bro]
	# A slash comes down as it goes, and a sword that was thrown flies nearly straight.
	var droop := 0.25 if left.how == &"sword" else 0.8
	var way := Vector3(_shove.x, -_shove.y - droop * _down, 0)
	if _lies:
		way = Vector3(_shove.x, 0, 0) + Surfaces.SOUTH * _shove.y - Surfaces.SKY * droop
	if left.wound:
		# Everybody has just seen where the light went through him.
		var from := left.wound[0] / _size
		var line := (left.wound[1] / _size - from).normalized()
		if line.dot(Vector2(_shove.x, -_shove.y)) < 0.0:
			line = -line
		way = Vector3(line.x, line.y, 0)
		var back := Vector2(spine.x, spine.y)
		var crossed := line.cross(back)
		var low := Vector2(hips.x, hips.y)
		var share := (line.cross(from - low) / crossed if absf(crossed) > 0.4 * back.length()
			else ((from + left.wound[1] / _size) * 0.5 - low).dot(back) / back.length_squared())
		middle = hips + spine * clampf(share, LOWEST, HIGHEST)
	var aside := way.dot(across)
	var steep := clampf(way.dot(up) / maxf(absf(aside), 0.4), -STEEPEST, STEEPEST)
	var blade := (across * (1.0 if aside >= 0.0 else -1.0) + up * steep).normalized()
	var out := (up - blade * up.dot(blade)).normalized()
	_opens = Vector2(out.x, -out.y)
	_slips = Vector2(blade.x, -blade.y)
	# Blood follows the blade, but not straight into the floor he stands on.
	along = _shove if _lies else (_slips * Vector2(1.0, 0.2 if left.grounded else 1.0)).normalized()
	_speed = left.velocity
	_gasp(_figure as Bro, up, across)
	var soft: Array[int] = []
	var coat: Array[int] = []
	for trail: Physique.Trail in _figure.trails:
		var links := range(trail.first, trail.first + trail.spots.size() - 1)
		soft.append_array(links)
		if _owners[trail.root] <= Physique.RIBS:
			coat.append_array(links)
	var trunk: Array[int] = []
	for bone: int in whole.bones:
		if bone <= Physique.CHEST or bone > Physique.HEAD and _owners[bone] == Physique.RIBS and bone not in soft:
			trunk.append(bone)
	_trunk = trunk
	_soft = soft
	var wide := 0.0
	for bone: int in [Physique.HIPS, Physique.WAIST, Physique.CHEST]:
		var box := _boxes[bone]
		var y := (_still[bone].affine_inverse() * middle).y
		if y > box.position.y and y < box.end.y:
			wide = maxf(wide, maxf(maxf(-box.position.x, box.end.x), maxf(-box.position.z, box.end.z)))
	var insides: Array = STEEL if left.bro in MACHINES else FLESH
	paint(&"trunk", _bits(trunk))
	# A coat stands out behind him, where it would fill the gap. So it's cut along the line that we see, not square to him.
	paint(&"cloth", _bits(coat))
	paint(&"mirrored", 1.0 if _hand < 0.0 else 0.0)
	paint(&"girth", clampf(wide * 1.25, 0.12, 0.45))
	paint(&"bone_ink", insides[0])
	paint(&"inner_ink", insides[1])
	paint(&"outer_ink", insides[2])
	paint(&"sear", 1.0)
	pieces.clear()
	for side: float in [1.0, -1.0]:
		var one := Piece.new()
		one.part = Physique.RIBS if side > 0.0 else Physique.PELVIS
		one.ink = _material if side > 0.0 else _other
		one.rows = _rows if side > 0.0 else _rows.duplicate()
		one.born = POISED
		one.full = 1.12
		one.cut = middle
		one.flush = out * side
		_show_cut(one, TURNED)
		var gone := 0
		for bone: int in whole.bones:
			var part := _owners[bone]
			if bone in trunk or bone in coat or _hangs(part, Physique.RIBS) == (side > 0.0):
				one.bones.append(bone)
				_of[bone] = one
				continue
			_ride(bone, AWAY, one.rows)
			if part > Physique.RIBS:
				gone |= 1 << part
		one.ink.set_shader_parameter(&"severed", gone)
		_measure(one, up, trunk, soft)
		var arm := (one.home - whole.home) * _ppu
		one.depth = arm.z
		one.at = _carry(whole.at, Vector2(arm.x, -arm.y), one.core)
		pieces.append(one)
		var spout := Spout.new()
		spout.piece = one
		spout.bone = Physique.WAIST
		spout.at = _still[Physique.WAIST].affine_inverse() * one.cut
		spout.out = _still[Physique.WAIST].basis.inverse() * (out * -side)
		spout.joint = Physique.RIBS
		spouts.append(spout)
	_holding = true
	_broke = POISED + 0.35
	_encore = Encore.new(left, _leant, _still)
	add_child(_encore)
	var legs := pieces[1]
	if _lies:
		legs.lying = left.grounded
	elif left.grounded:
		var to := _surfaces.move(legs.at, Vector2(0, 6.0 * _down), legs.reach(Vector3.DOWN * _down), legs.core)
		if _surfaces.landed:
			legs.at = to
			legs.ledge = _surfaces.ledge
			legs.lying = true


# He knows before his legs do: he shouts, and his hands fly up, or out. That keeps his arms out of the gap, and since the near one
# goes behind his head, his face stays in sight.
func _gasp(bro: Bro, up: Vector3, across: Vector3) -> void:
	var into := _back.basis
	var bones := bro.bones
	var apart := _still[Physique.ARM].origin - _still[Physique.OFF_ARM].origin
	var side := 1.0 if apart.dot(across) > apart.z * _stance.basis.x.normalized().dot(across) else -1.0
	for limb: int in [Physique.ARM, Physique.OFF_ARM]:
		var wrist := limb + 3
		var aside := side * (bro.startled[0 if limb == Physique.ARM else 1] + _dice.randf_range(-0.12, 0.12))
		var way := (into * (up * cos(aside) + across * sin(aside))).normalized()
		_stretch(limb, way, 0.94, into * (across * side * cos(aside) - up * absf(sin(aside))))
		# Fists open, with the palms towards us.
		var palm := (into * Vector3.BACK).slide(way).normalized()
		bones[Bro.SPREAD + (0 if limb == Physique.ARM else 1)] = Transform3D(Basis(palm, way, palm.cross(way)), bones[wrist].origin)
		bones[wrist].basis = Bro.GONE.basis
		side = -side
	if bro is Machine:
		bones[Machine.THUMB] = Bro.GONE
	_shout(bro)


# Points one of the figure's arms that way, as far as a share of its length and with the elbow on the side of "pole". Whatever
# is on the arm goes with it.
func _stretch(limb: int, way: Vector3, share: float, pole: Vector3) -> void:
	var bones := _figure.bones
	var was: Array[Transform3D] = bones.duplicate()
	var from := was[limb].origin
	var upper := from.distance_to(was[limb + 2].origin)
	var lower := was[limb + 2].origin.distance_to(was[limb + 3].origin)
	_figure._limb(limb, from, from + way * (upper + lower) * share, pole, upper, lower)
	var thick := was[limb + 1].basis.z.length()
	bones[limb + 1].basis *= Basis.from_scale(Vector3(thick, 1, thick))
	var by := bones[limb] * was[limb].orthonormalized().affine_inverse()
	var below := bones[limb + 2] * was[limb + 2].orthonormalized().affine_inverse()
	for bone: int in bones.size():
		if _hangs(_owners[bone], _owners[limb + 2]):
			bones[bone] = below * was[bone]
		elif _owners[bone] == _owners[limb] and bone != limb + 1:
			bones[bone] = by * was[bone]


# The face that stays on him.
func _shout(bro: Bro) -> void:
	bro.mouth = Bro.YELL
	bro.brows = Vector2(0.014, 0.014)
	bro._make_faces()
	for bone: int in bro.bones.size():
		_still[bone] = _stance * bro.bones[bone]


# One bit for each of these bones, in two numbers.
static func _bits(bones: Array[int]) -> Vector2i:
	var bits := Vector2i.ZERO
	for bone: int in bones:
		bits[bone >> 5] |= 1 << (bone & 31)
	return bits


# Whether a part of the body hangs from another one, or is that.
func _hangs(part: int, from: int) -> bool:
	while part > from:
		part = _parents[part]
	return part == from


# Measures one half. Cloth and hair don't count, and neither does what's on the other side of the cut. From the side it's
# also about what it can lie on: those of its long sides that are nearest to its middle.
func _measure(one: Piece, up: Vector3, trunk: Array[int], soft: Array[int]) -> void:
	var near := (Vector3.BACK - up * up.z).normalized()
	one.frame = Basis(up.cross(near), up, near)
	var into := one.frame.transposed()
	var low := Vector3.INF
	var high := -Vector3.INF
	var corners := PackedVector2Array()
	var heart := Vector3.ZERO
	var weight := 0.0
	for bone: int in one.bones:
		var box := _boxes[bone]
		var at := _bone(one, bone)
		if bone in soft or not box.has_volume() or at.basis.x.length() < 0.01:
			continue
		weight += box.get_volume()
		for corner: int in 8:
			var point := at * box.get_endpoint(corner)
			if bone in trunk:
				point -= one.inward * minf(0.0, one.inward.dot(point - one.cut))
			low = low.min(into * point)
			high = high.max(into * point)
			heart += point * box.get_volume() / 8.0
			corners.append(Vector2(point.x, point.y))
	one.home = one.frame * ((low + high) * 0.5)
	one.half = (high - low) * 0.5 * _ppu
	one.core = clampf(minf(one.half.x, minf(one.half.y, one.half.z)), 2.0, 7.0)
	if _lies:
		return
	one.home = heart / weight
	for corner: Vector2 in Geometry2D.convex_hull(corners):
		one.outline.append((corner - Vector2(one.home.x, one.home.y)) * _ppu)
	var sides: Array[Vector2] = []
	var nearest := INF
	for i: int in one.outline.size() - 1:
		var from := one.outline[i]
		var to := one.outline[i + 1]
		var out := (to - from).orthogonal().normalized()
		if out.dot(from) < 0.0:
			out = -out
		# Its middle has to be over it. And nobody lies on his feet, his head or the cut.
		if from.dot(to - from) > 0.0 or to.dot(to - from) < 0.0 or absf(out.dot(Vector2(up.x, up.y))) > 0.7:
			continue
		sides.append(out * out.dot(from))
		nearest = minf(nearest, out.dot(from))
	for side: Vector2 in sides:
		if side.length() < nearest * 1.4:
			one.rests.append(side.normalized())


# Where one of its bones is, in the body as it was when it fell.
func _bone(piece: Piece, bone: int) -> Transform3D:
	return piece.still[bone] if piece.still else _still[bone]


# Moves the halves apart, so many units away from the cut and along it. Legs that stand stay where they are.
func _open(by: Vector2) -> void:
	var step := (_opens * by.x + _slips * by.y) * _ppu
	var top := pieces[0]
	var legs := pieces[1]
	if not legs.lying:
		step *= 0.5
		legs.at = _carry(legs.at, -step, legs.core)
	top.at = _carry(top.at, step, top.core)


# Whether he's only just coming apart, so that the halves still slide.
func parting() -> bool:
	return _holding


# When somebody dies, the picture stands still for a moment and nothing here ticks. The halves slide apart all the same, and whoever
# is under somebody's boots gets flatter.
func slide(dt: float) -> void:
	if _pancake and _pancake.fresh():
		_knead(dt, true)
		_pose()
	elif _holding and _slid < 1.0:
		_slide(dt)
		_pose()


func _slide(dt: float) -> void:
	var was := _opened()
	_slid = minf(1.0, _slid + dt / SLIDES)
	_open(APART * (_opened() - was))


# How far apart they are by now, from 0 to 1: quickly at first, and slower and slower.
func _opened() -> float:
	return 1.0 - pow(1.0 - _slid, 2.0)


# From now on there's blood on them. The upper half goes head over heels, the way of the blow. Legs that stood are the last to
# notice.
func _toss() -> void:
	_holding = false
	_fade(_faded)
	var top := pieces[0]
	var legs := pieces[1]
	legs.toppling = 1.0
	# Everybody stands upright in the picture, on the canyon's back too.
	if legs.lying and legs.frame.y.y * _down > 0.6:
		legs.stands = _dice.randf_range(STANDS.x, STANDS.y)
	if _lies:
		var push := _shove * _dice.randf_range(150, 220)
		top.go = Vector3(push.x + _speed.x * 0.35, 0, push.y + _speed.y * 0.35)
		top.rising = _dice.randf_range(480, 560)
		top.spin = _axis(push) * _dice.randf_range(7, 10)
		if legs.lying:
			# This is enough for them to know which way to go over.
			legs.turn = Basis(_axis(push), 0.05)
		else:
			legs.go = Vector3(_speed.x * 0.35 - push.x * 0.2, 0, _speed.y * 0.35 - push.y * 0.2)
			legs.rising = 120.0
			legs.spin = _axis(-push) * _dice.randf_range(2, 4)
		for one: Piece in pieces:
			one.over = over
			one.high = (over - one.at.y) / Relief.RISE
		return
	var side := signf(_shove.x) if absf(_shove.x) > 0.2 else 1.0 if _dice.randf() < 0.5 else -1.0
	var toward := side * _dice.randf_range(240, 320)
	top.go = Vector3(_speed.x * 0.35 + toward, -_down * _dice.randf_range(430, 520), 0)
	top.spin = Vector3(0, 0, -side * _down * _dice.randf_range(7, 10))
	if legs.lying:
		legs.leans = -side * _down
	else:
		legs.go = Vector3(_speed.x * 0.35 - toward * 0.2, _speed.y * 0.35, 0)
		legs.spin = Vector3(0, 0, side * _down * _dice.randf_range(2, 4))


# They're apart, and he goes on as if nothing had happened. His legs only do if they still stand.
func _rouse() -> void:
	var top := pieces[0]
	var legs := pieces[1]
	_ends = [legs.cut, legs.flush, top.flush]
	_over = top.spin.normalized()
	top.spin = Vector3.ZERO
	top.acts = true
	if _encore.hangs():
		# Straight up, to where he can see what he left behind.
		top.hangs = _encore.length()
		top.go *= Vector3(0.2, 1, 0.2)
	_astray = Vector2(top.go.x, top.go.z if _lies else 0.0).normalized() * BESIDE
	if legs.stands > 0.0:
		legs.acts = true
		legs.stands = _encore.waits()
	for piece: Piece in pieces:
		if piece.acts:
			piece.still = _still.duplicate()


# One tick of that.
func _go_on(dt: float) -> void:
	var top := pieces[0]
	var legs := pieces[1]
	if _crawl and not _waits:
		# Nobody is coming for him any more.
		_crawl = null
		_finish(top)
	elif _waits and top.acts and not _crawl:
		if not top.lying:
			_aim(top)
		elif _waits.crawls or top.stands <= 0.0:
			_creep()
	for piece: Piece in pieces:
		if piece.acts and not piece.lying:
			piece.stands -= dt
		if piece.acts and not (_waits and piece == top) and (piece.gone or piece.lying and piece.stands <= 0.0):
			_finish(piece)
	if _crawl:
		_crawl.step(dt, _catch_up(dt), _waits.drops)
		_encore.step(dt, Vector2(top.go.x, top.go.z if _lies else top.go.y) * dt / Model.UNIT, _surfaces.down, Model.Act.DRAG)
		_encore.dress(top.bones, top.still, true)
		if not laden and bro in SHED:
			top.still[SHED[bro]].basis *= 0.001
		top.turn = _encore.turned(_crawl.lay(_surfaces.down))
		_show_cut(top, TURNED)
		# His arms may reach down past the edge of what he lies on.
		_feel(top, _trunk)
		return
	if not top.acts and not legs.acts:
		return
	_broke = maxf(_broke, minf(clock, LATEST) - SHOWS)
	_encore.step(dt, Vector2(top.go.x, top.go.z if _lies else top.go.y) * dt / Model.UNIT, _surfaces.down)
	var ahead := _encore.ahead()
	var way := Vector2(ahead.x, ahead.dot(Surfaces.SOUTH)).normalized() if _lies else Vector2(signf(ahead.x), 0)
	way *= _encore.pull() * _ppu
	var up := Vector3.UP * _down
	if top.acts:
		_encore.dress(top.bones, top.still, true)
		if not laden and bro in SHED:
			top.still[SHED[bro]].basis *= 0.001
		if _encore.sits():
			# The cut levels on the way there, or he'd lie on his side as soon as he sat on it.
			top.flush = _encore.level(_ends[2], top.still[Physique.HEAD].origin - top.still[Physique.WAIST].origin)
		top.turn = _encore.turn(top.flush, up if _encore.sits() or not _lies else Surfaces.SKY, _over)
		_show_cut(top, lerpf(TURNED, SEATED, _encore.righted()) if _encore.sits() else TURNED)
		top.tread = way * top.size if top.lying and not _encore.marches() else Vector2.ZERO
		_feel(top)
	if legs.acts:
		_encore.dress(legs.bones, legs.still, false)
		# The cut goes where his waist goes, and the cloth on that side of it only follows. It levels as well: what's left of a jacket
		# would stick up behind him like a fin.
		var to := legs.still[Physique.WAIST].orthonormalized() * _still[Physique.WAIST].orthonormalized().affine_inverse()
		for bone: int in legs.bones:
			if bone in _soft:
				legs.still[bone] = to * _still[bone]
		legs.cut = to * _ends[0]
		legs.flush = _encore.level(to.basis * _ends[1], -up)
		_show_cut(legs, TURNED)
		legs.tread = way * legs.size if _encore.marches() else Vector2.ZERO
		if _encore.marches() and not _lies:
			var past := absf(_surfaces.arena.delta(legs.at, top.at).x) < PAST
			legs.depth = lerpf(legs.depth, -ASIDE if past else 0.0, 1.0 - exp(-12.0 * dt))
		_feel(legs)


# Turns the cut of this half that much to whoever watches, whichever way the half itself is turned by now. Cloth ends at the line
# that they see.
func _show_cut(piece: Piece, by: float) -> void:
	var flush := piece.turn * piece.flush
	var near := (Vector3.BACK - flush * flush.z).normalized()
	var turned := clampf(by + asin(clampf(flush.z, -1.0, 1.0)), 0.0, 0.8)
	piece.inward = (flush * cos(turned) - near * sin(turned)) * piece.turn
	piece.hem = Vector3(flush.x, flush.y, 0).normalized() * piece.turn


# What it can touch, now that it has moved, or only these bones of it.
func _feel(piece: Piece, bones := piece.bones) -> void:
	piece.corners.clear()
	for bone: int in bones:
		var box := _boxes[bone]
		var at := piece.still[bone]
		if bone in _soft or not box.has_volume() or at.basis.x.length_squared() < 0.0001:
			continue
		var cuts := bone in _trunk
		for corner: int in 8:
			var point := at * box.get_endpoint(corner)
			if cuts:
				point -= piece.inward * minf(0.0, piece.inward.dot(point - piece.cut))
			piece.corners.append((point - piece.home) * _ppu)


# Is there rock right above his head?
func _under_rock(piece: Piece) -> bool:
	var ground := _surfaces.arena.ground
	if _lies or not ground:
		return false
	var tall := piece.reach(Vector3.UP * _down) + 8.0
	return ground.hits(Rect2(piece.at.x - 9.0, piece.at.y - (tall if _down > 0.0 else 0.0), 18.0, tall))


# As high as it gets, it stays there for a while. Nobody has told it to fall.
func _hang(piece: Piece, dt: float) -> void:
	if not _encore.begun():
		_encore.begin()
	piece.go = Vector3.ZERO
	piece.rising = 0.0
	piece.hangs -= dt


# Somebody who still acts has come down. That's where his upper half begins, unless it did higher up, or in the air.
func _enter(piece: Piece) -> void:
	piece.spin = Vector3.ZERO
	if piece.part == Physique.PELVIS:
		return
	if _encore.hangs():
		if not _waits:
			_finish(piece)
		return
	if _encore.begun():
		return
	_encore.begin()
	# Whoever waits only crawls when he's told to.
	piece.stands = _encore.length() if _encore.sits() or not _waits else 0.0
	piece.toppling = 1.0
	# Whoever has crawled is lying already, and only settles.
	piece.leans = _over.z if _encore.sits() else 0.0


# It has noticed. From now on it's as stiff as whatever else lies about here, and measured as it is by then. It stays where it is.
func _finish(piece: Piece) -> void:
	piece.acts = false
	piece.tread = Vector2.ZERO
	piece.hangs = 0.0
	piece.stands = 0.0
	var down := -Surfaces.SKY if _lies else Vector3.DOWN * _down
	var was := piece.reach(down)
	var home := piece.home
	var to := Transform3D(piece.turn, home - piece.turn * home)
	piece.baked = to * piece.baked
	for bone: int in piece.bones:
		piece.still[bone] = to * piece.still[bone]
	piece.cut = to * piece.cut
	piece.inward = to.basis * piece.inward
	piece.flush = to.basis * piece.flush
	piece.hem = to.basis * piece.hem
	piece.turn = Basis.IDENTITY
	piece.corners.clear()
	piece.outline.clear()
	piece.rests.clear()
	_measure(piece, piece.still[Physique.WAIST].basis.y.normalized(), _trunk, _soft)
	var moved := (piece.home - home) * piece.size * _ppu
	var deeper := piece.reach(down) - was
	if _lies:
		piece.at += Vector2(moved.x, -moved.y)
		piece.high += deeper if piece.lying else moved.dot(Surfaces.SKY)
		piece.over = piece.at.y + Relief.RISE * piece.high
		return
	piece.depth += moved.z
	piece.at = _carry(piece.at, Vector2(moved.x, 0.0 if piece.lying else -moved.y), minf(8.0, piece.core * piece.size))
	if piece.lying:
		piece.at.y -= deeper * _down


# Half of somebody goes over onto the nearest side it can lie on. It only turns in the picture, so the cut stays in sight.
# True once it's down.
func _keel(one: Piece, dt: float) -> bool:
	var down := Vector3.DOWN * _down
	var low := one.turn.transposed() * down
	var angle := INF
	for side: Vector2 in one.rests:
		var way := side.angle_to(Vector2(low.x, low.y))
		if absf(way) < absf(angle) and way * one.leans > -0.1:
			angle = way
	if angle == INF:
		# Nothing to lie on that way.
		one.leans = 0.0
		return one.rests.is_empty()
	if absf(angle) < 0.012:
		return true
	one.toppling += 34.0 * dt
	angle = clampf(angle, -one.toppling * dt, one.toppling * dt)
	# It goes over what it stands on, and not round its middle.
	one.at = _carry(one.at, Vector2(-angle * one.reach(down) * _down, 0), minf(8.0, one.core * one.size))
	one.turn = (Basis(Vector3.BACK, angle) * one.turn).orthonormalized()
	return false


# Legs that stood until now are down as well.
func _flop(legs: Piece) -> void:
	legs.heard = true
	var under := Vector2(legs.at.x, legs.over) if _lies else legs.at + Vector2(0, legs.reach(Vector3.DOWN * _down) * _down)
	thuds.append([under, Vector2.UP if _lies else Vector2(0, -_down), legs.ledge, 320.0])
	slaps.append([legs.at, 320.0, false])


# --- Thrown through the air -----------------------------------------------------------------------


# Punched: the whole body flies end over end, flailing, until it hits something.
func _launch(whole: Piece, left: Model.Remains) -> void:
	_puppet = whole
	_puppet.home = _middle()
	_puppet.at = root - Vector2(0, _puppet.home.y * _ppu)
	_puppet.depth = 0.0
	_puppet.core = 5.0
	_puppet.lag = -left.lift * _ppu
	_lift = 0.0
	_driver = Model.revive(left, true)
	add_child(_driver)
	_puppet.go = Vector3(_shove.x, _shove.y, 0) * 820.0 + Vector3(0, -160.0 * _surfaces.down, 0)
	_puppet.spin = Vector3(0, 0, -15.0 * signf(_shove.x + 0.01))
	_fuse = 0.55
	_drive(1.0 / 60.0)


func _hurtle(dt: float) -> void:
	var piece := _puppet
	piece.go.y += _surfaces.pull * 0.25 * dt
	var spun := Basis(Vector3.BACK, piece.spin.z * dt)
	piece.turn = (spun * piece.turn).orthonormalized()
	for trail: Physique.Trail in _figure.trails:
		trail.swing(spun.transposed())
	piece.lag *= exp(-22.0 * dt)
	var high := piece.at.y
	piece.at = _surfaces.arena.wrap_point(_surfaces.move(piece.at, Vector2(piece.go.x, piece.go.y) * dt, 12.0, 7.0))
	_drive(dt)
	_fuse -= dt
	var out := Vector2.ZERO
	if _surfaces.wall:
		out = Vector2(_surfaces.wall, 0)
	elif _surfaces.landed or _surfaces.bumped:
		out = Vector2(0, -_surfaces.down if _surfaces.landed else _surfaces.down)
	if out:
		var from := Vector2(piece.at.x, high) if out.x else piece.at
		thuds.append([from - out * (12.0 if _surfaces.landed else 7.0), out, _surfaces.ledge, 1000.0])
		slaps.append([piece.at, 1000.0, false])
		# Back off the surface, and on along it.
		_shove = (_shove - out * _shove.dot(out) + out * 0.6).normalized()
	elif _fuse > 0.0:
		return
	piece.go *= 0.12
	_collapse(1.0, 1.15, out)


func _drive(dt: float) -> void:
	_puppet.home = _middle()
	# The way it goes, as seen by a body that is tumbling.
	var way := Vector2(_puppet.go.x, _puppet.go.y).rotated(atan2(_puppet.turn.x.y, _puppet.turn.x.x))
	_driver.stagger(Model.Act.HURT, dt, way * dt / Model.UNIT, 0.5 + 0.9 * sin(clock * 13.0), _surfaces.down)
	_read()


func _read() -> void:
	for bone: int in _puppet.bones:
		_still[bone] = _leant * _driver.limb(bone)


# It has noticed. "off" is the way a surface faces that it hit, or zero.
func _collapse(wild: float, share: float, off := Vector2.ZERO) -> void:
	var piece := _puppet
	_figure.wreck()
	_read()
	bursts.append([piece.at, _shove, share, off, over])
	_puppet = null
	_driver.queue_free()
	_driver = null
	_scatter(_break(piece, _joints()), wild)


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
	for piece: Piece in pieces:
		if piece == _puppet or piece.gone:
			continue
		if _waits and piece.acts and piece == pieces[0]:
			_creep()
		elif _surfaces.buried(piece.at):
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


# Somebody's boots have come down on his head. He stays in one piece, and where they've caught him until they're gone.
func _press(whole: Piece, left: Model.Remains) -> void:
	_pancake = Pancake.new(left, _still, _owners, _boxes, _hand)
	add_child(_pancake)
	whole.crushed = true
	whole.half = SLAB
	whole.core = 3.0
	whole.go = Vector3.ZERO
	var rise := SLAB.y * (Relief.RISE if _lies else _surfaces.down)
	whole.at = root - Vector2(0, rise)
	whole.home = Vector3(0, rise / _ppu, 0)
	if _lies:
		whole.frame = Basis(Vector3.RIGHT, Pancake.LIES)
		whole.over = over
		whole.high = (over - whole.at.y) / Relief.RISE
		whole.depth = 0.15 * whole.high + 0.8 * whole.reach(Vector3.BACK) + 2.0


# What he looks like a moment later.
func _knead(dt: float, waits: bool) -> void:
	_pancake.step(dt, waits, _surfaces.down, _still)
	if not laden:
		shed()


# The ground swallows all of it, whatever it's in the middle of.
func sink() -> void:
	_sinks = true


# --- Getting up again ---------------------------------------------------------------------------


func whose() -> int:
	return _id


# --- Waiting for his partner --------------------------------------------------------------------


# Who it was, for as long as his partner can bring him back. Until then he doesn't go away, and drags himself there: see crawl.gd.
func heed(body: Fighter) -> void:
	_waits = body


func waits() -> Fighter:
	return _waits


# The canyon has fallen over or got up again under somebody who's still waiting. He's back where the rules have him by then, "size" as
# large as everybody is there, and drags himself on. His legs only turn up again once his partner puts him together.
func resettle(size: float) -> void:
	_lies = _surfaces.arena.lies
	_size = size
	_ppu = Model.UNIT * size
	_stay = STAY_THERE if _lies else STAY
	_down = _surfaces.down
	over = _waits.center().y
	root = _surfaces.shown(_waits.center()) if _lies else _waits.pos
	_place = Vector3(root.x, -root.y, 0) / Model.UNIT
	_strewn.clear()
	if not _lies:
		paint(&"cutout", Vector4.ZERO)
	_fade(_faded)
	for piece: Piece in pieces:
		piece.at = root
		piece.over = over
		piece.high = _surfaces.floor_at(_waits.center()) if _lies else 0.0
		piece.depth = 0.0
	var top := pieces[0]
	if style != Style.CUT or not top.acts:
		return
	top.gone = false
	top.small = 0.0
	top.full = 1.12
	top.born = clock
	_creep()


# Where the rules have him: on the ground, or on the map if the canyon lies on its back.
func _lair() -> Vector2:
	return _waits.center() if _lies else _waits.pos


# His upper half comes down right beside his legs, because that's where his partner goes.
func _aim(piece: Piece) -> void:
	var down := -Surfaces.SKY if _lies else Vector3.DOWN * _down
	var pull := absf(_surfaces.pull)
	var gap := _surfaces.arena.delta(Vector2(piece.at.x, piece.over) if _lies else piece.at, _lair())
	var falls := piece.high - _surfaces.floor_at(_lair()) if _lies else gap.y * _down
	falls -= piece.reach(down)
	var rises := piece.rising if _lies else -piece.go.y * _down
	var left := maxf(0.0, piece.hangs)
	if _waits.crawls and piece.hangs > 0.0:
		# He has seen enough.
		piece.hangs = 0.0
	if rises > 0.0:
		left += rises / pull
		falls += rises * rises / (2.0 * pull)
		rises = 0.0
	left += (rises + sqrt(rises * rises + 2.0 * PLUNGE * pull * maxf(0.0, falls))) / (PLUNGE * pull)
	var beside := _astray if _lies else Vector2(clampf(_astray.x, 4.0 - _waits.berth, _waits.berth - 4.0), 0.0) if _waits.berth > 4.0 else Vector2.ZERO
	var go := ((gap + beside) / maxf(left, 0.05)).limit_length(SWERVES)
	piece.go.x = go.x
	if _lies:
		piece.go.z = go.y


# He's done with whatever he was doing and gets on his belly. So are his legs, because the two halves share one pose.
func _creep() -> void:
	var top := pieces[0]
	var legs := pieces[1]
	if legs.acts:
		_finish(legs)
	top.hangs = 0.0
	top.stands = 0.0
	top.leans = 0.0
	top.rising = 0.0
	top.spin = Vector3.ZERO
	top.tread = Vector2.ZERO
	_crawl = Crawl.new(_figure as Bro, _lies, _encore.drawn(top.turn), _waits.crawls)
	_stood = _lair()
	_astray = _surfaces.arena.delta(_stood, Vector2(top.at.x, top.over) if _lies else top.at) * Vector2(1.0, 1.0 if _lies else 0.0)
	_above = INF


# How fast he gets along in the picture. He has come down a bit beside where the rules have him, and catches up once he's on his way,
# but never turns back for it.
func _catch_up(dt: float) -> Vector2:
	var crawls := _waits.crawls
	var place := _lair()
	var jump := _surfaces.arena.delta(_stood, place) - crawls * dt
	_stood = place
	if _lies:
		_astray -= jump if jump.length() > 2.0 else Vector2.ZERO
	else:
		_astray.x -= jump.x if absf(jump.x) > 2.0 else 0.0
		# What moves with him on it takes him along at once, and only a step takes him a moment.
		_above += jump.y * _down if _waits.drops <= 0.0 and absf(jump.y) > 3.0 else 0.0
	var speed := 0.0
	if crawls or _astray.length() > WITHIN:
		speed = CATCHES if _astray.dot(crawls) <= 0.0 else minf(CATCHES, 0.6 * crawls.length())
	var step := _astray.limit_length(speed * dt)
	_astray -= step
	return crawls - step / dt


# Instead of flying or lying about he's where the rules have him, and lies on what's under him there.
func _drag(piece: Piece, dt: float) -> void:
	var arena := _surfaces.arena
	var off := _astray + _crawl.ahead()
	var place := _lair() + off
	var was := Vector2(piece.at.x, piece.over if _lies else piece.at.y)
	var low := piece.reach(-Surfaces.SKY if _lies else Vector3.DOWN * _down)
	var eases := 1.0 - exp(-CLIMBS * dt)
	var bed := _surfaces.floor_at(place) if _lies else 0.0
	var lies := Vector2.ZERO if _lies or _waits.drops > 0.0 else _slopes(off.x)
	if is_inf(_above):
		_comes = 0.0
		_above = piece.high - low - bed if _lies else arena.delta(piece.at, place).y * _down - low
	if _above > lies.x:
		_comes += PLUNGE * absf(_surfaces.pull) * dt
		_above = maxf(lies.x, _above - _comes * dt)
	else:
		_above = lerpf(_above, lies.x, eases)
		_comes = 0.0
	_crawl.climbs = lerpf(_crawl.climbs, lies.y, eases)
	piece.lying = true
	piece.flat = false
	if _lies:
		piece.at.x = place.x
		piece.over = place.y
		piece.high = bed + low + _above
	else:
		piece.at = place - Vector2(0, (low + _above) * _down)
		piece.depth = lerpf(piece.depth, 0.0, eases)
	var went := arena.delta(was, Vector2(piece.at.x, piece.over if _lies else piece.at.y)) / dt
	piece.go = Vector3(went.x, 0.0 if _lies else went.y, went.y if _lies else 0.0)
	if _lies:
		_show(piece, dt)
	_smear(piece, place, went, dt)


# How high the ground is in the middle of him if he lies across what's under both his ends, and how steep that is the way he's headed.
func _slopes(off: float) -> Vector2:
	var ends := Vector2.ZERO
	for i: int in 2:
		var step := Vector2(off + (ENDS if i else -ENDS), -Fighter.STEP * _down)
		var room := _waits.room_below(2.0 * Fighter.STEP, step)
		if room < 2.0 * Fighter.STEP and not _surfaces.arena.ground.hits(_waits.box(step)):
			ends[i] = Fighter.STEP - room
	return Vector2((ends.x + ends.y) * 0.5, atan2((ends.y - ends.x) * signf(cos(_crawl.heading)), 2.0 * ENDS))


# What he leaves on the ground, and what that sounds like when he comes down on it.
func _smear(piece: Piece, place: Vector2, went: Vector2, dt: float) -> void:
	var gash := _spot(piece, piece.cut)
	var on := Vector2(gash.x, gash.y + Relief.RISE * _surfaces.floor_at(place)) if _lies else Vector2(gash.x, place.y)
	if _fell > SMACKS and _waits.drops <= 0.0:
		_surfaces.move(on - Vector2(0, 6.0 * _down), Vector2(0, 12.0 * _down), 2.0, 2.0)
		thuds.append([on, Vector2(0, -_down), _surfaces.ledge, _fell])
		slaps.append([piece.at, _fell, false])
	_fell = _waits.drops
	if _fell > 0.0 or _above > 4.0:
		return
	_bled += went.length() * dt
	if _bled >= SMEARS * (2.5 if _lies else 1.0):
		_bled = 0.0
		smears.append([on, went])


# Instead of a tick: all of him goes back to where it was on him, from 0, where it lies, to 1, slowly at first.
# He'll stand this far from where he was cut. Somebody who's flat stays that way until he's up.
func gather(share: float, dt: float, aside: Vector2) -> void:
	clock += dt
	thuds.clear()
	bursts.clear()
	slaps.clear()
	smears.clear()
	_down_for = 0.0
	if _pancake:
		return
	if _puppet:
		_collapse(0.4, 0.0)
	_aside = _aside.move_toward(aside, SHIFTS * dt) if _strewn else aside
	if not _strewn:
		_began = share if _waits else 0.0
		for piece: Piece in pieces:
			_strewn.append([piece.at, piece.depth, Quaternion(piece.turn.orthonormalized()), piece.size, piece.press, piece.lag, piece.over])
	var arena := _surfaces.arena
	share = (share - _began) / maxf(0.001, 1.0 - _began)
	# For the last moment he's whole again, and only the cut still glows.
	var near := pow(minf(1.0, share / 0.92), 1.6)
	for i: int in pieces.size():
		var piece := pieces[i]
		var was := _strewn[i]
		var whole := piece.baked.affine_inverse()
		var goal := whole * piece.home
		piece.at = arena.wrap_point(was[0] + arena.delta(was[0], root + _aside + Vector2(goal.x, -goal.y) * _ppu) * near)
		piece.depth = lerpf(was[1], goal.z * _ppu, near)
		piece.turn = Basis((was[2] as Quaternion).slerp(Quaternion(whole.basis.orthonormalized()), near))
		piece.size = lerpf(was[3], 1.0, near)
		piece.press = (was[4] as Vector3).lerp(Vector3.ONE, near)
		piece.lag = lerpf(was[5], 0.0, near)
		if _lies:
			# In case he's dropped again.
			piece.over = lerpf(was[6], over + _aside.y, near)
			piece.high = (piece.over - piece.at.y) / Relief.RISE
	_fade(minf(_faded, 1.0 - share))
	if style == Style.CUT:
		# The cut closes, and glows as it did when it was made.
		_slid = 1.0 - near
		paint(&"sear", share)
	_pose()


# Nobody's there for him any more, so he falls apart again.
func _let_go() -> void:
	_strewn.clear()
	_slid = 1.0
	for piece: Piece in pieces:
		if piece.gone:
			# It had only begun to grow back.
			piece.small = piece.size
			piece.born = clock
		elif _waits and piece.acts and piece == pieces[0]:
			_creep()
		else:
			_drop(piece)


# --- Every tick ---------------------------------------------------------------------------------


# False once there's nothing left to see.
func tick(dt: float) -> bool:
	if _strewn:
		_let_go()
	clock += dt
	thuds.clear()
	bursts.clear()
	slaps.clear()
	smears.clear()
	if not _driver and not _encore and not _pancake:
		_figure.clock += dt
	var moving := _puppet != null or _holding
	var stirring := moving or _down_for > _stay
	var fade := 0.0 if _puppet else smoothstep(FADE_FROM, FADE_TO, clock - _broke)
	if fade != _faded:
		_fade(fade)
	if _down != _surfaces.down:
		for piece: Piece in pieces:
			if piece.acts and not (_waits and piece == pieces[0]):
				_finish(piece)
		_down = _surfaces.down
		for piece: Piece in pieces:
			if piece.lying:
				_drop(piece)
	if style == Style.CUT:
		paint(&"sear", maxf(0.0, 1.0 - clock / COOLS))
	if _holding:
		if clock > dt:
			_slide(dt)
		if _slid >= 1.0 and not ways:
			_toss()
			_rouse()
	elif _encore:
		_go_on(dt)
		stirring = stirring or _crawl != null
	elif _pancake and _pancake.stirs():
		_knead(dt, false)
		stirring = true
	for piece: Piece in pieces:
		piece.size = lerpf(piece.small, piece.full * lerpf(1.0, 0.8, fade), 1.0 - pow(1.0 - clampf((clock - piece.born) / 0.16, 0.0, 1.0), 2.0))
		stirring = stirring or clock - piece.born < 0.2
		if piece == _puppet or piece.gone or _holding or _pancake and _pancake.held():
			continue
		var from := piece.at
		var deep := piece.depth
		if _crawl and piece == pieces[0]:
			_drag(piece, dt)
		elif _lies:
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
		_hurtle(dt)
	if _waits:
		_down_for = 0.0
	elif _sinks:
		_down_for = maxf(_stay, _down_for) + dt * 2.0
	else:
		_down_for = 0.0 if moving and clock - _broke < 3.0 else _down_for + dt
	if clock < 0.2 and not _vivid:
		paint(&"wash", Vector4(1.0, 0.9, 0.86, clampf(1.0 - clock / 0.07, 0.0, 1.0)))
	if stirring:
		_pose()
	else:
		_glance()
	return _down_for < _stay + SINK


func _fly(piece: Piece, dt: float) -> void:
	var down := _surfaces.down
	if piece.hangs > 0.0 and (piece.go.y * down >= 0.0 or _under_rock(piece)):
		_hang(piece, dt)
		return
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
	var high := piece.at.y
	piece.at = _surfaces.move(piece.at, Vector2(piece.go.x, piece.go.y) * dt, piece.reach(Vector3.DOWN * _surfaces.down), core)
	if _surfaces.wall:
		if absf(piece.go.x) > 160.0:
			# It ran into the wall before it came down this far, and the wall may not go down this far.
			thuds.append([Vector2(piece.at.x - _surfaces.wall * core, high), Vector2(_surfaces.wall, 0), null, absf(piece.go.x)])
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
	thuds.append([piece.at + Vector2(0, piece.reach(Vector3.DOWN * _surfaces.down) * down), Vector2(0, -down), _surfaces.ledge, hard])
	if not piece.heard and not piece.trail:
		piece.heard = true
		slaps.append([piece.at, hard, piece.part == Physique.SKULL])
	piece.go.x *= 0.66 if piece.ball < 0.5 else 0.8
	# The ground catches the lower edge, so it rolls the way it's going.
	piece.spin = piece.spin * 0.35 + Vector3(0, 0, -piece.go.x * down / piece.girth()) * 0.6
	var bounce := RESTITUTION * (1.15 if piece.ball > 0.5 else 1.0)
	if speed * bounce < QUIET or piece.float_down > 0.0 or piece.crushed or piece.acts:
		piece.go.y = 0.0
		piece.lying = true
		piece.flat = false
		piece.toppling = 1.5
		if piece.acts:
			_enter(piece)
	else:
		piece.go.y = -down * (speed * bounce - ride)


func _lie(piece: Piece, dt: float) -> void:
	var down := _surfaces.down
	if piece.ledge:
		# Its platform may have moved, or shattered.
		if not piece.ledge.panel.solid or piece.at.x < piece.ledge.left or piece.at.x > piece.ledge.right:
			_drop(piece)
			return
	elif piece.flat or piece.ink and piece.heard and piece.stands <= 0.0:
		var ground := _surfaces.arena.ground
		var under := piece.at + Vector2(0, (piece.reach(Vector3.DOWN * _surfaces.down) + 3.0) * down)
		var side := Vector2(piece.core * piece.size + 2.0, 0)
		if not ground.at(under) and not (piece.ink and _wedged(piece, under, side)):
			# Its middle hangs over an edge, so it slips off, or the rock was shot away.
			piece.go.x = 70.0 if ground.at(under - side) else -70.0
			piece.slips += 1
			_drop(piece)
			return
	piece.depth *= exp(-1.5 * dt)
	if not piece.flat:
		var rolling := piece.ball > 0.5 and absf(piece.go.x) > 26.0
		piece.go.x = move_toward(piece.go.x, piece.tread.x, (170.0 if rolling else 3000.0 if piece.tread else 900.0) * dt)
		if rolling:
			piece.turn = (Basis(Vector3.BACK, -piece.go.x * down / piece.girth() * dt) * piece.turn).orthonormalized()
		else:
			# Until it's done shrinking, it has to be kept down on what it lies on.
			piece.flat = _topple(piece, dt) and absf(piece.go.x) < 1.0 and _faded >= 1.0
	var core := minf(8.0, piece.core * piece.size)
	if piece.ledge:
		var goal := Vector2(piece.at.x + piece.go.x * dt + piece.ledge.slide, (piece.ledge.face - piece.reach(Vector3.DOWN * _surfaces.down)) * down)
		var step := _surfaces.arena.delta(piece.at, goal)
		var made := _surfaces.along(piece.at, step, core)
		if made.x != step.x:
			piece.go.x *= 0.0 if piece.acts else -0.4
		piece.at += made
	elif not piece.flat:
		var deep := SINKS if piece.acts else 4.0
		var to := _surfaces.move(piece.at, Vector2(piece.go.x * dt, deep * down), piece.reach(Vector3.DOWN * _surfaces.down), core)
		if _surfaces.wall:
			piece.go.x *= 0.0 if piece.acts else -0.4
		if _surfaces.landed:
			piece.at = to
			piece.ledge = _surfaces.ledge
		else:
			piece.at += (to - piece.at).limit_length(4.0)
			_drop(piece)


# Whether half of somebody can stay with its middle over an edge. A low step is nothing to fall off, and it could climb back
# up a higher one as it turns over, and slip off again for ever.
func _wedged(half: Piece, under: Vector2, side: Vector2) -> bool:
	var ground := _surfaces.arena.ground
	return ground.at(under + Vector2(0, Surfaces.CELL * _down)) or half.slips >= SLIPS and (ground.at(under - side) or ground.at(under + side))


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
	if piece.acts:
		# Who hasn't noticed that he's in two doesn't notice a cliff either. He goes on with it all the way down.
		return
	piece.stands = 0.0
	piece.leans = 0.0
	piece.spin = Vector3.ZERO if piece.crushed else Vector3(0, 0, -signf(piece.go.x + 0.01) * 4.0)


# Falls over onto the nearest broad side, slowly and then all at once. True once it's down.
func _topple(piece: Piece, dt: float) -> bool:
	if piece.stands > 0.0:
		piece.stands -= dt
		return false
	var down := _keel(piece, dt) if piece.outline else _tip(piece, dt)
	if down and piece.ink and not piece.heard:
		_flop(piece)
	return down


func _tip(piece: Piece, dt: float) -> bool:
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
	var reach := piece.reach(-Surfaces.SKY)
	if piece.flat:
		# It sinks into any hole that's cut under it.
		piece.high = move_toward(piece.high, ground + reach, 300.0 * dt)
		_show(piece, dt)
		return
	var run := Vector2(piece.go.x, piece.go.z)
	var rolls := piece.ball > 0.5
	if piece.hangs > 0.0 and piece.rising <= 0.0:
		_hang(piece, dt)
		_show(piece, dt)
		return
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
		run = run.move_toward(piece.tread, (3000.0 if piece.tread else 900.0) * dt)
		piece.flat = _topple(piece, dt) and run.length() < 1.0 and _faded >= 1.0
		reach = piece.reach(-Surfaces.SKY)
	var next := here + run * dt
	var bed := _surfaces.floor_at(next)
	var low := piece.high - reach
	if bed > ground + 5.0 and bed > low + 8.0:
		if run.length() > 160.0:
			thuds.append([here, -run.normalized(), null, run.length()])
		run *= 0.0 if piece.acts and piece.lying else -0.42
		piece.spin *= 0.7
		next = here
		bed = ground
	piece.at.x = next.x
	piece.over = next.y
	if piece.lying:
		if bed < low - (SINKS if piece.acts else 10.0):
			# Over the edge of a cliff.
			piece.lying = false
			piece.flat = false
			piece.spin = Vector3.ZERO if piece.acts else _axis(run) * 4.0
		else:
			piece.high = bed + reach
	elif piece.rising <= 0.0 and low <= bed:
		var speed := 1000.0 if piece.crushed else -piece.rising
		piece.high = bed + reach
		thuds.append([next, Vector2.UP, null, speed])
		if not piece.heard and not piece.trail:
			piece.heard = true
			slaps.append([piece.at, speed, piece.part == Physique.SKULL])
		run *= 0.8 if rolls else 0.66
		piece.spin = piece.spin * 0.35 + _axis(run) * run.length() / piece.girth() * 0.6
		piece.rising = speed * RESTITUTION * (1.15 if rolls else 1.0)
		if piece.rising < QUIET or piece.float_down > 0.0 or piece.crushed or piece.acts:
			piece.rising = 0.0
			piece.lying = true
			piece.toppling = 1.5
			if piece.acts:
				_enter(piece)
	piece.go = Vector3(run.x, 0, run.y)
	_show(piece, dt)


# The canyon falls over or gets up, and takes nothing along that lies about: it's gone before that shows.
func vanish(dt: float) -> void:
	clock += dt
	thuds.clear()
	bursts.clear()
	slaps.clear()
	smears.clear()
	for piece: Piece in pieces:
		piece.size = lerpf(piece.small, piece.full, clampf((clock - piece.born) / 0.16, 0.0, 1.0))
	_pose()


# --- Where things are ---------------------------------------------------------------------------


# A point of the body as it stood, now that its piece has moved, in pixels with depth.
func _spot(piece: Piece, point: Vector3) -> Vector3:
	var arm := piece.press * (piece.turn * (point - piece.home)) * piece.size * _ppu
	return Vector3(piece.at.x + arm.x, piece.at.y + piece.lag - arm.y, piece.depth + arm.z)


# The piece a raw end is on.
func _bearer(spout: Spout) -> Piece:
	return spout.piece if spout.piece else _of[spout.bone]


func mouth(spout: Spout) -> Vector3:
	var piece := _bearer(spout)
	return _spot(piece, _bone(piece, spout.bone) * spout.at)


func facing(spout: Spout) -> Vector3:
	var piece := _bearer(spout)
	return (piece.turn * (_bone(piece, spout.bone).basis * spout.out)).normalized()


func drift(spout: Spout) -> Vector3:
	return _bearer(spout).go


# The line of the map it bleeds over.
func line(spout: Spout) -> float:
	return _bearer(spout).over


# Whether it's on legs that haven't noticed yet.
func pumping(spout: Spout) -> bool:
	var piece := _bearer(spout)
	return piece.stands > 0.0 and piece.part == Physique.PELVIS


# A body that's flying off a fist, or null.
func missile() -> Piece:
	return _puppet if style == Style.PUNCH else null


# Where its head is while that flies, or Vector2.INF.
func skull() -> Vector2:
	for piece: Piece in pieces:
		if piece.gone or piece.lying:
			continue
		if piece.part == Physique.SKULL:
			return piece.at
		if piece.ink and piece.part == Physique.RIBS:
			var at := _spot(piece, _bone(piece, Physique.HEAD) * _boxes[Physique.HEAD].get_center())
			return Vector2(at.x, at.y)
	return Vector2.INF


# Where his head is, on him or not.
func crown() -> Vector2:
	var piece := _of[Physique.HEAD]
	var at := _spot(piece, _bone(piece, Physique.HEAD) * _boxes[Physique.HEAD].get_center())
	return Vector2(at.x, at.y)


# His things fly about now, so they aren't on his face any more.
func shed() -> void:
	laden = false
	if bro in SHED:
		_still[SHED[bro]].basis *= 0.001


# Where the body came apart, or its chest if it didn't.
func gash() -> Vector2:
	if style == Style.CUT:
		var middle := (mouth(spouts[0]) + mouth(spouts[1])) * 0.5
		return Vector2(middle.x, middle.y)
	if style == Style.PANCAKE:
		return root - Vector2(0, 6.0 * _surfaces.down)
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
		var lower := piece.lag + (sunk * piece.reach(Vector3.DOWN * _surfaces.down) * _surfaces.down if piece.lying else 0.0)
		var now := Vector3(here.x - root.x, root.y - here.y - lower, piece.depth) / _ppu
		var turn := piece.turn.scaled(piece.press * maxf(0.001, piece.size * (1.0 - sunk)))
		var rows := piece.rows if piece.rows else _rows
		if piece.trail:
			# It hangs in the world, whichever way the body was turned when it fell. A mirrored body
			# needs mirrored cloth, or it would show its back.
			_figure.hang_trail(piece.trail)
			var knot := _back * Transform3D(turn, now)
			for bone: int in piece.bones:
				var link := _figure.bones[bone]
				link.basis.x *= _hand
				_ride(bone, knot * link, rows)
			continue
		var lay := _back * Transform3D(turn, now - turn * piece.home)
		if piece.ink:
			_pose_half(piece, lay, now + turn * (piece.cut - piece.home))
			continue
		for bone: int in piece.bones:
			_ride(bone, lay * _still[bone], rows)
	if style != Style.CUT:
		_material.set_shader_parameter(&"bones", _rows)
	_repeat(middle)


# One half has bones of its own, and the shader ends it at the plane that goes through that point. The cut turns to us as it opens.
func _pose_half(one: Piece, lay: Transform3D, at: Vector3) -> void:
	for bone: int in one.bones:
		_ride(bone, lay * _bone(one, bone), one.rows)
	one.ink.set_shader_parameter(&"slit", _plane(one.turn * one.flush.lerp(one.inward, _opened()).normalized(), at))
	one.ink.set_shader_parameter(&"hem", _plane(one.turn * one.hem, at))
	one.ink.set_shader_parameter(&"core", _back * at)
	one.ink.set_shader_parameter(&"bones", one.rows)


# The plane through a point, as the shader wants it: in the body's own space, and which way is into what stays.
func _plane(way: Vector3, at: Vector3) -> Vector4:
	var into := _stance.basis.transposed() * way
	return Vector4(into.x, into.y, into.z, way.dot(_stance.origin - at))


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


func _ride(bone: int, to: Transform3D, rows := _rows) -> void:
	var x := to.basis.x
	var y := to.basis.y
	var z := to.basis.z
	var o := to.origin
	var row := bone * 3
	rows[row] = Vector4(x.x, y.x, z.x, o.x)
	rows[row + 1] = Vector4(x.y, y.y, z.y, o.y)
	rows[row + 2] = Vector4(x.z, y.z, z.z, o.z)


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
