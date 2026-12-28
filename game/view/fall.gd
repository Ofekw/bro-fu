extends Node3D
## The canyon falls onto its back, and gets up again. The rock goes over about the lower edge of the map
## while the eye climbs over that edge, so everybody stays where they are on the screen. The camera never
## moves for it: whatever it sees turns instead, the rock in here and in world.gd, and everything behind
## it in stage.gd.

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Look = preload("res://game/view/look.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Relief = preload("res://game/relief.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Slam = preload("res://game/view/slam.gd")
const Slopes = preload("res://game/slopes.gd")
const Sword = preload("res://game/sword.gd")
const Upland = preload("res://game/view/upland.gd")

const UNIT := 32.0
const QUARTER := PI * 0.5
# When the eye sets off, as a share of the fall, how far it has come when the rock lands, and how long it stops there with it.
const CLIMB := 0.3
const HALFWAY := deg_to_rad(16.0)
const STOP := 0.1
# How far the rock jumps back up as it lands and then once more, and how long each takes.
const HOPS := [Vector2(0.09, 0.1), Vector2(0.025, 0.055)]
# For getting up: by when the eye is down again, and from when the rock goes up.
const SUNK := 0.6
const HEAVE := 0.45
# How long it takes then until all of the low ground has dropped away under it.
const CRUMBLES := 0.16
# How far the lying ground sinks in at first, so that its high ground is where the front of the rock was.
const SINK := Relief.HIGH / UNIT + 0.36
# From how far up, in degrees, the eye sees that the ground goes on behind the map, and how many more maps of it there are
# for every degree after that, as it falls and as it gets up. The line where it ends goes up the screen at an even pace
# that way. It goes slower after a fall, with the wave of dust standing on it.
const BEYOND := Vector2(12.7, 22.5)
const PACE := Vector2(0.0067, 0.037)
# How fast the jolt of it landing goes up the map through the low ground, in pixels a second.
const JOLT := 2400.0
# How much nearer to the eye high ground is than low ground, as a share of its height.
const NEARER := 0.15
# How far the canyon shakes by the time it goes, in pixels.
const TREMBLE := 1.6
# How much higher the slam throws everybody than the rules have it, in pixels, from whoever shows furthest up the screen to
# the last one. They get about half of it, a moment later.
const SOARS: Array[float] = [150.0, 105.0, 60.0, 15.0]
# How far their feet stay below the top edge of the screen, so that somebody with his arms up is all there. Then how far
# apart up and down it keeps two of them who aren't far enough apart side by side, in pixels on the map.
const HEADROOM := 84.0
const CLEARS := 66.0
# How far it is from one splash to the next for somebody who runs through the river.
const STEP := 34.0
# How wide the ring is round the place where somebody is about to land, and round the feet of whoever they land on, and half as
# wide as its line, all in pixels. The first has a paler colour as well. Then how wide the one in a pit is while it's lit, and
# how many seconds it takes one to come or go.
const AIM := Vector2(21.0, 1.0)
const PREY := Vector2(28.0, 1.8)
const PALER := 0.25
const LIT := 26.0
const BLINK := 0.08
# Where they come down can change all at once, such as when a hop gets over high ground. How far a ring goes at most in a tick
# without sliding, in pixels, and how many seconds it takes for most of the way when it does.
const SKIPS := 12.0
const SLIDES := 0.04
# Whoever is this much faster upwards than a tick ago has jumped off anew, in pixels a second.
const LEAPS := 60.0

## Whether the canyon is falling or getting up right now, and whether the lying ground has taken the
## place of the rock.
var goes := false
var lies := false
## How far the rock has gone over, and how far the eye has climbed. Both are a quarter turn once it lies.
var over := 0.0
var climb := 0.0
## How much of their size things on the rock still have, and how much of the hush behind the fighters shows.
var grown := 1.0
var hush := 1.0
## How much of the second before it goes is over, and how far it has shaken from its place by now.
var soon := 0.0
var tremble := Vector3.ZERO
## Whether it landed or locked upright just now.
var slams := false


## The ring where somebody is about to land.
class Aim:
	var at := Vector2.ZERO
	var pit: Relief.Pit
	## Where that is in the picture, and how far from there it still shows, because it slides.
	var spot := Vector2.ZERO
	var slip := Vector2.ZERO
	## How much of it shows, how much of the way down is behind them, and whether it's on somebody's head, all from 0 to 1. And
	## whether it's lit.
	var shows := 0.0
	var full := 0.0
	var prey := 0.0
	var lit := false
	## How many seconds they've been in the air since they jumped off, and how fast they went up a tick ago.
	var aloft := 0.0
	var rising := 0.0


var _arena: Arena
var _upland := Upland.new()
var _slam := Slam.new()
var _was := 1.0
var _down := false
# Where everybody in the river splashed last.
var _steps: Dictionary[int, Vector2] = {}
# By the number of the player.
var _aims: Dictionary[int, Aim] = {}
# How far a pixel of height shows up the map and towards the eye.
var _rise := 0.0
# How much of that extra height everybody gets, by the number of the player.
static var _soars: Dictionary[int, float] = {}
var _nearer := 1.0


func _init() -> void:
	_upland.visible = false
	add_child(_upland)
	add_child(_slam)


func show_map(arena: Arena) -> void:
	_arena = arena
	_stand()
	_slam.clear()
	_upland.visible = false
	_upland.show_map(arena)


func dress() -> void:
	_upland.dress()


## Once a tick, after the camera has moved.
func tick(flat: Overlay, dt: float) -> void:
	var series := flat.series
	var turn := _arena.turn
	var down := _arena.world == Rules.World.TILT
	var due := series.coming_in if series.coming == Rules.World.TILT else 0.0
	_upland.sag(dt)
	_upland.work(maxi(1, int(due * 60.0) - 6) if due > 0.0 else 0)
	_stand()
	goes = turn != null and turn.kind == Rules.World.TILT
	if down and not goes:
		due = _arena.world_left if _arena.world_left <= 1.0 else 0.0
	soon = 1.0 - due if due > 0.0 else 0.0
	if soon > 0.0 and series.phase == Series.Phase.PLAY and not flat.still:
		_slam.creak(_arena, soon, dt)
		tremble = Vector3(sin(due * 171.0), sin(due * 233.0), 0) * TREMBLE * soon / UNIT
	if not goes and not down:
		_upland.visible = false
		_aims.clear()
		_was = 1.0
		_down = false
		_slam.tick(dt, Transform3D.IDENTITY)
		return
	if not _upland.shown:
		_upland.finish()
	var share := turn.progress if goes else 1.0
	# As it gets up, how much of the dust along the line where the ground ends has come up, and how much of it has settled. It
	# hides that the ground goes on behind it.
	var up := 0.0
	var gone := 1.0
	if flat.still:
		lies = down == (share >= 0.5)
		over = QUARTER if lies else 0.0
		climb = over
	elif down:
		# It starts to lean slowly and then goes faster and faster, like anything that falls over.
		over = QUARTER * (cosh(3.0 * minf(share / Arena.SLAM, 1.0)) - 1.0) / (cosh(3.0) - 1.0)
		lies = share >= Arena.SLAM
		# Everything stops dead when it lands, so that it shows how heavy it is. Only then does the eye climb all the way.
		climb = HALFWAY * pow(clampf((share - CLIMB) / (Arena.SLAM - CLIMB), 0.0, 1.0), 1.6)
		climb += (QUARTER - HALFWAY) * smoothstep(Arena.SLAM + STOP, 1.0, share)
		if lies:
			over -= _hop(share - Arena.SLAM)
		grown = smoothstep(0.7 * Arena.SLAM, 0.15 * Arena.SLAM, share)
		if not lies:
			_share_out(series)
	else:
		climb = QUARTER * (1.0 - smoothstep(0.0, SUNK, share))
		lies = share < HEAVE
		var raised := clampf((share - HEAVE) / (Arena.STANDS - HEAVE), 0.0, 1.0)
		# It goes a little too far and settles.
		over = QUARTER * (1.0 - raised * raised) if share < Arena.STANDS else -0.03 * sin(PI * (share - Arena.STANDS) / (1.0 - Arena.STANDS))
		grown = smoothstep(0.75, 1.0, share)
		up = smoothstep(HEAVE - 0.26, HEAVE - 0.18, share)
		gone = smoothstep(HEAVE, HEAVE + 0.14, share)
	hush = 1.0 - smoothstep(0.0, 0.15, _arena.tilt)
	var laps := 1.0 + (PACE.x * maxf(rad_to_deg(climb) - BEYOND.x, 0.0) if down else PACE.y * maxf(rad_to_deg(climb) - BEYOND.y, 0.0))
	# How many seconds ago it landed.
	var since := (share - Arena.SLAM) * turn.length if goes and down and not flat.still else -1.0
	if not flat.still:
		if goes and down and lies and not _down:
			slams = true
		elif _down and not lies:
			_slam.shed(_arena)
		elif not down and _was < Arena.STANDS and share >= Arena.STANDS:
			slams = true
			_slam.lock(_arena)
		var ground := _flat((over if lies else QUARTER) - climb)
		if since >= 0.0:
			_slam.wave(_arena, ground, laps, since)
		elif up > 0.0 and gone < 1.0:
			_slam.bank(_arena, ground, laps, up, gone)
	_was = share
	_down = lies
	var crumbs := 0.0 if down or lies or flat.still else (share - HEAVE) / CRUMBLES
	_upland.visible = lies or crumbs > 0.0 and crumbs < 1.0
	_rise = 0.0
	_nearer = 1.0
	if _upland.visible:
		# Once it lies there's no end to it, wherever the camera goes.
		_lay(laps if goes else 1000.0, crumbs, series.fighters)
		_aim(flat, dt)
		_upland.jolt(Arena.TOP + _arena.height - JOLT * since if since >= 0.0 else 1.0e6, since)
		if lies and not flat.still:
			_wade(series.fighters)
			_upland.flow(dt)
	_slam.tick(dt, _upland.transform if lies else leaning(), _rise, _nearer)


## Something that has just happened: somebody came down in a pit or sprang right back out of it, or a new one opened.
func event(kind: StringName, at: Vector2) -> void:
	var pit: Relief.Pit = _arena.relief.pit_at(at, 1.0) if _upland.visible and kind in [&"tumble", &"kip", &"pit"] else null
	if not pit:
		return
	if kind == &"pit":
		_upland.cave(pit)
	else:
		_slam.thud(_arena.nearest(at), pit.bottom)


## How the rock stands by now, as the eye sees it: leaning back about the lower edge of the map.
func leaning(angle := over - climb) -> Transform3D:
	var hinge := Transform3D(Basis.IDENTITY, Vector3(0, -(Arena.TOP + _arena.height) / UNIT, 0))
	return hinge * Transform3D(Basis(Vector3.RIGHT, -angle), Vector3.ZERO) * hinge.affine_inverse()


## How far from their feet on the rock somebody shows while the canyon lies on its back, as a way across the map.
## Everybody stands right on their place then, and whoever is higher up shows higher.
static func shift(body: Fighter) -> Vector2:
	return Vector2(0, -(Fighter.HALF_HEIGHT * body.down + Relief.RISE * (body.height + soars(body))) * body.stage.leant)


## How far everybody is on his way through the air since the canyon landed on its back: from 0 to 1, when the turn is over.
static func aloft(arena: Arena) -> float:
	if not arena.turn or arena.turn.kind != Rules.World.TILT or arena.world != Rules.World.TILT:
		return 0.0
	return clampf((arena.turn.progress - Arena.SLAM) / (1.0 - Arena.SLAM), 0.0, 1.0)


## How much higher somebody shows on that way than the rules have him, so that everybody flies on a path of his own. He's
## back in his place by the time they let him fall, and at rest.
static func soars(body: Fighter) -> float:
	var past := aloft(body.stage)
	if past <= 0.0 or body.hp <= 0:
		return 0.0
	return _soars.get(body.id, 0.0) * (1.0 - past) * (1.0 - past) * (1.0 - exp(-8.0 * past))


## Where a sword that's out of everyone's hands shows.
static func seen(sword: Sword) -> Vector2:
	return sword.pos - Vector2(0, Relief.RISE * sword.height * sword.stage.leant)


## The same for something that has just happened: it shows where whoever it's about does, or on the ground there.
static func moved(series: Series, kind: StringName, actor: int, target: int, at: Vector2) -> Vector2:
	var arena := series.arena
	if arena.tilt <= 0.0 or not arena.relief:
		return at
	var who := target if kind in [&"ko", &"burst"] else -1 if kind in [&"dig", &"boom", &"pit"] else actor
	var place := series.players.find(who)
	return at + (shift(series.fighters[place]) if place >= 0 else Vector2(0, -Relief.RISE * arena.relief.under(at) * arena.leant))


# How high the slam is going to throw each of them. Whoever shows further up flies higher, so that they only ever get
# further apart, and nobody leaves the screen.
func _share_out(series: Series) -> void:
	_soars.clear()
	var turn := _arena.turn
	var above := (_arena.view.affine_inverse() * _arena.frame()).position.y + HEADROOM
	var places: Array[Vector3] = []
	for i: int in series.fighters.size():
		if series.fighters[i].hp > 0:
			var place := _arena.nearest(turn.hung[i] + turn.aside[i])
			places.append(Vector3(place.x, place.y - Relief.RISE * (_arena.relief.at(place) + Slopes.DROP), series.fighters[i].id))
	places.sort_custom(func(one: Vector3, other: Vector3) -> bool: return one.y < other.y)
	for i: int in places.size():
		var place := places[i]
		var most := minf(SOARS[i], maxf(0.0, place.y - above) * 2.0 / Relief.RISE)
		for j: int in i:
			if absf(_arena.delta(Vector2(place.x, 0), Vector2(places[j].x, 0)).x) < Slopes.ABREAST:
				most = minf(most, _soars[int(places[j].z)] + maxf(0.0, place.y - places[j].y - CLEARS) * 2.0 / Relief.RISE)
		_soars[int(place.z)] = most


func _stand() -> void:
	goes = false
	lies = false
	over = 0.0
	climb = 0.0
	grown = 1.0
	hush = 1.0
	soon = 0.0
	tremble = Vector3.ZERO
	slams = false


# How far the rock is off the ground again so long after it landed, as a share of the fall.
static func _hop(past: float) -> float:
	for hop: Vector2 in HOPS:
		if past < hop.y:
			return 4.0 * hop.x * past / hop.y * (1.0 - past / hop.y)
		past -= hop.y
	return 0.0


# How far the lying ground has come up into its place while it leans away from the eye by so much.
static func _open(angle: float) -> float:
	return smoothstep(deg_to_rad(70.0), deg_to_rad(15.0), angle)


# Where it is then.
func _flat(angle: float) -> Transform3D:
	return leaning(angle).translated_local(Vector3(0, 0, -SINK * (1.0 - _open(angle))))


# Puts the lying ground where the rock came down, and leaves what's left of it there when that goes up again. Heights
# stand up on it as they really would, until it's seen from so far above that they show as they do from then on.
func _lay(laps: float, crumbs: float, everyone: Array[Fighter]) -> void:
	var angle := (over if lies else QUARTER) - climb
	_upland.transform = _flat(angle)
	var steep := asin(Relief.RISE)
	var up := maxf(sin(angle), Relief.RISE)
	var toward := cos(angle) if angle >= steep else lerpf(NEARER, cos(steep), maxf(angle, 0.0) / steep)
	_rise = up * cos(angle) - toward * sin(angle)
	_nearer = up * sin(angle) + toward * cos(angle)
	_upland.position += tremble
	_shade(everyone)
	_upland.lean(_rise, _nearer, _open(angle), Arena.TOP + _arena.height * (1.0 - laps), angle != 0.0, maxf(crumbs, 0.0))


# Where people are going to come down there's a thin ring in their colour on the ground, and it fills up until they're there. If
# they come down on somebody it goes round that one's feet instead, much bolder and with four wedges that point at it. Computers have
# that one too when it's a person they come down on. In a pit it's lit for just as long as Jump springs them straight out of it.
func _aim(flat: Overlay, dt: float) -> void:
	var series := flat.series
	var relief := _arena.relief
	var rings := PackedVector4Array()
	var fills := PackedVector4Array()
	var colors: Array[Color] = []
	for body: Fighter in series.fighters:
		if body.id not in _aims:
			_aims[body.id] = Aim.new()
		var aim := _aims[body.id]
		var person := series.controls.seats[body.id].source != Controls.CPU
		# On the ground, or on somebody's head.
		var down := body.ground != null or body.hang > 0.0
		var lands := down and aim.aloft > 0.0
		aim.aloft = 0.0 if down or body.rising > aim.rising + LEAPS else aim.aloft + dt
		aim.rising = body.rising
		var prey := series.players.find(body.prey)
		# How high it is where their boots stop.
		var low := INF
		var was_lit := aim.lit
		aim.lit = false
		# While the canyon turns, and until they're down after that, they have an arrow for it. See landing.gd.
		if body.hp > 0 and not _arena.turn and body.id not in flat._landing.marks:
			if not down and prey >= 0 and (person or series.controls.seats[body.prey].source != Controls.CPU):
				aim.at = series.fighters[prey].center()
				aim.pit = relief.pit_at(aim.at)
				low = relief.under(aim.at) + Slopes.HEAD
			elif not down and person and body.landing.is_finite():
				# Wherever somebody falls into a pit, they end up near its middle.
				aim.pit = relief.pit_at(body.landing)
				aim.at = aim.pit.at if aim.pit else body.landing
				low = relief.under(aim.at)
			aim.lit = person and prey < 0 and aim.pit != null and Slopes.ripe(body)
		if aim.lit:
			aim.full = 1.0
			aim.prey = 0.0
		elif is_finite(low):
			aim.full = aim.aloft / maxf(aim.aloft + maxf(Slopes._until(body, low), 0.0), 0.001)
			aim.prey = minf(aim.prey + dt / BLINK, 1.0) if prey >= 0 else 0.0
		elif lands:
			aim.full = 1.0
		var fresh := aim.shows <= 0.0
		# The light comes and goes at once, because it says when to press.
		aim.shows = move_toward(1.0 if aim.lit else 0.0 if was_lit else aim.shows, float(aim.lit or is_finite(low)), dt / BLINK)
		if aim.shows > 0.0:
			var under := relief.under(aim.at)
			var spot := aim.at - Vector2(0, Relief.RISE * under)
			var step := _arena.delta(aim.spot, spot)
			aim.spot = spot
			aim.slip = Vector2.ZERO if fresh or aim.pit else (aim.slip - step + step.limit_length(SKIPS)) * exp(-dt / SLIDES)
			var at := aim.at + aim.slip
			var ink: Color = Look.CREW[body.id][0]
			var wide := LIT if aim.lit else lerpf(AIM.x, PREY.x, aim.prey)
			rings.append(Vector4(at.x, at.y, -wide if aim.pit else wide, aim.shows))
			fills.append(Vector4(under, aim.full, aim.prey, float(aim.lit)))
			colors.append(Color(ink.lerp(Color.WHITE, PALER * (1.0 - aim.prey)), lerpf(AIM.y, PREY.y, aim.prey)))
		else:
			aim.prey = 0.0
	_upland.mark(rings, fills, colors)


# Water splashes up around whoever runs through it or lands in it.
func _wade(everyone: Array[Fighter]) -> void:
	for body: Fighter in everyone:
		var at := body.center()
		if body.hp <= 0 or body.height > _arena.relief.under(at) + 4.0 or not _upland.is_wet(at):
			_steps.erase(body.id)
		elif body.id not in _steps or _arena.delta(_steps[body.id], at).length() > STEP:
			_steps[body.id] = at
			_upland.splash(at)
			_slam.splash(_arena.nearest(at))


# Puts the ground where it shows, with everybody's shadow on it. That's small and faint while they're high above it.
func _shade(everyone: Array[Fighter]) -> void:
	var all := PackedVector4Array()
	var highs := PackedFloat32Array()
	for body: Fighter in everyone:
		if body.hp <= 0:
			continue
		var at := body.center()
		var under := _arena.relief.under(at)
		var high := clampf((body.height - under) / Slopes.DROP, 0.0, 1.0)
		all.append(Vector4(at.x, at.y, lerpf(21.0, 13.0, high), lerpf(0.85, 0.4, high)))
		highs.append(under)
	_upland.place(_arena.view, all, highs)
