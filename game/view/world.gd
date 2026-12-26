extends Node3D
## The rock people fight on and everything fixed to it, from both sides. Only the side in play
## shows until a turn brings the other one round. In a Swing they are neighbouring faces of one big
## block, which spins a quarter of the way about its middle. In a Roll they lie flat across each
## other and tip over together.

const Arena = preload("res://game/arena.gd")
const Block = preload("res://game/view/block.gd")
const Whirl = preload("res://game/view/whirl.gd")
const Boulders = preload("res://game/view/boulders.gd")
const Look = preload("res://game/view/look.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Props = preload("res://game/view/props.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Terrain = preload("res://game/view/terrain.gd")

const UNIT := 32.0
# How far past its stop the block swings, and the share of the turn it takes to settle back.
const PAST := 0.022
const SETTLE := 0.14
# How much of its speed a Swing loses on the way, while both sides are in view.
const LINGER := 0.6
# How far everything behind the fight trails when it goes past at its fastest, for every unit that it's away.
const TRAIL := 0.45
# By this share of the turn it stands still, near enough, and can sink.
const DONE := 0.78
# How much of the way over it takes to fold a side's ledges and props away, or to bring them out.
const FOLD := 0.3

## How much of the hush behind the fighters to show, and whether it lies right behind them, over the block,
## instead of over the canyon.
var hush := 1.0
var close := false
## How far over the canyon lies, for whatever goes with it: 0 while it's level and a quarter turn
## either way on its side. It stays 0 for players who want the scenery still.
var tilt := 0.0
## In a Swing the view behind the fight whips past: how far it has got, for every unit that something
## is away, and how far things trail behind.
var whip := Vector2.ZERO
var _arena: Arena
var _turn: Arena.Turn
var _near := Terrain.new()
var _far := Terrain.new()
var _block := Block.new()
var _whirl := Whirl.new()
# Which way the block turns next, or did last.
var _way := 1
# Whatever has come loose from the side in play.
var _boulders := Boulders.new()
var _props := Props.new()


func _init() -> void:
	for thing: Node3D in [_near, _far, _block, _whirl, _boulders, _props]:
		add_child(thing)


## Show a map, or nothing at all.
func show_map(arena: Arena) -> void:
	_arena = arena
	_rest()
	_far.show_side(null)
	if arena:
		_near.show_side(arena, arena.ground, arena.platforms)
	else:
		_near.show_side(null)
	_near.visible = arena != null
	_block.show_map(arena)
	_boulders.clear()


func dress(night: bool) -> void:
	_props.dress(night)
	_whirl.dress(night)



## The colour of the rock's layers at this point.
func color_at(point: Vector2) -> Color:
	return _near.color_at(point)


## What everything here is painted with that takes light.
func paints() -> Array[ShaderMaterial]:
	var all := _boulders.paints()
	all.append_array([_near.paint, _far.paint, Look.paint()])
	return all


## The rock that belongs to this ground, or null if neither side has it. One of them may be hidden.
func side(ground: Arena.Ground) -> Terrain:
	for one: Terrain in [_near, _far]:
		if one.holds(ground):
			return one
	return null


## Once a tick, after the camera has moved. "seen" is the part of the map on screen, in pixels.
func tick(flat: Overlay, dt: float, seen: Rect2, eye: Vector3) -> void:
	whip = Vector2.ZERO
	_props.begin(flat, dt, eye)
	if _arena:
		_follow()
		# Only one lap of the map turns, the one in the middle of the view.
		var left := seen.get_center().x - _arena.width * 0.5
		if _arena.turn:
			seen.position.x = left
			seen.size.x = _arena.width
			_swing(flat.still, seen, eye)
		elif _turn or not _near.visible:
			_rest()
		_near.tick(seen)
		_boulders.tick(_arena, _near, seen, flat.still)
		# The far side only ever turns up the right way round, so an upside-down spell leaves it be.
		if _arena.far and _far.holds(_arena.far.ground) and _arena.down > 0.0:
			if _far.tick(seen, Terrain.BUSY if _turn else 1):
				_block.make_next()
		_raise(flat, dt, left / UNIT)
		var tips := _tips() and not flat.still
		if _near.visible:
			_props.furnish(_arena, _near.transform, _near.ends, _square() if tips else Vector2.ZERO, _grown(true) if tips else 1.0)
		if _far.visible:
			_props.furnish(_arena.far, _far.transform, _far.ends, _square() if tips else Vector2.ZERO, _grown(false) if tips else 1.0)
	tilt = _tilt_now() if _arena and not flat.still else 0.0
	_props.finish()


# The arena swaps its sides as a turn starts, and its far side turns up while people fight.
func _follow() -> void:
	if not _near.holds(_arena.ground):
		var side := _near
		_near = _far
		_far = side
		if not _near.holds(_arena.ground):
			_near.show_side(_arena, _arena.ground, _arena.platforms)
	var next := _arena.far
	if next and _arena.down > 0.0 and not _far.holds(next.ground):
		_far.show_side(_arena, next.ground, next.platforms, _near)


func _rest() -> void:
	_turn = null
	hush = 1.0
	close = false
	_near.rest()
	_far.rest()
	_near.visible = true
	_far.visible = false
	_whirl.visible = false


# Whether the canyon is tipping over right now.
func _tips() -> bool:
	return _turn != null and _turn.kind == Rules.World.ROLL


func _tilt_now() -> float:
	var over := float(_arena.ground.tipped)
	if _tips():
		over = lerpf(_turn.from.ground.tipped, _turn.to.ground.tipped, _ease(_turn.progress))
	return -PI * 0.5 * over


# The block comes up behind the fight just before a Swing, goes round with it and sinks again.
func _raise(flat: Overlay, dt: float, left: float) -> void:
	var series := flat.series
	var swing := Rules.World.SWING
	var due := series.coming_in if series.coming == swing else _arena.world_left if _arena.world == swing else 0.0
	var soon := series.phase == Series.Phase.PLAY and due > 0.0 and due <= Block.RISE
	if _turn:
		_way = _turn.way
	elif soon:
		_way = _arena.way
	_block.tick(dt, not flat.still and not _tips() and (_turn.progress < DONE if _turn else soon))
	if _block.up > 0.0:
		_block.stand(0, _far, left, _way)
		_block.stand(1, _near, left, _way)


func _swing(still: bool, seen: Rect2, eye: Vector3) -> void:
	_turn = _arena.turn
	if still:
		_wipe(seen.position.x, seen.end.x)
	elif _tips():
		_tip()
	else:
		_pose(seen.position.x, seen.end.x, eye)


# The canyon goes round in one piece, like a wheel. Its middle is the same rock on both sides, only
# tidied up, so it changes hands halfway over, where it goes too fast to see.
func _tip() -> void:
	var pivot := _arena.nearest(_turn.pivot)
	var left := pivot.x - _arena.width * 0.5
	var share := _ease(_turn.progress)
	var axis := Transform3D(Basis.IDENTITY, Vector3(pivot.x, -pivot.y, 0) / UNIT)
	for side: Terrain in [_far, _near]:
		var fresh := side == _near
		var angle := _turn.way * PI * 0.5 * (float(fresh) - share)
		side.visible = true
		side.transform = axis * Transform3D(Basis(Vector3.BACK, angle), Vector3.ZERO) * axis.affine_inverse()
		side.cut_loose(left, left + _arena.width, _square(), fresh == (share < 0.5), _grown(fresh))
	hush = 1.0


# The middle of the canyon, from left to right, where both sides have ledges and props of their own.
func _square() -> Vector2:
	var middle := _arena.nearest(_turn.pivot).x
	return Vector2(middle - _arena.height * 0.5, middle + _arena.height * 0.5)


# How much of their size those are by now: the old side's fold away before the new one's come out.
func _grown(fresh: bool) -> float:
	return smoothstep(0.5, 0.5 + (FOLD if fresh else -FOLD), _ease(_turn.progress))


# The block is as deep as the map is wide. It slides back as it spins, so its nearest corner stays
# where the fight is.
func _pose(left: float, right: float, eye: Vector3) -> void:
	var half := (right - left) * 0.5 / UNIT
	var axis := (left + right) * 0.5 / UNIT
	var share := _ease(_turn.progress, LINGER)
	var swung := _turn.way * PI * 0.5 * share
	var slide := half * (absf(cos(swung)) + absf(sin(swung)) - 1.0)
	# The old side goes off as the new one comes on.
	var sides: Array[Terrain] = [_far, _near]
	for i: int in 2:
		var angle := swung - _turn.way * PI * 0.5 * i
		# How far in front of this face the eye is: 1 at rest, 0 when it only sees the edge.
		var open := (cos(angle) * (eye.z + half + slide) + sin(angle) * (eye.x - axis) - half) / eye.z
		sides[i].visible = open > 0.0
		# Near its edge a face is flat, or its walls would stick out past the corner.
		var thick := maxf(0.02, smoothstep(0.0, 0.7, open))
		sides[i].transform = Transform3D(Basis(Vector3.UP, angle), Vector3(axis, 0, -half - slide)) \
				* Transform3D(Basis.from_scale(Vector3(1, 1, thick)), Vector3(-axis, 0, half))
	var light := smoothstep(0.06, 0.28, _turn.progress) * smoothstep(0.8, 0.55, _turn.progress)
	for i: int in 2:
		sides[i].light_up(light)
		var other := sides[1 - i]
		sides[i].cut(left, right, _turn.way * (2 * i - 1), -Terrain.FRONT * other.basis.z.length() if other.visible else 0.0)
	# The hush fades from the canyon and comes back on the block.
	close = _turn.progress > 0.12 and _turn.progress < 0.88
	hush = smoothstep(0.12, 0.3, _turn.progress) * smoothstep(0.88, 0.7, _turn.progress) if close \
			else 1.0 - smoothstep(0.0, 0.12, _turn.progress) * smoothstep(1.0, 0.88, _turn.progress)
	# Halfway round, the view behind is at its fastest. There it starts over from the other side, too fast
	# for anyone to see, so that it ends up where it was.
	var past := 2.0 * minf(_turn.progress, 1.0 - _turn.progress)
	whip = Vector2(past * past * (-1.0 if _turn.progress < 0.5 else 1.0), past * TRAIL) * _turn.way
	var middle := Vector3(axis, -(Arena.TOP + _arena.height * 0.5) / UNIT, -half - slide)
	_whirl.show_turn(_turn, swung, middle, half, whip.x, eye, _arena.map_seed)


# If the player wants the scenery still, the new side is wiped over the old one instead.
func _wipe(left: float, right: float) -> void:
	var share := smoothstep(0.0, 1.0, _turn.progress)
	var line := lerpf(left, right, share if _turn.way > 0 else 1.0 - share)
	var coming := Vector2(left, line)
	var going := Vector2(line, right)
	if _turn.way < 0:
		coming = Vector2(line, right)
		going = Vector2(left, line)
	for side: Terrain in [_near, _far]:
		side.transform = Transform3D.IDENTITY
		side.visible = true
		side.light_up(0.0)
	_whirl.visible = false
	_near.cut(coming.x, coming.y)
	_far.cut(going.x, going.y)
	hush = 1.0


# How much of the way round it has got, with so much of its speed lost halfway.
static func _ease(progress: float, slow := 0.0) -> float:
	var first := 1.0 - SETTLE
	if progress >= first:
		return 1.0 + PAST * smoothstep(1.0, first, progress)
	var share := progress / first
	var halves := (smoothstep(0.0, 0.5, share) + smoothstep(0.5, 1.0, share)) * 0.5
	return (1.0 + PAST) * lerpf(smoothstep(0.0, 1.0, share), halves, slow)
