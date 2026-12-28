## A sword of light. Everyone has one of their own, and nobody else can pick it up.
extends RefCounted

const Arena = preload("res://game/arena.gd")
const Slopes = preload("res://game/slopes.gd")
const Swing = Arena.Rules.Swing

## In its owner's hand, slashing, in the air, or stuck in something.
enum State { HAND, SLASH, FLYING, STUCK }

## How long a slash takes. The blade has come round after LANDS, two ticks after the press, and kills from then on. So whoever
## slashes back before that turns it into a clash.
const SLASH_TIME := 0.15
const LANDS := 0.03
## From the start of one slash to the next.
const REST := 0.3
# Pressing Slash again before anybody could have seen whether the last one hits is hammering, and so is pressing it while the beam is
# out. How shortly before they can slash again a press simply counts for the next one, and how long the beam stays out after the
# last press that came too early.
const SOON := 0.12
const OUT_TIME := 1.0
# With COMBO only the fourth press in a row is hammering. How soon after the start of a slash the next one still belongs to the same
# row, how soon it can come, how long the beam is for each of the three, and how much wider the third one goes. After that one the
# beam is out for just as long.
const ROW := 0.55
const QUICK := 0.21
const GROWN: Array[float] = [1.0, 1.15, 1.41]
const WIDER := 1.3
# With BEAM: how much of it a slash into nothing costs, how much grows back in a second and how long after the start of the last
# slash. Once there's nothing left, it's out.
const COST := 0.5
const GROWS := 1.1
const GROWS_AFTER := 0.35
# How much of the reach is arm and hilt.
const HILT := 0.15
## Somebody this close gets hit whichever way the slash goes, and so does any sword.
const CLOSE := 16.0
# How big a bite a slash takes out of the rock, and how big the third in a row.
const BITE := 20.0
const BIG_BITE := 30.0
# In an arc: how fast one sets out after a tap and fully wound up, how far above the way they aim, in radians, and how hard it's
# pulled down. It comes back down to the height of the hand after about 230 and 700 px, and gets 20 and 100 px high on the way. So a
# tap never goes over the head of anybody it gets to. Whoever aims steeply gets less of the angle, and straight up or down none.
const TOSS := 920.0
const HURL := 1390.0
const LOFT := Vector2(0.35, 0.52)
const PULL := 2400.0
const STEEP := 1.5
# The same angle while the canyon lies on its back. It comes down onto the ground after about 250 and 510 px.
const LOW := 0.2
# How fast an ordinary one flies without that, and for how long before it drops.
const SPEED := 900.0
const STRAIGHT := 0.75
# How fast one falls after its straight stretch, and how fast one that has come loose turns its point down.
const WEIGHT := 1700.0
const FALL_SPEED := 920.0
const TUMBLE := 12.0
# How fast one whirls that has been knocked away, for as long as it's on its way up.
const WHIRL := 28.0
# Each time it's sent back it gets this much faster. In an arc it comes down this far away if there's nobody to send it to.
const RETURN := 1.15
const FAR_BACK := 700.0
# How much of its speed is left after a wall it got through, how deep it goes into one that holds, and how close to its
# point there has to be something to hold it.
const PIERCED := 0.75
const SINK := 4.0
const GRIP := 8.0
# How close its owner has to come to pick it up, how close if there's no rock in between, and how long after throwing it.
const FETCH := 16.0
const LEAP := 40.0
const SLIP := 0.25
# How far from the middle of whoever has called it its handle gets to their hand.
const PALM := 26.0
# How fast one flies that has been called home, and how fast it sets out if its owner calls it.
const CALLED := 1100.0
const SETS_OUT := 450.0
# How far apart the steps are when working out where it comes down, and how many there are on the way to somebody.
const LOOK := 0.08
const STRIDES := 8
# After this long in the air it drifts to the side, so nothing falls down an open shaft for ever.
const STRAY := 2.0
const DRIFT := 140.0
# How close two in the air have to come to knock each other down.
const CROSS := 26.0
# The part of somebody it can hit in the air, from their middle: how far up and how far down, and how far to each side. Everybody
# looks much taller than the box they stand in.
const SPINE := Vector2(-32, 10)
const BODY := 6.0
## For a slash it's this far up and down. Whoever swings it is just as tall, so nobody's arm starts in the middle of their box.
const TALL := 22.0
## While the canyon lies on its back nobody has anywhere to hide, so a slash only gets this much as far, or it would all be over too
## soon.
const LYING := 52.0 / 56.0

var stage: Arena
## Whose it is.
var owner: int
var state := State.HAND
## How long it has been in this state, and how long out of its owner's hand.
var age := 0.0
var away := 0.0
## How long until they can slash again.
var rest := 0.0
## How much of a beam there is. It gets exactly as far as it looks.
var beam := 1.0
## Which slash of a row the last one was, from 0. The one with 2 is the big one.
var turn := 0
## The beam goes out as soon as this slash is over, or it's out already and comes back once they can slash again.
var dark := false
## Whether this slash has met anybody or another sword, whether it has gone into rock with somebody close, and how often they've
## pressed Slash again too early since it began.
var met := false
var dug := false
var hasty := 0
## How long until there's a beam again, or 0 while there is one.
var out: float:
	get: return rest if dark and state != State.SLASH else 0.0
## How big a bite this slash takes out of the rock.
var bite: float:
	get: return BIG_BITE if _is_big() else BITE
## Its middle while it's out of their hand, where that was a tick ago, and which way it points.
var pos: Vector2
var last: Vector2
var way := Vector2.RIGHT
var velocity := Vector2.ZERO
## While the canyon lies on its back: how far above the ground under it it is, how fast that grows, how high a cliff has to
## be to stop it, and how high up whoever threw it was.
var over := 16.0
var rising := 0.0
var level := 0.0
var threw_from := 0.0
## How far above the lowest ground that is.
var height: float:
	get: return stage.relief.at(pos) + over if stage.relief else 0.0
## In the air and deadly. One that has come loose only falls.
var hot := false
## On its way home, through rock and all. By itself it hurts nobody, but one that its owner calls is hot as well.
var called := false
## Its owner has thrown it, and nobody has knocked it away since. Only then can they call it back.
var thrown := false
## How far it has come loose while its owner calls it, 0 to 1. At 1 it sets out.
var tug := 0.0
## Which way round it whirls once it has been knocked away.
var whirl := 0.0
## Who threw it, or sent it back last, and how often that has happened.
var by: int
var returns := 0
## One that isn't really theirs: it can't be picked up, and it's gone as soon as it lands.
var spare := false
## The golden one, which anyone can take. Its owner is whoever has it or has just thrown it, and -1 while it's nobody's.
var golden := false
## The way out of the wall it has just run into, and how much of its way was left on that tick.
var normal := Vector2.ZERO
var left := Vector2.ZERO
## Where it hangs while the rock turns, and how far it has to move to be clear of it.
var hung: Vector2
var aside := Vector2.ZERO
## How far a slash gets from the middle of the body, and how far to either side in radians.
var reach := 56.0:
	get: return reach if beam == 1.0 else reach * lerpf(HILT, 1.0, beam)
var arc := 1.2:
	get: return arc * WIDER if _is_big() else arc
## How quickly a slash goes by once the blade has come round: at half of it the rest takes twice as long.
var pace := 1.0
## How fast it flies, for how long before it drops, how long it is, how close to a body it has to come, and how big a hole
## it makes.
var speed := SPEED
var straight := STRAIGHT
var length := 44.0
var edge := 9.0
var hole := 12.0
## How far it was wound up for its last throw in an arc, 0 to 1, and how long that takes until it's back where it was aimed. After
## that it goes through no more rock.
var wound := 1.0
var airtime := 0.0
# Everyone this slash or throw has already hit, one bit each.
var _cut := 0
var _fresh := false
# How long ago the last slash began, and how often they've pressed Slash in this row.
var _since := INF
var _presses := 0
# The roof or lift it's stuck in, and where that was a tick ago.
var _seat: Arena.Platform
var _seat_at: Vector2


func _init(whose: int, arena: Arena) -> void:
	owner = whose
	by = whose
	stage = arena


func in_hand() -> bool:
	return state <= State.SLASH


func go(next: State) -> void:
	# Whatever leaves a hand is lit.
	if next > State.SLASH and in_hand():
		if dark:
			rest = minf(rest, REST)
		light()
	state = next
	age = 0.0
	called = false


func tick(dt: float) -> void:
	age = older(dt) if state == State.SLASH else age + dt
	rest = maxf(0.0, rest - dt)
	away = 0.0 if in_hand() else away + dt
	_since += dt
	if state == State.SLASH:
		return
	if dark:
		if rest <= 0.0:
			light()
	elif _swing() == Swing.COMBO:
		if _since >= ROW:
			light()
	elif _swing() == Swing.BEAM and _since > GROWS_AFTER:
		beam = minf(1.0, beam + GROWS * dt)


func slash() -> void:
	var follows := _since < ROW and turn < 2
	go(State.SLASH)
	rest = REST
	_cut = 0
	_since = 0.0
	met = false
	dug = false
	hasty = 0
	if _swing() == Swing.COMBO:
		turn = turn + 1 if follows else 0
		if turn == 0:
			_presses = 1
		beam = GROWN[turn]
		dark = turn == 2
		rest = goes_on() + OUT_TIME if dark else QUICK


## Whether there's another slash to come in this row, because they've pressed that often.
func owes() -> bool:
	return _in_row() and not dark and _presses > turn + 1


## How far along this slash is that much later. Even the heaviest sword has come round just as soon as any other.
func older(dt: float) -> float:
	return age + dt - maxf(0.0, dt - maxf(0.0, LANDS - age)) * (1.0 - pace)


## How long a slash takes from this moment of it on.
func takes(from := 0.0) -> float:
	return maxf(0.0, LANDS - from) + (SLASH_TIME - maxf(LANDS, from)) / pace


## How long this slash still goes on.
func goes_on() -> float:
	return takes(age) if state == State.SLASH else 0.0


## A slash is over, or something has put an end to it.
func finish() -> void:
	if state == State.SLASH:
		if not _found():
			if _swing() == Swing.BEAM:
				_shorten(1 + hasty)
			elif hasty:
				_douse()
		if dark:
			beam = 1.0
		elif _swing() == Swing.COMBO:
			# So everyone can see what the next one is going to be.
			beam = GROWN[turn + 1]
	go(State.HAND)


## A slash has got to somebody, or to another sword.
func meet() -> void:
	met = true
	if _swing() == Swing.BEAM:
		beam = 1.0


## They've pressed Slash. Says whether that's for the next slash, or only hammering.
func press() -> bool:
	if _swing() == Swing.FREE or (out > 0.0 and out <= SOON):
		return true
	if out > 0.0:
		rest = maxf(rest, OUT_TIME)
		return false
	if _swing() == Swing.COMBO:
		_presses += 1
		hasty = int(_in_row() and _presses > GROWN.size())
	elif state == State.SLASH or rest > SOON:
		hasty += 1
	else:
		return true
	if state == State.SLASH or not hasty or _found():
		# As long as it's going on it may still meet something.
		return true
	if _swing() == Swing.BEAM:
		_shorten(1)
	else:
		_douse()
	return not dark


## The whole beam is there, and the next slash is the first of a row.
func light() -> void:
	dark = false
	beam = 1.0
	turn = 0
	_since = INF


func _swing() -> Swing:
	return stage.rules.swing if stage else Swing.FREE


func _is_big() -> bool:
	return turn == 2 and state == State.SLASH


# Whether the next slash would still belong to the same row.
func _in_row() -> bool:
	return _swing() == Swing.COMBO and _since < ROW


# Whether this slash has met anything. Rock doesn't excuse any hammering.
func _found() -> bool:
	return met or (dug and not hasty)


func _shorten(times: int) -> void:
	beam -= COST * times
	if beam < 0.05:
		_douse()


func _douse() -> void:
	dark = true
	beam = 1.0
	rest = maxf(rest, OUT_TIME)


## Fly off this way, from the middle of whoever throws it. In an arc it goes further the more they've wound it up, from 0 to 1.
## While the canyon lies on its back it counts how high up their feet are.
func fly(from: Vector2, heading: Vector2, high := -INF, how_far := 1.0) -> void:
	go(State.FLYING)
	if stage.lies:
		var under := stage.relief.at(from)
		threw_from = maxf(high, under)
		over = threw_from - under + Slopes.HAND
		level = threw_from - stage.relief.hill(from) + Slopes.SHOULDER
		rising = 0.0
	pos = from
	last = from
	way = heading
	velocity = heading * speed
	hot = true
	by = owner
	returns = 0
	tug = 0.0
	_cut = 0
	_fresh = true
	_seat = null
	wound = how_far
	if stage.rules.arc:
		set_out(launch(heading, wound))


## Set out beside another one, this far off its way.
func fly_beside(other: RefCounted, lean: float) -> void:
	fly(other.pos, other.way.rotated(lean), other.threw_from)
	if stage.rules.arc:
		velocity = other.velocity.rotated(lean)
		way = velocity.normalized()
		rising = other.rising
		airtime = other.airtime


## Fly this way instead.
func steer(heading: Vector2) -> void:
	way = heading
	velocity = heading * speed


## How fast it sets out in an arc if they've wound it up this much.
func power(how_far: float) -> float:
	return lerpf(TOSS, HURL, how_far) * speed / SPEED


## How far away it comes down then, on level ground.
func reach_of(how_far: float) -> float:
	var pace := power(how_far)
	if stage.lies:
		return pace * cos(_flat(LOW)) * lasts(how_far)
	return pace * pace * sin(2.0 * _flat(lerpf(LOFT.x, LOFT.y, how_far))) / (PULL * stage.gravity)


## How long it takes for that. While the canyon lies on its back it starts from this high above the ground.
func lasts(how_far: float, high := Slopes.HAND) -> float:
	var pace := power(how_far)
	if not stage.lies:
		return 2.0 * pace * sin(_flat(lerpf(LOFT.x, LOFT.y, how_far))) / (PULL * stage.gravity)
	var lift := pace * sin(_flat(LOW))
	return (lift + sqrt(lift * lift + 2.0 * WEIGHT * high)) / WEIGHT


## How much they have to wind it up for that.
func winds(far: float) -> float:
	var least := 0.0
	var most := 1.0
	for i: int in 7:
		var middle := (least + most) * 0.5
		if reach_of(middle) < far:
			least = middle
		else:
			most = middle
	return 0.0 if most < 0.01 else 1.0 if least > 0.99 else (least + most) * 0.5


## How it sets out in an arc if they aim this way.
func launch(heading: Vector2, how_far: float) -> Vector2:
	return heading.rotated(_loft(heading, how_far)) * power(how_far)


## Which way they have to aim for it to set out like this.
func aim_for(how: Vector2, how_far: float) -> Vector2:
	var heading := how.normalized()
	var aim := heading
	for i: int in 4:
		aim = heading.rotated(-_loft(aim, how_far))
	return aim


func _loft(heading: Vector2, how_far: float) -> float:
	if stage.lies:
		return 0.0
	return -signf(heading.x) * stage.down * _flat(lerpf(LOFT.x, LOFT.y, how_far)) * minf(1.0, absf(heading.x) * STEEP)


# One that's faster than an ordinary sword doesn't get further with the same wind-up. It flies flatter instead, or a mere tap would
# go over people's heads.
func _flat(angle: float) -> float:
	return angle / maxf(1.0, pow(speed / SPEED, 2.0))

## How it has to set out to get to the end of this gap, that fast, in the flatter of the two arcs that do. ZERO if it's too far.
func launch_at(gap: Vector2, pace: float) -> Vector2:
	if stage.lies or absf(gap.x) < 1.0:
		return gap.normalized() * pace
	var pull := PULL * stage.gravity
	var far := absf(gap.x)
	var high := -gap.y * stage.down
	var room := pow(pace, 4.0) - pull * (pull * far * far + 2.0 * high * pace * pace)
	if room < 0.0:
		return Vector2.ZERO
	var climb := atan((pace * pace - sqrt(room)) / (pull * far))
	return Vector2(cos(climb) * signf(gap.x), -sin(climb) * stage.down) * pace


## Whether nothing is in the way of one that sets out from here like this, until it's at the end of this gap. While the canyon lies
## on its back, cliffs up to [param wall] aren't.
func clear_to(from: Vector2, how: Vector2, gap: Vector2, wall := -INF) -> bool:
	if stage.lies:
		return stage.shot_cover(from, gap, 2.0, true, false, wall).fraction > 1
	var time := gap.length() / how.length() if absf(gap.x) < 1.0 else gap.x / how.x
	return path(from, how, time / STRIDES, STRIDES).size() == STRIDES


## Fly to the end of this gap in an arc, at least this fast.
func head_for(gap: Vector2, pace: float) -> void:
	pace = maxf(pace, power(winds(gap.length())))
	var how := launch_at(gap, pace)
	while not how:
		pace *= 1.1
		how = launch_at(gap, pace)
	set_out(how)


## Set out like this, in an arc.
func set_out(how: Vector2) -> void:
	way = how.normalized()
	velocity = how
	airtime = 2.0 * how.length() * sin(LOFT.y) / (PULL * stage.gravity) * straight / STRAIGHT
	if stage.lies:
		velocity *= cos(_flat(LOW))
		rising = how.length() * sin(_flat(LOW))
		airtime = (rising + sqrt(rising * rising + 2.0 * WEIGHT * maxf(0.0, over))) / WEIGHT

## Where it gets to in an arc if it sets out from here like this: a spot after each of these steps, up to the first rock. While the
## canyon lies on its back the third number is how far above the ground that is. It starts from [param high] there, and cliffs up
## to [param wall] don't stop it.
func path(from: Vector2, how: Vector2, step: float, steps: int, high := 0.0, wall := -INF) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var at := from
	var going := how * (cos(_flat(LOW)) if stage.lies else 1.0)
	var lift := how.length() * sin(_flat(LOW))
	var thrown_from := stage.relief.at(from) + high - Slopes.HAND if stage.lies else 0.0
	for i: int in steps:
		var travel := going * step
		if stage.lies:
			high += (lift - 0.5 * WEIGHT * step) * step
			lift -= WEIGHT * step
			travel *= Slopes.haste(stage, at, thrown_from)
			if high <= 0.0:
				break
		else:
			var pull := Vector2(0, stage.down * PULL * stage.gravity * step)
			travel += pull * 0.5 * step
			going += pull
		if stage.shot_cover(at, travel, 2.0, false, false, wall).fraction <= 1.0:
			break
		at = Slopes.along(stage, at, travel) if stage.lies else stage.wrap_point(at + travel)
		spots.append(Vector3(at.x, at.y, high))
	return spots


## Fly back this way. In an arc it gets as far as the end of [param gap].
func send_back(heading: Vector2, who: int, gap := Vector2.ZERO) -> void:
	go(State.FLYING)
	by = who
	returns += 1
	way = heading
	velocity = heading * speed * pow(RETURN, returns)
	tug = 0.0
	_cut = 0
	if stage.rules.arc:
		head_for(gap if gap else heading * FAR_BACK, velocity.length())


## Come loose, or fly out of someone's hand. It hurts nobody on its way down.
func drop(from := pos, push := Vector2.ZERO) -> void:
	go(State.FLYING)
	pos = from
	last = from
	velocity = push
	over = maxf(over, Slopes.HAND)
	rising = 260.0
	whirl = -1.0 if push.x < 0.0 else float(push != Vector2.ZERO)
	hot = false
	tug = 0.0
	if golden:
		# It's nobody's now, and for a moment nobody can take it, least of all whoever it has just hit. Whoever had it
		# last still has the credit.
		owner = -1
		away = 0.0
	else:
		by = owner
	_fresh = false
	_seat = null


## Come back to its owner. By itself it hurts nobody on the way, but one they call cuts like a throw.
func call_home(deadly := false) -> void:
	go(State.FLYING)
	called = true
	hot = deadly
	by = owner
	returns = 0
	whirl = 0.0
	tug = 0.0
	# Only how fast that is counts. come() says where to.
	velocity = -way * SETS_OUT if deadly else Vector2.ZERO
	_cut = 0
	_fresh = false
	_seat = null


## One tick of that, hilt first. The middle of its owner is here. Beside somebody who's dazed it waits.
func come(to: Vector2, dt: float) -> void:
	last = pos
	var gap := stage.delta(pos, to)
	velocity = gap.normalized() * minf(CALLED, velocity.length() + CALLED * 3.0 * dt)
	if stage.lies:
		over = lerpf(over, Slopes.HAND, minf(1.0, 8.0 * dt))
		rising = 0.0
	if gap.length() < FETCH * 0.5:
		return
	way = Vector2.from_angle(rotate_toward(way.angle(), (-gap).angle(), TUMBLE * 1.5 * dt))
	pos = stage.wrap_point(pos + gap.limit_length(velocity.length() * dt))


## Stand here with its point in the ground, for anyone to take.
func plant(at: Vector2) -> void:
	_stand(stage.wrap_point(at - Vector2(0, stage.down) * (length * 0.5 - SINK * 2.0)), Vector2(0, stage.down), 0.0)
	_seat = _slab_at(at)
	if _seat:
		_seat_at = _seat.pos


## Stand where this one does.
func take_place(other: RefCounted) -> void:
	_stand(other.pos, other.way, other.over)
	_seat = other._seat
	_seat_at = other._seat_at


func _stand(at: Vector2, heading: Vector2, high: float) -> void:
	go(State.STUCK)
	pos = stage.wrap_point(stage.relief.beside(at, Slopes.LIP)) if stage.lies else at
	last = pos
	way = heading
	over = high
	velocity = Vector2.ZERO
	hot = false
	thrown = false
	tug = 0.0
	away = 0.0


func home() -> void:
	go(State.HAND)
	hot = false
	by = owner
	returns = 0
	thrown = false
	tug = 0.0
	aside = Vector2.ZERO
	_seat = null


## Whether it's stuck in a roof or a lift, not in the ground.
func on_slab() -> bool:
	return _seat != null


func has_cut(id: int) -> bool:
	return bool(_cut & (1 << id))


func mark(id: int) -> void:
	_cut |= 1 << id



func point() -> Vector2:
	return pos + way * length * 0.5


func hilt() -> Vector2:
	return stage.wrap_point(pos - way * length * 0.5)


## The places to take it by: its handle, its middle and its point, with whatever is buried in the rock last.
func ends() -> Array[Vector2]:
	var free: Array[Vector2] = []
	var buried: Array[Vector2] = []
	for share: float in [-0.5, 0.0, 0.5]:
		var spot := stage.wrap_point(pos + way * length * share)
		if stage.lies or not stage.ground.at(spot):
			free.append(spot)
		else:
			buried.append(spot)
	return free + buried


## Where it comes down, if nothing gets in its way until then.
func lands() -> Vector2:
	var at := pos
	var speed_now := velocity
	for i: int in 16:
		if hot and stage.rules.arc:
			speed_now.y += stage.down * PULL * stage.gravity * LOOK
		elif not hot or age + i * LOOK > straight:
			speed_now.y = stage.down * minf(FALL_SPEED, speed_now.y * stage.down + WEIGHT * stage.gravity * LOOK)
		var wall := stage.shot_cover(at, speed_now * LOOK, 2.0)
		at = stage.wrap_point(at + speed_now * LOOK * minf(1.0, wall.fraction))
		if wall.fraction <= 1:
			break
	return at


## One tick on its own. Returns where its point has just run into something, or INF.
func advance(dt: float) -> Vector2:
	last = pos
	if stage.lies:
		return Slopes.sail(self, dt)
	if state == State.STUCK:
		if _seat:
			pos = stage.wrap_point(pos + stage.delta(_seat_at, _seat.pos))
			last = pos
			_seat_at = _seat.pos
		if not _holds():
			drop()
		return Vector2.INF
	if state != State.FLYING:
		return Vector2.INF
	var slow := 0.5 if stage.world == Arena.Rules.World.SLOW else 1.0
	var was := velocity
	var ahead := way * length * 0.5
	if hot and stage.rules.arc:
		# In the heat it takes twice as long for the same arc.
		velocity.y += stage.down * PULL * stage.gravity * dt * slow
	elif not hot or age > straight:
		velocity.y = stage.down * minf(FALL_SPEED, velocity.y * stage.down + WEIGHT * stage.gravity * stage.weight * dt)
		was = velocity
	if age > STRAY:
		velocity.x = move_toward(velocity.x, -DRIFT if velocity.x < 0.0 else DRIFT, DRIFT * 4.0 * dt)
		was.x = velocity.x
	var whirls := not hot and whirl != 0.0 and velocity.y * stage.down < 0.0
	if hot:
		way = velocity.normalized()
	elif whirls:
		way = way.rotated(whirl * WHIRL * dt)
	else:
		way = Vector2.from_angle(rotate_toward(way.angle(), PI * 0.5 * stage.down, TUMBLE * dt))
	var travel := (was + velocity) * 0.5 * dt * slow
	# Only the middle of one that whirls, or that still points up, can run into something. Then it goes in point first.
	var tumbles := whirls or (not hot and way.y * stage.down < 0.0)
	var lead := Vector2.ZERO if tumbles else way * length * 0.5
	# At first it's all in front of whoever throws it, however close the wall is. After that its point goes from where it was to
	# where it is now, because that also turns down on the way.
	if not hot:
		ahead = lead
	elif _fresh:
		ahead = Vector2.ZERO
	var start := stage.wrap_point(pos + ahead)
	var sweep := travel + lead - ahead
	_fresh = false
	var wall := stage.shot_cover(start, sweep, 2.0, true)
	if wall.fraction > 1:
		pos = stage.wrap_point(pos + travel)
		return Vector2.INF
	normal = Vector2(0, wall.normal_y) if wall.normal_y else Vector2(-signf(sweep.x), 0)
	var at := start + sweep * wall.fraction
	if tumbles:
		way = velocity.normalized()
		lead = way * length * 0.5
	pos = stage.wrap_point(at - lead)
	left = sweep * (1.0 - wall.fraction)
	return stage.wrap_point(at)


## Stick in whatever its point has just run into, once the hole is made. With nothing there to hold it, it flies on.
func drive_in(at: Vector2) -> bool:
	_seat = _slab_at(at)
	if _seat:
		_seat_at = _seat.pos
	# One that has come down onto the ground stays where it is.
	if not stage.lies or over > 0.0:
		pos = stage.wrap_point(pos + way * (hole if hot and not _seat else SINK))
	if not _holds():
		velocity *= PIERCED
		return false
	go(State.STUCK)
	hot = false
	velocity = Vector2.ZERO
	return true


func _holds() -> bool:
	if stage.lies:
		return true
	return _seat.solid if _seat else stage.ground.hits(Rect2(stage.wrap_point(point()), Vector2.ZERO).grow(GRIP))


func _slab_at(at: Vector2) -> Arena.Platform:
	for panel: Arena.Platform in stage.platforms:
		if not panel.solid or panel.kind == Arena.Kind.GLASS:
			continue
		var off := stage.delta(panel.pos + Vector2(0, panel.depth * 0.5), at).abs()
		if off.x <= panel.width * 0.5 + SINK and off.y <= panel.depth * 0.5 + SINK:
			return panel
	return null


# From its middle to the end that's ahead: its point, or its handle while it flies home.
func _front() -> Vector2:
	return way * length * (-0.5 if called and way.dot(velocity) < 0.0 else 0.5)


## Whether it has got to somebody this tick, whose middle is here.
func touches(middle: Vector2) -> bool:
	var to := stage.delta(last, middle)
	var path := stage.delta(last, pos) + _front()
	var spine := Vector2(-TALL, TALL) if stage.lies else SPINE * stage.down
	var near := Geometry2D.get_closest_points_between_segments(Vector2.ZERO, path, to + Vector2(0, spine.x), to + Vector2(0, spine.y))
	return near[0].distance_to(near[1]) <= edge + (Slopes.GIRTH if stage.lies else BODY)


## Where it comes closest to this point this tick, as seen from there.
func passes(middle: Vector2) -> Vector2:
	var from := stage.delta(middle, last)
	return Geometry2D.get_closest_point_to_segment(Vector2.ZERO, from, from + stage.delta(last, pos) + _front())


## Whether two of them have met in the air this tick.
func crosses(other: RefCounted) -> bool:
	var from := stage.delta(last, other.last)
	var to := from + stage.delta(other.last, other.pos) - stage.delta(last, pos)
	return Geometry2D.get_closest_point_to_segment(Vector2.ZERO, from, to).length() <= CROSS


## How far any part of it is from somebody's body: [param gap] is their own measure of that.
func distance(gap: Callable) -> float:
	var half := way * length * 0.5
	return minf(gap.call(pos), minf(gap.call(stage.wrap_point(pos - half)), gap.call(stage.wrap_point(pos + half))))
