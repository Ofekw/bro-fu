extends Node2D
## What the HUD pins to the fight: everyone's marker, where their next shot goes, and signs
## for whatever is worth running to.
##
## It draws again every tick, so shapes that don't change are cut once and kept.

const Answer = preload("res://game/ui/answer.gd")
const Alarm = preload("res://game/view/rally.gd")
const Arena = preload("res://game/arena.gd")
const Badge = preload("res://game/ui/badge.gd")
const BroFu = preload("res://game/bro_fu.gd")
const Controls = preload("res://game/controls.gd")
const Fall = preload("res://game/view/fall.gd")
const Fighter = preload("res://game/fighter.gd")
const Grave = preload("res://game/grave.gd")
const Icon = preload("res://game/ui/icons.gd")
const Lean = preload("res://game/view/lean.gd")
const Look = preload("res://game/view/look.gd")
const Marker = preload("res://game/ui/marker.gd")
const Objective = preload("res://game/objective.gd")
const Pen = preload("res://game/ui/pen.gd")
const Powers = preload("res://game/powers.gd")
const Rally = preload("res://game/rally.gd")
const Rays = preload("res://game/view/crew/rays.gd")
const Series = preload("res://game/series.gd")
const Spread = preload("res://game/ui/spread.gd")
const Sword = preload("res://game/sword.gd")
const Traces = preload("res://game/view/traces.gd")
const Type = preload("res://game/ui/type.gd")

const SCREEN := Vector2(1280, 720)
# Where the score sits during a fight, at its widest. Signs hang below it, and nobody's skull lands on it.
const SCORE := Rect2(330, 0, 620, 57)
# From the feet to just over the tallest fighter's head, in world pixels, and what that is for a head
# hopping about on its own, for the ground that bulges over someone and for a hand that sticks out of it.
const HEAD := 46.0
const BALL := 26.0
const HEAP := 24.0
const HAND := 48.0
# The bros of the sword game are taller than the robots, and none of them is taller than this.
const BRO := 62.0
# The same while someone winds up or dives, because their fist or their arms go up, or with an arm up for The
# Bro-Fu, and half the room they need from side to side.
const RAISED := 70.0
const SALUTE := 82.0
const BROAD := 24.0
# How far up a bro's arm gets, and how long it stays there after the sword that somebody has just knocked out of his hand.
const GRASP := 76.0
const ROBBED := 0.6
# How long it says who did that. The whole marker is bigger for that long.
const TAKEN := 0.9
# Half the room for the line of a punch or a dive.
const ARROW := 15.0
# How much taller they show from above, while the canyon lies on its back.
const NEARER := 1.12
# From there to the near edge of a marker, on screen.
const LIFT := 6.0
# The gap between a marker and the button that hangs beyond it, how far an arm comes up out of the ground from
# the middle of whoever would stand there, and how far to each side the line between two arms counts.
const BEYOND := 5.0
const DUG_OUT := 26.0
const LINE := 6.0
# A marker's size with the camera all the way back, and its stone's while a fight or a return begins.
const FAR := 0.8
const BIG := 1.6
# How long a marker stays where its fighter went down, how far it may move from there so it hides nobody who is still
# fighting, to the side and away from the ground, and the gap it leaves beside them.
const DOWN := 1.1
const ASIDE := 110.0
const HIGH := 190.0
const CLEAR := 6.0
# How solid a kit stays over a shot, a skull over someone's marker, and one over somebody still fighting.
const HIDDEN := 0.75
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
# The acrobat's hair stands out of a head on its own, and so does an arm for The Bro-Fu. How far the middle of everything
# up to its tips is from the middle of the head then, and half its size. The same for the fist.
const ACROBAT := 3
const HAIR := 13.0
const LOCKS := 27.0
const ALONE := 30.0
const MITT := 13.0
# How fast a skull gets out of the way of someone still fighting, as a share of the way each second. It looks this far ahead for
# where they'll be, when it picks its place and while it gets out of the way. One that's news and hides somebody all the same
# picks another place, this often.
const SLIP := 22.0
const PLANS := 0.18
const DODGES := 0.12
const TRIES := 0.1
# How long a big stone takes to get back to its usual size.
const SHRINK := 0.16
# How solid a marker's shots stay over any of the warnings above, and its stone, which hides so little of them.
const FAINT := 0.4
const FAINT_STONE := 0.85
# Around a blow, nothing pinned to the fight shows, so the screen belongs to the fist, the boots or the shot,
# whoever they hit and the blood. It starts this long before a fist or boots can hit, and with boots this far
# below the middle of whoever dives. After a knockout, or a shield that broke, it lasts this long and reaches
# this far, in world pixels.
const EARLY := 0.07
const DROP := 80.0
const HUSH := 0.35
const HUSH_SHIELD := 0.2
const EARSHOT := 90.0
# A marker comes and goes within this time. Any slower, and what's left of it looks like dirt.
const BLINK := 0.06
# How far beside where they aim somebody raises the blade for a slash, and how long it takes until nothing of one can be seen any
# more. Whatever hung there stays away until then.
const RAISED_BY := 1.65
const LINGERS := 0.08
# Whoever is out goes without a marker for the blow itself. Then it's news, so for this long it's this much bigger. If the gold
# did it, it's even bigger and stays that way, because whoever threw that is far away.
const APART := 3.0 / 60.0
const FRESH := 0.6
# With swords everything stands still for the cut, then the blood comes, and this long after that the skull. So first you see
# what happened and then who did it.
const SPLASH := 6.0 / 60.0
const NEWS := 1.5
const RICH := 1.75
# What goes beside their skull if whoever or whatever did it may not be there to see.
const CAUSES := {&"beam": Icon.BRO, &"rally": Icon.RETURN, &"rock": Icon.FALL, &"roll": Icon.BOULDER, &"blast": Icon.DYNAMITE, &"bite": Icon.JAWS, &"gold": Icon.GOLD}
# How much air a marker leaves round the beam in its own fighter's hand, so that everybody sees where the next slash goes.
const SHINES := 5.0
# How far out the aim dart flies: past the fighter in world pixels, then a gap on screen. It goes
# around the marker with this much air, and a shot knocks it back.
const ARM := 24.0
const REACH := 30.0
const AROUND := 9.0
# Slower than this they stand still.
const STANDS := 60.0
const RECOIL := 10.0
# Without a sword it points at theirs instead: a pair of arrows with a light that runs along them. How big they are and how
# far apart. A sword nearby shines brightly enough on its own, so they go out this close to it and come back this far away.
const LEADS := 1.35
const FOLLOWS := 13.5
const THERE := Vector2(110.0, 170.0)
# How long a sign says what somebody has just picked up, until its icon lands beside their stone: see game/ui/herald.gd.
const FLIGHT := 1.28
# How far the ring around someone who can catch a hopping head is from their middle, in world pixels.
const CATCH := 34.0
# Signs, how long the gong rings, how far over the piñata its sign hangs and how big the sign is once the
# prize is flying about.
const STONE := 16.0
const POINT := 10.0
const RING := 0.7
const OVER := 5.0
const LOOSE := 1.25
# How much of a sign goes when a marker is in front of it. The loose prize stays plain, because that's when
# everyone is after it.
const FADE := 0.65
const FADE_LOOSE := 0.25
# A sign goes once anyone is this near on screen, and comes back once they're this far. It looks this many seconds
# ahead, and takes this long to come back.
const NEARBY := Vector2(6, 16)
const AHEAD := 0.06
const AGAIN := 0.2
# An arrow says which way to push for someone: its outline when it points right, half its size, and how long it takes to come and
# to go. Then half the size of the stone of whoever backs them.
const POINTS := [Vector2(-1.0, -0.44), Vector2(-0.06, -0.44), Vector2(-0.06, -1.04), Vector2(1.04, 0.0),
	Vector2(-0.06, 1.04), Vector2(-0.06, 0.44), Vector2(-1.0, 0.44)]
const POINTER := 15.0
const COMES := 0.18
const GOES := 0.1
const BACKER := 13.0
# How much of all that shows while somebody else is wherever it could go, and how long it takes to change its place.
const VEILED := 0.3
const MOVES := 0.08
# Half the size of the shot they get for it, and of the sign with its plus.
const EXTRA := 13.0
const PLUS := Vector2(18.0, 14.0)
# On the next map, how long that sign stays with whoever won, how long it flies to the one who backed them, how high it goes on the
# way and how much of that way its tail lags. When it has been over their marker for long enough, how long it takes to drop into
# their gun and how long that glows.
const RESTS := 0.25
const CROSSES := 0.4
const ARCS := 60.0
const LAGS := 0.4
const LINKS := 12
const HANGS := 1.6
const DROPS := 0.16
const SETTLES := 0.35
# Once somebody takes over a fighter in the middle of a match, how long their stone is big and shows what they play with, and
# how big that is.
const GREETS := 1.5
const GREETING := 26.0
# How long everybody's stone is big once the landing canyon has thrown them, so they find themselves before they're down.
const THROWN := 1.3
# How long everybody's whole marker is bigger as sudden death starts.
const TOLLS := 1.3
# The light around a shot, in world pixels. The ring that closes in on whoever comes back opens this far for one.
const SHINE := 10.0


# A sign over something in the arena: where on screen it hangs, whether somebody is in its place, and how much of
# it shows.
class Plate:
	var held := Vector2.ZERO
	var taken := false
	var seen := 1.0


# Everyone who backs a fighter, everyone who still can, and the part of the screen for their signs. That's under the feet, or
# beyond the marker while somebody else is there.
class Fans:
	var row: Array[int] = []
	var ask: Array[int] = []
	var box := Rect2()
	var above := false
	var seen := 1.0


# A marker, and what it takes to hang it over its fighter.
class Mark extends Marker:
	var fans := Fans.new()
	# Where they stand in the arena, which way is down for them and how far up their marker starts.
	var feet := Vector2.ZERO
	var down := 1
	var tall := HEAD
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
	# How long their gun takes to recover, and the time since it did. A zombie has to rest this long after a leap.
	var reload := 1.0
	var armed := 0.0
	var rest := 0.0
	# Where the dart is, and how far it's out of its usual place to clear the marker.
	var dart := Vector2.ZERO
	var past := 0.0
	var dart_seen := 1.0
	# Time since they took their power.
	var held := INF
	# Counts down while their stone is big.
	var named := 0.0
	# Counts down while their kit stays away, because somebody else was in its place.
	var calm := 0.0
	# Time since they went down.
	var gone := INF
	# Counts down while their empty hand is still up after the sword they have just lost.
	var robbed := 0.0
	# How far their marker is out of the way of a pose, how tall that is and how much room the others leave for it.
	var brace := 0.0
	var peak := RAISED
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


# A blow that has just landed: who took it, where, and how long the markers around it keep quiet for it.
class Hit extends RefCounted:
	var who := 0
	var at := Vector2.ZERO
	var lasts := 0.0
	var age := 0.0

	func _init(target: int, spot: Vector2, time: float) -> void:
		who = target
		at = spot
		lasts = time


# Something short that floats up from where it happened, or stays with a fighter.
class Puff extends RefCounted:
	var who := -1
	var words := ""
	var tint := Color.WHITE
	var size := 0.0
	var at := Vector2.ZERO
	var age := 0.0
	var life := 0.0


var series: Series
var arena: Arena
var still := false
var time := 0.0
# Where the switch between the next map's guns hangs during a fight.
var panel := Rect2()
# Takes a player and returns where the beams in their hands are on the screen, as pairs of ends.
var beams: Callable
# How tall everyone is, from their feet to just over their head.
var _tall := HEAD
var _marks: Array[Mark] = []
var _answers: Array[Answer] = []
var _spread := Spread.new()
var _puffs: Array[Puff] = []
var _hits: Array[Hit] = []
# Rings opening where a gong has just rung or a piñata has burst, and the time since the prize's sign jumped.
var _rung := 0.0
var _rung_at := Vector2.ZERO
var _jolt := INF
# The signs for the prize and for what this mode is about.
var _prize_sign := Plate.new()
var _goal_sign := Plate.new()
# How far the arrows of everyone who can back somebody are there. When they did and when that paid off, then who they have to
# thank for their shot and since when it's on its way.
var _asks: Dictionary[int, float] = {}
var _backed: Dictionary[int, float] = {}
var _paid: Dictionary[int, float] = {}
var _sent: Dictionary[int, int] = {}
var _gifts: Dictionary[int, float] = {}
# How far beyond a head a sign hangs, so a marker fits under it.
var _room := 0.0
var _darts: Array[ArrayMesh] = []
var _dart_core: ArrayMesh
var _arrow: ArrayMesh
var _arrow_edge: ArrayMesh
var _stone: ArrayMesh
var _stone_edge: ArrayMesh
var _stone_rim: ArrayMesh
var _stone_lit: ArrayMesh
var _bar: ArrayMesh
var _blade: ArrayMesh


func _init() -> void:
	var dart := PackedVector2Array([Vector2(8, 0), Vector2(-5, 6.6), Vector2(-2, 0), Vector2(-5, -6.6)])
	for id: int in 4:
		_marks.append(Mark.new(id))
		_answers.append(Answer.new(id))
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
	var lit := Pen.Sheet.new()
	lit.gem(stone, Color.WHITE, Color(0.72, 0.72, 0.86))
	_stone_lit = lit.bake()
	var gold := Pen.Sheet.new()
	Marker.put_gold(gold, 13.5)
	_bar = gold.bake()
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
	_asks.clear()
	_paid.clear()
	_gifts.clear()


func open_map() -> void:
	arena = series.arena
	_tall = BRO if series.rules.swords else HEAD
	_puffs.clear()
	_hits.clear()
	_rung = 0.0
	_jolt = INF
	_backed.clear()
	_gifts.clear()
	for body: Fighter in series.fighters:
		_enter(body, series.queue_opens_at() + 0.3)
		if _paid.has(body.id):
			_gifts[body.id] = time
	_paid.clear()


func hear(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	match kind:
		&"return":
			_enter(_body(actor), 1.0)
		&"cast":
			_marks[actor].reload = maxf(_body(actor).cooldown, 0.05)
		&"pickup":
			# Big words say what they have. Their stone stays big for as long, and the one of whoever is about to change the map.
			var prize := arena.special()
			if prize and prize.power:
				_marks[actor].held = 0.0
			_marks[actor].named = FLIGHT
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
			_hits.append(Hit.new(target, at, HUSH))
			_hold_back(_marks[target], actor)
			_fall(_marks[target], at + Fall.shift(_body(target)))
			# With nobody left to catch it, their teammate's head is out too.
			for body: Fighter in series.fighters:
				if body.head and not _in_play(body):
					_fall(_marks[body.id], body.head.pos)
		&"pop":
			# Their head comes off and hops on, so they need their marker back.
			_enter(_body(actor), 0.0)
			_hold_back(_marks[actor], target)
		&"rev", &"roll":
			# Whoever has just sent a round stone off flashes together with it, and their stone stays big while that one winds up.
			if actor >= 0 and _body(actor).hp > 0 and not series.roller.since():
				_marks[actor].flash = Marker.FLASH
				_marks[actor].named = Arena.Roller.REV
		&"burrow":
			# It goes on saying who did that until their hand comes up.
			var fallen := _marks[actor]
			_enter(_body(actor), Grave.STILL - Grave.BURIED + Grave.READY)
			var mark := _marks[actor]
			mark.fresh = 1.0
			mark.by = fallen.by
			mark.cause = fallen.cause
			mark.told = fallen.told
			mark.news = fallen.news
		&"hand":
			_marks[actor].told = minf(_marks[actor].told, Marker.LEAVES)
		&"pounce":
			_marks[actor].rest = Fighter.POUNCE_REST
		&"hit":
			_hits.append(Hit.new(target, at, HUSH_SHIELD))
		&"disarm":
			_marks[target].robbed = ROBBED
			_take(_marks[target], actor)
		&"knock", &"boop" when actor >= 0 and _body(target).sword and _body(target).sword.in_hand():
			# Whoever gets knocked down lets go of it as well.
			_take(_marks[target], actor)
		&"fizzle":
			_fall(_marks[actor], at)
		&"point":
			if series.mode == Series.Mode.RUN:
				_puff("+%d" % series.pay, Look.CREW[actor][0], 20.0, at, 0.7)
		&"bet":
			_backed[actor] = time
		&"paid":
			_paid[actor] = time
			_sent[actor] = target
		&"gong":
			_ring_out(at if series.pinata else at - Vector2(0, 28))
		&"whack":
			_jolt = 0.0
			if not value:
				_ring_out(at)


## Where the small icon of what someone has is.
func slot(id: int) -> Vector2:
	return _marks[id].gun()


## Where someone's marker is, with all that belongs to it right now.
func tag(id: int) -> Rect2:
	return _marks[id].box()


## Where the skulls are of whoever has just been knocked out.
func skulls() -> Array[Rect2]:
	var fresh: Array[Rect2] = []
	for mark: Mark in _marks:
		if mark.news > 0.0:
			fresh.append(mark.box())
	return fresh


# Somebody has taken over this fighter in the middle of a match: their marker flashes, its stone is big for a moment, and
# over it is what they play with.
func greet(id: int, device: int) -> void:
	_marks[id].flash = Marker.FLASH
	_marks[id].named = GREETS
	_puff(Icon.KEYS if device == Controls.WASD else Icon.PAD, Look.PAPER, GREETING, _body(id).pos, GREETS, id)


# The prize is there to be had, from here.
func _ring_out(at: Vector2) -> void:
	_rung = 1.0
	_rung_at = at
	_jolt = 0.0


# A new marker for someone who joins the fight, its stone big for this long.
func _enter(body: Fighter, big: float) -> void:
	var mark := Mark.new(body.id)
	mark.named = big
	mark.tall = _tall
	_marks[body.id] = mark


# Says who has just made them lose their sword.
func _take(mark: Mark, by: int) -> void:
	mark.thief = by
	mark.taken = TAKEN
	mark.news = TAKEN


# Keeps the marker of whoever is out away for the blow itself. Then it says who did that, if anyone did, for as long as a
# skull stays.
func _hold_back(mark: Mark, by: int) -> void:
	mark.late = SPLASH if series.rules.swords else APART
	mark.whole = 0.0
	mark.by = by
	mark.cause = CAUSES.get(series.how, "")
	mark.told = mark.late + DOWN
	mark.news = mark.late + (DOWN if mark.cause == Icon.GOLD else FRESH)


# Whoever goes down leaves their marker behind for a moment, with a skull in place of their shots.
func _fall(mark: Mark, middle: Vector2) -> void:
	mark.feet = middle + Vector2(0, 16 * mark.down)
	mark.tall = minf(mark.tall, _tall)
	mark.holds = Marker.Holds.SKULL
	mark.lone = series.rules.swords
	mark.taken = 0.0
	mark.hops = false
	mark.gone = 0.0
	mark.power = ""
	mark.opened = 0.0
	mark.rim = true
	mark.named = 0.0
	mark.calm = 0.0
	mark.tight = 0.0
	mark.bump = 0.6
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
	taken.append_array([SCORE, panel] if panel.has_area() else [SCORE])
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


# Whether this part of the screen covers anyone still in the fight, their marker or what they're about to do.
func _crowded(box: Rect2, but := -1) -> bool:
	return _taken(but, false).any(func(space: Rect2) -> bool: return box.intersects(space)) \
		or series.fighters.any(func(body: Fighter) -> bool: return _hides_warning(body, box))


# The parts of the screen a knocked-out player's marker should leave alone: everyone still
# fighting, their markers, and the signs of the others who are out.
func _taken(id: int, others_out := true) -> Array[Rect2]:
	var spaces: Array[Rect2] = []
	for other: Fighter in series.fighters:
		if other.id == id:
			continue
		var theirs := _marks[other.id]
		if _in_play(other):
			spaces.append(_space(other))
		if theirs.placed and (_in_play(other) or (others_out and theirs.gone < DOWN)):
			spaces.append(theirs.box())
	return spaces


# Hangs a marker this far from its head, kept on screen, without moving anyone else's.
func _put_down(mark: Mark, hang: Vector2) -> void:
	var edge := mark.half + Vector2.ONE * Spread.EDGE
	mark.home = hang
	mark.placed = true
	mark.at = (mark.head + hang).clamp(edge, SCREEN - edge)


func _puff(words: String, tint: Color, size: float, at: Vector2, life: float, who := -1) -> void:
	var puff := Puff.new()
	puff.who = who
	puff.words = words
	puff.tint = tint
	puff.size = size
	puff.at = at
	puff.life = life
	_puffs.append(puff)


func _body(id: int) -> Fighter:
	return series.fighters[series.players.find(id)]


func _human(body: Fighter) -> bool:
	return series.controls.seats[body.id].source != Controls.CPU


# Up and fighting, down to a head that somebody can still catch or that's lost for good, or about to climb out of the
# ground.
func _in_play(body: Fighter) -> bool:
	return body.hp > 0 or (body.head != null and (body.head.lost or series.teammate(body) != null)) or _rising(body)


# Whether the ground bulges over them, or there's a hand out of it.
static func _rising(body: Fighter) -> bool:
	return body.grave != null and body.grave.seen()


# How far up from there that goes.
static func _sprout(body: Fighter) -> float:
	return lerpf(HEAP, HAND, clampf(body.grave.out * 10.0, 0.0, 1.0))


# Where a point in the arena is on screen.
func pin(point: Vector2) -> Vector2:
	return Lean.spot(arena.on_screen(point))


# The middle of them, or of their head if that's all there is, or of whoever is about to stand where a hand comes up.
static func _middle(body: Fighter) -> Vector2:
	return body.head.pos if body.head else body.grave.pos if _rising(body) else body.center() + Vector2(0, body.settle) + Fall.shift(body)


# Where their feet show.
static func _feet(body: Fighter) -> Vector2:
	return body.pos + Vector2(0, body.settle) + Fall.shift(body)


# How much of the screen that covers, from just under their feet to their eyes. A hand stands as tall as a fighter, on the
# ground they lie in.
func _space(body: Fighter) -> Rect2:
	if _rising(body):
		var half := _sprout(body) * 0.5
		return _patch(body.grave.pos + Vector2(0, (Fighter.HALF_HEIGHT - half) * arena.down), Vector2(13, half))
	if body.hp <= 0:
		return _patch(_middle(body), Vector2(13, 13))
	var more := (_tall - HEAD) * 0.5
	return _patch(_middle(body) - Vector2(0, more * body.down), Vector2(13, 20 + more))


static func _pace(body: Fighter) -> Vector2:
	return body.velocity if body.hp > 0 else body.head.velocity if body.head else Vector2.ZERO


# How far they get across the screen in this time.
func _drift(body: Fighter, time: float) -> Vector2:
	return arena.view.basis_xform(_pace(body) * time)


# All of them, up to the top of their head and this far to each side.
func _figure(body: Fighter, side := WAIST) -> Rect2:
	if body.hp <= 0:
		return _remains(body)
	return _patch(_feet(body) - Vector2(0, _tall * 0.5 * body.down), Vector2(side, _tall * 0.5))


# All there is to see of a head on its own, or of a hand out of the ground. An arm for The Bro-Fu points up until
# it's answered, then at the other one.
func _remains(body: Fighter) -> Rect2:
	var all := _space(body)
	var middle := _middle(body)
	if body.head and body.id == ACROBAT:
		var way := Vector2(0, -body.head.down).rotated(body.head.spin * body.head.down)
		all = all.merge(_patch(middle + way * HAIR, Vector2.ONE * LOCKS))
	var pair := series.bro(body.id)
	if pair and body.arm > 0.0:
		var way := Vector2(0, -arena.down)
		if pair.hum > 0.0:
			way = arena.delta(middle, _middle(_body(pair.mate(body.id)))).normalized()
		all = all.merge(_patch(middle + way * ALONE, Vector2.ONE * MITT))
	return all


# Whoever dashes lies along the way they go.
static func _flat(body: Fighter) -> bool:
	return body.hp > 0 and body.dash > 0.0


func _stretch(body: Fighter) -> Rect2:
	var way := body.dash_way.abs()
	var half := Vector2(way.x * LONG + way.y * FLAT, way.y * LONG + way.x * FLAT)
	return _patch(_feet(body) - Vector2(0, _tall * 0.5 * body.down), half)


# All the room they take, elbows and all: up to a raised fist, or along their dash.
func _reach(body: Fighter) -> Rect2:
	return _pose(body) if _raises(body) else _stretch(body) if _flat(body) else _figure(body, ELBOWS)


# Their face, which is all of a head on its own.
func _face(body: Fighter) -> Rect2:
	if body.hp <= 0:
		return _space(body)
	return _patch(_feet(body) - Vector2(0, (_tall - FACE) * body.down), Vector2.ONE * FACE)


# A piece of the arena on screen, from its middle and half its size.
func _patch(middle: Vector2, half: Vector2) -> Rect2:
	var on := arena.view.basis_xform(half).abs()
	return Rect2(pin(middle) - on, on * 2.0)


# Someone about to punch, dive or throw the gold, or doing it, or with an arm up for The Bro-Fu. That pose is all the
# warning the others get.
static func _bracing(body: Fighter) -> bool:
	return body.windup > 0.0 or body.lunge > 0.0 or body.diving or body.arm > 0.0 or body.heave > 0.0


# Or with an empty hand still up, because somebody has just knocked the sword out of it.
func _raises(body: Fighter) -> bool:
	return body.hp > 0 and (_bracing(body) or _marks[body.id].robbed > 0.0)


# How tall that makes them.
func _peak(body: Fighter) -> float:
	return GRASP if series.rules.swords else SALUTE if body.arm > 0.0 else RAISED


# The room they take on screen, from their feet to a raised fist, and the plate where their dive ends.
func _pose(body: Fighter) -> Rect2:
	var tall := _peak(body)
	var half := arena.view.basis_xform(Vector2(BROAD, tall * 0.5)).abs()
	return Rect2(pin(body.pos + Fall.shift(body) - Vector2(0, tall * 0.5 * body.down)) - half, half * 2.0)


func _landing(body: Fighter) -> Rect2:
	var half := arena.view.basis_xform(Traces.PLATE + Traces.DARK).abs()
	return Rect2(pin(body.landing) - half, half * 2.0)


# Whether a dive ends on a floor. Over an open shaft its line stops short, and there's no plate.
func _lands(body: Fighter) -> bool:
	return (body.landing.y <= arena.bottom and body.landing.y >= Arena.TOP) \
		or (body.landing.y - body.pos.y) * body.down <= Traces.SOON * Fighter.DIVE_SPEED


# Where the sign goes that tells someone which way to dash at a ball, at its biggest.
func _call(ball: Rally) -> Rect2:
	var gap := arena.delta(ball.target.center(), ball.pos)
	var size := Vector2.ONE * Alarm.SIGN * 0.5 * (1.0 + Alarm.KICK)
	var out := Alarm.TIGHT + minf(Alarm.WIDE, maxf(0.0, gap.length() - ball.reach()) * Alarm.SHARE) + Alarm.THICK + size.x
	var half := arena.view.basis_xform(size).abs()
	return Rect2(pin(ball.target.center()) + arena.view.basis_xform(gap.normalized() * out) - half, half * 2.0)


# Whether this part of the screen covers one of those.
func _hides_call(area: Rect2) -> bool:
	return series.phase == Series.Phase.PLAY and series.pulses.any(func(shot: Series.Cast.Pulse) -> bool:
		var ball := shot as Rally
		return ball and ball.chases() and area.intersects(_call(ball)))


# Whether this part of the screen covers any of that, or the arrow that shows the way.
func _hides_warning(body: Fighter, area: Rect2) -> bool:
	if body.hp <= 0 or not _bracing(body):
		return false
	if area.intersects(_pose(body)):
		return true
	if body.arm > 0.0:
		return false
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


# Whether the line between two arms does, on either side of the edge of the map.
func _joins_through(pair: BroFu, area: Rect2) -> bool:
	var from := pin(pair.from)
	var to := from + arena.view.basis_xform(pair.to - pair.from)
	var lap := arena.view.basis_xform(Vector2(arena.width, 0))
	return [-1, 0, 1].any(func(laps: int) -> bool: return _runs_through(from + lap * laps, to + lap * laps, area))


# From the middle of whoever punches to where the punch ends. That stays where it is while the fist runs along it.
static func _punch(body: Fighter) -> Vector2:
	if body.lunge > 0.0:
		return body.swing * (Traces.PUNCH.y - (Fighter.LUNGE_TIME - body.lunge) * Fighter.LUNGE_SPEED)
	return (body.pounce_way() if body.undead else body.punch_way()) * Traces.PUNCH.y


# Whether their fist or their boots can hit someone, or are about to. A zombie that rears up has yet to get there.
func _striking(body: Fighter) -> bool:
	return series.phase == Series.Phase.PLAY and body.hp > 0 and not body.undead and (body.lunge > 0.0 \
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
	if _striking(body) or _hides_call(area) or blows.any(func(blow: Rect2) -> bool:
			return blow.intersects(area) or (_in_play(body) and blow.intersects(_space(body)))) \
			or series.bros.any(func(pair: BroFu) -> bool: return pair.beam > 0.0 and _joins_through(pair, area.grow(BroFu.WIDE))):
		return 0.0
	if series.fighters.any(func(other: Fighter) -> bool: return _hides_warning(other, area)) \
			or series.bros.any(func(pair: BroFu) -> bool: return pair.hum > 0.0 and _joins_through(pair, area.grow(LINE))):
		return FAINT
	return 1.0


# How solid anything here may be right after a blow. The marker of whoever took it may stay.
func _hush(area: Rect2, but := -1) -> float:
	var most := 1.0
	for hit: Hit in _hits:
		if hit.who != but:
			var from := pin(hit.at)
			var gap := from.distance_to(from.clamp(area.position, area.end)) / arena.view.get_scale().x
			most = minf(most, maxf(smoothstep(EARSHOT, EARSHOT * 1.1, gap), smoothstep(hit.lasts - BLINK, hit.lasts, hit.age)))
	return most


# Nothing keeps the news quiet, so two who go down together both get theirs. Nor whose sword is gone.
func _shown(mark: Mark) -> float:
	return mark.whole if mark.news > 0.0 or mark.exposed else minf(mark.whole, _hush(mark.box(), mark.id))


# Whether a shot that's out is in this part of the screen. A bomb that waits counts, because everyone has to
# see it.
func _shot_in(area: Rect2) -> bool:
	return series.pulses.any(func(shot: Series.Cast.Pulse) -> bool:
		return shot.age >= 0.0 and not shot.hidden and not shot.dead and area.has_point(pin(shot.pos)))


# Whether anyone still in the fight, or their marker, is in this part of the screen.
func anyone_in(area: Rect2) -> bool:
	return series.fighters.any(func(body: Fighter) -> bool:
		return _in_play(body) and (area.intersects(_space(body)) or area.intersects(_marks[body.id].box())))


# Everyone still in the fight and every marker there is.
func busy() -> Array[Rect2]:
	var spaces: Array[Rect2] = []
	for body: Fighter in series.fighters:
		var mark := _marks[body.id]
		if _in_play(body):
			spaces.append(_reach(body))
		if mark.placed and (_in_play(body) or mark.gone < DOWN):
			spaces.append(mark.box())
	return spaces


func tick(dt: float) -> void:
	time += dt
	_rung = maxf(0.0, _rung - dt / RING)
	_jolt += dt
	for puff: Puff in _puffs:
		puff.age += dt
	_puffs = _puffs.filter(func(puff: Puff) -> bool: return puff.age < puff.life)
	for hit: Hit in _hits:
		hit.age += dt
	_hits = _hits.filter(func(hit: Hit) -> bool: return hit.age < hit.lasts)
	# What series.gd leaves of a freeze can be next to nothing, and that's over.
	var frozen := series.rules.swords and series.freeze > 0.0001
	for body: Fighter in series.fighters:
		var mark := _marks[body.id]
		var waits := mark.late > 0.0
		var passed := 0.0 if waits and frozen else dt
		mark.tick(passed, still)
		mark.late = maxf(0.0, mark.late - passed)
		mark.news = maxf(0.0, mark.news - passed)
		mark.fresh *= exp(-dt * 22.0)
		if waits and not mark.late:
			if not _in_play(body):
				# The blow has sent everyone off by now, so it's clearer where there will be room.
				_find_room(mark)
			if not still:
				# It lands like a stamp.
				mark.fresh = -0.3
				mark.bump = 0.6
		mark.exposed = body.hp > 0 and body.sword != null and not body.sword.in_hand()
		if body.hp > 0:
			_follow(body, mark, dt)
		elif _rising(body):
			_follow_hand(body, mark, dt)
		elif _in_play(body):
			_follow_head(body, mark, dt)
		elif not waits:
			mark.gone += dt
		_answers[body.id].tick(dt, _asked_by(body), series.controls.seats[body.id], still)
	_place(dt)
	if series.bets:
		for body: Fighter in series.fighters:
			var open: bool = series.bets.asks(body.id, series.controls.seats[body.id])
			_asks[body.id] = float(open) if still else move_toward(_asks.get(body.id, 0.0), float(open), dt / (COMES if open else GOES))
		for body: Fighter in series.fighters:
			_gather(body, _marks[body.id], dt)
	if arena.special():
		_make_way(_prize_sign, _over_prize(), dt)
	if series.job:
		_make_way(_goal_sign, _over_job(), dt)
	queue_redraw()


# Whose arm is up and waits for this player's, or -1. The computer doesn't need to be told.
func _asked_by(body: Fighter) -> int:
	var pair := series.bro(body.id)
	if not pair or pair.caller == body.id or pair.hum > 0.0 or pair.beam > 0.0 or not _human(body) or series.carrying(body):
		return -1
	return pair.caller


# Before the controls open. It's the time to find yourself and see which gun this map gives everyone.
func _waiting() -> bool:
	return series.phase == Series.Phase.READY and series.clock < series.queue_opens_at()


# Whether it's sudden death, where even somebody with a sword in their hand has only one hit left.
func _one_hit() -> bool:
	return series.rules.swords and series.rules.disarms and not series.timed and series.phase == Series.Phase.PLAY \
		and series.elapsed >= series.sudden


# Everything the marker of a living fighter shows.
func _follow(body: Fighter, mark: Mark, dt: float) -> void:
	var waiting := _waiting()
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
	if raised:
		mark.peak = _peak(body)
	mark.brace = move_toward(mark.brace, float(raised), 1.0 if still else dt / (0.06 if raised else 0.2))
	mark.room = move_toward(mark.room, float(posing), 1.0 if still else dt / (0.06 if posing else 0.2))
	mark.tall = lerpf(_tall, mark.peak, mark.brace) * lerpf(1.0, NEARER, arena.leant)
	mark.capacity = body.capacity
	mark.take(body.ammo - int(_comes(body.id)))
	var bare := not body.ammo and series.rules.fists
	var was := mark.holds
	# A raised fist and what's in front of it say the rest. A zombie's teeth stay, and the fist of whoever the next cut kills.
	# Once that's everybody, all of them have the skull, with a sword or without.
	mark.holds = Marker.Holds.SWORD if body.sword and body.sword.golden \
		else Marker.Holds.GOLD if series.carrying(body) \
		else Marker.Holds.JAWS if body.undead \
		else Marker.Holds.DOOM if doomed \
		else Marker.Holds.NOTHING if (bracing and not body.diving and not mark.exposed) or (body.sword and body.sword.in_hand()) \
		else Marker.Holds.FISTS if bare else Marker.Holds.SHOTS
	if mark.holds == Marker.Holds.FISTS and (was == Marker.Holds.SHOTS or (mark.exposed and was != Marker.Holds.FISTS)) and not still:
		mark.bump = 0.6
	elif mark.holds == Marker.Holds.DOOM and was != Marker.Holds.DOOM and not still:
		mark.bump = 0.6
	mark.gun_left = not body.unarmed
	mark.hollow = body.undead
	mark.rest = maxf(0.0, mark.rest - dt)
	mark.armed = mark.armed + dt if _can_go(body, mark) else 0.0
	mark.named = maxf(0.0, mark.named - dt)
	var landed := mark.held < FLIGHT
	mark.held += dt
	if mark.held >= FLIGHT or still:
		# In the fight, only a gun the others don't have is news.
		mark.power = Icon.POWERS[Powers.family(body.power)] if waiting or (body.power != series.gun and not bare) else ""
		if landed:
			mark.bump = 0.5
	# Only people need to know when they can dash again. A zombie never can, so its stone lights up as it wakes.
	var ready := not body.undead and (body.recharge <= 0.0 or not _human(body))
	if ready and not mark.rim:
		mark.flash = Marker.FLASH
	mark.rim = ready


# A head keeps its owner's marker. First it says who did that, then there's nothing beside it. If nobody can bring it
# home any more, its stone is as hollow as a zombie's, and its skull stays.
func _follow_head(body: Fighter, mark: Mark, dt: float) -> void:
	var head := body.head
	mark.down = int(head.down)
	mark.feet = head.pos + Vector2(0, Fighter.Head.HALF.y * head.down)
	# An arm can come out of it.
	mark.brace = move_toward(mark.brace, float(body.arm > 0.0), 1.0 if still else dt / 0.1)
	mark.tall = lerpf(BALL, HEAD, mark.brace)
	mark.hops = true
	mark.hollow = head.lost
	mark.ended = head.lost
	mark.holds = Marker.Holds.SKULL if mark.ended or mark.tells() else Marker.Holds.NOTHING


# Whoever is on their way up out of the ground has their stone over them, already as hollow as the zombie's will be.
func _follow_hand(body: Fighter, mark: Mark, dt: float) -> void:
	mark.down = int(arena.down)
	mark.feet = body.grave.pos + Vector2(0, Fighter.HALF_HEIGHT * arena.down)
	# An arm for The Bro-Fu takes its place.
	mark.brace = move_toward(mark.brace, float(body.arm > 0.0), 1.0 if still else dt / 0.1)
	mark.tall = lerpf(_sprout(body), Fighter.HALF_HEIGHT + DUG_OUT, mark.brace)
	mark.hops = true
	mark.holds = Marker.Holds.SKULL if mark.tells() else Marker.Holds.NOTHING
	mark.hollow = true
	mark.named = maxf(0.0, mark.named - dt)
	mark.armed = mark.armed + dt if _can_go(body, mark) else 0.0


# Whether they can shoot right now, or leap if that's all they can do.
func _can_go(body: Fighter, mark: Mark) -> bool:
	if _rising(body):
		return body.grave.out >= Grave.READY
	return mark.rest <= 0.0 and not body.busy if body.undead else series.shot_ready(body) or series.throw_ready(body)


# How much of the wait for that is left, from 1 to 0.
static func _waits(body: Fighter, mark: Mark) -> float:
	if _rising(body):
		return clampf(1.0 - body.grave.ripe(), 0.0, 1.0)
	return mark.rest / Fighter.POUNCE_REST if body.undead else clampf(body.cooldown / mark.reload, 0.0, 1.0)


# Whether nothing else shows yet where somebody at a gamepad points: up, down or at a slant, or anywhere while they stand still in a
# canyon that lies on its back. A mouse is where it is, and dots show the way of a throw.
func _points_aside(body: Fighter) -> bool:
	if body.drawn > 0.0 or series.controls.seats[body.id].source < 0:
		return false
	return body.velocity.length() < STANDS if arena.lies else absf(body.aim.y) > 0.1


# Which way they'd go, or their shot.
static func _way(body: Fighter) -> Vector2:
	return body.grave.aim if _rising(body) else body.pounce_way() if body.undead else body.aim


# How close the camera is, from 0 to 1. Markers get a little smaller as it pulls back, though never
# as fast as the fighters.
func _near() -> float:
	return clampf(inverse_lerp(0.5, 1.0, arena.view.get_scale().x), 0.0, 1.0)


func _size(mark: Mark, dt := INF) -> void:
	mark.zoom = lerpf(FAR, 1.0, _near()) * _popped(mark) * lerpf(1.0, Marker.SNUG, mark.tight) \
		* lerpf(1.0, RICH if mark.cause == Icon.GOLD else NEWS, smoothstep(0.0, SHRINK, mark.news))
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
# head or the switch hangs there. It takes the side where it'll fit once it has its whole size, or it would have to go back.
func _hang(mark: Mark) -> Vector2:
	var way := arena.view.basis_xform(Vector2(0, -mark.down)).normalized()
	mark.head = pin(mark.feet - Vector2(0, mark.tall * mark.down))
	var whole := mark.half / _popped(mark)
	var beyond := way * lerpf(LIFT + whole.y, whole.x + 8.0, absf(way.x))
	var tip := mark.head.y + beyond.y + signf(way.y) * whole.y
	var edge := Spread.EDGE + (10.0 if mark.low else 0.0)
	var box := Rect2(mark.head + beyond - whole, whole * 2.0).grow(10.0 if mark.low else 2.0)
	mark.low = tip < edge or tip > SCREEN.y - edge or (way.y < -0.5 and box.intersects(panel))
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
	_room = LIFT + Marker.TALL * lerpf(FAR, 1.0, _near()) + 3.0
	var rows: Array[Spread.Row] = []
	for body: Fighter in series.fighters:
		var mark := _marks[body.id]
		var asks := _answers[body.id]
		asks.alone = not _in_play(body)
		if asks.alone:
			if asks.open > 0.0:
				_dig_out(body, asks, dt)
				rows.append(_reserve(mark.pose, asks.box(), asks.open))
			continue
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
		if body.hp > 0 and mark.room > 0.0:
			rows.append(_reserve(mark.pose, _pose(body), mark.room))
		if body.hp > 0 and body.diving and _lands(body):
			rows.append(_reserve(mark.landing, _landing(body), mark.brace))
	_clear_out(dt)
	# A button beyond a marker needs room as well, so for now they're one.
	var more: Array[Vector2] = []
	for mark: Mark in _marks:
		var asks := _answers[mark.id]
		more.append(Vector2.ZERO)
		if asks.open > 0.0 and not asks.alone and _next_to(mark, asks.half(), BEYOND).x == mark.at.x:
			more[mark.id] = Vector2(maxf(0.0, asks.half().x - mark.half.x), asks.half().y + BEYOND * 0.5) * asks.open
		mark.half += more[mark.id]
		mark.at.y += more[mark.id].y * mark.out
	_spread.settle(rows, -arena.down, SCREEN)
	for mark: Mark in _marks:
		mark.half -= more[mark.id]
		mark.at.y -= more[mark.id].y * mark.out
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
		var least := HIDDEN if body.hp > 0 else GHOST
		if mark.tight > 0.0:
			mark.near = _way_to(body, mark)
		mark.waits = LINGERS if _in_way(mark.box(), ways) else maxf(0.0, mark.waits - dt)
		var whole := 0.0 if mark.late else 1.0 if mark.exposed else 0.0 if mark.waits > 0.0 else _room_for(body, mark.box(), blows)
		var warned := whole == FAINT
		if warned:
			whole = FAINT_STONE
		mark.whole = whole if mark.exposed else move_toward(mark.whole, whole, dt / BLINK)
		if body.hp > 0 or _rising(body):
			# Only the kit gets out of the way of a shot in flight. The shots everyone fires before the
			# controls open hurt nobody.
			hides = not _waiting() and _shot_in(mark.kit().grow(10.0))
			mark.dart = _aim(body, mark, dt)
			var crowded := _shot_in(Rect2(mark.dart, Vector2.ZERO).grow(14.0)) \
				or series.fighters.any(func(other: Fighter) -> bool: return other != body and other.hp > 0 and _space(other).has_point(mark.dart))
			var tip := Rect2(mark.dart, Vector2.ZERO).grow(8.0)
			var clear := 0.0 if _in_way(tip, ways) else minf(GHOST if crowded else 1.0, _room_for(body, tip, blows))
			mark.dart_seen = move_toward(mark.dart_seen, clear, dt / (0.05 if clear < mark.dart_seen else 0.12))
		elif mark.gone < DOWN:
			_size(mark, dt)
			var hang := _hang(mark)
			mark.out = 1 if hang.y > 1.0 else -1
			_put_down(mark, hang + mark.aside)
			hides = _slip(mark, dt)
			if hides and mark.news > 0.0 and mark.seen <= BEHIND + 0.05 and fmod(mark.told, TRIES) < dt:
				_find_room(mark)
			if hides:
				least = BEHIND
			_put_down(mark, hang + mark.aside)
			# Shots don't dim a skull, because the one that made it is often still passing. Neither do markers, which lie on top.
			hides = hides or series.fighters.any(func(other: Fighter) -> bool: return _hides_warning(other, mark.box()))
		# In front of a warning only the stone stays, and what somebody has become.
		var seen := minf(least if hides else 1.0, FAINT / FAINT_STONE if warned and not mark.lasts() else 1.0)
		mark.seen = 1.0 if mark.exposed else move_toward(mark.seen, seen, dt / 0.12)
		var asks := _answers[body.id]
		if asks.open > 0.0:
			if not asks.alone:
				asks.at = _next_to(mark, asks.half(), BEYOND)
			asks.whole = move_toward(asks.whole, _room_for(body, asks.box(), blows), dt / BLINK)


# Hangs everyone's marker, and those that would lie on somebody in a scrum around all of them. The ones that say who did it
# and those of whoever the next cut kills choose first, because they need the most room.
func _clear_out(dt: float) -> void:
	var bodies: Dictionary[int, Rect2] = {}
	var places: Dictionary[int, Rect2] = {}
	var taken: Array[Rect2] = []
	var faces: Array[Rect2] = []
	var inside: Array[Mark] = []
	if _marks.any(func(mark: Mark) -> bool: return mark.calm > 0.0):
		if panel.has_area():
			taken.append(panel)
			faces.append(panel)
		for body: Fighter in series.fighters:
			if _in_play(body):
				var posing := _raises(body)
				bodies[body.id] = _reach(body)
				taken.append(bodies[body.id])
				faces.append(bodies[body.id] if posing else _face(body))
				if body.hp > 0 and body.diving and _lands(body):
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
	for telling: bool in [true, false]:
		for mark: Mark in inside:
			if (mark.tells() or mark.exposed) == telling:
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


# Hangs the button for the arm of someone who's out over the place where that comes up, or beyond their skull for
# as long as that's in the way.
func _dig_out(body: Fighter, asks: Answer, dt: float) -> void:
	var mark := _marks[body.id]
	var half := asks.half()
	var from := pin(series.bro(body.id).place(body.id))
	var rise := arena.view.basis_xform(Vector2(0, -arena.down))
	var way := rise.normalized()
	var goal := rise * DUG_OUT + way * lerpf(LIFT + half.y, half.x + 8.0, absf(way.x))
	if mark.gone < DOWN and mark.box().intersects(Rect2(from + goal - half, half * 2.0)):
		goal = _next_to(mark, half, BEYOND) - from
	asks.hang = goal if still or asks.age <= dt else asks.hang.lerp(goal, 1.0 - exp(-dt * 22.0))
	asks.at = _off_score(from + asks.hang, half, 8.0)


# Where something this big goes: beyond a marker, or beside it where the screen ends there.
func _next_to(mark: Mark, half: Vector2, gap := 0.0) -> Vector2:
	var at := mark.at + Vector2(0, mark.out * (mark.half.y + gap + half.y))
	if not Rect2(half, SCREEN - half * 2.0).has_point(at):
		at = mark.at + Vector2((mark.half.x + gap + half.x) * (1.0 if mark.at.x < SCREEN.x * 0.5 else -1.0), 0)
	return at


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


# Where the dart is. It slides out as the gun recovers, and around the marker when they aim over it.
func _aim(body: Fighter, mark: Mark, dt: float) -> Vector2:
	var middle := pin(_middle(body))
	var lost := _to_sword(body)
	var way := lost.normalized() * arena.view.get_scale().x if lost else arena.view.basis_xform(_way(body))
	var away := way.length() * ARM + REACH
	way = way.normalized()
	var past := 0.0
	var box := mark.box().grow(AROUND)
	if box.has_point(middle + way * away):
		# Out to where this way leaves the marker.
		var corner := Vector2(box.end.x if way.x > 0.0 else box.position.x, box.end.y if way.y > 0.0 else box.position.y) - middle
		past = minf(corner.x / way.x if way.x else INF, corner.y / way.y if way.y else INF) - away
	mark.past = past if still else lerpf(mark.past, past, 1.0 - exp(-dt * 22.0))
	away += mark.past - RECOIL * _waits(body, mark)
	return (middle + way * away).clamp(Vector2(12, 12), SCREEN - Vector2(12, 12))


## A power's color, lifted where it's too deep to read over dark rock.
static func tint_of(family: int) -> Color:
	var deep: Color = Look.POWER[family]
	return deep.lerp(Look.PAPER, maxf(0.0, 0.62 - deep.get_luminance()) * 1.7)


func _draw() -> void:
	if not series or not arena:
		return
	_signs()
	for body: Fighter in series.fighters:
		if not _in_play(body):
			continue
		if body.head and not body.head.lost:
			_catch(body)
		if _human(body):
			_arrival(body)
			if not body.head:
				_dart(body, _marks[body.id])
	for puff: Puff in _puffs:
		_float(puff)
	for body: Fighter in series.fighters:
		var mark := _marks[body.id]
		if not _in_play(body) and mark.gone < DOWN:
			mark.draw(self, _shown(mark) * (1.0 - smoothstep(0.6, 1.0, mark.gone / DOWN)))
	for body: Fighter in series.fighters:
		if series.bets and _in_play(body):
			_backers(body, _marks[body.id])
	# Last, so nothing ever hides the marker of someone still in the fight.
	for body: Fighter in series.fighters:
		if _in_play(body):
			_marks[body.id].draw(self, _shown(_marks[body.id]))
	for body: Fighter in series.fighters:
		if body.id in _gifts and _in_play(body):
			_gift(body, _marks[body.id])
	for asks: Answer in _answers:
		if asks.open > 0.0:
			asks.draw(self, minf(asks.whole, _hush(asks.box())), still)


func _float(puff: Puff) -> void:
	var share := puff.age / puff.life
	var seen := 1.0 - smoothstep(0.6, 1.0, share)
	var rise := 0.0 if still else 1.0 - pow(1.0 - share, 3.0)
	var zoom := 1.0 if still else 1.0 + 0.6 * exp(-puff.age * 22.0)
	var at := pin(puff.at) - Vector2(0, 40.0 + 30.0 * rise)
	if puff.who >= 0 and _marks[puff.who].placed:
		var mark := _marks[puff.who]
		at = mark.at + Vector2(0, mark.out * (mark.half.y + puff.size * 0.5 + 5.0 + 4.0 * rise))
	var half := Type.width(puff.words, puff.size) * 0.5 + 6.0
	at.x = clampf(at.x, half, SCREEN.x - half)
	at.y = clampf(at.y, puff.size, SCREEN.y - puff.size)
	seen *= _hush(Rect2(at, Vector2.ZERO).grow(puff.size * 0.5))
	draw_set_transform_matrix(Transform2D(Vector2(zoom, 0), Vector2(-Pen.LEAN * zoom, zoom), at))
	Type.draw(self, puff.words, Vector2(0, -puff.size * 0.5), puff.size, Color(puff.tint, seen), Type.MID,
		maxf(2.2, puff.size * 0.12), Color(Look.INK, seen))
	draw_set_transform_matrix(Transform2D.IDENTITY)


# Who can catch a hopping head. The ring around them comes and fills as its owner winds up a leap, and once it's
# full, letting go sends the head flying to them. Until then the heart behind them is enough. It makes way for a
# blow like their marker.
func _catch(body: Fighter) -> void:
	var mate := series.teammate(body)
	var seen := smoothstep(0.0, 0.15, body.head.windup) * _shown(_marks[mate.id])
	var tint: Color = Look.CREW[body.id][0]
	if body.head.windup >= 1.0 and not still:
		tint = tint.lerp(Look.HOT, 0.5 + 0.5 * sin(time * 20.0))
	var at := pin(_middle(mate))
	var reach := arena.view.basis_xform(Vector2(CATCH, 0)).length()
	var sheet := Pen.Sheet.new(self)
	sheet.arc(at, reach + 1.5, 7.0, 1.0, Color(Look.INK, 0.55 * seen))
	sheet.arc(at, reach, 4.0, 1.0, Color(tint, 0.3 * seen))
	sheet.arc(at, reach, 4.0, body.head.windup, Color(tint, seen))
	sheet.draw(self)


# Whoever is out can back someone who's still up. An arrow at each of those says which way to push, in the colors of everyone who
# can. For whoever backs one of them, it turns into their own stone with a heart on it.
func _gather(body: Fighter, mark: Mark, dt: float) -> void:
	var fans := mark.fans
	fans.row.clear()
	fans.ask.clear()
	for other: Fighter in series.fighters:
		if series.bets.backed.get(other.id, -1) == body.id:
			fans.row.append(other.id)
		elif body.id in series.bets.row and _asks[other.id] > 0.0:
			fans.ask.append(other.id)
	if fans.row.is_empty() and fans.ask.is_empty():
		fans.above = false
		fans.seen = 1.0
		return
	var half := Vector2(_column(fans) * fans.row.size() + (POINTER * 2.0 + 4.0) * signf(fans.ask.size()), BACKER * 2.0) * 0.5
	if fans.ask:
		half.y = POINTER
	if _pays(fans):
		half.y = BACKER + PLUS.y + 1.0
	var places: Array[Rect2] = []
	for at: Vector2 in [_under(mark, half, 5.0), _next_to(mark, half, 5.0)]:
		places.append(Rect2(at.clamp(half, SCREEN - half) - half, half * 2.0))
	var taken := _crowded(places[int(fans.above)], body.id)
	var moves := taken and not _crowded(places[int(not fans.above)], body.id)
	var goal := 0.0 if moves else VEILED if taken else 1.0
	fans.seen = goal if still else move_toward(fans.seen, goal, dt / MOVES)
	if moves and fans.seen <= 0.0:
		fans.above = not fans.above
	fans.box = places[int(fans.above)]


# How wide the place for each of them is, and whether any of them gets a shot for it.
func _column(fans: Fans) -> float:
	return PLUS.x * 2.0 if _pays(fans) else BACKER * 2.0 + 4.0


func _pays(fans: Fans) -> bool:
	return fans.row.any(func(id: int) -> bool: return _paid.has(id))


func _backers(body: Fighter, mark: Mark) -> void:
	var fans := mark.fans
	if fans.row.is_empty() and fans.ask.is_empty():
		return
	var seen := fans.seen * _shown(mark) * _hush(fans.box)
	# The shot they get goes beyond their stone, away from the fighter.
	var away := 1.0 if fans.box.get_center().y >= mark.at.y else -1.0
	var near := fans.box.get_center().y - away * (fans.box.size.y * 0.5 - BACKER) if _pays(fans) else fans.box.get_center().y
	var step := _column(fans)
	for i: int in fans.row.size():
		var id := fans.row[i]
		var at := Vector2(fans.box.position.x + step * (i + 0.5), near)
		var beat := 0.0 if still else exp(-12.0 * (time - _backed.get(id, -INF)))
		Badge.draw(self, id, at, BACKER * (1.0 + 0.9 * beat), seen, Icon.HEART)
		if _paid.has(id):
			_extra(id, at + Vector2(0, away * (BACKER + PLUS.y + 2.0)), 1.0 if still else 1.0 + 0.9 * exp(-9.0 * (time - _paid[id])), seen)
	if fans.ask:
		_ask(fans.ask, Vector2(fans.box.end.x - POINTER - 2.0, near), series.bets.way_to(body.id), seen)


# An arrow folded along its middle. If two can choose, each half has the color of one of them.
func _ask(ids: Array[int], at: Vector2, way: int, seen: float) -> void:
	var open := 0.0
	for id: int in ids:
		open = maxf(open, _asks[id])
	if not still:
		at += Vector2(way, 0.0 if way else -1.0) * (1.0 + 3.0 * sin(time * 8.0))
	var turn := Transform2D(PI * 0.5 * (way - 1), Vector2.ONE * POINTER * open * (1.0 + 0.4 * sin(open * PI)), 0.0, at)
	var ring := turn * PackedVector2Array(POINTS)
	var tail := turn * Vector2(-1.0, 0.0)
	var tones: Array[Color] = [Look.CREW[ids[0]][0], Look.CREW[ids[-1]][0 if ids.size() > 1 else 1]]
	if way < 0:
		tones.reverse()
	var sheet := Pen.Sheet.new(self)
	sheet.fill(ring, [Color(Look.INK, seen)], 3.6)
	sheet.fill([tail, ring[0], ring[1], ring[2], ring[3]], [Color(tones[0], seen)])
	sheet.fill([tail, ring[3], ring[4], ring[5], ring[6]], [Color(tones[1], seen)])
	sheet.draw(self)


# Where something this big goes: under someone's feet, or beyond their marker where that hangs there or the screen ends.
func _under(mark: Mark, half: Vector2, gap: float) -> Vector2:
	var way := arena.view.basis_xform(Vector2(0, mark.down)).normalized()
	var at := pin(mark.feet) + way * (LIFT + lerpf(half.y, half.x, absf(way.x)))
	return _next_to(mark, half, gap) if mark.low or not Rect2(half, SCREEN - half * 2.0).has_point(at) else at


# A plus and one of someone's shots.
func _extra(id: int, at: Vector2, size: float, seen: float) -> void:
	_round(id, at + Vector2(8.0 * size, 0), EXTRA * size, Look.CREW[id][0], seen)
	Type.draw(self, "+", at - Vector2(8.0, 10.0) * size, 20.0 * size, Color(Look.PAPER, seen), Type.MID, 3.0, Color(Look.INK, seen))


# One of their shots, this far up and down from its middle.
func _round(id: int, at: Vector2, half: float, tint: Color, seen: float) -> void:
	var sheet := Pen.Sheet.new(self)
	var ring := Badge.shard(id, at, half)
	sheet.fill(ring, [Color(Look.INK, seen)], 2.8)
	sheet.fill(ring, [Color(tint, seen)])
	sheet.draw(self)


# Whether the shot they won has yet to drop into their gun.
func _comes(id: int) -> bool:
	return not still and time - _gifts.get(id, -INF) < HANGS + DROPS


# On the next map, the shot they won is still with whoever won. Then it flies to the one who backed them, stays over their marker
# for a while and drops into their gun.
func _gift(body: Fighter, mark: Mark) -> void:
	var age: float = time - _gifts[body.id]
	var seen := _shown(mark)
	var over := _next_to(mark, PLUS, 5.0)
	if still:
		if age < HANGS:
			_extra(body.id, over, 1.0, seen)
		return
	var crossed := age - RESTS - CROSSES
	var tone: Color = Look.CREW[body.id][0]
	if crossed < 0.0:
		var others: Array[int] = []
		for other: Fighter in series.fighters:
			if _gifts.has(other.id) and _sent[other.id] == _sent[body.id]:
				others.append(other.id)
		var half := Vector2(PLUS.x * others.size(), PLUS.y)
		var from := _under(_marks[_sent[body.id]], half, 5.0) + Vector2(PLUS.x * (2 * others.find(body.id) + 1 - others.size()), 0)
		var share := maxf(0.0, 1.0 + crossed / CROSSES)
		if share > 0.0:
			var path := PackedVector2Array()
			var wide := PackedFloat32Array()
			var edge := PackedFloat32Array()
			for i: int in LINKS + 1:
				path.append(_arched(from, over, maxf(0.0, share - LAGS * (1.0 - float(i) / LINKS))))
				wide.append(EXTRA * 1.4 * i / LINKS)
				edge.append(wide[i] + 5.0)
			var sheet := Pen.Sheet.new(self)
			sheet.line(path, edge, Color(Look.INK, seen))
			sheet.line(path, wide, Color(tone, seen))
			sheet.draw(self)
		_extra(body.id, _arched(from, over, share), 1.0, seen)
	elif age < HANGS:
		_extra(body.id, over, 1.0 + 0.7 * exp(-9.0 * crossed), seen)
	else:
		var place := mark.shot(body.capacity - 1)
		var share := (age - HANGS) / DROPS
		if share < 1.0:
			_round(body.id, (over + Vector2(8, 0)).lerp(place, share * share), lerpf(EXTRA, Marker.SHOT * mark.zoom, share), tone, seen)
		elif age < HANGS + DROPS + SETTLES:
			var left := 1.0 - (age - HANGS - DROPS) / SETTLES
			var sheet := Pen.Sheet.new(self)
			sheet.arc(place, lerpf(34.0, 9.0, left * left * left), 5.0 * left, 1.0, Color(tone.lerp(Look.PAPER, Marker.LIT), seen * left))
			sheet.draw(self)


# Where something is that has come this share of its way from one place to another in an arc, never over the top of the screen.
func _arched(from: Vector2, to: Vector2, share: float) -> Vector2:
	var at := from.lerp(to, smoothstep(0.0, 1.0, share)) - Vector2(0, ARCS * 4.0 * share * (1.0 - share))
	return Vector2(at.x, maxf(at.y, PLUS.y))


# Which way the next shot goes. White at its heart means the gun is ready. Whoever has lost their sword sees where that is.
func _dart(body: Fighter, mark: Mark) -> void:
	if series.phase > Series.Phase.PLAY or _waiting():
		return
	var lost := _to_sword(body)
	if lost:
		var left := lost.length() - mark.dart.distance_to(pin(_middle(body)))
		var strong := mark.dart_seen * _hush(Rect2(mark.dart, Vector2.ZERO)) * clampf(inverse_lerp(THERE.x, THERE.y, left), 0.0, 1.0)
		for i: int in 2 if strong > 0.0 else 0:
			var lit := strong * (1.0 if still else 0.72 + 0.28 * sin(time * 7.0 - i * 1.6))
			var place := Transform2D(lost.angle(), Vector2.ONE * LEADS, 0, mark.dart + lost.normalized() * FOLLOWS * i)
			draw_mesh(_darts[body.id], null, place, Color(1, 1, 1, lit))
			draw_mesh(_dart_core, null, place, Color(1, 1, 1, lit))
		return
	if (series.carrying(body) and not body.laden) or _bracing(body):
		return
	if body.sword and not _points_aside(body):
		return
	var ready := _can_go(body, mark)
	var zoom := 1.0 + 0.6 * exp(-mark.armed * 16.0) if ready and not still else 1.0
	# A punch or a thrown gun goes where it points too, and so does a zombie.
	var bare := body.hp > 0 and not (body.ammo or body.undead or series.rules.fists)
	var seen := minf(mark.dart_seen, _hush(Rect2(mark.dart, Vector2.ZERO))) * (1.0 if ready else 0.4 if bare else 0.6)
	var spot := Transform2D(arena.view.basis_xform(_way(body)).angle(), Vector2(zoom, zoom), 0, mark.dart)
	draw_mesh(_darts[body.id], null, spot, Color(1, 1, 1, seen))
	if ready:
		draw_mesh(_dart_core, null, spot, Color(1, 1, 1, seen))


# Your own shape closes in on your fighter and lands as the controls open, or on your head if that's all
# that is left of you. That one waits until your pieces have flown apart. On your hand it lands as you can leap.
func _arrival(body: Fighter) -> void:
	var share := -1.0
	var from := 190.0
	var to := 34.0
	var middle := _middle(body)
	if body.head:
		share = (Fighter.Head.LIFE - body.head.left) / Fighter.Head.LOOSE * 2.0 - 1.0
		from = 120.0
		to = 22.0
	elif _rising(body):
		share = body.grave.ripe()
		from = 120.0
	elif series.phase == Series.Phase.READY:
		share = series.clock / series.queue_opens_at()
	elif body.entry > 0.0:
		share = 1.0 - body.entry / Fighter.ENTRY_TIME
	elif series.phase == Series.Phase.PLAY and series.elapsed < 0.25:
		share = 1.0 + series.elapsed
	if share < 0.0 or share > 1.25 or still:
		return
	var at := pin(middle)
	var closing := minf(share, 1.0)
	var size := lerpf(from, to, 1.0 - pow(1.0 - closing, 2.2))
	var seen := smoothstep(0.0, 0.25, share) * (1.0 - smoothstep(1.0, 1.25, share))
	if share > 1.0:
		size += 60.0 * (share - 1.0)
	var stone := _split(Badge.ring(body.id, at, size), 10.0)
	var shown := _beside_shots(stone)
	var wide := lerpf(3.0, 5.0, closing)
	var sheet := Pen.Sheet.new(self)
	sheet.frame(stone, Color(Look.INK, 0.7 * seen), wide + 3.0, shown)
	sheet.frame(stone, Color(Look.CREW[body.id][0], seen), wide, shown)
	sheet.draw(self)


# The same shape with a corner at least every "step", so that only part of its outline can fade.
static func _split(ring: PackedVector2Array, step: float) -> PackedVector2Array:
	var fine := PackedVector2Array()
	for i: int in ring.size():
		var next := ring[(i + 1) % ring.size()]
		var pieces := maxi(1, ceili(ring[i].distance_to(next) / step))
		for k: int in pieces:
			fine.append(ring[i].lerp(next, float(k) / pieces))
	return fine


# How much of an outline to show at each corner. It opens where a shot flies through it, to keep the shot in sight.
func _beside_shots(ring: PackedVector2Array) -> PackedFloat32Array:
	var shown := PackedFloat32Array()
	shown.resize(ring.size())
	shown.fill(1.0)
	var zoom := arena.view.get_scale().x
	for shot: Series.Cast.Pulse in series.pulses:
		if shot.age < 0.0 or shot.hidden or shot.dead:
			continue
		var at := pin(shot.pos)
		var reach := (shot.radius + SHINE) * zoom
		for i: int in ring.size():
			shown[i] = minf(shown[i], smoothstep(reach, reach + 16.0, ring[i].distance_to(at)))
	return shown


func _signs() -> void:
	var prize := arena.special()
	# Whoever has taken the prize for the map keeps it out of sight until that changes.
	if prize and not series.coming:
		_prize(prize)
	var job := series.job
	if not job:
		return
	match series.mode:
		Series.Mode.PAY:
			if not job.carrier and not (job.gold and job.gold.hot) and not (job.sword and job.sword.hot):
				_goal(job.cash, Icon.GOLD if not job.sword else Icon.CROWN if Rays.crowned() else Icon.SWORD, Look.GOLD[1])
		Series.Mode.RUN:
			_goal(job.target, Icon.GATE, Look.GOOD)
			_preview(job.preview, Icon.GATE)
			for body: Fighter in series.fighters:
				# Standing in a gate as it opens doesn't count. Tell them to step out.
				if body.hp > 0 and job.inside & (1 << body.id):
					Type.draw(self, Icon.EXIT, pin(body.center()) - Vector2(-26, 8), 16.0, Look.PAPER, Type.MID, 2.4, Look.INK)
		Series.Mode.DESK:
			var tint := Look.GOOD
			if job.owner >= 0:
				tint = Look.TEAM[job.owner][0] if series.pairs else Look.CREW[job.owner][0]
			elif job.owner == Objective.CONTESTED:
				tint = Look.WARNING
			_goal(job.target, Icon.CLASH if job.owner == Objective.CONTESTED else Icon.ROCK, tint, job.remaining / Objective.CHANGE)
			if job.remaining <= 1.5:
				_preview(job.preview, Icon.ROCK)


# The sign for what this mode is about. While that pays double, a golden ×2 hangs there behind the fighters instead.
func _goal(at: Vector2, words: String, tint: Color, share := -1.0) -> void:
	if series.pay == 1:
		_sign(_goal_sign, at, words, tint, share)


# What the prize is. The sign is up while it charges, small and dark, so everyone can see what is coming
# and where. Its rim fills until the gong rings, then it jumps to full size and lights up. For a piñata the
# rim is in pieces, one for each hit it takes, and once it has burst the sign flies along with the prize.
func _prize(prize: Arena.Pickup) -> void:
	var family := Powers.family(prize.power)
	var tint: Color = Look.NEON_PINK if prize.world else tint_of(family) if prize.power else Look.PAPER
	var words: String = Icon.world(prize.world) if prize.world else Icon.POWERS[family] if prize.power else Icon.SHIELD
	var hung := series.pinata
	var at := hung.pos if hung else prize.pos
	# A piñata carries its own sign, so it only needs one here when that's out of sight.
	if hung and Rect2(Vector2.ZERO, SCREEN).has_point(pin(at)) and not SCORE.has_point(pin(at)):
		if hung.hanging() and not still:
			_waves(tint)
		return
	if prize.cooldown > 0.0:
		_sign(_prize_sign, at, words, tint, 1.0 - prize.cooldown / prize.charge_time, 0.8)
		return
	var flies := hung and hung.loose
	var zoom := LOOSE if flies else 1.0
	if not still:
		zoom += 0.6 * exp(-_jolt * 14.0) + (0.1 * sin(time * 12.0) if zoom > 1.0 else 0.0)
		_waves(tint)
	if hung and not flies:
		_sign(_prize_sign, at, words, tint, float(hung.bands) / Series.Pinata.BANDS, zoom, true, Series.Pinata.BANDS)
	else:
		_sign(_prize_sign, at, words, tint, -1.0, zoom, true, 1, FADE_LOOSE if flies else FADE)


# Rings opening from where the prize has just become there for the taking.
func _waves(tint: Color) -> void:
	if _rung <= 0.0:
		return
	var sheet := Pen.Sheet.new(self)
	for k: int in 2:
		var wave := clampf((1.0 - _rung) * 1.4 - k * 0.25, 0.0, 1.0)
		if wave > 0.0:
			sheet.frame(Badge.ring(1, pin(_rung_at), 26.0 + 110.0 * wave), Color(tint, pow(1.0 - wave, 1.5)), 6.0 * (1.0 - wave) + 1.0)
	sheet.draw(self)


# Where the prize's sign hangs: over the gong, or over the piñata wherever that swings or flies.
func _over_prize() -> Vector2:
	if series.pinata:
		return _perch(series.pinata.pos, Series.Pinata.RADIUS, OVER)
	return _perch(arena.special().pos, HEAD, _room)


# The same for the gold, the gate or the hot rock.
func _over_job() -> Vector2:
	var job := series.job
	match series.mode:
		Series.Mode.PAY: return _perch(job.cash, 44.0 if job.sword else 14.0, 5.0)
		Series.Mode.RUN: return _perch(job.target, Objective.GATE_HEIGHT, 5.0)
	return _perch(job.target, HEAD, _room)


# Fighters come first: a sign is gone before anyone gets behind it, and comes back once they've left. What it's
# for shows on the thing itself.
func _make_way(plate: Plate, held: Vector2, dt: float) -> void:
	plate.held = held
	var area := Rect2(held, Vector2.ZERO).grow(STONE)
	var near := NEARBY.y if plate.taken else NEARBY.x
	plate.taken = series.fighters.any(func(body: Fighter) -> bool: return _in_play(body) and _gap(area, _path(body)) < near)
	var goal := 0.0 if plate.taken else 1.0
	plate.seen = goal if still else move_toward(plate.seen, goal, dt / (BLINK if plate.taken else AGAIN))


# The part of the screen a fighter covers now or in a moment.
func _path(body: Fighter) -> Rect2:
	var space := _space(body)
	if body.hp <= 0:
		return space
	var way := Vector2(0, DROP * body.down) if body.diving else body.velocity * AHEAD
	return space.merge(Rect2(space.position + arena.view.basis_xform(way), space.size))


static func _gap(a: Rect2, b: Rect2) -> float:
	return (a.position - b.end).max(b.position - a.end).max(Vector2.ZERO).length()


# A sign for something at this spot in the arena. It hangs where _perch puts it and points at that thing,
# which may be off the screen or behind the score. "fade" is how much of it goes behind a marker.
func _sign(plate: Plate, at: Vector2, words: String, tint: Color, share := -1.0, zoom := 1.0, lit := false, pieces := 1, fade := FADE) -> void:
	var held := plate.held
	var stop := pin(at)
	var way := arena.view.basis_xform(Vector2(0, arena.down)).normalized()
	if not Rect2(Vector2.ZERO, SCREEN).has_point(stop) or way.dot(stop - held) < -STONE:
		way = held.direction_to(stop)
	# It gets out of the way of any marker in front of it.
	var space := Rect2(held, Vector2.ZERO).grow(STONE)
	var hidden := 0.0
	for body: Fighter in series.fighters:
		if _in_play(body):
			hidden += space.intersection(_marks[body.id].box()).get_area()
	_stone_at(held, way, words, tint, plate.seen * _hush(space) * (1.0 - fade * clampf(hidden / 260.0, 0.0, 1.0)), share, zoom, lit, pieces)


# Where on screen the sign for something hangs. "top" is how tall that thing is in world pixels, and "clear"
# the gap above it on screen. Near the edge of the screen the sign waits there.
func _perch(at: Vector2, top: float, clear: float) -> Vector2:
	var rise := arena.view.basis_xform(Vector2(0, -arena.down))
	return _off_score(pin(at) + rise * top + rise.normalized() * (clear + STONE + POINT), Vector2.ONE * STONE, 14.0)


# Keeps something this big this far from the edges of the screen, and below the score and the switch.
func _off_score(at: Vector2, half: Vector2, edge: float) -> Vector2:
	var margin := half + Vector2.ONE * edge
	at = at.clamp(margin, SCREEN - margin)
	for space: Rect2 in [SCORE, panel]:
		if space.grow_individual(half.x, half.y, half.x, half.y).has_point(at):
			at.y = space.end.y + half.y + 2.0
	return at


# A stone with an icon on it, dark unless "lit", and a pointer if it has a way to point. "share" fills its
# rim clockwise, in this many pieces. It grows from the tip of its pointer, and only bobs at full size.
func _stone_at(at: Vector2, way: Vector2, words: String, tint: Color, seen := 1.0, share := -1.0, zoom := 1.0, lit := false, pieces := 1) -> void:
	at += way * (STONE + POINT) * (1.0 - zoom)
	if not still and zoom >= 1.0:
		at -= way * (1.5 + 1.5 * sin(time * 5.0))
	var arrow := Transform2D(way.angle() - PI * 0.5, Vector2.ZERO)
	var plain := Color(1, 1, 1, seen)
	var strong := Color(tint, seen)
	draw_set_transform(at, 0.0, Vector2(zoom, zoom))
	if way:
		draw_mesh(_arrow_edge, null, arrow, plain)
	draw_mesh(_stone_edge, null, Transform2D.IDENTITY, plain)
	if way:
		draw_mesh(_arrow, null, arrow, strong)
	draw_mesh(_stone_lit if lit else _stone, null, Transform2D.IDENTITY, strong if lit else plain)
	var rim := Look.PAPER if lit else tint
	draw_mesh(_stone_rim, null, Transform2D.IDENTITY, Color(rim, 0.35 * seen if share >= 0.0 else seen))
	if share >= 0.0:
		var sheet := Pen.Sheet.new(self)
		var gap := 0.05 if pieces > 1 else 0.0
		for k: int in pieces:
			var from := float(k) / pieces
			sheet.arc(Vector2.ZERO, STONE * 1.02, 3.4, clampf(share - from, 0.0, 1.0 / pieces) - gap, Color(rim, seen), from + gap * 0.5)
		sheet.draw(self)
	if words in [Icon.GOLD, Icon.SWORD]:
		draw_mesh(_bar if words == Icon.GOLD else _blade, null, Transform2D.IDENTITY, plain)
	else:
		Type.draw(self, words, Vector2(0, -STONE * 0.49), STONE * 0.98, Color(Look.INK, seen) if lit else strong, Type.MID)
	draw_set_transform_matrix(Transform2D.IDENTITY)


# Where the target goes next: small and see-through, so it never looks like the real one.
func _preview(at: Vector2, words: String) -> void:
	var rise := arena.view.basis_xform(Vector2(0, -arena.down))
	var held := _off_score(pin(at) + rise * 8.0 + rise.normalized() * 24.0, Vector2.ONE * STONE * 0.7, 12.8)
	var small := Transform2D(0, Vector2(0.7, 0.7), 0, held)
	draw_mesh(_stone_edge, null, small, Color(1, 1, 1, 0.5))
	draw_mesh(_stone_rim, null, small, Color(Look.GOOD, 0.7))
	Type.draw(self, words, held - Vector2(0, 5.4), 10.8, Color(Look.GOOD, 0.7), Type.MID)
