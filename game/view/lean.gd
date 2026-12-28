## In the second before the canyon turns, the whole picture leans the way it's about to go, slowly at first and then faster and
## faster: it opens like a door, it tips over to one side, or its top goes back. So everybody feels what's coming without looking
## away from the fight. In the turn it straightens up again, while the canyon goes on from there.
##
## Everybody and everything on the rock leans with it. Whatever is drawn flat over that asks here where it has to be.
extends RefCounted

const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")

const World = Rules.World
const UNIT := 32.0
const SCREEN := Vector2(1280, 720)
# How far it leans at most, in degrees.
const MOST := {World.SWING: 9.0, World.ROLL: 6.0, World.FLIP: 6.0, World.TILT: 12.0}
# The more of this, the later it leans. Then after which share of the turn it's straight again, and how long it takes for that if
# nothing comes of the turn, because the round is over.
const LATE := 1.8
const RIGHTS := 0.4
const EASES := 0.25

## How far the picture is turned about the middle of the screen.
static var turn := Basis.IDENTITY
## Where that takes each place on the screen, as (x, y, 1). The last number is how much further away it is.
static var _warp := Basis.IDENTITY
# Which turn it leans for, and how much of that it does, from 0 to 1.
static var _kind := World.NORMAL
static var _way := 1
static var _share := 0.0


## Once a tick, before the camera moves. "still" is for players who want the scenery still.
static func tick(series: Series, dt: float, still: bool) -> void:
	var share := 0.0
	if series and not still:
		var arena := series.arena
		var goes := arena.turn
		if goes:
			_kind = goes.kind
			_way = goes.way
			share = 1.0 - smoothstep(0.0, RIGHTS, goes.progress)
		elif series.phase in [Series.Phase.READY, Series.Phase.PLAY]:
			var comes := Rules.turns(series.coming)
			var left := series.coming_in if comes else arena.world_left
			if (comes or Rules.turns(arena.world)) and left <= Series.HEADS_UP:
				_kind = series.coming if comes else arena.world
				_way = arena.way
				share = pow(1.0 - left / Series.HEADS_UP, LATE)
		if not goes:
			share = maxf(share, _share - dt / EASES)
	_share = share
	turn = _turned()
	if turn == Basis.IDENTITY:
		_warp = turn


static func _turned() -> Basis:
	if _share <= 0.0:
		return Basis.IDENTITY
	var angle := deg_to_rad(MOST[_kind]) * _share
	match _kind:
		World.SWING:
			return Basis(Vector3.UP, angle * _way)
		World.ROLL, World.FLIP:
			return Basis(Vector3.BACK, -angle * _way)
	return Basis(Vector3.RIGHT, -angle)


## Works out where that takes everything flat, for an eye this far to the side, up and in front of the middle of the picture. This
## many pixels are one unit there.
static func look(eye: Vector3, pixels: float) -> void:
	if turn == Basis.IDENTITY:
		return
	var into := Basis(Vector3(1.0 / pixels, 0, 0), Vector3(0, -1.0 / pixels, 0), Vector3(-SCREEN.x * 0.5 / pixels, SCREEN.y * 0.5 / pixels, 1))
	var through := Basis(_through(turn.x, eye), _through(turn.y, eye), Vector3(0, 0, eye.z))
	var out := Basis(Vector3(pixels, 0, 0), Vector3(0, -pixels, 0), Vector3(SCREEN.x * 0.5, SCREEN.y * 0.5, 1))
	_warp = out * through * into


# Where a step goes that ends up here, seen from there.
static func _through(step: Vector3, eye: Vector3) -> Vector3:
	return Vector3(step.x * eye.z - eye.x * step.z, step.y * eye.z - eye.y * step.z, -step.z)


## Where a place on the screen is while the picture leans.
static func spot(at: Vector2) -> Vector2:
	return _taken(_warp, at)


## Which place on a level picture shows here while it leans.
static func under(at: Vector2) -> Vector2:
	return _taken(_warp.inverse(), at)


static func _taken(warp: Basis, at: Vector2) -> Vector2:
	if turn == Basis.IDENTITY or not at.is_finite():
		return at
	var seen := warp * Vector3(at.x, at.y, 1.0)
	return Vector2(seen.x, seen.y) / seen.z


## The same for a picture as big as the screen: which part of it, from 0 to 1, shows in each part of the screen.
static func undone() -> Basis:
	var size := Basis.from_scale(Vector3(SCREEN.x, SCREEN.y, 1))
	return (size.inverse() * _warp * size).inverse()
