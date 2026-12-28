## How to put something flat before or behind the fight, or on it, without moving it on the screen. Sizes are in pixels with y down,
## like everything in the game.
extends RefCounted

const UNIT := 32.0
## How much of their depth shapes keep. Without most of it they'd come apart at the edges of the screen.
const DEPTH := 0.1
## Just clear of the rock.
const BEHIND := 0.3


## Brings a layer this much nearer to the eye.
static func ahead(by: float, eye: Vector3) -> Transform3D:
	var share := 1.0 - by / eye.z
	return Transform3D(Basis.from_scale(Vector3(share, share, share * DEPTH)), eye * (1.0 - share))


static func facing(way: Vector2) -> Basis:
	return Basis(Vector3.BACK, -way.angle())


## A shape this many times its size, at a point of the map.
static func at(turn: Basis, size: float, point: Vector2, lift := 0.0) -> Transform3D:
	return Transform3D(turn.scaled(Vector3.ONE * size / UNIT), Vector3(point.x, -point.y, lift) / UNIT)
