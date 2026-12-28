extends RefCounted

# What loose blood and body parts land on: every platform where it stands this tick, and the rock.
# In the simulation's pixels, y down, whichever way gravity points.

const Arena := preload("res://game/arena.gd")
const Relief := preload("res://game/relief.gd")
# Where the canyon lies on its back it's seen from above, at an angle. This is straight up there, and that down the map.
const SKY := Vector3(0, 0.6, 0.8)
const SOUTH := Vector3(0, -0.8, 0.6)
const PULL := 1260.0
# Blood comes down faster than what it came out of, so that the air clears.
const POUR := 1900.0
# How deep inside a platform something may be and still count as landing on top of it.
const SLACK := 9.0
const CELL := 8.0


class Ledge:
	var index: int
	var panel: Arena.Platform
	# Its walking side and how far that moved this tick, both measured along gravity.
	var face := 0.0
	var shift := 0.0
	# How far it slid sideways this tick.
	var slide := 0.0
	var left := 0.0
	var right := 0.0


# Where something came down: on which platform, or on rock if that is null, and which way it faces.
class Landing:
	var after := 0.0
	var at := Vector2.ZERO
	var facing := Vector2.UP
	var ledge: Ledge
	# On the ground of the lying canyon. "at" is a place on the map then.
	var flat := false


# A drop on its way down.
class Flight:
	var from: Vector2
	var go: Vector2
	var born: float
	var wide: float
	# Over the lying canyon: the line of the map it starts from, and how fast it goes down the map.
	var over := 0.0
	var south := 0.0
	# What makes it look unlike the others, and whether it leaves a mark where it comes down.
	var dice := 0.5
	var marks := true
	# Which instance draws it, and which bead of a rope it is, or -1 on its own.
	var slot: int
	var bead := -1
	# How far ahead it has been followed, in seconds since it was born, and how far ahead of now to
	# look each time. They differ, or all the blood of one wound would be looked at in the same tick.
	var seen := 0.0
	var ahead := 0.09
	# Whether it has been in the open yet. Blood can start inside rock.
	var clear := false
	# The first platform on its way, and where it really lands, once either is known.
	var shelf: Landing
	var landing: Landing


var arena: Arena
# The platforms of the side of the map that's in play.
var ledges: Array[Ledge] = []
var down := 1.0
# Gravity in pixels a second squared, along y, for whatever is loose and for blood.
var pull := PULL
var pour := POUR
# What the last move() met: the side a wall faces, whether it landed, and on which platform.
var wall := 0.0
var landed := false
var bumped := false
var ledge: Ledge
# Every side of the map there has been: its platforms, and the ledges made of them.
var _sides: Array[Array] = []


func _init(world: Arena) -> void:
	arena = world
	update()


# The middle of the picture. The world wraps, so everything is drawn where it's nearest to this.
func middle() -> Vector2:
	return Vector2((arena.view.affine_inverse() * (Arena.SCREEN * 0.5)).x, (Arena.TOP + arena.bottom) * 0.5 + arena.slid)


func update() -> void:
	var fresh := _change_sides()
	var turned := fresh or down != arena.down
	down = arena.down
	pull = PULL * arena.gravity * down
	pour = POUR * arena.gravity * down * (Relief.RISE if arena.lies else 1.0)
	for one: Ledge in ledges:
		var face := one.panel.surface(down) * down
		one.shift = 0.0 if turned else face - one.face
		one.face = face
		one.slide = 0.0 if fresh else one.panel.left() - one.left
		one.left = one.panel.left()
		one.right = one.panel.right()


# True if these aren't the platforms it had: a turn of the map swaps them for its other side's.
func _change_sides() -> bool:
	if _sides and is_same(_sides[-1][0], arena.platforms):
		return false
	for i: int in _sides.size():
		if is_same(_sides[i][0], arena.platforms):
			_sides.append(_sides.pop_at(i))
			ledges = _sides[-1][1]
			return true
	ledges = []
	for panel: Arena.Platform in arena.platforms:
		var one := Ledge.new()
		one.index = ledges.size()
		one.panel = panel
		ledges.append(one)
	_sides.append([arena.platforms, ledges])
	return true


# Whether a spot is inside rock.
func buried(at: Vector2) -> bool:
	return arena.ground != null and arena.ground.at(at) != 0


# How much of a core is out of the rock. A piece that grows or turns gets into the wall it leans on,
# and only what's still clear can find that wall. The very middle of a piece always is.
func clear(at: Vector2, half: float) -> float:
	while half > 0.5 and arena.ground and arena.ground.hits(Rect2(at.x - half, at.y - half, half * 2.0, half * 2.0)):
		half *= 0.6
	return half


# How much of a step a core can make before it meets rock, sideways first.
func along(from: Vector2, step: Vector2, half: float) -> Vector2:
	if not arena.ground or step == Vector2.ZERO:
		return step
	half = clear(from, half)
	var core := Rect2(from.x - half, from.y - half, half * 2.0, half * 2.0)
	step.x = arena.ground.reach_x(core, step.x)
	core.position.x += step.x
	step.y = arena.ground.reach_y(core, step.y)
	return step


# Moves a piece until something stops it. "reach" is how far it sticks out along gravity from its
# middle, and "half" the size of its core, which has to clear walls. Platforms are open from below.
func move(from: Vector2, step: Vector2, reach: float, half: float) -> Vector2:
	wall = 0.0
	landed = false
	bumped = false
	ledge = null
	var to := from + step
	var ground := arena.ground
	if ground:
		half = clear(from, half)
		var core := Rect2(from.x - half, from.y - half, half * 2.0, half * 2.0)
		var across := ground.reach_x(core, step.x)
		if across != step.x:
			wall = -signf(step.x)
		to.x = from.x + across
		core.position.x += across
		# The core is smaller than the piece, so look as far below it as the piece reaches.
		var spare := (reach - half) * down if step.y * down >= 0.0 else 0.0
		var free := ground.reach_y(core, step.y + spare)
		if free != step.y + spare:
			landed = spare != 0.0 or step.y * down > 0.0
			bumped = not landed
			to.y = from.y + free - spare
			if (to.y - from.y) * down < 0.0 and landed:
				# Lifted by what it stands on, but never through what's above it.
				to.y = from.y + ground.reach_y(core, to.y - from.y)
	var travel := (to.y - from.y) * down
	var low := from.y * down + reach
	var share := 1.0
	var fall := 0.0
	for one: Ledge in ledges:
		var closing := travel - one.shift
		if closing <= 0.0 or not one.panel.solid:
			continue
		var gap := one.face - one.shift - low
		if gap < -SLACK:
			gap += arena.height
		if gap > closing * share:
			continue
		var when := maxf(0.0, gap) / closing
		var x := wrapf(lerpf(from.x, to.x, when), 0.0, arena.width)
		if x < one.left or x > one.right:
			continue
		share = when
		ledge = one
		fall = gap + one.shift
	if ledge:
		landed = true
		# Up to the platform, but no further than the rock above it allows.
		to.y = from.y + along(Vector2(to.x, from.y), Vector2(0, fall * down), half).y
	return to


# Follows a drop up to a moment in its flight, in seconds since it was born, to see where it lands.
# A little further each time costs no more than all at once, and never piles up in one tick.
func follow(flight: Flight, until: float) -> void:
	if until <= flight.seen:
		# It hasn't left yet.
		return
	if arena.lies:
		_skim(flight, until)
		flight.seen = until
		return
	if flight.seen == 0.0:
		flight.shelf = _shelf(flight.from, flight.go)
	var stop := minf(until, flight.shelf.after) if flight.shelf else until
	if arena.ground and flight.seen < stop:
		_march(flight, stop)
	flight.seen = until
	if not flight.landing and flight.shelf and until >= flight.shelf.after:
		flight.landing = flight.shelf


# The first platform a drop comes down on, or null.
func _shelf(from: Vector2, go: Vector2) -> Landing:
	var found: Landing = null
	var hard := absf(pour)
	var sink := go.y * down
	var high := from.y * down
	var soonest := INF
	for one: Ledge in ledges:
		if not one.panel.solid:
			continue
		var gap := one.face - high
		if gap < 0.0 and (sink >= 0.0 or sink * sink + 2.0 * hard * gap < 0.0):
			gap += arena.height
		var when := (sqrt(sink * sink + 2.0 * hard * gap) - sink) / hard
		if when >= soonest:
			continue
		var x := wrapf(from.x + go.x * when, 0.0, arena.width)
		if x < one.left or x > one.right:
			continue
		soonest = when
		if not found:
			found = Landing.new()
		found.ledge = one
		found.at = Vector2(x, one.face * down)
	if found:
		found.after = soonest
		found.facing = Vector2(0, -down)
	return found


func _march(flight: Flight, stop: float) -> void:
	var ground := arena.ground
	var cells := ground.cells
	var columns := ground.columns
	var rows := ground.rows
	var base := flight.from - ground.origin
	var go := flight.go
	var when := flight.seen
	var was := base + go * when + Vector2(0, 0.5 * pour * when * when)
	while when < stop:
		when = minf(stop, when + 7.0 / maxf(90.0, absf(go.x) + absf(go.y + pour * when)))
		var now := base + go * when + Vector2(0, 0.5 * pour * when * when)
		var column := floori(now.x / CELL)
		var row := floori(now.y / CELL)
		if cells[posmod(row, rows) * columns + posmod(column, columns)] == 0:
			flight.clear = true
			was = now
			continue
		var hit := Landing.new()
		hit.after = when
		if not flight.clear:
			# Still inside the rock it started in. A moment more and it's lost.
			if when < 0.08:
				continue
			hit.facing = Vector2.ZERO
			flight.landing = hit
			return
		var old_column := floori(was.x / CELL)
		var old_row := floori(was.y / CELL)
		if old_column != column and (old_row == row or cells[posmod(old_row, rows) * columns + posmod(column, columns)] != 0):
			hit.facing = Vector2(old_column - column, 0).sign()
			hit.at = Vector2((column + (1 if old_column > column else 0)) * CELL, now.y)
		else:
			hit.facing = Vector2(0, old_row - row).sign()
			hit.at = Vector2(now.x, (row + (1 if old_row > row else 0)) * CELL)
		hit.at = arena.wrap_point(hit.at + ground.origin)
		flight.landing = hit
		return


# Whether a spot is still on the surface of the rock: rock behind it, and air in front.
func backed(at: Vector2, facing: Vector2) -> bool:
	return arena.ground != null and arena.ground.at(at - facing * 3.0) != 0 and arena.ground.at(at + facing * 2.0) == 0


# The spot on the surface of the rock nearest to where the middle of a piece hit it, or INF if there's
# none. It may only have caught the rock by a corner, or be deep in it if it's long and landed on end.
func flush(at: Vector2, facing: Vector2) -> Vector2:
	for aside: float in [0.0, 4.0, -4.0, 8.0, -8.0, 12.0, -12.0, 16.0, -16.0]:
		for off: float in [0.0, 2.0, -2.0, 4.0, -4.0, 6.0, -6.0, 8.0, 10.0, 12.0, 14.0]:
			var spot := at + facing * off + facing.orthogonal() * aside
			if backed(spot, facing):
				var edge := (((spot - arena.ground.origin) / CELL).round() * CELL + arena.ground.origin)
				return Vector2(edge.x, spot.y) if facing.x else Vector2(spot.x, edge.y)
	return Vector2.INF


# --- The lying canyon ---------------------------------------------------------------------------


# How high the ground is at a place on its map.
func floor_at(at: Vector2) -> float:
	return arena.relief.under(arena.wrap_point(at))


# How steep it is there. The floor of a pit is level.
func slope_at(at: Vector2) -> Vector2:
	at = arena.wrap_point(at)
	return Vector2.ZERO if arena.relief.pit_at(at) else arena.relief.slope(at)


# Where the ground at that place shows: what's high up shows further up.
func shown(at: Vector2) -> Vector2:
	return at - Vector2(0, Relief.RISE * floor_at(at)) if arena.lies else at


# Follows a drop over the map. How high it is follows from where it shows and which line of the map it's over.
func _skim(flight: Flight, until: float) -> void:
	var when := flight.seen
	while when < until:
		var was := when
		when = minf(when + 0.024, until)
		if _aloft(flight, when):
			flight.clear = true
			continue
		if not flight.clear and when < 0.08:
			continue
		# Somewhere in this step it came down.
		for i: int in 2:
			var between := (was + when) * 0.5
			if _aloft(flight, between):
				was = between
			else:
				when = between
		var landing := Landing.new()
		landing.after = when
		landing.flat = true
		landing.facing = Vector2.UP if flight.clear else Vector2.ZERO
		var before := _under(flight, was)
		var at := _under(flight, when)
		# What hits a cliff ends up at the foot of it.
		landing.at = arena.wrap_point(before if floor_at(at) - floor_at(before) > 14.0 else at)
		flight.landing = landing
		return


# The place on the map a drop is over.
static func _under(flight: Flight, when: float) -> Vector2:
	return Vector2(flight.from.x + flight.go.x * when, flight.over + flight.south * when)


func _aloft(flight: Flight, when: float) -> bool:
	var at := _under(flight, when)
	return at.y - flight.from.y - (flight.go.y + 0.5 * pour * when) * when > Relief.RISE * floor_at(at)
