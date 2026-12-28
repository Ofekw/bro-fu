extends RefCounted
## The camera that follows the fight round the edges of the map. While the canyon stands it only slides from side to side, because
## the map's full height always shows. On its back people run past the top and the bottom all the time, so there it goes up
## and down as well, but only with whoever is at the controls. It never zooms during a fight. It only goes closer for a
## moment to look at the cut that decides it.

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Relief = preload("res://game/relief.gd")

# In screen pixels: how near the sides of the picture somebody gets before the camera sets off, how much room it then
# makes beside everybody, and how far off the middle of the picture the fight can still be when it comes to rest.
const EDGE := 60.0
const MARGIN := 180.0
const REST := 320.0
# The same for the top and the bottom of the picture, which are nearer to each other.
const EDGE_DOWN := 100.0
const MARGIN_DOWN := 100.0
const REST_DOWN := 170.0
# It's there once it's this near, in screen pixels.
const THERE := 4.0
# How near the edge somebody at the controls gets before the camera stays with them whatever the others do, in screen
# pixels. Whoever is the only one there never gets nearer than this many map pixels, because then the camera goes as fast
# as they do. So they never leave the picture at one edge to turn up at the other. Coming down on a head takes them up to
# 39 pixels further at once, after the camera has moved that tick, so it has to be more than that.
const DEAR := 90.0
const BRINK := 40.0
# With more of them than this, staying with everybody would keep the picture running to and fro. So it doesn't try, and
# goes neither up nor down.
const FEW := 2
# In seconds: how far ahead it looks, how long it takes to believe that someone has turned round, and
# how long it takes to get going and to stop.
const LEAD := 0.30
const NOTICE := 0.25
const EASE := 0.24
# How much of the way it goes in a second, and its top speed in screen pixels a second.
const HURRY := 4.0
const TOP_SPEED := 660.0
# Someone a pixel too close to the side is as bad as this many pixels of sliding.
const SQUEEZE := 3.0
# How long before the canyon gets up the camera starts to go back to where it stood.
const RETURN := 1.0
# How far from the top of the picture everybody walks while up and down have changed places, in screen pixels, and how long
# it takes the camera to get up there. The scores lie over what's above that.
const CEILING := 84.0
const CLIMB := 0.8
# How much room there has to be around everybody once it has gone closer, in map pixels, and how far off the middle of the picture
# whoever has been cut can be then to make room for whoever did it, as a share of the way to the edge.
const AROUND := 70.0
const BESIDE := 0.6
# On the canyon's back everybody stands up from where they are, so their middle shows this much further up.
const UPRIGHT := 35.0

var _zoom: float
var _across: Track
var _down: Track
# Tells who's at the controls. Without it, everybody counts the same.
var _controls: Controls
## How much of the way closer it has gone, from 0 to 1. See close_in.
var near := 0.0
# What it goes closer to, how far that was from the middle of the picture when it set off, and how many times closer it gets.
var _subject := Vector2.ZERO
var _off := Vector2.ZERO
var _closer := 1.0


# One way over the map, from side to side or from top to bottom. The map repeats, so it's a ring.
class Track:
	var axis: int
	# Where the middle of the map is, how long the map is, and how much of it shows either side of the camera.
	var home: float
	var span: float
	var reach: float
	var zoom: float
	var rest: float
	var margin: float
	var edge: float
	# These count on as it goes round and round, so nothing behind the fight ever jumps.
	var focus: float
	var goal: float
	var speed := 0.0
	var gliding := false
	# How far in front of each fighter it's looking.
	var ahead: Array[float] = []
	# The middle of the map it's heading for, while the canyon is about to turn.
	var pivot := INF
	# How much too near the edge the only one at the controls may still be. Where they already were when the camera turned
	# to them, it doesn't jump there.
	var slack := INF

	func _init(way: int, middle: float, length: float, shown: float, scale: float) -> void:
		axis = way
		home = middle
		span = length
		reach = shown
		zoom = scale
		focus = home
		goal = home

	func look(i: int, going: float, dt: float) -> void:
		var lead := clampf(going, -Fighter.SPEED, Fighter.SPEED) * LEAD
		ahead[i] = lerpf(ahead[i], lead, 1.0 - exp(-dt / NOTICE))

	# Open as close to the middle of the map as shows everyone.
	func open(spots: Array[Vector2], dear: Array[Vector2]) -> void:
		var layout := lay_out(spots, margin)
		goal += signf(layout.x) * overshoot(layout, rest)
		_stay_with(dear)
		focus = goal

	# The picture rests until somebody gets near its edge. Then it glides all the way, so it needn't set off again soon.
	# "Dear" are the ones among them who are at the controls. "Only" is where the one is that it mustn't lose, if there's
	# just one.
	func follow(dt: float, spots: Array[Vector2], dear: Array[Vector2], only := INF) -> void:
		pivot = INF
		var layout := lay_out(spots, margin)
		var left := overshoot(layout, rest)
		gliding = left * zoom > THERE and (gliding or _crowded(spots))
		if gliding:
			goal += signf(layout.x) * minf(left * HURRY, TOP_SPEED / zoom) * dt
		_stay_with(dear, only)

		# A spring that never overshoots takes the corners off.
		var stiff := 2.0 / EASE
		var x := stiff * dt
		var fade := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
		var before := focus
		var off := focus - goal
		var push := (speed + stiff * off) * dt
		speed = (speed - stiff * push) * fade
		focus = goal + (off + push) * fade
		if only == INF:
			slack = INF
			return
		var away := wrapf(only - focus, -span * 0.5, span * 0.5)
		var past := maxf(0.0, absf(away) - (reach - BRINK))
		slack = minf(slack, past)
		if past > slack:
			focus += signf(away) * (past - slack)
			speed = clampf((focus - before) / dt, -Fighter.DASH_SPEED, Fighter.DASH_SPEED)

	# Glide to a middle of the map and come to rest on it just in time. The map repeats, so there's one either side. It takes
	# the one where those at the controls are, or they'd leave the picture at one edge and turn up at the other. If it would
	# have to race there, it takes the nearest. With "half" the edge between two of them will do as well.
	func centre(dt: float, left: float, dear: Array[Vector2] = [], half := false) -> void:
		slack = INF
		if pivot == INF:
			pivot = _middle_at(focus + _away(dear), half)
			if absf(pivot - focus) * 1.5 > TOP_SPEED / zoom * left:
				pivot = _middle_at(focus, half)
		if left <= dt:
			focus = pivot
			speed = 0.0
		else:
			var push := (6.0 * (pivot - focus) / left - 4.0 * speed) / left
			focus += (speed + push * dt * 0.5) * dt
			speed += push * dt
		goal = focus

	# The middle of whichever repeat of the map this is on, or with "half" the edge of it if that's nearer.
	func _middle_at(place: float, half := false) -> float:
		return snappedf(place - home, span * 0.5 if half else span) + home

	# How far from the camera they show, on average.
	func _away(spots: Array[Vector2]) -> float:
		var sum := 0.0
		var count := 0
		for spot: Vector2 in spots:
			if spot != Vector2.INF:
				sum += wrapf(spot[axis] - focus, -span * 0.5, span * 0.5)
				count += 1
		return sum / maxi(count, 1)

	# Be in the middle of the map and stay there. Its repeats look the same, so that never shows.
	func settle() -> void:
		focus = home
		goal = home
		speed = 0.0
		ahead.fill(0.0)
		pivot = INF
		slack = INF

	# Go back by a whole map as soon as it's that far away. That doesn't show either.
	func unwind() -> void:
		var laps := int((focus - home) / span) * span
		focus -= laps
		goal -= laps
		pivot -= laps

	# The ring can be laid out flat by cutting it wherever nobody is. This picks the cut that takes the
	# least sliding to show everyone and leaves the most empty map at the sides. Gives how far away the
	# middle of that is, and how far off the middle still shows everyone comfortably.
	func lay_out(spots: Array[Vector2], keep: float) -> Vector2:
		var line: Array[float] = []
		for i: int in spots.size():
			if spots[i] != Vector2.INF:
				line.append(fposmod(spots[i][axis] + ahead[i], span))
		line.sort()
		var best := INF
		var chosen := Vector2.ZERO
		for i: int in line.size():
			var gap := line[i] - line[i - 1] if i else line[0] - line[-1] + span
			var spread := (span - gap) * 0.5
			var layout := Vector2(wrapf(line[i] + spread - goal, -span * 0.5, span * 0.5), reach - spread - keep / zoom)
			var squeezed := maxf(0.0, spread + edge / zoom - reach)
			var cost := overshoot(layout, INF) + squeezed * SQUEEZE - gap
			if cost < best:
				best = cost
				chosen = layout
		return chosen

	# How much too far away a layout is, if being off its middle by this many screen pixels is fine.
	func overshoot(layout: Vector2, slip: float) -> float:
		return maxf(0.0, absf(layout.x) - clampf(layout.y, 0.0, slip / zoom))

	# Whether somebody is near an edge of the picture, or soon will be.
	func _crowded(spots: Array[Vector2]) -> bool:
		for i: int in spots.size():
			if spots[i] != Vector2.INF and absf(wrapf(spots[i][axis] + ahead[i] - goal, -span * 0.5, span * 0.5)) > reach - edge / zoom:
				return true
		return false

	# The map repeats, so the only one of them can be nearer to where it's heading the other way round. It never gets there,
	# because it would have to leave them behind on the way. So what counts is the side of the picture they're on.
	func _stay_with(dear: Array[Vector2], only := INF) -> void:
		var layout := lay_out(dear, DEAR)
		if only != INF:
			var shown := focus + wrapf(only - focus, -span * 0.5, span * 0.5)
			layout.x = shown + wrapf(goal + layout.x - shown, -span * 0.5, span * 0.5) - goal
		goal += signf(layout.x) * overshoot(layout, INF)


func _init(arena: Arena, fighters: Array[Fighter], controls: Controls = null) -> void:
	_controls = controls
	_zoom = Arena.SCREEN.y / arena.height
	_across = Track.new(Vector2.AXIS_X, arena.width * 0.5, arena.width, minf(Arena.SCREEN.x / _zoom, arena.width) * 0.5, _zoom)
	_across.rest = REST
	_across.margin = MARGIN
	_across.edge = EDGE
	_down = Track.new(Vector2.AXIS_Y, Arena.TOP + arena.height * 0.5, arena.height, arena.height * 0.5, _zoom)
	_down.rest = REST_DOWN
	_down.margin = MARGIN_DOWN
	_down.edge = EDGE_DOWN
	for track: Track in [_across, _down]:
		track.ahead.resize(fighters.size())
		track.ahead.fill(0.0)
	var spots := _spots(arena, fighters)
	var dear := _dear(fighters, spots)
	_across.open(spots, dear)
	if _lies(arena):
		_down.open(dear, dear)
	_show(arena)


## The rock tips over about the middle of the map, so the camera has to be there by then. "Tips_in" is
## how long that leaves it. If it turns by "half", the edge of the map will do as well. The ring at the end of a sword fight is in
## the middle, too. Once a round is over a canyon that was about to get up stays down, so "gets_up" is false.
func advance(dt: float, arena: Arena, fighters: Array[Fighter], tips_in := INF, gets_up := true, half := false) -> void:
	for i: int in fighters.size():
		var body := fighters[i]
		var going := body.velocity if body.hp > 0 else Vector2.ZERO
		_across.look(i, going.x, dt)
		_down.look(i, going.y, dt)
	var spots := _spots(arena, fighters)
	var dear := _dear(fighters, spots)
	var only := _only(fighters, dear)
	if tips_in < INF:
		_across.centre(dt, tips_in, dear, half)
	else:
		_across.follow(dt, spots, dear, only.x)
	if not _lies(arena):
		_down.settle()
		if arena.down < 0.0:
			_down.focus -= CEILING / _zoom * smoothstep(0.0, CLIMB, arena.flipped)
	elif arena.world_left <= RETURN and gets_up:
		# The canyon starts to get up before the camera moves that tick, so it has to be there on the one before.
		_down.centre(dt, arena.world_left - dt * 0.5, dear)
	else:
		_down.follow(dt, dear, dear, only.y)
	_down.unwind()
	_show(arena)


## From now on "near" takes it closer to whoever has just been cut. Whoever did it is in the picture as well, unless they threw their
## sword from too far away.
func close_in(arena: Arena, felled: Array[Fighter], fellers: Array[Fighter], times: float) -> void:
	_closer = times
	var half := Arena.SCREEN * 0.5 / (_zoom * times)
	var area := Rect2(_shows(arena, felled[-1]), Vector2.ZERO)
	for body: Fighter in felled:
		var all := area.expand(area.position + arena.delta(area.position, _shows(arena, body)))
		if all.size.x * 0.5 + AROUND <= half.x and all.size.y * 0.5 + AROUND <= half.y:
			area = all
	_subject = area.get_center()
	for body: Fighter in fellers:
		var way := arena.delta(_subject, _shows(arena, body))
		var aside := _subject + way.sign() * (way.abs() + Vector2.ONE * AROUND - half).max(Vector2.ZERO)
		var off := (aside - area.get_center()).abs() / half
		if body.hp > 0 and maxf(off.x, off.y) <= BESIDE:
			_subject = aside
	_off = _subject - Vector2(_across.focus, _down.focus)
	_off.x = wrapf(_off.x, -_across.span * 0.5, _across.span * 0.5)
	if _lies(arena):
		_off.y = wrapf(_off.y, -_down.span * 0.5, _down.span * 0.5)


# Where the middle of somebody shows on the map.
func _shows(arena: Arena, body: Fighter) -> Vector2:
	return body.center() - Vector2(0, UPRIGHT + Relief.RISE * body.height if _lies(arena) else 0.0)


# It falls and gets up about the lower edge of the map, so all of that has to happen right at the bottom of the picture.
func _lies(arena: Arena) -> bool:
	return arena.lies and not arena.turn


# Where everybody in the fight shows on the map, and INF for whoever isn't in it.
func _spots(arena: Arena, fighters: Array[Fighter]) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for body: Fighter in fighters:
		if body.hp <= 0:
			spots.append(Vector2.INF)
			continue
		var spot := body.center()
		if _lies(arena):
			# Whoever stands higher shows further up. Hops don't count, or the whole picture would hop along.
			spot.y -= Relief.RISE * arena.relief.at(spot)
		spots.append(spot)
	return spots


# The same, with only those who are at the controls, or nobody if they're too many to stay with.
func _dear(fighters: Array[Fighter], spots: Array[Vector2]) -> Array[Vector2]:
	var dear: Array[Vector2] = []
	for i: int in fighters.size():
		dear.append(spots[i] if _controls and _controls.seats[fighters[i].id].source != Controls.CPU else Vector2.INF)
	if dear.size() - dear.count(Vector2.INF) > FEW:
		dear.fill(Vector2.INF)
	return dear


# Where the only one of them shows this very moment, and INF if it isn't just one.
func _only(fighters: Array[Fighter], dear: Array[Vector2]) -> Vector2:
	if dear.count(Vector2.INF) != dear.size() - 1:
		return Vector2.INF
	for i: int in dear.size():
		if dear[i] != Vector2.INF and fighters[i].hp > 0:
			# A hop takes them nearer to the top.
			return fighters[i].center() - Vector2(0, Relief.RISE * fighters[i].height)
		if dear[i] != Vector2.INF:
			return dear[i]
	return Vector2.INF


func _show(arena: Arena) -> void:
	var middle := Vector2(_across.focus, _down.focus)
	var zoom := _zoom
	arena.slid = _down.focus - _down.home
	if near > 0.0:
		zoom *= pow(_closer, near)
		# It stays with the copy it set off for, and that glides to the middle of the picture.
		var off := _subject - middle - _off
		off = _off + Vector2(wrapf(off.x, -_across.span * 0.5, _across.span * 0.5), wrapf(off.y, -_down.span * 0.5, _down.span * 0.5))
		middle += off * (1.0 - (1.0 - near) * _zoom / zoom)
		if _lies(arena):
			arena.slid = middle.y - _down.home
		else:
			# Nothing shows above or below the map while it stands.
			var room := arena.height * 0.5 * (1.0 - _zoom / zoom)
			middle.y = clampf(middle.y, _down.focus - room, _down.focus + room)
	arena.view = Transform2D(0, Vector2.ONE * zoom, 0, Arena.SCREEN * 0.5 - middle * zoom)
