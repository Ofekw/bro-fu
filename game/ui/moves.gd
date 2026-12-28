extends Node3D
## The stage of the controls guide. One fighter, big enough to see from across the room, acts out one move at a time,
## with somebody to hit or something to climb. When a player tries a move, their own fighter does it right there.

const Bolts = preload("res://game/ui/bolts.gd")
const Canyon = preload("res://game/ui/canyon.gd")
const Cast = preload("res://game/ui/cast.gd")
const Demo = preload("res://game/ui/demo.gd")
const Drill = preload("res://game/ui/drill.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Gift = preload("res://game/ui/gift.gd")
const Heap = preload("res://game/ui/heap.gd")
const Letters = preload("res://game/ui/letters.gd")
const Lineup = preload("res://game/ui/lineup.gd")
const Look = preload("res://game/view/look.gd")
const Marker = preload("res://game/ui/marker.gd")
const Plinth = preload("res://game/ui/plinth.gd")
const Rules = preload("res://game/rules.gd")
const Shape = preload("res://game/view/shape.gd")
const Act = Cast.Act
const Move = Drill.Move

# A fighter does what a player has just tried, at a point on the screen. The kinds are those of Series.event. The
# value of a cast is how many shots are left, that of a dash whether it goes up (-1), level (0) or down (1), and that
# of a pickup the suit.
signal acted(kind: StringName, id: int, at: Vector2, value: int)

# What players hear when an act begins. The others are quiet.
const HEARD := {
	Act.LEAP: &"jump", Act.FLIP: &"flip", Act.KICK: &"kick", Act.LAND: &"land", Act.TUCK: &"dive", Act.DASH: &"dash",
	Act.LUNGE: &"punch",
}
# How many pixels tall the fighters are in each move, and in the numbers below. Those grow along with them.
const TALL: Array[float] = [220.0, 215.0, 170.0, 195.0, 215.0, 180.0, 200.0, 180.0, 215.0]
const ONCE := 110.0
const DEPTH := -0.6
# One number for all of it in the cast, so that nobody leaps from one move to the next.
const PLACE := 20000
# Nobody this far out or this high up is in the picture, in units. How fast a runner crosses it, how fast everybody
# else gets to their places, and how long the runner rests in the middle.
const EXIT := 22.8
const CEILING := 15.0
# Further out than this a body is no longer all in the picture. A dash that somebody tries ends before that.
const SEEN := 18.0
const ENDS := 15.0
const SPRINT := 36.0
const HURRY := 30.0
const STOPS := 0.4
# How long before a move begins they have to be there, and how fast they get to where they belong after skipping ahead.
const READY := 0.15
const GLIDES := 20.0
# How far from the middle a scene may be, if it begins where somebody has pressed a button.
const LEFTMOST := -8.0
const RIGHTMOST := 3.0
# The acts, step by step: when a step ends, what the fighter does, where that takes it, how its height gets there,
# for ease(), and whether it presses the button to begin with.
const JUMP := [
	[0.24, Act.LEAP, Vector2(0, 1.5), 0.5, true],
	[0.62, Act.FLIP, Vector2(0, 2.6), 0.5, true],
	[0.88, Act.FALL, Vector2.ZERO, 2.0],
	[0.98, Act.LAND, Vector2.ZERO, 1.0],
	[1.35, Act.IDLE, Vector2.ZERO, 1.0],
]
# Then at a wall. They hold on to it for as long as they push that way, sliding down slowly, and from there a jump takes them up
# to a ledge that two jumps in the air don't reach.
const GRIPS := [
	[1.65, Act.LEAP, Vector2(HOLD, 2.2), 0.5, true],
	[2.75, Act.CLING, Vector2(HOLD, 1.0), 1.0],
	[3.1, Act.KICK, Vector2(-1.3, LEDGE + 0.4), 0.5, true],
	[3.25, Act.FALL, Vector2(LEDGED, LEDGE), 2.0],
	[3.35, Act.LAND, Vector2(LEDGED, LEDGE), 1.0],
	[4.1, Act.IDLE, Vector2(LEDGED, LEDGE), 1.0],
	[4.25, Act.LEAP, Vector2(-0.6, LEDGE + 0.35), 0.5],
	[4.5, Act.FALL, Vector2.ZERO, 2.0],
	[4.6, Act.LAND, Vector2.ZERO, 1.0],
	[5.0, Act.IDLE, Vector2.ZERO, 1.0],
]
const DROP := [
	[0.22, Act.LEAP, Vector2(SHELVED, SHELF + 0.5), 0.5],
	[0.3, Act.FALL, Vector2(SHELVED, SHELF), 2.0],
	[0.38, Act.LAND, Vector2(SHELVED, SHELF), 1.0],
	[0.46, Act.IDLE, Vector2(SHELVED, SHELF), 1.0],
	[0.72, Act.DROP, Vector2(SHELVED, 0), 2.0, true],
	[0.82, Act.LAND, Vector2(SHELVED, 0), 1.0],
	[1.2, Act.IDLE, Vector2(SHELVED, 0), 1.0],
]
const STOMP := [
	[1.5, Act.LEAP, Vector2(UNDER, 4.2), 0.5],
	[1.64, Act.TUCK, Vector2(UNDER, 4.2), 1.0, true],
	[1.8, Act.BOOTS, Vector2(UNDER, 0), 1.0],
	[2.0, Act.LAND, Vector2(UNDER, 0), 1.0],
	[2.5, Act.IDLE, Vector2(UNDER, 0), 1.0],
]
const WAITS := [[1.6, Act.IDLE, Vector2(SHELVED, 0), 1.0]]
const SHOOT := [
	[SHOTS[0], Act.IDLE, Vector2.ZERO, 1.0],
	[SHOTS[1], Act.IDLE, Vector2.ZERO, 1.0, true],
	[THROWS, Act.IDLE, Vector2.ZERO, 1.0, true],
]
const PUNCH := [
	[WINDS_UP, Act.IDLE, Vector2.ZERO, 1.0, true],
	[PUNCHES, Act.IDLE, Vector2.ZERO, 1.0],
	[2.69, Act.LUNGE, Vector2(1.25, 0), 1.0],
	[3.25, Act.IDLE, Vector2(1.25, 0), 1.0],
	[3.6, Act.RUN, Vector2.ZERO, 1.0],
	[4.1, Act.IDLE, Vector2.ZERO, 1.0],
]
const RELOADS := [[3.2, Act.IDLE, Vector2.ZERO, 1.0]]
# One dash along the ground and one up out of a stand, or just there and back if a dash can't go any way.
const WAYS := [
	[0.25, Act.IDLE, Vector2.ZERO, 1.0],
	[0.45, Act.DASH, Vector2(FAR, 0), 1.0, true],
	[0.75, Act.IDLE, Vector2(FAR, 0), 1.0],
	[0.95, Act.DASH, Vector2(0.94, 2.26), 1.0, true],
	[1.2, Act.FALL, Vector2.ZERO, 2.0],
	[1.3, Act.LAND, Vector2.ZERO, 1.0],
	[1.4, Act.IDLE, Vector2.ZERO, 1.0],
]
const LEVEL := [
	[0.25, Act.IDLE, Vector2.ZERO, 1.0],
	[0.45, Act.DASH, Vector2(FAR, 0), 1.0, true],
	[0.8, Act.IDLE, Vector2(FAR, 0), 1.0],
	[1.0, Act.DASH, Vector2.ZERO, 1.0, true],
	[1.4, Act.IDLE, Vector2.ZERO, 1.0],
]
# Then a prize drops in. They dash up to it, and down to the left out of the fall.
const FETCH := [
	[0.4, Act.IDLE, Vector2.ZERO, 1.0],
	[0.6, Act.DASH, Vector2(0, FAR), 1.0, true],
	[0.94, Act.FALL, Vector2(0.6, 2.2), 2.0],
	[1.12, Act.DASH, Vector2(LEFT, 0), 1.0, true],
	[1.24, Act.LAND, Vector2(LEFT, 0), 1.0],
	[MEETS + 0.5, Act.IDLE, Vector2(LEFT, 0), 1.0],
]
# Then a shot comes. A dash goes right through it. With Return to Sender it ends in front of the shot, and stays
# there until that flies back.
const THROUGH := [
	[2.0, Act.DASH, Vector2(1.2, 0), 1.0, true],
	[LEAVES, Act.IDLE, Vector2(1.2, 0), 1.0],
]
const RETURN := [
	[CAUGHT, Act.DASH, Vector2(CATCHES, 0), 1.0, true],
	[SENDS, Act.CATCH, Vector2(CATCHES, 0), 1.0],
	[LEAVES, Act.IDLE, Vector2(CATCHES, 0), 1.0],
]
const HOMEWARD := [[3.35, Act.RUN, Vector2.ZERO, 1.0], [3.8, Act.IDLE, Vector2.ZERO, 1.0]]
# Where the one who dashes waits for the shot, where a caught one stops them, and when all that happens.
const LEFT := -1.6
const CATCHES := -0.6
const MEETS := 1.8
const CAUGHT := 1.92
const SENDS := 2.28
const LEAVES := 3.0
# How far a dash goes, and how high up one has to begin that goes down.
const FAR := 3.2
const BELOW := 2.3
# How high the prize hangs, how big it is, how long after the dash to it began they have it, and how long they wait before
# that, so everybody can see what it's for and get it themselves. On a keyboard up is Jump as well, so for that long it
# doesn't mind if they jump first.
const PRIZE := 5.75
const BULK := 0.9
const TAKEN := 0.115
const OFFERS := 0.9
const LINGERS := 0.4
# How high the middle of a body and a gun are, how far a hand is from the middle, and a gun's end.
const WAIST := 1.81
const HIGH := 1.9
const ARM := 2.18
const MUZZLE := 1.1
# When they shoot, when they throw away the empty gun, wind up, punch and hit.
const SHOTS := [0.06, 0.75]
const THROWS := 2.1
const WINDS_UP := 2.25
const PUNCHES := 2.57
const HITS := 2.67
# How big the tag that counts those shots is, and how high its middle hangs over each fighter's head, in pixels.
const TAG := 2.0
const HANGS := [286.0, 243.0, 250.0, 256.0]
# The wall to hold on to: how far away its face is, and where a fighter hangs there. In a match the pose starts this far in as well.
const FACE := 2.15
const HOLD := FACE - 0.75
const PILLAR := Vector2(0.85, 5.4)
const GRIPPED := 0.32
# The ledge to reach from there: how high its top is, and where they stand on it.
const LEDGE := 2.75
const LEDGED := -2.4
# The plank to drop through: its size, how high its top is, and where they stand on it.
const PLANK := Vector2(2.2, 0.5)
const SHELF := 2.1
const SHELVED := 0.9
# Whoever gets stomped on, when that one comes in and when the boots get there.
const UNDER := -2.2
const COMES := 0.62
const STRUCK := 1.68
# The rock to shoot at, whoever hides behind it, whoever comes for a punch, and the one who shoots back.
const TARGET := 4.3
const ROCK := Vector2(0.9, 2.7)
const HIDES := 6.2
const BESIDE := 3.85
const SNIPER := 8.0
# How big the hole of a shot is in a match, which is what it sounds like here.
const SHOT_HOLE := 28
# How big a bolt is, how far it reaches ahead, and how fast it flies, comes and goes back.
const BOLT := 0.7
const TIP := 1.2
const FAST := 14.0
const SLOW := 10.0
const BACK := 14.0
# How long before a dash they push that way, and how long the wind trails behind it.
const POINTS := 0.2
const TRAILS := 0.15
# How far from the middle each of a Bro-Fu stands, in units, how long they take to get there, when the one in between
# drops in, and how long all of it takes. And how long aiming from one side to the other and back does.
const APART := 8.0
const RUNS_UP := 0.5
const DROPS_IN := 0.9
const LANDED := 1.25
const FIRES := RUNS_UP + 1.5
const GLAD := RUNS_UP + 2.1
const GREETS := RUNS_UP + 3.0
const LOOKS := 3.0
# The colors that the sun takes on for whoever tries something, lighter than they are so they stand out from it, and how
# quickly it does that and loses them again.
const SUNS: Array[Color] = [Color("9dff74", 0.85), Color("ff6f86", 0.8), Color("7db4ff", 0.85), Color("ffe34a", 0.85)]
const LIGHTS := 7.0
const DIMS := 1.6
# Out and back in: where they stand and where the other one does, in units, when they are out, when the floor stands up
# over them and when that crawls, when and where the hand comes up, where the leap ends, and when they pounce, bite, run
# home and are done.
const HERE := 6.0
const THERE := -6.5
const KNOCKED := 0.8
const BULGES := 1.1
const CRAWLS := Vector2(1.25, 1.7)
const HAND := 1.8
const GRAVE := 2.0
const LANDS := 2.85
const POUNCES := 3.35
const BITES := 3.5
const TURNS := 4.6
const OVER := 5.2

# The interface sets these before every tick: canyon, cast, bolts and heap once, then what the readers are
# trying and the house rules.
var canyon: Canyon
var cast: Cast
var bolts: Bolts
var heap: Heap
var drill: Drill
var options: Rules
# What hangs in front of the sun: air, or the color of whoever is trying something.
var haze: Color = Canyon.AIR[2]
# Who shows the move, how tall they are and how much bigger than in the tables, where the scene is, and which turn of
# the page and which move that was for.
var _id := -1
var _tall := ONCE
var _k := 1.0
# How tall they are in each move. Bodies that take up more room are shown this much smaller, so everything still happens where
# the tables say.
var _sizes: Array[float] = TALL.duplicate()
var _grows := 1.0
var _base := 0.0
var _turn := -1
var _last := -1
# Where the fighter is, where it was when the move began, and how far along it was, in units and seconds.
var _spot := Vector2.ZERO
var _from := Vector2.ZERO
var _was := INF
var _still := false
# How far it still is from where it belongs, because it has skipped ahead in its move.
var _slip := Vector2.ZERO
# How far everybody else has come in this scene, or INF for those who aren't in it yet. And how long whoever is in it
# from the start had to get there before it began.
var _came: Array[float] = [INF, INF, INF, INF]
var _led := 0.0
# What the fighter wears, whether it is out of its grave, and whether the rock is in pieces.
var _worn := 0
var _dead := false
var _broken := false
# Where each shot left the gun and how long ago, INF if it hasn't or if it's over. Where the second one got whoever hides
# behind the rock, and how long ago.
var _muzzles: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _flown: Array[float] = [INF, INF]
var _hit := Vector2.ZERO
var _fell := INF
# How long ago a prize hung there for anybody to take, INF if there wasn't one or somebody has it, and where. And whether
# it was still there when they pressed Dash.
var _prize := INF
var _prize_x := 0.0
var _hangs := false
# How thick the line between the two fists is, or 0 without one, and how thick it was a tick ago.
var _thick := 0.0
var _thin := 0.0
var _pillar := Lineup.Riser.new()
var _plank := Lineup.Riser.new()
var _ledge := Lineup.Riser.new()
var _rock := Lineup.Riser.new()
var _risers: Array[Lineup.Riser] = [_pillar, _plank, _ledge, _rock]
var _beam: Node3D
var _wind := Node3D.new()
var _gift := Gift.new()


func _init() -> void:
	_gift.bulk = BULK * _sizes[Move.DASH] / ONCE
	add_child(_gift)
	# The first shot is there right away.
	_rock.takes = 0.18


func chores() -> Array[Callable]:
	var list: Array[Callable] = [
		_stand_up.bind(_pillar, PILLAR * _sizes[Move.JUMP] / ONCE, 431), _stand_up.bind(_rock, ROCK * _sizes[Move.SHOOT] / ONCE, 433),
		_build_plank.bind(_plank, SHELF, _sizes[Move.DROP] / ONCE), _build_plank.bind(_ledge, LEDGE, _sizes[Move.JUMP] / ONCE),
		_build_lines, _gift.build,
	]
	return list


# Once a tick, before the cast's own.
func tick(dt: float, still: bool) -> void:
	_still = still
	_thin = _thick
	_thick = 0.0
	_worn = 0
	_dead = false
	_wind.visible = false
	_gift.visible = false
	_prize += dt
	drill.extra = 0
	drill.next = INF
	drill.prize = Vector2.ZERO
	var move := drill.at
	_k = _sizes[move] / ONCE
	_tall = _sizes[move] * _grows
	var turned := drill.turn != _turn
	var rushed := turned and drill.played >= 0.0
	if _id >= 0:
		_change(drill.who, rushed)
	_id = drill.who
	if turned:
		_start(move, rushed)
	for one: int in 4:
		if cast.hired(one):
			_tidy(cast.hire(one).model)
	cast.hire(_id).model.figure.armed = float(move == Move.AIM or move == Move.SHOOT)
	# They can still be on their way while it gets ready, but it only begins once they are there. After that it goes on
	# even while they are out of the picture.
	var on := cast.there(_id) or drill.played > 0.0 or drill.played < -READY
	if on and not still:
		drill.play(dt)
	if drill.played < 0.0 and not still:
		_wait(dt)
	else:
		_act(move, dt if on and drill.goes() else 0.0)
	if not still and not drill.goes():
		# While it waits for somebody to try, it says again how it works.
		drill.extra = 0
	if move != Move.DASH and _prize < LINGERS:
		var at := _at(Vector2(_prize_x, PRIZE * _sizes[Move.DASH] / ONCE), 0.6)
		_gift.offer(at, at, maxf(0.0, _prize - (LINGERS - Gift.FETCHES if move == Move.JUMP else 0.0)), -1.0)
	var model := cast.hire(_id).model
	model.wear(_worn)
	model.undead = _dead
	drill.inward = -1.0 if _spot.x > 0.0 else 1.0
	_count(dt)
	_set_up(move, rushed)
	_settle(dt, still)
	# The sun is a spotlight on whoever has just tried something.
	_tint(SUNS[_id] if drill.asked else Canyon.AIR[2], LIGHTS if drill.asked else DIMS, dt)


# Whose turn it is now. Whoever has pressed something is there at once, in the middle of whatever the one before was
# doing. Otherwise that one leaves and the next one comes in.
func _change(to: int, rushed: bool) -> void:
	var actor := cast.hire(_id)
	if rushed and not cast.there(_id):
		# They don't have to land first.
		_spot = _where(actor.model)
		actor.share = 1.0
		actor.landed = INF
	if to == _id:
		return
	actor.model.wear(0)
	if _still or drill.played >= 0.0:
		cast.swap(_id, to)
		return
	var model := cast.hire(to).model
	_spot = _where(model) if model.visible and absf(model.position.x) < EXIT else Vector2(_begins(drill.at), 0)


static func _where(model: FighterModel) -> Vector2:
	return Vector2(model.position.x, maxf(0.0, model.position.y))


# The page has turned. Everybody goes on from where they are, and whoever has pressed something does it right there.
func _start(move: int, rushed: bool) -> void:
	_hangs = rushed and move == Move.DASH and _prize < LINGERS
	if _hangs:
		_base = _prize_x
	elif _still or not rushed:
		_base = 0.0
	elif move != _last:
		_base = clampf(_spot.x, LEFTMOST, RIGHTMOST)
	_slip = Vector2.ZERO
	if _still:
		_spot = Vector2.ZERO
	elif rushed and move == Move.DASH:
		# It ends where everybody can see it.
		var far := drill.dashes.x * FAR * _k
		var x := clampf(_spot.x, -ENDS - minf(far, 0.0), ENDS - maxf(far, 0.0))
		_slip.x = _spot.x - x
		_spot.x = x
	elif rushed and move != Move.MOVE and absf(_spot.x) > SEEN:
		# Out there nobody would see what they do.
		_spot.x = _base
	_from = _spot
	_was = INF
	_broken = false
	_flown.fill(INF)
	_fell = INF
	_led = 0.0 if rushed and not _still else Drill.LEADS
	_came.fill(INF)
	_turn = drill.turn
	_last = move


func _tint(to: Color, pace: float, dt: float) -> void:
	haze = to if _still else haze.lerp(to, 1.0 - exp(-pace * dt))


# Another page has the canyon, and finds everybody as they always are.
func rest(dt: float, still: bool) -> void:
	if _id >= 0:
		for one: int in 4:
			if cast.hired(one):
				var model := cast.hire(one).model
				_tidy(model)
				model.wear(0)
				model.undead = false
				model.figure.armed = 1.0
	_id = -1
	_turn = -1
	_last = -1
	_spot = Vector2.ZERO
	_prize = INF
	_thick = 0.0
	_still = still
	_tint(Canyon.AIR[2], DIMS, dt)
	_wind.visible = false
	_gift.visible = false
	for part in _risers:
		part.up = false
	_settle(dt, still)


# After the cast's tick: the line between the two fists.
func follow() -> void:
	if _beam:
		Demo.join(_beam, cast, (maxi(_id, 0) + 2) % 4 if _thick > 0.0 else 0, maxi(_id, 0), _thick * _k)


# What this move takes comes out of the ledge, right away if somebody has just pressed the button.
func _set_up(move: int, rushed: bool) -> void:
	_pillar.up = move == Move.JUMP and options.climb
	_ledge.up = _pillar.up
	_plank.up = move == Move.DROP
	_rock.up = move == Move.SHOOT and not _broken
	match move:
		Move.JUMP:
			_pillar.stands = _at(_put(FACE + PILLAR.x * 0.5), -0.4)
			_ledge.stands = _at(_put(LEDGED, LEDGE - PLANK.y), 0.8)
		Move.DROP:
			_plank.stands = _at(_put(SHELVED, SHELF - PLANK.y), 0.8)
		Move.SHOOT:
			_rock.stands = _at(_put(TARGET + ROCK.x * 0.5), -0.4)
	if rushed:
		for part in _risers:
			if part.up:
				part.share = maxf(part.share, 0.01)


func _settle(dt: float, still: bool) -> void:
	for part in _risers:
		part.tick(dt, still)


# Nobody keeps anything from the move before.
func _tidy(model: FighterModel) -> void:
	Demo.settle(model)
	model.rear = 0.0
	model.figure.armed = 0.0


static func _at(spot: Vector2, near := 0.0) -> Vector3:
	return Vector3(spot.x, spot.y, DEPTH + near)


# A place of the tables, in units.
func _put(x: float, y := 0.0) -> Vector2:
	return Vector2(_base + x * _k, y * _k)


# Gets to where the move begins, while whatever it takes comes out of the ledge and whoever it takes comes running.
func _wait(dt: float) -> void:
	_go_to(_begins(drill.at), dt)
	_from = _spot
	var since := drill.played + _led
	match drill.at:
		Move.SHOOT:
			_enter(1, _put(HIDES).x, 1.0, since, dt)
		Move.BRO:
			_enter(2, -APART, -1.0, since, dt)
		Move.BACK:
			_meet(since, dt)


func _begins(move: int) -> float:
	return APART if move == Move.BRO else HERE if move == Move.BACK else 0.0


# Runs there, or falls to the ground first.
func _go_to(x: float, dt: float) -> Cast.Actor:
	var act := Act.FALL if _spot.y > 0.01 else Act.RUN if absf(_spot.x - x) > 0.01 else Act.IDLE
	var side := signf(x - _spot.x) if act == Act.RUN else -1.0 if x > 0.0 else 1.0
	_spot = Vector2(move_toward(_spot.x, x, HURRY * dt), move_toward(_spot.y, 0.0, HURRY * dt))
	var actor := cast.ask(_id, PLACE, _at(_spot), _tall, act, side)
	if act == Act.RUN:
		_jog(actor, HURRY)
	return actor


# Runs this fast, in units a second. Its act already tells its loose clothes, so the way there mustn't tell them again.
func _jog(actor: Cast.Actor, pace: float) -> void:
	actor.tempo = pace / (Cast.PACES[Act.RUN].x * _tall / Cast.PIXELS)
	if actor.share >= 1.0:
		actor.model.position = actor.to


func _act(move: int, dt: float) -> void:
	match move:
		Move.MOVE:
			_run(dt)
		Move.JUMP:
			var beat := _walk(JUMP + GRIPS if options.climb else JUMP, dt)
			if options.climb:
				drill.extra = int(beat >= JUMP[-1][0]) + int(beat >= GRIPS[1][0])
			# Another press is the second jump, or the one off the wall.
			if beat < JUMP[0][0]:
				drill.next = JUMP[0][0]
			elif options.climb and beat >= GRIPS[0][0] and beat < GRIPS[1][0]:
				drill.next = GRIPS[1][0]
			var actor := cast.hire(_id)
			if actor.act == Act.CLING:
				actor.model.figure.climb = GRIPPED + actor.into
		Move.DROP:
			var beat := _walk(DROP + (STOMP if options.boots else WAITS), dt)
			if options.boots:
				_stomp(beat, dt)
		Move.AIM:
			_beat(LOOKS)
			if _go_to(0.0, dt).act == Act.IDLE:
				# This stance is the narrowest one they can aim in.
				var looks := drill.looks()
				cast.ask(_id, PLACE, _at(_spot), _tall, Act.LAND, -1.0 if looks.x < 0.0 else 1.0).aim = looks
			var model := cast.hire(_id).model
			drill.muzzle = canyon.on_screen(model.transform * model.muzzle())
			if dt > 0.0:
				drill.press(move)
		Move.SHOOT:
			var beat := _walk(SHOOT + (PUNCH if options.fists else RELOADS), dt)
			drill.extra = int(beat >= SHOTS[1]) + int(beat >= THROWS)
			# Another press is the next shot, and then the punch.
			for press: float in SHOTS + ([THROWS] if options.fists else []):
				if beat < press:
					drill.next = press
					break
			_fire(beat, dt)
			if options.fists:
				_punch(beat, dt)
		Move.DASH:
			_dash_about(dt)
		Move.BRO:
			_greet(dt)
		Move.BACK:
			if drill.again == Drill.Again.CLIMB:
				_climb_out(dt)
			else:
				_hop_home(dt)


# Only what somebody asks for makes a sound. While the page goes through the moves by itself it's quiet. "step" is who does it, counted
# from whoever is trying the move.
func _say(kind: StringName, at: Vector3, value := 0, step := 0) -> void:
	if not _still and drill.asked:
		acted.emit(kind, (_id + step) % 4, canyon.on_screen(at), value)


# How far into the move the fighter is, if it takes this long.
func _beat(lasts: float) -> float:
	# A dash that somebody tries is over sooner than the one that's shown.
	var beat: float = 0.14 if drill.dashes else _pose(drill.at)
	if not _still:
		drill.lasts = lasts
		beat = drill.beat()
		if beat < _was:
			# From the top, wherever the fighter is.
			_from = _spot
	_was = beat
	return beat


# How far into a move they are shown when nothing may move.
func _pose(move: int) -> float:
	return Drill.POSES[move]


# Out on one side and in on the other, first the way somebody pushed, and then all the way back.
func _run(dt: float) -> void:
	var way := drill.way
	var first := (EXIT * 2.0 - _from.x * way) / SPRINT
	var second := first + STOPS + EXIT * 2.0 / SPRINT
	var beat := _beat(second + STOPS)
	var back := beat >= first + STOPS
	var runs := beat < first or (back and beat < second)
	var side := -way if back else way
	var far := SPRINT * minf(beat - first - STOPS, second - first - STOPS) if back else _from.x * way + SPRINT * minf(beat, first)
	_spot = Vector2(side * wrapf(far, -EXIT, EXIT), move_toward(_spot.y, 0.0, HURRY * dt))
	var act := Act.FALL if _spot.y > 0.01 else Act.RUN if runs else Act.IDLE
	var actor := cast.ask(_id, PLACE, _at(_spot), _tall, act, side)
	if act == Act.RUN:
		_jog(actor, SPRINT)
	if runs and dt > 0.0:
		drill.press(Move.MOVE, Vector2(side, 0))


# Two dashes, or the one that somebody tries. Then there's a prize to fetch, and in the end somebody shoots at them.
func _dash_about(dt: float) -> void:
	var own := drill.dashes != Vector2.ZERO
	var prizes := options.dash_ways and options.pinata
	# Whoever dashes up to one that hangs there has it already.
	var grabs := prizes and _hangs and drill.dashes.y <= -0.6 and absf(_from.x - _base) <= 1.5 * _k
	var steps: Array = _open_with(drill.dashes) if own else (WAYS if options.dash_ways else LEVEL).duplicate()
	var over: float = steps[-1][0]
	var taken: float = steps[0][0] + TAKEN
	# How much later than in the tables the shot comes.
	var later := maxf(0.0, over - 1.0)
	if prizes and not grabs:
		var fetches := over + OFFERS
		later = fetches + 0.5
		taken = fetches + FETCH[0][0] + TAKEN
		steps.append_array(_after(FETCH, fetches))
	else:
		steps.append_array([[over + 0.12, Act.RUN, Vector2(LEFT, 0), 1.0], [MEETS + later, Act.IDLE, Vector2(LEFT, 0), 1.0]])
	steps.append_array(_after((RETURN if options.rally else THROUGH) + HOMEWARD, later))
	var beat := _walk(steps, dt)
	_catch(beat - later, dt)
	_blow(beat, steps)
	if prizes:
		_offer(beat, dt, over, taken, Vector2(drill.dashes.x, -drill.dashes.y) if grabs else Vector2.UP)
	if grabs:
		# Nobody has to tell them.
		drill.prize = Vector2.ZERO
	drill.extra = int(beat >= later + 1.1)


# The same steps, but later.
static func _after(steps: Array, seconds: float) -> Array:
	return steps.map(func(step: Array) -> Array: return [step[0] + seconds] + step.slice(1))


# A dash that somebody tries, from wherever they are, and back to the middle. To go down, they have to be up first.
func _open_with(way: Vector2) -> Array:
	var from := Vector2((_from.x - _base) / _k, maxf(_from.y / _k, BELOW * maxf(way.y, 0.0)))
	var to := Vector2(from.x + way.x * FAR, clampf(from.y - way.y * FAR, 0.0, FAR))
	var rises := from.y > _from.y / _k + 0.1
	var starts := 0.14 if rises else 0.04
	return [
		[starts, Act.LEAP if rises else Act.IDLE, from, 0.5],
		[starts + 0.2, Act.DASH, to, 1.0, true],
		[0.6, Act.FALL if to.y else Act.LAND, Vector2(to.x, 0), 2.0],
		[0.72, Act.LAND, Vector2(to.x, 0), 1.0],
		[0.9, Act.IDLE, Vector2(to.x, 0), 1.0],
		[0.9 + maxf(0.05, absf(to.x) * _k / HURRY), Act.RUN, Vector2.ZERO, 1.0],
	]


# Takes the fighter through its steps, and returns how far along it is.
func _walk(steps: Array, dt: float) -> float:
	var was := _was
	var beat := _beat(steps[-1][0])
	var i := 0
	while i < steps.size() - 1 and beat >= steps[i][0]:
		i += 1
	var began: float = steps[i - 1][0] if i else 0.0
	var from: Vector2 = _put(steps[i - 1][2].x, steps[i - 1][2].y) if i else _from
	var to: Vector2 = _put(steps[i][2].x, steps[i][2].y)
	var share: float = (beat - began) / (steps[i][0] - began)
	var before_that := _spot
	_spot = Vector2(lerpf(from.x, to.x, share), lerpf(from.y, to.y, ease(share, steps[i][3])))
	if drill.skips:
		_slip = before_that - _spot
		drill.skips = false
	_slip *= exp(-GLIDES * dt)
	_spot += _slip
	var act: Act = steps[i][1]
	var way := _way(act, from, to)
	if steps[i].size() > 4 and beat - dt < began:
		drill.press(drill.at, way)
	elif i + 1 < steps.size() and steps[i + 1].size() > 4 and beat > steps[i][0] - POINTS:
		var ahead := _way(steps[i + 1][1], to, _put(steps[i + 1][2].x, steps[i + 1][2].y))
		if ahead:
			drill.point(drill.at, ahead)
	var actor := cast.ask(_id, PLACE, _at(_spot), _tall, act, -1.0 if to.x < from.x - 0.01 else 1.0)
	if act == Act.DASH:
		actor.aim = way if way else Vector2.RIGHT
	elif act == Act.LAND:
		actor.model.figure.thud = 0.5
	elif act == Act.RUN:
		_jog(actor, HURRY)
	# Whoever was on the ground already only comes to a stop.
	if dt and (beat < was or was < began) and HEARD.has(act) and (act != Act.LAND or before_that.y > 0.0):
		var before: Act = steps[i - 1][1] if i else Act.IDLE
		var kind: StringName = &"thud" if before == Act.BOOTS else HEARD[act]
		_say(kind, _at(_spot + Vector2(0, WAIST * _k)), roundi(way.y))
	if act != Act.IDLE and act != Act.RUN:
		while i and steps[i - 1][1] == act:
			i -= 1
		actor.into = beat - (steps[i - 1][0] if i else 0.0)
	return beat


# Which way a dash goes on the screen, where down is down. Zero if it's no dash.
static func _way(act: Act, from: Vector2, to: Vector2) -> Vector2:
	return ((to - from) * Vector2(1, -1)).normalized() if act == Act.DASH else Vector2.ZERO


# Somebody else on the stage, exactly there. Null until the cast has them.
func _other(step: int, spot: Vector2, act: Act, side: float) -> Cast.Actor:
	var id := (_id + step) % 4
	if not cast.hired(id):
		return null
	var actor := cast.ask(id, PLACE, _at(spot), _tall, act, side)
	actor.share = 1.0
	actor.landed = INF
	return actor


# Runs in from one side, or from where they already are, stops there and faces the middle. "since" is how long ago they
# set out, for a scene that doesn't begin at its beginning.
func _enter(step: int, x: float, side: float, since: float, dt: float) -> Cast.Actor:
	var id := (_id + step) % 4
	if since < 0.0 or not cast.hired(id):
		_came[id] = INF
		return null
	if _came[id] < INF and not _still:
		_came[id] = move_toward(_came[id], x, HURRY * dt)
	else:
		var was := cast.hire(id)
		var at := was.model.position
		var here := was.model.visible and was.act != Act.KO and at.y < 0.5 and absf(at.x) < EXIT and not _still
		_came[id] = move_toward(at.x if here else EXIT * side, x, HURRY * since)
	var left := x - _came[id]
	var runs := absf(left) > 0.01
	var actor := _other(step, Vector2(_came[id], 0), Act.RUN if runs else Act.IDLE, signf(left) if runs else -side)
	if runs:
		_jog(actor, HURRY)
	return actor


# Whoever somebody who's out comes back to: the rival they bite, or the teammate who helps them up.
func _meet(since: float, dt: float) -> Cast.Actor:
	var climbs := drill.again == Drill.Again.CLIMB
	var other := _enter(1 if climbs else 2, THERE, -1.0, since, dt)
	if other:
		other.model.figure.armed = float(climbs)
	return other


# Knocked out of the picture, to one side or, with enough lift, over the top.
func _fly(step: int, from: Vector2, side: float, gone: float, lift := 12.0) -> void:
	_came[(_id + step) % 4] = INF
	var spot := from + Vector2(side * 24.0 * gone, maxf(lift * gone - 20.0 * gone * gone, -from.y))
	if absf(spot.x) < EXIT and spot.y < CEILING:
		_other(step, spot, Act.KO, -1.0 if side > 0.0 else 1.0)
	elif cast.hired((_id + step) % 4):
		cast.hire((_id + step) % 4).model.visible = false


# Lands with both boots on somebody's head.
func _stomp(beat: float, dt: float) -> void:
	drill.extra = int(beat >= DROP[-1][0])
	var under := _put(UNDER)
	if beat < STRUCK:
		_enter(1, under.x, -1.0, beat - COMES, dt)
	else:
		_fly(1, under, -1.0, beat - STRUCK)
	if Demo.passes(STOMP[2][0], beat, dt):
		canyon.crumble(_at(under, 1.0), 0.8 * _k, 7, true)


# The first shot goes into the rock, and that's the end of it. The second one gets whoever was hiding behind it.
func _fire(beat: float, dt: float) -> void:
	var model := cast.hire(_id).model
	var face := _at(_put(TARGET, HIGH), 0.6)
	var hides := _put(HIDES).x
	if _fell < INF:
		_fell += dt
		_fly(1, _hit, 1.0, _fell)
	else:
		var rival := _enter(1, hides, 1.0, beat + _led, dt)
		if rival:
			hides = rival.to.x
	for i: int in SHOTS.size():
		var fires := Demo.passes(SHOTS[i], beat, dt)
		if fires or _still:
			_muzzles[i] = model.transform * model.muzzle()
			_flown[i] = maxf(0.0, beat - SHOTS[i]) if fires or beat >= SHOTS[i] else INF
		elif _flown[i] < INF:
			_flown[i] += dt
		if fires:
			model.fire()
			_say(&"cast", _muzzles[i], SHOTS.size() - 1 - i)
		if _flown[i] == INF:
			continue
		var gone := _flown[i] * FAST * _k
		if gone < (hides - 0.5 * _k if i else face.x) - _muzzles[i].x - TIP * _k:
			bolts.hold(i, _muzzles[i] + Vector3(gone, 0, 0), 1.0, BOLT * _k)
			continue
		_flown[i] = INF
		if i:
			_hit = Vector2(hides, 0)
			_fell = 0.0
		else:
			_say(&"dig", face, SHOT_HOLE)
			_burst()


# The rock goes to pieces.
func _burst() -> void:
	_broken = true
	_rock.share = 0.0
	var dice := canyon.random
	for i: int in 18:
		var at := _at(_put(TARGET + ROCK.x * dice.randf(), ROCK.y * dice.randf_range(0.1, 1.0)), 0.3)
		canyon.toss(at, Vector3(dice.randf_range(-2.0, 9.0), dice.randf_range(2.0, 9.0), dice.randf_range(0.0, 3.0)), 0.9, 0.3)


# What the tag over their head says in a match: how many shots are left, and then that there's a fist.
func _count(dt: float) -> void:
	var on := drill.at == Move.SHOOT and cast.there(_id)
	drill.tagged = move_toward(drill.tagged, float(on), dt / 0.2)
	if drill.at != Move.SHOOT:
		return
	var tag := drill.tag
	var beat := _was if _was < INF else 0.0
	tag.id = _id
	tag.capacity = SHOTS.size()
	tag.take(int(beat < SHOTS[0]) + int(beat < SHOTS[1]))
	var bare := options.fists and not tag.ammo
	if bare and tag.holds == Marker.Holds.SHOTS and not _still:
		tag.bump = 0.3
	tag.holds = Marker.Holds.FISTS if bare else Marker.Holds.SHOTS
	# The fighter holds it large enough.
	tag.gun_left = false
	tag.tick(dt, _still)
	tag.zoom = TAG
	tag.measure(dt)
	tag.at = Vector2(canyon.on_screen(_at(_spot)).x, HANGS[_id])


# Without any shots left they throw the gun away, and a fist does it too.
func _punch(beat: float, dt: float) -> void:
	var model := cast.hire(_id).model
	var chest := _at(_spot + Vector2(0, WAIST * _k))
	if beat >= THROWS:
		model.figure.armed = 0.0
	if beat >= WINDS_UP and beat < PUNCHES:
		model.windup = (beat - WINDS_UP) / (PUNCHES - WINDS_UP)
		drill.press(Move.SHOOT)
	if Demo.passes(THROWS, beat, dt):
		model.throw()
		_say(&"throw", chest)
	if Demo.passes(WINDS_UP, beat, dt):
		_say(&"windup", chest)
	var beside := _put(BESIDE)
	if beat < HITS:
		_enter(3, beside.x, 1.0, beat - THROWS + 0.05, dt)
	else:
		_fly(3, beside, 1.0, beat - HITS)


# Somebody shoots at them from the right. They dash right into it, and it's theirs, or it flies back.
func _catch(beat: float, dt: float) -> void:
	var at := _at(_put(0.15, HIGH), 0.4)
	if options.rally:
		at = Cast.hands(_at(_put(CATCHES)), _tall, Vector2.RIGHT)
	var sniper := _put(SNIPER)
	var fires := CAUGHT - (sniper.x - MUZZLE * _k - at.x) / (SLOW * _k)
	var struck := SENDS + (sniper.x - at.x - 1.0) / (BACK * _k) if options.rally else INF
	if beat >= struck:
		_fly(1, sniper, 1.0, beat - struck)
	elif beat < LEAVES:
		var rival := _enter(1, sniper.x, 1.0, beat - 0.3, dt)
		if rival:
			rival.model.figure.armed = 1.0
			if Demo.passes(fires, beat, dt):
				rival.model.fire()
	if beat >= fires and beat < CAUGHT:
		bolts.hold(SHOTS.size(), at + Vector3((CAUGHT - beat) * SLOW * _k, 0, 0), -1.0, BOLT * _k)
	elif options.rally and beat >= CAUGHT and beat < struck:
		bolts.send_back(_id, at, 1.0, _tall / Cast.PIXELS, (beat - CAUGHT) / (SENDS - CAUGHT), maxf(0.0, beat - SENDS) * BACK * _k)
	drill.gain = beat - CAUGHT if beat >= CAUGHT and not options.rally else INF
	if Demo.passes(CAUGHT, beat, dt):
		_say(&"rally" if options.rally else &"dodge", at)


# The wind that trails behind a dash, whichever way it goes.
func _blow(beat: float, steps: Array) -> void:
	for i: int in range(1, steps.size()):
		var way: Vector2 = (steps[i][2] - steps[i - 1][2]) * _k
		var far := way.length()
		if steps[i][1] != Act.DASH or not far:
			continue
		var began: float = steps[i - 1][0]
		var takes: float = steps[i][0] - began
		var head := far * clampf((beat - began) / takes, 0.0, 1.0)
		var tail := far * clampf((beat - began - TRAILS) / takes, 0.0, 1.0)
		if head - tail > 0.05:
			# It starts behind the body, not in the middle of it.
			var back := 1.7 * minf(_k, head - tail)
			way /= far
			var from := _put(steps[i - 1][2].x, steps[i - 1][2].y + WAIST) + way * (tail - back)
			_wind.visible = true
			_wind.position = _at(from, -0.3)
			_wind.rotation.z = way.angle()
			_wind.scale = Vector3(head - tail + back, _k, 1)


# The prize over the one who dashes, once it has dropped in. On the way past, with a hand up this way, they take it
# along, and wear what was in it until the end.
func _offer(beat: float, dt: float, drops: float, taken: float, up: Vector2) -> void:
	var at := _at(_put(0, PRIZE), 0.6)
	if beat < taken - 0.0001:
		var hangs := INF if _hangs else beat - drops
		_gift.offer(at, at, 1.0, hangs)
		if hangs >= Gift.DROPS and not _still:
			_prize = 0.0
			_prize_x = _base
			drill.prize = canyon.on_screen(at)
		return
	_prize = INF
	var hand := _at(_spot + (Vector2(0, WAIST) + up * ARM) * _k, 0.6)
	if _gift.offer(at, hand, beat - taken, -1.0):
		_worn = Gift.SUIT
	if Demo.passes(taken, beat, dt):
		_say(&"pickup", hand, Gift.SUIT)


# Two of a team call each other, and a beam joins their fists. Whoever drops in between them is out.
func _greet(dt: float) -> void:
	var mate := (_id + 2) % 4
	var beat := _beat(GREETS)
	drill.extra = int(beat >= FIRES - 0.1)
	if beat < RUNS_UP or not cast.hired(mate):
		var share := minf(1.0, beat / RUNS_UP)
		var runs := absf(_from.x - APART) > 0.01
		_spot = Vector2(lerpf(_from.x, APART, share), lerpf(_from.y, 0.0, share))
		var actor := cast.ask(_id, PLACE, _at(_spot), _tall, Act.RUN if runs else Act.IDLE, signf(APART - _from.x) if runs else -1.0)
		if runs:
			_jog(actor, HURRY)
		_enter(2, -APART, -1.0, beat + _led, dt)
	else:
		_spot = Vector2(APART, 0)
		_thick = Demo.both_arms(cast, [_id, mate], PLACE, _at(Vector2.ZERO), APART, _tall, beat - RUNS_UP)
		if _thick > _thin:
			_say(&"beam" if _thick > 1.0 else &"answer" if _thin else &"offer", _at(_spot + Vector2(0, WAIST * _k)))
		if _thick > 0.0 and dt > 0.0:
			drill.press(Move.BRO)
		if beat >= GLAD:
			for one: int in [_id, mate]:
				cast.hire(one).act = Act.WIN
	if beat >= FIRES:
		_fly(1, Vector2.ZERO, 0.25, beat - FIRES, 38.0)
	elif beat >= DROPS_IN:
		var fallen := minf(1.0, (beat - DROPS_IN) / (LANDED - DROPS_IN))
		_other(1, Vector2(0, 16.0 * (1.0 - fallen * fallen)), Act.FALL if fallen < 1.0 else Act.LAND if beat < LANDED + 0.15 else Act.IDLE, 1.0)
		if Demo.passes(LANDED, beat, dt):
			canyon.crumble(_at(Vector2.ZERO, 1.0), 1.4, 6, true)


# Out at night. They crawl under the floor to where their hand comes up, leap out of their grave and bite whoever did it.
func _climb_out(dt: float) -> void:
	var beat := _beat(OVER)
	drill.extra = int(beat >= BULGES) + int(beat >= LANDS)
	var there := Vector2(THERE, 0)
	if beat >= BITES:
		_fly(1, there, -1.0, beat - BITES)
	else:
		var rival := _meet(beat + _led, dt)
		if rival and Demo.passes(KNOCKED - 0.15, beat, dt):
			rival.model.fire()
	var shot := (beat - KNOCKED + 0.15) / 0.15
	if shot >= 0.0 and shot < 1.0:
		bolts.hold(0, _at(Vector2(lerpf(THERE + 2.0, HERE - 1.0, shot), HIGH * _k), 0.4), 1.0, BOLT * _k)
	if beat < KNOCKED:
		_go_to(HERE, dt)
	elif beat < HAND:
		_fly(0, Vector2(HERE, 0), 1.0, beat - KNOCKED)
		var crawled := smoothstep(CRAWLS.x, CRAWLS.y, beat)
		var under := Vector2(lerpf(HERE, GRAVE, crawled), 0)
		heap.bulge(_id, _at(under, 0.6), _tall / Cast.PIXELS, Vector2(-0.7, -0.7), beat - BULGES)
		if dt and crawled > 0.0 and crawled < 1.0 and fmod(beat, 0.1) < dt:
			canyon.crumble(_at(under, 1.0), 0.6, 2, true)
	elif beat < Drill.LEAPS:
		# It comes up right there, not from the wings.
		_spot = Vector2(GRAVE, 0)
		var hand := _other(0, _spot, Act.IDLE, -1.0)
		hand.rises = beat - HAND
		hand.aim = Vector2(-0.7, -0.7)
	elif beat < LANDS:
		var gone := (beat - Drill.LEAPS) / (LANDS - Drill.LEAPS)
		_spot = Vector2(lerpf(GRAVE, 0.0, gone), 1.9 * _k * sin(gone * PI))
		_other(0, _spot, Act.LEAP if gone < 0.5 else Act.FALL, -1.0)
	elif beat < POUNCES:
		_spot = Vector2.ZERO
		_other(0, _spot, Act.LAND if beat < LANDS + 0.12 else Act.IDLE, -1.0).model.rear = clampf((beat - Drill.REARS) / 0.22, 0.0, 1.0)
	elif beat < BITES:
		_spot = Vector2(lerpf(0.0, THERE + 1.3, (beat - POUNCES) / (BITES - POUNCES)), 0)
		_other(0, _spot, Act.DASH, -1.0).aim = Vector2.LEFT
	elif beat < TURNS:
		_other(0, _spot, Act.WIN if beat >= BITES + 0.25 else Act.LAND, -1.0)
	else:
		_go_to(HERE, dt)
	_dead = beat >= Drill.LEAPS and beat < BITES
	if Demo.passes(Drill.LEAPS, beat, dt):
		drill.press(Move.JUMP)
	if Demo.passes(POUNCES, beat, dt):
		drill.press(Move.SHOOT)
	if Demo.passes(HAND, beat, dt) or Demo.passes(Drill.LEAPS, beat, dt):
		canyon.crumble(_at(Vector2(GRAVE, 0), 1.0), 1.6, 8, true)


# Out by day. They get back to a teammate, who helps them up.
func _hop_home(dt: float) -> void:
	var beat := _beat(OVER)
	var kneels := beat >= 2.4 and beat < 3.3
	var mate := _meet(beat + _led, dt)
	if mate and kneels:
		mate.act = Act.KNEEL
	elif mate and beat >= 3.3 and beat < TURNS:
		mate.act = Act.WIN
	if beat < KNOCKED:
		_go_to(HERE, dt)
	elif beat < 3.1:
		_fly(0, Vector2(HERE, 0), 0.25, beat - KNOCKED, 38.0)
		_spot = Vector2(THERE + 4.5, 0)
	elif beat < TURNS:
		_other(0, _spot, Act.WIN, -1.0)
	else:
		_go_to(HERE, dt)


func _stand_up(riser: Lineup.Riser, size: Vector2, key: int) -> void:
	Demo.pillar(riser, canyon, size, key)
	add_child(riser.node)


func _build_plank(riser: Lineup.Riser, high: float, k: float) -> void:
	var wide := PLANK.x / PLANK.y * 100.0
	var outline := Letters.piece(PackedVector2Array([Vector2(0, 20), Vector2(18, 0), Vector2(wide - 22, 0), Vector2(wide, 24),
		Vector2(wide - 10, 64), Vector2(wide - 46, 100), Vector2(38, 100), Vector2(8, 60)]))
	canyon.add(Plinth.hew(outline, PLANK * k, [[0.17 * k, Look.CREAM], [0.17 * k, Look.MAGENTA], [0.3 * k, Look.ORANGE]], 435),
		Vector3.ZERO, canyon.rock, riser.node)
	riser.deep = high * k + 0.6
	riser.takes = 0.22
	riser.node.visible = false
	add_child(riser.node)


# The Bro-Fu's line, and the wind behind a dash to the right: one unit long, and thinner towards its tail.
func _build_lines() -> void:
	_beam = Demo.line(canyon)
	add_child(_beam)
	var made := Shape.new()
	for streak: Array in [[-0.95, 0.0, 0.05], [-0.45, 0.25, 0.08], [0.0, 0.0, 0.1], [0.5, 0.15, 0.08], [0.95, 0.35, 0.05]]:
		var high: float = streak[0]
		var half: float = streak[2]
		made.tri(Vector3(streak[1], high, 0), Vector3(1, high + half, 0), Vector3(1, high - half, 0), Look.CLOUD)
	canyon.add(made.mesh(), Vector3.ZERO, canyon.rock, _wind)
	_wind.visible = false
	add_child(_wind)
