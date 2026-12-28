extends Node2D
## What the HUD pins to the fight: everyone's marker, the way to a lost sword, and a sign for the golden one.
##
## It draws again every tick, so shapes that don't change are cut once and kept.

const Arena = preload("res://game/arena.gd")
const Badge = preload("res://game/ui/badge.gd")
const Controls = preload("res://game/controls.gd")
const Beds = preload("res://game/view/beds.gd")
const Fall = preload("res://game/view/fall.gd")
const Fighter = preload("res://game/fighter.gd")
const Icon = preload("res://game/ui/icons.gd")
const Lean = preload("res://game/view/lean.gd")
const Look = preload("res://game/view/look.gd")
const Marker = preload("res://game/ui/marker.gd")
const Pen = preload("res://game/ui/pen.gd")
const Rays = preload("res://game/view/crew/rays.gd")
const Series = preload("res://game/series.gd")
const Spread = preload("res://game/ui/spread.gd")
const Sword = preload("res://game/sword.gd")
const Traces = preload("res://game/view/traces.gd")
const Type = preload("res://game/ui/type.gd")

const SCREEN := Vector2(1280, 720)
# Where the score sits during a fight, at its widest. Signs hang below it, and nobody's skull lands on it.
const SCORE := Rect2(330, 0, 620, 57)
# From the feet to just over the tallest bro's head, in world pixels.
const TALL := 62.0
# The same while someone winds up or dives, because their arms go up, and half the room they need from side to side.
const GRASP := 76.0
const BROAD := 24.0
# How long an empty hand stays up there after the sword that somebody has just knocked out of it.
const ROBBED := 0.6
# How long it says who did that. The whole marker is bigger for that long.
const TAKEN := 0.9
# Half the room for the line of a punch or a dive.
const ARROW := 15.0
# How much taller they show from above, while the canyon lies on its back.
const NEARER := 1.12
# From there to the near edge of a marker, on screen.
const LIFT := 6.0
# How much room under somebody in the air counts as theirs once a map is over, because that's where they'll be in a moment.
const FALLS := 110.0
# A marker's size with the camera all the way back, and its stone's while a fight or a return begins.
const FAR := 0.8
const BIG := 1.6
# How long a marker stays where its fighter went down, how far it may move from there so it hides nobody who is still
# fighting, to the side and away from the ground, and the gap it leaves beside them.
const DOWN := 1.1
# How big the skull of somebody is who can be brought back, and how far it is past the end of their bar, in pixels of the map.
const SMALL := 0.7
const PAST := 11.0
const ASIDE := 110.0
const HIGH := 190.0
const CLEAR := 6.0
# How solid a skull stays over a warning, and over somebody still fighting.
const GHOST := 0.55
const BEHIND := 0.3
# Nobody's marker covers anyone else. Once all of it would reach this far over them on screen, it draws in to a small
# stone, and it comes back out once it would keep this far away. How long each takes, and the calm it waits for.
const TOUCH := 3.0
const AWAY := 2.0
const DRAW_IN := 0.06
const COME_OUT := 0.15
const CALM := 0.15
# How far ahead it looks for that, and half the width of a fighter without their arms.
const SOONER := 0.03
const WAIST := 10.0
# In a scrum the small stones lie around everyone instead of on them: half the width of a fighter with their elbows,
# half the length and half the height of one who dashes, and how far a stone goes for that. Where there's no room for
# it they only keep off everyone's face, and half of one is this big.
const ELBOWS := 16.0
const LONG := 38.0
const FLAT := 13.0
const OUTSIDE := 64.0
const FACE := 12.0
# What counts against a place there as if it were that much farther: the way to it from the one it has now, as a share of
# that, how much closer it is to somebody else, up to this much, and two stones that lie the other way round than their
# fighters do, for every pixel of that and up to this much. With more than the last of these against it, a stone moves
# even if it covers nobody.
const LOYAL := 0.5
const CLOSER := 20.0
const WRONG := 2.0
const SWAPPED := 40.0
const MIXED := 8.0
# How fast a skull gets out of the way of someone still fighting, as a share of the way each second. It looks this far ahead for
# where they'll be, when it picks its place and while it gets out of the way. One that's news and hides somebody all the same
# picks another place, this often.
const SLIP := 22.0
const PLANS := 0.18
const DODGES := 0.12
const TRIES := 0.1
# How long a big stone takes to get back to its usual size.
const SHRINK := 0.16
# How solid what's beside a stone stays over any of the warnings above, and the stone itself, which hides so little of them.
const FAINT := 0.4
const FAINT_STONE := 0.85
# Around a blow, nothing pinned to the fight shows, so the screen belongs to the fist or the boots,
# whoever they hit and the blood. It starts this long before a fist or boots can hit, and with boots this far
# below the middle of whoever dives. After a knockout it lasts this long and reaches this far, in world pixels.
const EARLY := 0.07
const DROP := 80.0
const HUSH := 0.35
const EARSHOT := 90.0
# A marker comes and goes within this time. Any slower, and what's left of it looks like dirt.
const BLINK := 0.06
# How far beside where they aim somebody raises the blade for a slash, and how long it takes until nothing of one can be seen any
# more. Whatever hung there stays away until then.
const RAISED_BY := 1.65
const LINGERS := 0.08
# Whoever is out goes without a marker for the blow itself. Everything stands still for the cut, then the blood comes, and this long
# after that the skull. So first you see what happened and then who did it. Unless they can be brought back it's news then, so for this
# long it's this much bigger.
const SPLASH := 6.0 / 60.0
const FRESH := 0.6
const NEWS := 1.5
# How much air a marker leaves round the beam in its own fighter's hand, so that everybody sees where the next slash goes.
const SHINES := 5.0
# Whoever has lost their sword sees where it is: a pair of arrows points there, with a light that runs along them. How far out they
# are: past the fighter in world pixels, then a gap on screen. They go around the marker with this much air.
const ARM := 24.0
const REACH := 30.0
const AROUND := 9.0
# How big they are and how far apart. A sword nearby shines brightly enough on its own, so they go out this close to it and come
# back this far away.
const LEADS := 1.35
const FOLLOWS := 13.5
const THERE := Vector2(110.0, 170.0)
# The sign over the golden sword, and how much of it goes when a marker is in front of it.
const STONE := 16.0
const POINT := 10.0
const FADE := 0.65
# A sign goes once anyone is this near on screen, and comes back once they're this far. It looks this many seconds
# ahead, and takes this long to come back.
const NEARBY := Vector2(6, 16)
const AHEAD := 0.06
const AGAIN := 0.2
# Once somebody takes over a fighter in the middle of a match, how long their stone is big and shows what they play with, and
# how big that is.
const GREETS := 1.5
const GREETING := 26.0
# How long everybody's stone is big once the landing canyon has thrown them, so they find themselves before they're down.
const THROWN := 1.3
# How long everybody's whole marker is bigger as sudden death starts.
const TOLLS := 1.3


# A marker, and what it takes to hang it over its fighter.
class Mark extends Marker:
	# Where they stand in the arena, which way is down for them and how far up their marker starts.
	var feet := Vector2.ZERO
	var down := 1
	var tall := TALL
	var head := Vector2.ZERO
	# From the head to where the marker hangs when nobody else is near, and how far it has got. Only this part and the
	# step aside are eased, unless it has to jump.
	var hang := Vector2.ZERO
	var home := Vector2.ZERO
	var jumps := false
	# How far it is out of the way of everyone else from there, beside a scrum or as a skull, and in a scrum the place it's
	# on its way to.
	var aside := Vector2.ZERO
	var goal := Vector2.ZERO
	# Hanging beyond the feet, because the screen ends over the head.
	var low := false
	# Which way is out, away from the fighter: -1 is up the screen.
	var out := -1
	var placed := false
	# Where the arrows to their sword are, and how far they're out of their usual place to clear the marker.
	var dart := Vector2.ZERO
	var past := 0.0
	var dart_seen := 1.0
	# Counts down while their stone is big.
	var named := 0.0
	# Counts down while their kit stays away, because somebody else was in its place.
	var calm := 0.0
	# Time since they went down.
	var gone := INF
	# Counts down while their empty hand is still up after the sword they have just lost.
	var robbed := 0.0
	# How far their marker is out of the way of a pose, and how much room the others leave for that.
	var brace := 0.0
	var room := 0.0
	var pose := Spread.Row.new()
	var landing := Spread.Row.new()
	# How solid all of it is, how long it still stays away, and how much of its size is to come once it's back. Below zero it's too
	# big instead.
	var whole := 1.0
	var late := 0.0
	var fresh := 0.0
	# Counts down after a slash that went through here.
	var waits := 0.0
	# Counts down while it's bigger, because its fighter has only just been knocked out.
	var news := 0.0

	func _init(player: int) -> void:
		super(player)
		pose.fixed = true
		landing.fixed = true


# A blow that has just landed: who took it, where, and how long ago.
class Hit extends RefCounted:
	var who := 0
	var at := Vector2.ZERO
	var age := 0.0

	func _init(target: int, spot: Vector2) -> void:
		who = target
		at = spot


# What somebody plays with, beyond their marker for a moment.
class Puff extends RefCounted:
	var who := 0
	var words := ""
	var age := 0.0


var series: Series
var arena: Arena
var still := false
var time := 0.0
# Takes a player and returns where the beams in their hands are on the screen, as pairs of ends.
var beams: Callable
var _marks: Array[Mark] = []
var _spread := Spread.new()
var _puffs: Array[Puff] = []
var _hits: Array[Hit] = []
# Where the sign over the golden sword hangs, whether somebody is in its place, and how much of it shows.
var _held := Vector2.ZERO
var _hides := false
var _sign_seen := 1.0
var _darts: Array[ArrayMesh] = []
var _dart_core: ArrayMesh
var _arrow: ArrayMesh
var _arrow_edge: ArrayMesh
var _stone: ArrayMesh
var _stone_edge: ArrayMesh
var _stone_rim: ArrayMesh
var _blade: ArrayMesh


func _init() -> void:
	var dart := PackedVector2Array([Vector2(8, 0), Vector2(-5, 6.6), Vector2(-2, 0), Vector2(-5, -6.6)])
	for id: int in 4:
		_marks.append(Mark.new(id))
		_darts.append(_cut(dart, Look.CREW[id][0], 2.0))
	_dart_core = _cut(Transform2D(0, Vector2(0.5, 0.42), 0, Vector2(0.8, 0)) * dart, Look.PAPER)
	var arrow := PackedVector2Array([Vector2(-STONE * 0.5, STONE - 1.0), Vector2(STONE * 0.5, STONE - 1.0), Vector2(0, STONE + POINT)])
	_arrow = _cut(arrow, Color.WHITE)
	_arrow_edge = _cut(arrow, Color(Look.INK, 0.0), 2.4)
	var stone := Badge.ring(1, Vector2.ZERO, STONE)
	_stone = _cut(stone, Look.NAVY)
	_stone_edge = _cut(stone, Color(Look.INK, 0.0), 2.4)
	var rim := Pen.Sheet.new()
	rim.frame(stone, Color.WHITE, 2.8)
	_stone_rim = rim.bake()
	var blade := Pen.Sheet.new()
	Marker.put_blade(blade, STONE * 1.25)
	_blade = blade.bake()


# A shape with a dark edge around it. A clear shape is all edge.
static func _cut(ring: PackedVector2Array, tint: Color, edge := 0.0) -> ArrayMesh:
	var sheet := Pen.Sheet.new()
	if edge:
		sheet.fill(ring, [Look.INK], edge)
	if tint.a:
		sheet.fill(ring, [tint])
	return sheet.bake()


func show_match(game: Series) -> void:
	series = game
	arena = game.arena if game else null
	_puffs.clear()
	_hits.clear()


func open_map() -> void:
	arena = series.arena
	_puffs.clear()
	_hits.clear()
	for body: Fighter in series.fighters:
		_enter(body, series.queue_opens_at() + 0.3)


func hear(kind: StringName, actor: int, target: int, at: Vector2) -> void:
	match kind:
		&"return":
			_enter(_body(actor), 1.0)
		&"omen" when actor >= 0:
			_marks[actor].flash = Marker.FLASH
			_marks[actor].named = Series.HEADS_UP
		&"bang" when arena.lies:
			for body: Fighter in series.fighters:
				if body.hp > 0:
					_marks[body.id].named = THROWN
		&"sudden" when series.rules.disarms:
			# From now on one hit is the end. Nobody looks at the board in a fight, so it's on everyone they could look at.
			for body: Fighter in series.fighters:
				if body.hp > 0:
					_marks[body.id].flash = Marker.FLASH
					_marks[body.id].news = TOLLS
		&"ko":
			_hits.append(Hit.new(target, at))
			_hold_back(_marks[target], actor)
			_fall(_marks[target], at + Fall.shift(_body(target)))
		&"disarm":
			_marks[target].robbed = ROBBED
			_take(_marks[target], actor)
		&"knock", &"boop" when actor >= 0 and _body(target).sword and _body(target).sword.in_hand():
			# Whoever gets knocked down lets go of it as well.
			_take(_marks[target], actor)


## Where someone's marker is, with all that belongs to it right now.
func tag(id: int) -> Rect2:
	return _marks[id].box()


## Where the skulls are of whoever has just been knocked out or lies there until their partner comes.
func skulls() -> Array[Rect2]:
	var found: Array[Rect2] = []
	for mark: Mark in _marks:
		if mark.news > 0.0 or (mark.sits and mark.stays):
			found.append(mark.box())
	return found


# Somebody has taken over this fighter in the middle of a match: their marker flashes, its stone is big for a moment, and
# over it is what they play with.
func greet(id: int, device: int) -> void:
	_marks[id].flash = Marker.FLASH
	_marks[id].named = GREETS
	var puff := Puff.new()
	puff.who = id
	puff.words = Icon.KEYS if device == Controls.WASD else Icon.PAD
	_puffs.append(puff)


# A new marker for someone who joins the fight, its stone big for this long.
func _enter(body: Fighter, big: float) -> void:
	var mark := Mark.new(body.id)
	mark.named = big
	_marks[body.id] = mark


# Says who has just made them lose their sword.
func _take(mark: Mark, by: int) -> void:
	mark.thief = by
	mark.taken = TAKEN
	mark.news = TAKEN


# Keeps the marker of whoever is out away for the blow itself. Then it says who did that, if anyone did, for as long as a
# skull stays. If they can be brought back it says no more than that they're out.
func _hold_back(mark: Mark, by: int) -> void:
	mark.late = SPLASH
	mark.whole = 0.0
	mark.by = by
	mark.told = mark.late + DOWN
	mark.news = mark.late + FRESH


# Whoever goes down leaves a skull behind for a moment.
func _fall(mark: Mark, middle: Vector2) -> void:
	mark.feet = middle + Vector2(0, 16 * mark.down)
	mark.tall = minf(mark.tall, TALL)
	mark.lone = true
	mark.sits = false
	mark.taken = 0.0
	mark.gone = 0.0
	mark.rim = true
	mark.named = 0.0
	mark.calm = 0.0
	mark.tight = 0.0
	mark.bump = 0.0
	mark.seen = 1.0
	_find_room(mark)


# Hangs the marker of whoever is out over them, or in the nearest spot where it hides nobody, now or in a moment.
func _find_room(mark: Mark) -> void:
	mark.aside = Vector2.ZERO
	_size(mark)
	var hang := _hang(mark)
	mark.out = 1 if hang.y > 1.0 else -1
	_put_down(mark, hang)
	var taken := _taken(mark.id)
	taken.append(SCORE)
	for body: Fighter in series.fighters:
		if body.id != mark.id and _in_play(body):
			var reach := _reach(body)
			taken.append(reach)
			reach = reach.merge(_marks[body.id].box())
			reach.position += _drift(body, PLANS)
			taken.append(reach)
			# A blow that goes on past them would hide it again.
			if _striking(body):
				taken.append(_blow(body))
	var box := mark.box()
	# It can slip past anything in its way to the left, to the right or, best of all, away from the ground. It only drops on
	# whoever is out when there's no room anywhere else.
	var across := [0.0]
	var along := [0.0]
	for space: Rect2 in taken:
		across.append_array([space.position.x - CLEAR - box.end.x, space.end.x + CLEAR - box.position.x])
		along.append_array([space.position.y - CLEAR - box.end.y, space.end.y + CLEAR - box.position.y])
	# What each step costs, then the step itself.
	var steps: Array[Vector3] = []
	for x: float in across:
		for y: float in along:
			var drops := y * mark.out < 0.0
			if absf(x) <= ASIDE and absf(y) <= (ASIDE if drops else HIGH):
				steps.append(Vector3(Vector2(x * 1.5, y).length() + (ASIDE * 2.0 if drops else 0.0), x, y))
	steps.sort()
	var least := INF
	for choice: Vector3 in steps:
		var step := Vector2(choice.y, choice.z)
		_put_down(mark, hang + step)
		var hidden := 0.0
		for space: Rect2 in taken:
			hidden += mark.box().intersection(space).get_area()
		if hidden < least:
			least = hidden
			mark.aside = step
		if not hidden:
			break


# The parts of the screen a knocked-out player's marker should leave alone: everyone still
# fighting, their markers, and the signs of the others who are out.
func _taken(id: int) -> Array[Rect2]:
	var spaces: Array[Rect2] = []
	for other: Fighter in series.fighters:
		if other.id == id:
			continue
		var theirs := _marks[other.id]
		if _in_play(other):
			spaces.append(_space(other))
		if theirs.placed and (_in_play(other) or _is_there(theirs)):
			spaces.append(theirs.box())
	return spaces


# Hangs a marker this far from its head, kept on screen, without moving anyone else's.
func _put_down(mark: Mark, hang: Vector2) -> void:
	var edge := mark.half + Vector2.ONE * Spread.EDGE
	mark.home = hang
	mark.placed = true
	mark.at = (mark.head + hang).clamp(edge, SCREEN - edge)


func _body(id: int) -> Fighter:
	return series.fighters[series.players.find(id)]


func _human(body: Fighter) -> bool:
	return series.controls.seats[body.id].source != Controls.CPU


static func _in_play(body: Fighter) -> bool:
	return body.hp > 0


# Where a point in the arena is on screen.
func pin(point: Vector2) -> Vector2:
	return Lean.spot(arena.on_screen(point))


static func _middle(body: Fighter) -> Vector2:
	return body.center() + Vector2(0, body.settle) + Fall.shift(body)


# Where their feet show.
static func _feet(body: Fighter) -> Vector2:
	return body.pos + Vector2(0, body.settle) + Fall.shift(body)


# How much of the screen they cover, from just under their feet to their eyes.
func _space(body: Fighter) -> Rect2:
	return _patch(_middle(body) - Vector2(0, 8.0 * body.down), Vector2(13, 28))


# How far they get across the screen in this time.
func _drift(body: Fighter, time: float) -> Vector2:
	return arena.view.basis_xform(body.velocity * time)


# All of them, up to the top of their head and this far to each side.
func _figure(body: Fighter, side := WAIST) -> Rect2:
	return _patch(_feet(body) - Vector2(0, TALL * 0.5 * body.down), Vector2(side, TALL * 0.5))


# Whoever dashes lies along the way they go.
static func _flat(body: Fighter) -> bool:
	return body.dash > 0.0


func _stretch(body: Fighter) -> Rect2:
	var way := body.dash_way.abs()
	var half := Vector2(way.x * LONG + way.y * FLAT, way.y * LONG + way.x * FLAT)
	return _patch(_feet(body) - Vector2(0, TALL * 0.5 * body.down), half)


# All the room they take, elbows and all: up to a raised fist, or along their dash.
func _reach(body: Fighter) -> Rect2:
	return _pose(body) if _raises(body) else _stretch(body) if _flat(body) else _figure(body, ELBOWS)


func _face(body: Fighter) -> Rect2:
	return _patch(_feet(body) - Vector2(0, (TALL - FACE) * body.down), Vector2.ONE * FACE)


# A piece of the arena on screen, from its middle and half its size.
func _patch(middle: Vector2, half: Vector2) -> Rect2:
	var on := arena.view.basis_xform(half).abs()
	return Rect2(pin(middle) - on, on * 2.0)


# Someone about to punch, throw or dive, or doing it. That pose is all the warning the others get.
static func _bracing(body: Fighter) -> bool:
	return body.windup > 0.0 or body.lunge > 0.0 or body.diving


# Or with an empty hand still up, because somebody has just knocked the sword out of it.
func _raises(body: Fighter) -> bool:
	return body.hp > 0 and (_bracing(body) or _marks[body.id].robbed > 0.0)


# The room they take on screen, from their feet to a raised fist, and the plate where their dive ends.
func _pose(body: Fighter) -> Rect2:
	var half := arena.view.basis_xform(Vector2(BROAD, GRASP * 0.5)).abs()
	return Rect2(pin(body.pos + Fall.shift(body) - Vector2(0, GRASP * 0.5 * body.down)) - half, half * 2.0)


func _landing(body: Fighter) -> Rect2:
	var half := arena.view.basis_xform(Traces.PLATE + Traces.DARK).abs()
	return Rect2(pin(body.landing) - half, half * 2.0)


# Whether a dive ends on a floor. Over an open shaft its line stops short, and there's no plate.
func _lands(body: Fighter) -> bool:
	return (body.landing.y <= arena.bottom and body.landing.y >= Arena.TOP) \
		or (body.landing.y - body.pos.y) * body.down <= Traces.SOON * Fighter.DIVE_SPEED


# Whether this part of the screen covers any of that, or the arrow that shows the way.
func _hides_warning(body: Fighter, area: Rect2) -> bool:
	if body.hp <= 0 or not _bracing(body):
		return false
	if area.intersects(_pose(body)):
		return true
	var from := pin(body.center() + Fall.shift(body))
	var to := from
	if body.diving and not _lands(body):
		from = pin(body.pos)
		to = from + arena.view.basis_xform(Vector2(0, Traces.SOON * Fighter.DIVE_SPEED * body.down))
	elif body.diving:
		if area.intersects(_landing(body)):
			return true
		to = pin(body.landing)
		from = to - arena.view.basis_xform(body.landing - body.pos)
	else:
		var way := _punch(body)
		to += arena.view.basis_xform(way)
		from += arena.view.basis_xform(way.normalized() * Traces.PUNCH.x)
	return _runs_through(from, to, area.grow(ARROW))


static func _runs_through(from: Vector2, to: Vector2, area: Rect2) -> bool:
	return not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([from, to]), Pen.chip(area, 0.0)).is_empty()


# From the middle of whoever punches to where the punch ends. That stays where it is while the fist runs along it.
static func _punch(body: Fighter) -> Vector2:
	if body.lunge > 0.0:
		return body.swing * (Traces.PUNCH.y - (Fighter.LUNGE_TIME - body.lunge) * Fighter.LUNGE_SPEED)
	return body.punch_way() * Traces.PUNCH.y


# Whether their fist or their boots can hit someone, or are about to.
func _striking(body: Fighter) -> bool:
	return series.phase == Series.Phase.PLAY and body.hp > 0 and (body.lunge > 0.0 \
		or body.windup > 1.0 - EARLY / Fighter.WINDUP_TIME or (body.diving and body.hang < EARLY))


# The part of the screen where that can happen next.
func _blow(body: Fighter) -> Rect2:
	var from := pin(body.center() + Fall.shift(body))
	var way := Vector2(0, DROP * body.down) if body.diving else _punch(body)
	return Rect2(from, Vector2.ZERO).expand(from + arena.view.basis_xform(way)).grow(ARROW)


# Points on the screen wherever somebody's slash can be seen: all along its way, as far out as it gets and at the inner rim of
# what's drawn of it, and then where they raise the blade for it, which may be on either side of them.
func _way_of(body: Fighter) -> PackedVector2Array:
	var from := pin(body.center() + Fall.shift(body))
	var out := body.sword.reach + Fighter.HALF_WIDTH
	var found := PackedVector2Array()
	for step: int in range(-10, 11):
		var way := arena.view.basis_xform(body.swing.rotated(minf(PI, body.sword.arc) * step / 10.0) * out)
		found.append(from + way)
		found.append(from + way * (1.0 - 0.5 * cos(PI * 0.05 * step)))
	for side: float in [-RAISED_BY, RAISED_BY]:
		var up := arena.view.basis_xform(body.swing.rotated(side) * out)
		for far: float in [0.4, 0.6, 0.8, 1.0]:
			found.append(from + up * far)
	return found


# Whether a slash goes through this part of the screen.
func _in_way(area: Rect2, ways: PackedVector2Array) -> bool:
	area = area.grow(CLEAR)
	for at: Vector2 in ways:
		if area.has_point(at):
			return true
	return false


# How solid something of theirs may be in this part of the screen. Nothing of it is left while they strike or
# are about to be struck, or in front of the way to dash. What only hangs over a warning lets it through.
func _room_for(body: Fighter, area: Rect2, blows: Array[Rect2]) -> float:
	if _striking(body) or blows.any(func(blow: Rect2) -> bool:
			return blow.intersects(area) or (_in_play(body) and blow.intersects(_space(body)))):
		return 0.0
	return FAINT if series.fighters.any(func(other: Fighter) -> bool: return _hides_warning(other, area)) else 1.0


# How solid anything here may be right after a blow. The marker of whoever took it may stay.
func _hush(area: Rect2, but := -1) -> float:
	var most := 1.0
	for hit: Hit in _hits:
		if hit.who != but:
			var from := pin(hit.at)
			var gap := from.distance_to(from.clamp(area.position, area.end)) / arena.view.get_scale().x
			most = minf(most, maxf(smoothstep(EARSHOT, EARSHOT * 1.1, gap), smoothstep(HUSH - BLINK, HUSH, hit.age)))
	return most


# Nothing keeps the news quiet, so two who go down together both get theirs. Nor whose sword is gone.
func _shown(mark: Mark) -> float:
	return mark.whole if mark.news > 0.0 or mark.exposed else minf(mark.whole, _hush(mark.box(), mark.id))


# Whether anyone still in the fight, or their marker, is in this part of the screen.
func anyone_in(area: Rect2) -> bool:
	return series.fighters.any(func(body: Fighter) -> bool:
		return _in_play(body) and (area.intersects(_space(body)) or area.intersects(_marks[body.id].box())))


# Whom everybody looks at once a map is over: whoever has won it and whoever has only just gone down, as much of them as is on
# the screen.
func spotlight() -> Array[Rect2]:
	var spaces: Array[Rect2] = []
	for body: Fighter in series.fighters:
		var mark := _marks[body.id]
		var space := Rect2()
		if body.hp > 0 and body.side == series.round_winner:
			space = _reach(body).merge(mark.box()).grow(LIFT)
			if not body.ground and not arena.lies:
				space = space.merge(Rect2(space.position + arena.view.basis_xform(Vector2(0, FALLS * body.down)), space.size))
		elif body.hp <= 0 and mark.news > 0.0:
			space = mark.box().merge(_patch(mark.feet - Vector2(0, 16 * mark.down), Vector2(13, 20)))
		space = space.intersection(Rect2(Vector2.ZERO, SCREEN))
		if space.has_area():
			spaces.append(space)
	return spaces


func tick(dt: float) -> void:
	time += dt
	for puff: Puff in _puffs:
		puff.age += dt
	_puffs = _puffs.filter(func(puff: Puff) -> bool: return puff.age < GREETS)
	for hit: Hit in _hits:
		hit.age += dt
	_hits = _hits.filter(func(hit: Hit) -> bool: return hit.age < HUSH)
	# What series.gd leaves of a freeze can be next to nothing, and that's over.
	var frozen := series.freeze > 0.0001
	for body: Fighter in series.fighters:
		var mark := _marks[body.id]
		var waits := mark.late > 0.0
		var passed := 0.0 if waits and frozen else dt
		mark.tick(passed, still)
		mark.late = maxf(0.0, mark.late - passed)
		mark.news = maxf(0.0, mark.news - passed)
		mark.fresh *= exp(-dt * 22.0)
		if waits and not mark.late:
			_show_out(body, mark)
		mark.exposed = body.hp > 0 and body.sword != null and not body.sword.in_hand()
		if body.hp > 0:
			_follow(body, mark, dt)
		else:
			# While the rock goes round there's no telling where they'll lie.
			mark.stays = series.waits(body) and not arena.turn
			if not waits:
				mark.gone += dt
	_place(dt)
	if series.job:
		_make_way(dt)
	queue_redraw()


# The blow is over, so now it shows who's out. If their partner can bring them back that isn't the end yet, and a small skull says whose
# bar they're lying on. Otherwise a big one says who did it, wherever there's room for it.
func _show_out(body: Fighter, mark: Mark) -> void:
	if series.waits(body):
		mark.sits = true
		mark.by = -1
		mark.news = 0.0
		mark.seen = 1.0
	elif not _in_play(body):
		# The blow has sent everyone off by now, so it's clearer where that is.
		_find_room(mark)
	if not still:
		# It grows to its size and never past it, or it would be in somebody's way after all.
		mark.fresh = 1.0


func _is_there(mark: Mark) -> bool:
	return mark.stays or mark.whole > 0.0 if mark.sits else mark.gone < DOWN


# Before the controls open. It's the time to find yourself.
func _waiting() -> bool:
	return series.phase == Series.Phase.READY and series.clock < series.queue_opens_at()


# Whether it's sudden death, where even somebody with a sword in their hand has only one hit left.
func _one_hit() -> bool:
	return series.rules.disarms and not series.timed and series.phase == Series.Phase.PLAY and series.elapsed >= series.sudden


# Everything the marker of a living fighter shows.
func _follow(body: Fighter, mark: Mark, dt: float) -> void:
	mark.feet = _feet(body)
	mark.down = body.down
	# It goes up faster than it comes back. A dive itself is too fast for the others to make way. An empty hand comes down as
	# soon as they do something else with it, or somebody knocks them over.
	var bracing := _bracing(body)
	var doomed := _one_hit()
	if body.sword and body.sword.in_hand() and (not body.other or body.other.in_hand()):
		# They have it back already, so it's no news any more, unless the bell has just called it home. Somebody with two may
		# still hold one of them.
		mark.taken = minf(mark.taken, Marker.LEAVES)
		if not doomed:
			mark.news = minf(mark.news, SHRINK)
	mark.robbed = 0.0 if bracing or body.dash > 0.0 or body.daze > 0.0 or body.knee > 0.0 else maxf(0.0, mark.robbed - dt)
	var raised := bracing or mark.robbed > 0.0
	var posing := raised and not (body.diving and body.hang <= 0.0)
	mark.brace = move_toward(mark.brace, float(raised), 1.0 if still else dt / (0.06 if raised else 0.2))
	mark.room = move_toward(mark.room, float(posing), 1.0 if still else dt / (0.06 if posing else 0.2))
	mark.tall = lerpf(TALL, GRASP, mark.brace) * lerpf(1.0, NEARER, arena.leant)
	var was := mark.holds
	# Once one hit is the end for everybody, all of them have the skull, with a sword or without.
	mark.holds = Marker.Holds.SWORD if body.sword.golden else Marker.Holds.DOOM if doomed \
		else Marker.Holds.FISTS if mark.exposed else Marker.Holds.NOTHING
	if mark.holds != was and mark.holds in [Marker.Holds.FISTS, Marker.Holds.DOOM] and not still:
		mark.bump = 0.6
	mark.named = maxf(0.0, mark.named - dt)
	# Only people need to know when they can dash again.
	var ready := body.recharge <= 0.0 or not _human(body)
	if ready and not mark.rim:
		mark.flash = Marker.FLASH
	mark.rim = ready


# How close the camera is, from 0 to 1. Markers get a little smaller as it pulls back, though never
# as fast as the fighters.
func _near() -> float:
	return clampf(inverse_lerp(0.5, 1.0, arena.view.get_scale().x), 0.0, 1.0)


func _size(mark: Mark, dt := INF) -> void:
	mark.zoom = lerpf(FAR, 1.0, _near()) * _popped(mark) * lerpf(1.0, Marker.SNUG, mark.tight) \
		* lerpf(1.0, NEWS, smoothstep(0.0, SHRINK, mark.news)) * (SMALL if mark.sits else 1.0)
	mark.grow = lerpf(1.0, BIG, smoothstep(0.0, SHRINK, mark.named))
	mark.measure(dt)


# How much of its size a marker has that just came up somewhere else.
static func _popped(mark: Mark) -> float:
	return 1.0 - 0.6 * mark.fresh


# Where someone else is in the place of a marker, or about to be, only a small stone is left of it.
func _draw_in(body: Fighter, mark: Mark, hang: Vector2, dt: float) -> void:
	var way := hang.normalized()
	var more := mark.full - mark.half
	var middle := mark.head + hang + way * lerpf(more.y, more.x, absf(way.x))
	var area := Rect2(middle - mark.full, mark.full * 2.0).grow(AWAY if mark.calm > 0.0 else -TOUCH)
	mark.calm = maxf(0.0, mark.calm - dt)
	for other: Fighter in series.fighters:
		if other == body or not _in_play(other):
			continue
		var figure := _figure(other)
		var ahead := _drift(other, SOONER) - _drift(body, SOONER)
		if area.intersects(figure) or area.intersects(Rect2(figure.position + ahead, figure.size)):
			mark.calm = CALM
			# They have found themselves by now.
			mark.named = minf(mark.named, SHRINK)
	var goal := float(mark.calm > 0.0)
	mark.tight = goal if still else move_toward(mark.tight, goal, dt / (DRAW_IN if goal else COME_OUT))


# How far from the head a marker hangs when nobody is near: beyond it, or beyond the feet where the screen ends over the
# head. It takes the side where it'll fit once it has its whole size, or it would have to go back.
func _hang(mark: Mark) -> Vector2:
	var way := arena.view.basis_xform(Vector2(0, -mark.down)).normalized()
	mark.head = pin(mark.feet - Vector2(0, mark.tall * mark.down))
	var whole := mark.half / _popped(mark)
	var beyond := way * lerpf(LIFT + whole.y, whole.x + 8.0, absf(way.x))
	var tip := mark.head.y + beyond.y + signf(way.y) * whole.y
	var edge := Spread.EDGE + (10.0 if mark.low else 0.0)
	mark.low = tip < edge or tip > SCREEN.y - edge
	if mark.low:
		return _off_beams(mark, pin(mark.feet) - way * (LIFT + mark.half.y) - mark.head)
	return _off_beams(mark, way * lerpf(LIFT + mark.half.y, mark.half.x + 8.0, absf(way.x)))


# From there just far enough to the side that it doesn't cover the beam in their hand. That one is ahead of them when they point up.
func _off_beams(mark: Mark, hang: Vector2) -> Vector2:
	var body := _body(mark.id)
	if not beams.is_valid() or not body.sword or not body.sword.in_hand() or body.slashing():
		return hang
	var ends: PackedVector2Array = beams.call(mark.id)
	for i: int in range(0, ends.size(), 2):
		var beam := ends[i + 1] - ends[i]
		var way := beam.normalized()
		var aside := way.orthogonal()
		var from := mark.head + hang - ends[i]
		var along := from.dot(way)
		var reach := mark.half.dot(way.abs())
		var off := from.dot(aside)
		var needs := mark.half.dot(aside.abs()) + SHINES
		if along + reach > 0.0 and along - reach < beam.length() and absf(off) < needs:
			hang += aside * ((needs if off >= 0.0 else -needs) - off)
	return hang


# Hangs the marker of everyone still in the fight beyond their head, then keeps those off each other. The
# markers of whoever is out fit in around them, so they never push a living one away.
func _place(dt: float) -> void:
	var rows: Array[Spread.Row] = []
	for body: Fighter in series.fighters:
		if not _in_play(body):
			continue
		var mark := _marks[body.id]
		_size(mark, dt)
		var below := mark.low
		mark.hang = _hang(mark)
		var swaps := mark.placed and mark.low != below
		if swaps and not still:
			# On its way to the other side it would cross their face, so it goes and pops up there.
			mark.fresh = 1.0
			_size(mark, 0.0)
			mark.hang = _hang(mark)
		_draw_in(body, mark, mark.hang, dt)
		# Under the feet it doesn't move while they put an arm up.
		mark.jumps = still or not mark.placed or swaps or (mark.low and mark.brace > 0.0)
		mark.home = mark.home.lerp(mark.hang, 1.0 if mark.jumps else 1.0 - exp(-dt * 22.0))
		mark.placed = true
		mark.owner = pin(_middle(body))
		mark.out = 1 if mark.home.y > 1.0 else -1
		rows.append(mark)
		if mark.room > 0.0:
			rows.append(_reserve(mark.pose, _pose(body), mark.room))
		if body.diving and _lands(body):
			rows.append(_reserve(mark.landing, _landing(body), mark.brace))
	_clear_out(dt)
	_spread.settle(rows, -arena.down, SCREEN)
	var blows: Array[Rect2] = []
	var ways := PackedVector2Array()
	for body: Fighter in series.fighters:
		if _striking(body):
			blows.append(_blow(body))
		if body.slashing():
			ways.append_array(_way_of(body))
	for body: Fighter in series.fighters:
		var mark := _marks[body.id]
		var hides := false
		var least := GHOST
		if mark.tight > 0.0:
			mark.near = _way_to(body, mark)
		mark.waits = LINGERS if _in_way(mark.box(), ways) else maxf(0.0, mark.waits - dt)
		var whole := 0.0 if mark.late else 1.0 if mark.exposed else float(mark.stays) if mark.sits \
			else 0.0 if mark.waits > 0.0 else _room_for(body, mark.box(), blows)
		var warned := whole == FAINT
		if warned:
			whole = FAINT_STONE
		mark.whole = whole if mark.exposed else move_toward(mark.whole, whole, dt / BLINK)
		if body.hp > 0:
			mark.dart = _aim(body, mark, dt)
			var crowded := series.fighters.any(func(other: Fighter) -> bool:
				return other != body and other.hp > 0 and _space(other).has_point(mark.dart))
			var tip := Rect2(mark.dart, Vector2.ZERO).grow(8.0)
			var clear := 0.0 if _in_way(tip, ways) else minf(GHOST if crowded else 1.0, _room_for(body, tip, blows))
			mark.dart_seen = move_toward(mark.dart_seen, clear, dt / (0.05 if clear < mark.dart_seen else 0.12))
		elif _is_there(mark):
			_size(mark, dt)
			if mark.sits:
				mark.at = _beside_bar(body, mark)
			else:
				var hang := _hang(mark)
				mark.out = 1 if hang.y > 1.0 else -1
				_put_down(mark, hang + mark.aside)
				hides = _slip(mark, dt)
				if hides and mark.news > 0.0 and mark.seen <= BEHIND + 0.05 and fmod(mark.told, TRIES) < dt:
					_find_room(mark)
				if hides:
					least = BEHIND
				_put_down(mark, hang + mark.aside)
			# Markers don't dim a skull, because they lie on top.
			hides = hides or series.fighters.any(func(other: Fighter) -> bool: return _hides_warning(other, mark.box()))
		# In front of a warning only the stone stays, and what somebody has become.
		var seen := minf(least if hides else 1.0, FAINT / FAINT_STONE if warned and not mark.lasts() else 1.0)
		mark.seen = 1.0 if mark.exposed else move_toward(mark.seen, seen, dt / 0.12)


# At the left end of the bar somebody lies on, or at the right one where the screen ends.
func _beside_bar(body: Fighter, mark: Mark) -> Vector2:
	var middle := Beds.middle(body, series)
	var end := Vector2((Series.BESIDE.x if arena.lies else body.berth) + PAST, 0)
	var left := pin(middle - end)
	return left if left.x >= mark.half.x else pin(middle + end)


# Hangs everyone's marker, and those that would lie on somebody in a scrum around all of them. The ones of whoever has lost
# their sword choose first, because they need the most room.
func _clear_out(dt: float) -> void:
	var bodies: Dictionary[int, Rect2] = {}
	var places: Dictionary[int, Rect2] = {}
	var taken: Array[Rect2] = []
	var faces: Array[Rect2] = []
	var inside: Array[Mark] = []
	if _marks.any(func(mark: Mark) -> bool: return mark.calm > 0.0):
		for body: Fighter in series.fighters:
			if _in_play(body):
				var posing := _raises(body)
				bodies[body.id] = _reach(body)
				taken.append(bodies[body.id])
				faces.append(bodies[body.id] if posing else _face(body))
				if body.diving and _lands(body):
					taken.append(_landing(body))
					faces.append(_landing(body))
		for id: int in bodies:
			var mark := _marks[id]
			var half := mark.snug if mark.calm > 0.0 else mark.full
			places[id] = Rect2(mark.head + mark.hang - half, half * 2.0)
		for id: int in bodies:
			var mark := _marks[id]
			if mark.calm > 0.0 and (_meets(places[id], bodies.values()) or _mixed_up(id, places[id], bodies, places) > MIXED):
				inside.append(mark)
			else:
				taken.append(places[id])
				faces.append(places[id])
	var stones: Dictionary[int, Rect2] = places.duplicate()
	for mark: Mark in inside:
		stones.erase(mark.id)
	var steps: Dictionary[int, Vector2] = {}
	for bare: bool in [true, false]:
		for mark: Mark in inside:
			if mark.exposed == bare:
				var place := places[mark.id]
				var step := _way_out(mark, place, bodies, taken, stones)
				if step == Vector2.INF:
					step = _way_out(mark, place, bodies, faces, stones)
				steps[mark.id] = step if step != Vector2.INF else Vector2.ZERO
				place.position += steps[mark.id]
				stones[mark.id] = place
				taken.append(place)
				faces.append(place)
	for body: Fighter in series.fighters:
		if _in_play(body):
			var mark := _marks[body.id]
			mark.goal = steps.get(mark.id, Vector2.ZERO)
			mark.aside = mark.aside.lerp(mark.goal, 1.0 if mark.jumps else 1.0 - exp(-dt * 22.0))
			mark.at = mark.head + mark.home + mark.aside


# The shortest way from there to a place where a small stone covers nothing of that, or INF if there is none. It would
# rather stay on the side it's on, and closer to its own fighter than to anyone else.
func _way_out(mark: Mark, from: Rect2, bodies: Dictionary[int, Rect2], taken: Array[Rect2], stones: Dictionary[int, Rect2]) -> Vector2:
	var most := OUTSIDE + from.size.x * 0.5
	var across: Array[float] = [0.0]
	var along: Array[float] = [0.0]
	for space: Rect2 in taken:
		for x: float in [space.position.x - Spread.SIDE - from.end.x, space.end.x + Spread.SIDE - from.position.x]:
			if absf(x) < most:
				across.append(x)
		for y: float in [space.position.y - Spread.SIDE - from.end.y, space.end.y + Spread.SIDE - from.position.y]:
			if absf(y) < most:
				along.append(y)
	var best := Vector2.INF
	var least := INF
	for x: float in across:
		for y: float in along:
			if maxf(absf(x), absf(y)) >= least:
				continue
			var step := Vector2(x, y)
			var far := step.length()
			var cost := far + step.distance_to(mark.goal) * LOYAL
			if cost >= least or far > most:
				continue
			var place := Rect2(from.position + step, from.size)
			if not Rect2(Vector2.ZERO, SCREEN).encloses(place) or _meets(place, taken):
				continue
			cost += _mixed_up(mark.id, place, bodies, stones)
			if cost < least:
				least = cost
				best = step
	return best


# How much a place looks as if the stone there belonged to somebody else: how much closer it is to one of them, and
# how far it's on the wrong side of their stone.
static func _mixed_up(id: int, place: Rect2, bodies: Dictionary[int, Rect2], stones: Dictionary[int, Rect2]) -> float:
	var near := _apart(place, bodies[id])
	var closer := 0.0
	var swapped := 0.0
	for other: int in bodies:
		if other == id:
			continue
		closer = maxf(closer, minf(near - _apart(place, bodies[other]), CLOSER))
		if stones.has(other):
			var gap := bodies[id].get_center() - bodies[other].get_center()
			var wrong := (stones[other].get_center() - place.get_center()).dot(gap.normalized())
			swapped = maxf(swapped, minf(wrong * WRONG, SWAPPED) * minf(gap.length() / CLOSER, 1.0))
	return closer + swapped


# How far it is from the middle of a stone to its own fighter, or to the first face of someone else on the way.
func _way_to(body: Fighter, mark: Mark) -> float:
	var from := mark.stone()
	var way := (mark.owner - from).normalized()
	var far := _enters(from, way, _stretch(body) if _flat(body) else _figure(body))
	for other: Fighter in series.fighters:
		if other != body and _in_play(other):
			far = minf(far, _enters(from, way, _face(other)))
	return far


# How far it is from there that way to this part of the screen, or INF if it isn't on the way.
static func _enters(from: Vector2, way: Vector2, area: Rect2) -> float:
	var first := 0.0
	var last := INF
	for axis: int in 2:
		if is_zero_approx(way[axis]):
			if from[axis] < area.position[axis] or from[axis] > area.end[axis]:
				return INF
			continue
		var one := (area.position[axis] - from[axis]) / way[axis]
		var other := (area.end[axis] - from[axis]) / way[axis]
		first = maxf(first, minf(one, other))
		last = minf(last, maxf(one, other))
	return first if first <= last else INF


static func _meets(place: Rect2, spaces: Array) -> bool:
	for space: Rect2 in spaces:
		if space.intersects(place):
			return true
	return false


# How much air there is between two parts of the screen.
static func _apart(one: Rect2, other: Rect2) -> float:
	return ((one.get_center() - other.get_center()).abs() - (one.size + other.size) * 0.5).max(Vector2.ZERO).length()


# A skull gets out of the way of whoever is still fighting and of their marker: away from the ground, or to the side if that's
# much closer or the screen ends there. Returns whether it's in front of anyone.
func _slip(mark: Mark, dt: float) -> bool:
	var hides := false
	var box := mark.box()
	var edge := mark.half.y + Spread.EDGE
	for body: Fighter in series.fighters:
		if not _in_play(body):
			continue
		var figure := _figure(body)
		hides = hides or box.intersects(figure)
		var space := figure.merge(_marks[body.id].box()).grow(CLEAR)
		if not box.intersects(space):
			continue
		space.position += _drift(body, DODGES)
		var up := minf(0.0, space.position.y - box.end.y) if mark.out < 0 else maxf(0.0, space.end.y - box.position.y)
		var left := minf(0.0, space.position.x - box.end.x)
		var right := maxf(0.0, space.end.x - box.position.x)
		var side := left if -left < right else right
		var ends := mark.at.y + up < edge or mark.at.y + up > SCREEN.y - edge
		var step := Vector2(side, 0) if ends or absf(side) * 1.5 < absf(up) else Vector2(0, up)
		mark.aside = (mark.aside + step * (1.0 if still else 1.0 - exp(-dt * SLIP))).clamp(-Vector2(ASIDE, HIGH), Vector2(ASIDE, HIGH))
	return hides


# A place no marker hangs in, or part of it while the room for it opens or closes.
static func _reserve(row: Spread.Row, space: Rect2, share: float) -> Spread.Row:
	row.at = space.get_center()
	row.half = space.size * 0.5 * share
	return row


# The way across the screen from somebody to their own sword while nobody holds it, to the nearer one of two.
func _to_sword(body: Fighter) -> Vector2:
	var way := Vector2.ZERO
	if body.hp > 0 and body.sword and not body.sword.in_hand():
		for sword: Sword in [body.sword, body.other]:
			if sword and not sword.in_hand() and not sword.golden:
				var gap := pin(Fall.seen(sword)) - pin(_middle(body))
				if not way or gap.length_squared() < way.length_squared():
					way = gap
	return way


# Where the arrows to their sword are, or would be if they had lost it. They go around the marker.
func _aim(body: Fighter, mark: Mark, dt: float) -> Vector2:
	var middle := pin(_middle(body))
	var lost := _to_sword(body)
	var way := lost.normalized() * arena.view.get_scale().x if lost else arena.view.basis_xform(body.aim)
	var away := way.length() * ARM + REACH
	way = way.normalized()
	var past := 0.0
	var box := mark.box().grow(AROUND)
	if box.has_point(middle + way * away):
		# Out to where this way leaves the marker.
		var corner := Vector2(box.end.x if way.x > 0.0 else box.position.x, box.end.y if way.y > 0.0 else box.position.y) - middle
		past = minf(corner.x / way.x if way.x else INF, corner.y / way.y if way.y else INF) - away
	mark.past = past if still else lerpf(mark.past, past, 1.0 - exp(-dt * 22.0))
	away += mark.past
	return (middle + way * away).clamp(Vector2(12, 12), SCREEN - Vector2(12, 12))


func _draw() -> void:
	if not series or not arena:
		return
	_signs()
	for body: Fighter in series.fighters:
		if _in_play(body) and _human(body):
			_arrival(body)
			_dart(body, _marks[body.id])
	for puff: Puff in _puffs:
		_float(puff)
	for body: Fighter in series.fighters:
		var mark := _marks[body.id]
		if not _in_play(body) and _is_there(mark):
			mark.draw(self, _shown(mark) * (1.0 if mark.sits else 1.0 - smoothstep(0.6, 1.0, mark.gone / DOWN)))
	# Last, so nothing ever hides the marker of someone still in the fight.
	for body: Fighter in series.fighters:
		if _in_play(body):
			_marks[body.id].draw(self, _shown(_marks[body.id]))


func _float(puff: Puff) -> void:
	var share := puff.age / GREETS
	var seen := 1.0 - smoothstep(0.6, 1.0, share)
	var rise := 0.0 if still else 1.0 - pow(1.0 - share, 3.0)
	var zoom := 1.0 if still else 1.0 + 0.6 * exp(-puff.age * 22.0)
	var mark := _marks[puff.who]
	var at := mark.at + Vector2(0, mark.out * (mark.half.y + GREETING * 0.5 + 5.0 + 4.0 * rise))
	var half := Type.width(puff.words, GREETING) * 0.5 + 6.0
	at.x = clampf(at.x, half, SCREEN.x - half)
	at.y = clampf(at.y, GREETING, SCREEN.y - GREETING)
	seen *= _hush(Rect2(at, Vector2.ZERO).grow(GREETING * 0.5))
	draw_set_transform_matrix(Transform2D(Vector2(zoom, 0), Vector2(-Pen.LEAN * zoom, zoom), at))
	Type.draw(self, puff.words, Vector2(0, -GREETING * 0.5), GREETING, Color(Look.PAPER, seen), Type.MID, GREETING * 0.12, Color(Look.INK, seen))
	draw_set_transform_matrix(Transform2D.IDENTITY)


# Two arrows on the way from somebody to the sword they've lost.
func _dart(body: Fighter, mark: Mark) -> void:
	var lost := _to_sword(body)
	if not lost or series.phase > Series.Phase.PLAY or _waiting():
		return
	var left := lost.length() - mark.dart.distance_to(pin(_middle(body)))
	var strong := mark.dart_seen * _hush(Rect2(mark.dart, Vector2.ZERO)) * clampf(inverse_lerp(THERE.x, THERE.y, left), 0.0, 1.0)
	for i: int in 2 if strong > 0.0 else 0:
		var lit := strong * (1.0 if still else 0.72 + 0.28 * sin(time * 7.0 - i * 1.6))
		var place := Transform2D(lost.angle(), Vector2.ONE * LEADS, 0, mark.dart + lost.normalized() * FOLLOWS * i)
		draw_mesh(_darts[body.id], null, place, Color(1, 1, 1, lit))
		draw_mesh(_dart_core, null, place, Color(1, 1, 1, lit))


# Your own shape closes in on your fighter and lands as the controls open.
func _arrival(body: Fighter) -> void:
	var share := -1.0
	if series.phase == Series.Phase.READY:
		share = series.clock / series.queue_opens_at()
	elif body.entry > 0.0 and series.timed:
		# Where they get up again, a skull has shown until now where that would be.
		share = 1.0 - body.entry / Fighter.ENTRY_TIME
	elif series.phase == Series.Phase.PLAY and series.elapsed < 0.25:
		share = 1.0 + series.elapsed
	if share < 0.0 or share > 1.25 or still:
		return
	var at := pin(_middle(body))
	var closing := minf(share, 1.0)
	var size := lerpf(190.0, 34.0, 1.0 - pow(1.0 - closing, 2.2))
	var seen := smoothstep(0.0, 0.25, share) * (1.0 - smoothstep(1.0, 1.25, share))
	if share > 1.0:
		size += 60.0 * (share - 1.0)
	var stone := Badge.ring(body.id, at, size)
	var wide := lerpf(3.0, 5.0, closing)
	var sheet := Pen.Sheet.new(self)
	sheet.frame(stone, Color(Look.INK, 0.7 * seen), wide + 3.0)
	sheet.frame(stone, Color(Look.CREW[body.id][0], seen), wide)
	sheet.draw(self)


# While nobody has it, a sign says where the golden sword is.
func _signs() -> void:
	var job := series.job
	if series.mode == Series.Mode.PAY and not job.carrier and not job.sword.hot:
		_sign(job.cash, Icon.CROWN if Rays.crowned() else Icon.SWORD)


func _over_gold() -> Vector2:
	return _perch(series.job.cash, 44.0)


# Fighters come first: a sign is gone before anyone gets behind it, and comes back once they've left. What it's
# for shows on the thing itself.
func _make_way(dt: float) -> void:
	_held = _over_gold()
	var area := Rect2(_held, Vector2.ZERO).grow(STONE)
	var near := NEARBY.y if _hides else NEARBY.x
	_hides = series.fighters.any(func(body: Fighter) -> bool: return _in_play(body) and _gap(area, _path(body)) < near)
	var goal := 0.0 if _hides else 1.0
	_sign_seen = goal if still else move_toward(_sign_seen, goal, dt / (BLINK if _hides else AGAIN))


# The part of the screen a fighter covers now or in a moment.
func _path(body: Fighter) -> Rect2:
	var space := _space(body)
	var way := Vector2(0, DROP * body.down) if body.diving else body.velocity * AHEAD
	return space.merge(Rect2(space.position + arena.view.basis_xform(way), space.size))


static func _gap(a: Rect2, b: Rect2) -> float:
	return (a.position - b.end).max(b.position - a.end).max(Vector2.ZERO).length()


# It points at whatever is there, which may be off the screen or behind the score.
func _sign(at: Vector2, words: String) -> void:
	var stop := pin(at)
	var way := arena.view.basis_xform(Vector2(0, arena.down)).normalized()
	if not Rect2(Vector2.ZERO, SCREEN).has_point(stop) or way.dot(stop - _held) < -STONE:
		way = _held.direction_to(stop)
	# It gets out of the way of any marker in front of it.
	var space := Rect2(_held, Vector2.ZERO).grow(STONE)
	var hidden := 0.0
	for body: Fighter in series.fighters:
		if _in_play(body):
			hidden += space.intersection(_marks[body.id].box()).get_area()
	var seen := _sign_seen * _hush(space) * (1.0 - FADE * clampf(hidden / 260.0, 0.0, 1.0))
	var held := _held
	if not still:
		held -= way * (1.5 + 1.5 * sin(time * 5.0))
	var arrow := Transform2D(way.angle() - PI * 0.5, Vector2.ZERO)
	var plain := Color(1, 1, 1, seen)
	var strong := Color(Look.GOLD[1], seen)
	draw_set_transform(held)
	if way:
		draw_mesh(_arrow_edge, null, arrow, plain)
	draw_mesh(_stone_edge, null, Transform2D.IDENTITY, plain)
	if way:
		draw_mesh(_arrow, null, arrow, strong)
	draw_mesh(_stone, null, Transform2D.IDENTITY, plain)
	draw_mesh(_stone_rim, null, Transform2D.IDENTITY, strong)
	if words == Icon.SWORD:
		draw_mesh(_blade, null, Transform2D.IDENTITY, plain)
	else:
		Type.draw(self, words, Vector2(0, -STONE * 0.49), STONE * 0.98, strong, Type.MID)
	draw_set_transform_matrix(Transform2D.IDENTITY)


# Where on screen the sign for something this tall hangs, in world pixels. Near the edge of the screen it waits there, and it stays
# below the score.
func _perch(at: Vector2, top: float) -> Vector2:
	var rise := arena.view.basis_xform(Vector2(0, -arena.down))
	var margin := Vector2.ONE * (STONE + 14.0)
	var held := (pin(at) + rise * top + rise.normalized() * (5.0 + STONE + POINT)).clamp(margin, SCREEN - margin)
	if SCORE.grow(STONE).has_point(held):
		held.y = SCORE.end.y + STONE + 2.0
	return held
