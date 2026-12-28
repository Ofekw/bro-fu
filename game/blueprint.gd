## What a turn of the rock is about to bring: the side that's on its way, where everyone will be on it if they stay as they are,
## and how far they fall from there. landing.gd shows people where that is.
extends RefCounted

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")


# How long it is until the rock turns, there or back, or INF if it isn't going to.
static func _left(series: Series) -> float:
	if Rules.turns(series.coming):
		return series.coming_in
	return series.arena.world_left if Rules.turns(series.arena.world) else INF


## The side of the rock that's on its way, from the warning until the turn is over, or null.
static func coming(series: Series) -> Arena.Slice:
	if series.phase != Series.Phase.PLAY:
		return null
	var turn := series.arena.turn
	# On its back it's still the same side.
	if Rules.World.TILT in [series.coming, series.arena.world] or (turn and turn.kind == Rules.World.TILT):
		return null
	if turn:
		return turn.to
	var left := _left(series)
	return series.arena.far if left > 0 and left <= Series.HEADS_UP else null


## The middle of a fighter once the rock has turned to this side, if they stay as they are. INF is in the middle of
## it, where it makes way for them.
static func middle(side: Arena.Slice, series: Series, index: int) -> Vector2:
	var turn := series.arena.turn
	if turn:
		return turn.hung[index] + turn.aside[index]
	var body := series.fighters[index]
	var box := body.box(series.arena.inward(body.center()))
	return box.get_center() + Arena.clearing(side.ground, box)


## How far they fall from there, and INF if nothing ever stops them.
static func drop(side: Arena.Slice, arena: Arena, from: Vector2) -> float:
	var half := Vector2(Fighter.HALF_WIDTH, Fighter.HALF_HEIGHT)
	var fall := side.ground.reach_y(Rect2(from - half, half * 2), arena.height)
	for panel: Arena.Platform in side.platforms:
		if panel.solid and absf(arena.delta(from, panel.pos).x) < panel.width * 0.5 + half.x:
			fall = minf(fall, fposmod(panel.pos.y - from.y - half.y, arena.height))
	return fall if fall < arena.height else INF
