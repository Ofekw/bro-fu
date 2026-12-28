extends RefCounted

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Grave = preload("res://game/grave.gd")
const Head = preload("res://game/head.gd")
const Powers = preload("res://game/powers.gd")
const Slopes = preload("res://game/slopes.gd")
const Sword = preload("res://game/sword.gd")
const Paths = Arena.Paths

enum Move { NONE, JUMP, FLIP, KICK, DASH, LAND, LAUNCH, WARP, DIVE, THUD, KIP }
enum Hit { NONE, ABSORB, HURT, KO, CLONK }
# What an empty hand has just started.
enum Fist { NONE, WINDUP, THROW, PUNCH }
# What they have just started with the sword in their hand.
enum Blade { NONE, SLASH, DRAW, THROW }

const FULL_HP := 1
const HALF_HEIGHT := 16.0
const HALF_WIDTH := 6.0
const SPEED := 324.0
const GRAVITY := 2100.0
## How fast everybody drifts off the ground when up and down have changed places, until they fall.
const UPDRAFT := 120.0
const JUMP_SPEED := 830.0
const KICK_REACH := 6.0
const DASH_WINDOW := 0.175
const DASH_COOLDOWN := 0.82
const DASH_SPEED := 900.0
# The most speed a dash up or down leaves them with, so it's no longer than a level one.
const DASH_RISE := 240.0
const DASH_FALL := 470.0
# Nobody presses a direction and Dash in the very same tick, so this soon after it a direction still counts.
const LATE_WAY := 0.055
# On the keyboard Jump is also up. Pressed this shortly before Dash it still means that, even if it has started a jump.
const FRESH_UP := 0.11
const WAYS := Controls.LEFT | Controls.RIGHT | Controls.JUMP | Controls.DROP
# How close to someone in a dash a thing has to be for them to take it along.
const GRAB := 40.0
# How far against a shot a dash has to go to catch it, where 1 is head on, and how soon after letting go of it they
# can dash again.
const HEAD_ON := 0.35
const CATCH_REST := 0.3
const COAST_TIME := 0.18
# How fast they slide down a wall they hold on to, and how hard it brakes a fall. The stick has to point this far towards it,
# and a bit less is enough to stay on.
const SLIDE := 84.0
const BRAKE := 28000.0
const PUSH := 0.3
const LEAN := 0.15
# How long they can still jump off a wall they've turned away from, how long a stick that's only just gone back to the middle
# still counts as pushed, how long before they touch a wall they can press Jump already, and how long the jump carries them
# away from it whatever the stick says.
const GRIP_GRACE := 0.11
const SLACK := 0.06
const EARLY := 0.07
const KICK_LOCK := 0.11
## A ledge this far above the next floor or more is only a bulge in the wall to whoever slides down it.
const BULGE := 24.0
const ENTRY_TIME := 0.7
const SHIELD_FLASH := 0.18
const IMPULSE_DECAY := 1550.0
# With no shots left, fire throws the gun if it's let go within TAP_TIME, or else punches once the arm is back.
const WINDUP_TIME := 0.28
const TAP_TIME := 0.15
const THROW_REST := 0.1
const LUNGE_TIME := 0.12
const LUNGE_SPEED := 620.0
const LUNGE_EXIT := 180.0
const FIST_REST := 0.3
const FIST_REACH := 30.0
const FIST_WIDTH := 15.0
const FIST_HOLE := 22.0
# In a sword fight a punch comes sooner, and it knocks people down: how fast they fly, how long they lie there, and how
# long after that nobody can knock them down again. Falling rock only squashes them. It costs them their sword but not their
# life, since nobody can hurt them until they're nearly up again.
const JAB_TIME := 0.16
const KNOCK := 620.0
const KNOCK_LIFT := 320.0
const DAZE_TIME := 0.9
const SQUASH_TIME := 0.45
const SQUASH_MERCY := 0.3
const STEADY := 0.6
# Two swords that meet: how long they stay locked, how hard that pushes them apart, and how long after that until either can
# slash or throw again. They can run, jump and dash as soon as they're apart.
const LOCK_TIME := 0.03
const CLASH_PUSH := 560.0
const CLASH_TIME := 0.1
# When their sword takes a hit for them: how hard it throws them back, how long until they have hold of themselves again,
# and how long nobody can hurt them.
const DISARM_PUSH := 560.0
const DISARM_TIME := 0.2
const MERCY := 0.5
# For this long after catching their sword they hold on to it once, whatever hits it.
const FIRM := 0.5
# They meet a little further out than they cut.
const CLASH_ROOM := 16.0
# A slash takes them this fast towards a rival who's only just too far away.
const STEP_IN := 300.0
const STEP_ROOM := 38.0
# How long the arm takes to go back for a throw. It stays back for as long as the button is held, and slows them down.
# Without their sword they're faster.
const DRAW_TIME := 0.1
const DRAWN_PACE := 0.7
# In an arc it goes further the longer they hold it, up to this long, and that doesn't slow them down. Anything shorter than a tap
# goes as far as a tap.
const WIND_TIME := 0.6
const TAP := 0.1
# Everybody hears and feels that: it clicks this often, and with the last one it won't go any further.
const CLICKS := 7
const BARE_PACE := 1.18
# How long they hold Throw before the sword they've thrown sets out for them.
const CALL_TIME := 0.15
# Or it pulls them to where it is. How much of their speed is left if they let go on the way, how close they have to come to somebody
# to run into them, and how high above the ground they fly while the canyon lies. Any higher and swords would go by under them.
const LEFT_OVER := 0.75
const RAMS := 4.0
const SKIMS := 10.0
# How fast they have to come down on a head to kill. That takes a fall of about 40 px, or a hop while the canyon lies. With
# swords their middles are at most this far apart then, and the tick before their feet were no further than this below the
# top of that head, so brushing past somebody or running into them in the air isn't a landing. A slash within this angle of
# straight up gets whoever comes down.
const TREAD := 420.0
const HOP_TREAD := 240.0
# Letting go of Jump slows them down to this on the way up.
const HOP_CUT := 340.0
const SOLES := 14.0
const SINKS := 4.0
const UPWARD := 1.0
# Down in the air: curl up, then drop boots first. BOOTS is how close the feet come to the middle of whoever they hit.
const CURL_TIME := 0.28
const CURL_BRAKE := 3300.0
const DIVE_SPEED := 1050.0
const DIVE_TIME := 0.8
const DIVE_ROOM := 32.0
const BOOTS := Vector2(18, 20)
const PERCH_TIME := 0.08
const SPRING := 0.9
const KNEE_TIME := 0.25
const REEL_TIME := 0.25
# How high a step somebody who's pulled along still gets over.
const BUMP := 14.0
# A blast throws people up as well as away. Whoever would be pressed into the floor by it skims along that instead.
# Nobody goes up faster than this, not even by jumping just before it.
const LOFT := 1.0
const SKIM := 0.2
const FLING_RISE := 1250.0
# How quickly the push fades while they fly, and how much of it a wall throws back at them.
const DRAG := 400.0
const REBOUND := 0.35
# How fast the walls that close in at the end throw people back in, and how high.
const BOUNCE := 560.0
const BOUNCE_LIFT := 260.0
# The share of their speed they keep with gold in their arms that they could throw.
const LADEN := 0.9
# How long it takes to get the gold far enough back to throw it. That's the warning the others get, as for a punch.
const HEAVE_TIME := WINDUP_TIME
# A zombie's share of everyone else's speed. It rears up for a moment before it pounces, and then has to rest.
const SHAMBLE := 0.75
const REAR_TIME := 0.22
const POUNCE_SPEED := 660.0
const POUNCE_REST := 1.0
# Rock this low is stepped over at a run, and half as much in the air.
const STEP := 16.0
const LIP := 8.0
# A hand doesn't come out of the ground any closer to a ledge than this.
const LEDGE := 16.0
# Rock beside this part of the body is a wall to grip and kick. Below it is only a lip.
const CHEST := Vector2(8, 28)
const TOUCH := 0.5

var id: int
var side: int
var stage: Arena
var down := 1.0
var pos: Vector2
var velocity := Vector2.ZERO
var facing := 1.0
var aim := Vector2.RIGHT
var impact := Vector2.ZERO
var ground: Arena.Platform
## While the canyon lies on its back pos and center() are places on the map. This is how far up their feet are then, how
## fast that grows, and which way they last ran.
var height := 0.0
var rising := 0.0
var heading := Vector2.RIGHT
var air_jump := true
var dash := 0.0
## Which way their last dash went.
var dash_way := Vector2.RIGHT
## Which way the ball is that's after them, once a dash straight at it catches it. Otherwise ZERO.
var lure := Vector2.ZERO
var coast := 0.0
var transfers := 0
var door_locked := false
var gripping := false
var grip_time := 0.0
var recharge := 0.0
var wall := 0.0
## Which way they look and aim from a wall: away from the one they hold on to. It lasts a moment longer than the hold, and after a
## jump for as long as that takes no notice of the stick. 0 for everybody else.
var outward := 0.0
var hp := FULL_HP
var return_in := 0.0
## How long they've been on this map without a break, in seconds.
var here := 0.0
var entry := 0.0
var ammo: int
var capacity: int
var shielded := false
var ko_by := -1
var power := 0
var volley := 0
var cooldown := 0.0
var protection := 0.0
var absorbed := 0.0
var precise := false
var perfect_flash := 0.0
var refill_flash := 0.0
var haste := 0.0
var frost := 0.0
## Off a launch pad and not steering yet.
var thrown := false
## Blown off their feet by a blast, and still in the air.
var flung := false
## Which way the rope is sending them right through the rock, 1 or -1, until they're out on the other side.
var ramming := 0.0
## Pressed fire with nothing in the gun this tick.
var dry := false
## Threw the gun away, so the hand is empty until there are shots again.
var unarmed := false
## Carrying gold that they can throw.
var laden := false
## How far back it is for that, 0 to 1. It stays back for as long as fire is held.
var heave := 0.0
## How far back the arm is for a punch, 0 to 1. It stays back for as long as fire is held. For a zombie, how far it
## has reared up to pounce.
var windup := 0.0
## Seconds left of a punch, and which way it goes. Then which way they meant their last slash to go, before it got any help.
var lunge := 0.0
var swing := Vector2.RIGHT
var meant := Vector2.RIGHT
## Coming down boots first. While hang runs too, they're still curled up in the air.
var diving := false
## Seconds left hanging in the air: before the drop, or on top of someone's head after it.
var hang := 0.0
## The floor where a dive will end, whoever is in its way. It counts on past the bottom of the map. While the canyon lies
## on its back it's where a hop will end, and INF with their feet on the ground.
var landing := Vector2.INF
## Whose head they're about to come down on while it lies, or -1, and how fast they'd have to go for that.
var prey := -1
var swoop := Vector2.ZERO
## Seconds left down on one knee after a dive that missed.
var knee := 0.0
## How long ago whoever is falling into a pit pressed Jump to spring straight out of it again, or INF if they haven't yet. It's
## only their first try that counts.
var braced := INF
# For how much longer it still counts now that they're down there.
var _late := 0.0
## Seconds left stumbling from a thrown gun or a clash of fists.
var reel := 0.0
## The sword they fight with, wherever it is. Null in a gunfight.
var sword: Sword
## The one that's really theirs. It's another one only for whoever has the golden sword.
var own: Sword
## The second one of somebody with two, or null. It's always [member sword] that they use.
var other: Sword
## The power-ups they carry, the oldest first.
var kit: Array = []
## How far back their arm is to throw it, 0 to 1.
var drawn := 0.0
## How long they've been calling the sword they've thrown, until it's back in their hand. 0 while they aren't.
var calling := 0.0
## The sword that's pulling them to where it is, or null, and how far that has taken them on this tick.
var tow: Sword
var hauled := Vector2.ZERO
## Seconds left knocked down.
var daze := 0.0
## Seconds left with their sword locked to someone else's.
var lock := 0.0
## Seconds left in which the sword they've just caught holds once, instead of flying off again.
var firm := 0.0
## How long they've been behind a wall that closes in at the end, since they were last clear of it.
var cornered := 0.0
## What knocked them out: a shot, one that was sent back, thrown gold, a punch, a stomp, a bite, the beam, spikes, rock or
## the walls.
var ko_how := &""
## Their head, while it's still in play after a knockout.
var head: Head
## Brought back once already this round.
var rescued := false
## Where they lie on a night map until they come back up.
var grave: Grave
## Back as a zombie. It's slow and has neither gun nor dash, but whoever it bites takes its place.
var undead := false
## How long their arm has been up for The Bro-Fu, 0 while it's down. It can come up after a knockout too.
var arm := 0.0
## Standing or hanging still with their arm up: just before the beam fires, and while it burns.
var posing := false
var firing := false
## Seconds left hanging on to a shot they've just caught. It guards them like the dash that caught it.
var catching := 0.0
## Can't shoot, throw a punch or dive just now.
var busy: bool:
	get: return _committed or knee > 0.0 or reel > 0.0 or arm > 0.0 or catching > 0.0 or daze > 0.0 or lock > 0.0 or tow \
			or (stage.lies and Slopes.sunk(self))
# Draw the body this far from its true height, so running over steps looks smooth.
var settle := 0.0
var _perch := Arena.Platform.new(0, 0, 2 * HALF_WIDTH, Arena.Kind.ROCK)
var _shove := 0.0
var _cast_step := Vector2.ZERO
var _attack_buffer := 0.0
var _jumping := false
var _wall_grace := 0.0
var _wall_normal := 0.0
# Whether that wall was theirs to jump off whatever the stick does. One they're still rising past, or have only just got to,
# takes turning away from it.
var _wall_sure := false
# The last push on their stick, below 0 to the left, for as long as it still counts. And where the stick was when they pressed
# Jump a moment before the wall, because that's where they go on to.
var _pushed := 0.0
var _early := 0.0
# Whether they've jumped off a wall since they last stood somewhere.
var _kicked := false
var _kick_lock := 0.0
var _kick_axis := 0.0
var _last_axis := 0.0
var _ledge_grace := 0.0
var _queued_jump := 0.0
var _queued_roof_jump := false
var _queued_dash := 0.0
var _fresh_up := 0.0
# On the keyboard, whether the Jump key was only holding up a jump when they dashed.
var _lifting := false
# Where they were pointing for this dash, with up as the way a jump goes, and whether it's a jump off a wall too.
var _pointed := Vector2.ZERO
var _escaping := false
var _fist_buffer := 0.0
var _fist_age := 0.0
var _fist_rest := 0.0
# How long fire was down before it was let go.
var _let_go := INF
# Moving the way a punch or a dive goes, whatever the stick says.
var _committed: bool:
	get: return lunge > 0.0 or diving or hang > 0.0
# Everyone this punch or dive has already hit, one bit each.
var _struck := 0
var _smashed := false
var _dive_left := 0.0
# How long nobody can knock them down, and which way they fly once their sword comes free.
var _steady := 0.0
var _recoil := Vector2.ZERO
# How long a press on Throw still counts.
var _throw_buffer := 0.0


func _init(index: int, team: int, point: Vector2, arena: Arena) -> void:
	id = index
	side = team
	stage = arena
	down = arena.down
	pos = point
	capacity = arena.rules.ammo
	ammo = capacity
	shielded = arena.rules.start_shield
	if arena.rules.swords:
		own = Sword.new(index, arena)
		sword = own
		unarmed = true
	facing = 1.0 if point.x < arena.width * 0.5 else -1.0
	aim = Vector2(facing, 0)
	heading = aim
	if arena.lies:
		# Nobody starts in a pit.
		center_on(arena.relief.beside(center(), Slopes.GIRTH))
	find_footing()


func has(perk: int) -> bool:
	return perk in kit


func center() -> Vector2:
	return pos - Vector2(0, HALF_HEIGHT * down)


func box(offset := Vector2.ZERO) -> Rect2:
	return Rect2(center() + offset - Vector2(HALF_WIDTH, HALF_HEIGHT), Vector2(HALF_WIDTH, HALF_HEIGHT) * 2)


func _on_rock() -> bool:
	return stage.ground.reach_y(box(), TOUCH * down) != TOUCH * down


## Stand on the roof or rock exactly at the feet, if there is any.
func find_footing() -> void:
	ground = null
	if stage.lies:
		Slopes.stand(self)
		return
	for p: Arena.Platform in stage.platforms:
		if p.solid and pos.y == p.surface(down) and overlaps_x(p):
			ground = p
			return
	if _on_rock():
		_perch.pos = pos
		ground = _perch


func align_gravity() -> void:
	if down == stage.down:
		return
	# Flip about the hitbox, not the feet. No teleport through a passing pulse.
	pos.y += HALF_HEIGHT * (stage.down - down)
	down = stage.down
	_drop_hold()
	if dash <= 0.0:
		velocity.y = down * UPDRAFT


## The rock is turning, so whatever they were holding on to or about to do is gone. They keep
## their speed.
func uproot() -> void:
	_drop_hold()
	door_locked = false
	thrown = false
	settle = 0.0
	clear_buffered_input()


## Put the middle of the body here, or at the other side of the map if that's past the edge.
func center_on(point: Vector2) -> void:
	pos = stage.wrap_point(point) + Vector2(0, HALF_HEIGHT * down)


func _drop_hold() -> void:
	calm()
	ground = null
	gripping = false
	wall = 0
	outward = 0
	_wall_grace = 0
	_pushed = 0
	_early = 0
	_kicked = false
	_ledge_grace = 0
	_jumping = false
	air_jump = true


func estimated_travel(seconds: float, speed_limit: float) -> Vector2:
	# Lead the part of the cast step still moving at contact, not a sustained leap.
	var step := _cast_step.move_toward(Vector2.ZERO, IMPULSE_DECAY * seconds)
	var speed := (velocity + step).limit_length(speed_limit)
	var vertical := minf(seconds, 0.1) if _cast_step.y else seconds
	return Vector2(speed.x * seconds, speed.y * vertical)


func clear_buffered_input() -> void:
	_attack_buffer = 0.0
	_queued_jump = 0.0
	_queued_roof_jump = false
	_queued_dash = 0.0
	drawn = 0.0
	calling = 0.0
	_fist_buffer = 0.0
	_throw_buffer = 0.0
	windup = 0.0
	heave = 0.0


# Drop whatever a fist or a pair of boots was doing.
func calm() -> void:
	drawn = 0.0
	_fist_buffer = 0.0
	_throw_buffer = 0.0
	windup = 0.0
	heave = 0.0
	lunge = 0.0
	diving = false
	hang = 0.0
	tow = null
	if sword and sword.in_hand():
		sword.finish()


# Whether there's an arm to put up for The Bro-Fu.
func free_arm() -> bool:
	return dash <= 0.0 and catching <= 0.0 and not _committed and knee <= 0.0 and reel <= 0.0


func lower_arm() -> void:
	arm = 0.0
	posing = false
	firing = false


func tracks_aim(seat: Controls.Seat) -> bool:
	if lunge > 0.0:
		return false
	# Keep the angle, not a screen coordinate, through a queued shot or dash.
	return bool(seat.pressed & Controls.ATTACK) or (_attack_buffer <= 0 and not (seat.queued & Controls.ATTACK))


func wants_attack() -> bool:
	if ammo > 0 and cooldown <= 0.0 and dash <= 0.0 and not busy and _attack_buffer > 0.0:
		_attack_buffer = 0.0
		return true
	return false


## What fire does for someone with gold they can throw: they take it back over their head, and from there it flies as soon as
## fire is let go. That needs no shots, so it works with an empty gun too.
func lug(dt: float, seat: Controls.Seat) -> Fist:
	var pressed := _attack_buffer > 0.0 or _fist_buffer > 0.0
	if heave <= 0.0:
		if not pressed or dash > 0.0 or busy:
			return Fist.NONE
		spend_fire()
		_let_go = INF
		heave = 0.01
		return Fist.WINDUP
	spend_fire()
	heave = minf(1.0, heave + dt / HEAVE_TIME)
	if not (seat.held & Controls.ATTACK):
		_let_go = 0.0
	if heave < 1.0 or _let_go == INF or dash > 0.0 or busy:
		return Fist.NONE
	heave = 0.0
	return Fist.THROW


## Forget that they pressed fire.
func spend_fire() -> void:
	_attack_buffer = 0.0
	_fist_buffer = 0.0
	_throw_buffer = 0.0
	dry = false


func begin_cast() -> void:
	entry = 0.0
	ammo -= 1
	cooldown = Powers.interval(power)
	volley += 1
	if not power:
		return
	# Decay this separately so a counter can't amplify a shield-break shove.
	match Powers.effect(power):
		Powers.Effect.PUSH: _cast_step = -aim * 240.0
		Powers.Effect.PULL: _cast_step = aim * 240.0
		Powers.Effect.LIFT: _cast_step = Vector2.UP * 380.0 * down


func strike(form: int, direction: Vector2, blackout := false, charge_claims: Array[int] = []) -> Hit:
	if hp <= 0:
		return Hit.NONE
	if not blackout and _swallows(charge_claims):
		return Hit.ABSORB
	if entry > 0.0 or protection > 0.0:
		return Hit.NONE
	impact = direction
	calm()
	lower_arm()
	if not shielded:
		hp = 0
		return Hit.KO
	shielded = false
	protection = SHIELD_FLASH
	_shove = direction.x * 172.0
	coast = 0.0
	gripping = false
	_cast_step = Vector2.ZERO
	velocity.y = -146.0 * down
	_jumping = false
	ground = null
	if form != 0:
		match Powers.effect(form):
			Powers.Effect.PUSH, Powers.Effect.PULL:
				var force := 570.0 if Powers.effect(form) == Powers.Effect.PUSH else -540.0
				_shove = direction.x * force
				velocity.y += direction.y * force
			Powers.Effect.LIFT: velocity.y = -697.0 * down
			Powers.Effect.FROST: frost = 0.88
	return Hit.HURT


## Whether they take any hit just now: in a dash, or hanging there with a shot they've caught.
func guards() -> bool:
	return dash > 0.0 or catching > 0.0


# Early in a dash that's perfect and gives a shot back, once per attack. A catch stays as good as its dash.
func _swallows(charge_claims: Array[int]) -> bool:
	if not guards():
		return false
	if dash > 0.0:
		precise = dash >= DASH_WINDOW - 0.055
	absorbed = 0.22 if precise else 0.16
	if precise:
		recharge = minf(recharge, 0.37)
		perfect_flash = absorbed
		if ammo < capacity and id not in charge_claims:
			charge_claims.append(id)
			refill_flash = absorbed
			ammo += 1
	return true


## How far a point is from their body.
func gap(point: Vector2) -> float:
	var away := stage.delta(point, center())
	if stage.lies:
		return maxf(0.0, away.length() - Slopes.GIRTH)
	var half := Vector2(HALF_WIDTH, HALF_HEIGHT)
	return Vector2.ZERO.clamp(away - half, away + half).length()


## Whether they take something here along in a dash. They don't have to hit it, but nothing can be in between.
func grabs(point: Vector2) -> bool:
	if dash <= 0.0 or not stage.rules.dash_ways or gap(point) > GRAB:
		return false
	return stage.shot_cover(center(), stage.delta(center(), point)).fraction > 1


## Move them by this much, or as far as the rock lets them, and return whether it was in the way. While the canyon lies on
## its back nothing is: they go up and down with the ground.
func slide(travel: Vector2) -> bool:
	if stage.lies:
		Slopes.carry(self, travel)
		return false
	var free := stage.ground.sweep(center(), travel, Vector2(HALF_WIDTH, HALF_HEIGHT) - Vector2.ONE * TOUCH).x
	center_on(center() + travel * minf(free, 1.0))
	find_footing()
	return free <= 1.0


## Off to where this sword of theirs is. It pulls them until they let go, jump, dash or are hit, and whoever they run into is out.
func hitch(to: Sword) -> void:
	_drop_hold()
	tow = to
	hauled = Vector2.ZERO
	entry = 0.0
	coast = 0.0
	flung = false
	thrown = false
	_shove = 0.0
	_cast_step = Vector2.ZERO
	_struck = 0


## One tick of that takes them this far. They scrape along over whatever isn't much taller than a step. Returns how far they got
## that way.
func haul(travel: Vector2) -> float:
	var from := center()
	if stage.lies:
		# That gets them out of a pit as well.
		height = stage.relief.at(from) + SKIMS
	if slide(travel):
		var rest := travel - stage.delta(from, center())
		var low := center()
		slide(Vector2(0, -BUMP * down))
		var back := stage.delta(center(), low).y
		slide(Vector2(rest.x, 0))
		slide(Vector2(0, back + rest.y))
	if stage.lies:
		height = stage.relief.at(center()) + SKIMS
		rising = 0.0
	ground = null
	hauled = stage.delta(from, center())
	return hauled.dot(travel.normalized())


## Let go of the line on the way. They fly on, and are off again soon if they still hold the button.
func cast_off() -> void:
	tow.tug = 0.0
	tow = null
	calling = 0.0
	var way := velocity * LEFT_OVER
	velocity = Vector2.ZERO
	if stage.lies:
		_cast_step = way
		_ledge_grace = 0.095
		return
	_shove = way.x
	velocity.y = way.y
	flung = true


## They've got there, and don't shoot past it.
func arrive() -> void:
	tow = null
	velocity = velocity.limit_length(SPEED)


## Whether they're dashing straight at something that's moving this way.
func meets(way: Vector2) -> bool:
	return dash > 0.0 and way.dot(dash_way) < -HEAD_ON


## Hang still in the air for this long with a shot they've caught.
func hold_shot(time: float) -> void:
	catching = time
	dash = 0.0
	velocity = Vector2.ZERO
	# Ready in time to catch the next one.
	recharge = minf(recharge, time + CATCH_REST)


# An empty gun to the head. It hurts nobody, shield or not, but it knocks them back a step.
func clonk(direction: Vector2, charge_claims: Array[int]) -> Hit:
	if hp <= 0:
		return Hit.NONE
	if _swallows(charge_claims):
		return Hit.ABSORB
	if entry > 0.0 or protection > 0.0:
		return Hit.NONE
	impact = direction
	stagger(direction)
	return Hit.CLONK


func stagger(way: Vector2, force := 330.0, time := REEL_TIME) -> void:
	calm()
	lower_arm()
	reel = time
	coast = 0.0
	if stage.lies:
		_shove = 0.0
		_cast_step = Slopes.thrown(self, way, force) * force
		velocity = Vector2.ZERO
		rising = 146.0
	else:
		_shove = way.x * force
		_cast_step = Vector2.ZERO
		velocity.y = -146.0 * down
	gripping = false
	_jumping = false
	ground = null


## Off their feet from a punch or a jump on their head, for this long.
func knock_down(way: Vector2, force: float, time: float) -> Hit:
	if hp <= 0:
		return Hit.NONE
	if _swallows([]):
		return Hit.ABSORB
	if entry > 0.0 or protection > 0.0 or _steady > 0.0:
		return Hit.NONE
	impact = way
	stagger(way, force, time)
	if stage.lies:
		rising = KNOCK_LIFT if force else 0.0
	else:
		velocity.y = -KNOCK_LIFT * down if force else 200.0 * down
	daze = time
	_steady = time + STEADY
	protection = 0.0 if force else SQUASH_MERCY
	return Hit.CLONK


## Cut while they hold their sword. It takes the hit for them, and they're thrown back without it.
func disarm(way: Vector2) -> Hit:
	if hp <= 0:
		return Hit.NONE
	if _swallows([]):
		return Hit.ABSORB
	if entry > 0.0 or protection > 0.0:
		return Hit.NONE
	impact = way
	var sunk := stage.lies and Slopes.sunk(self)
	stagger(way, DISARM_PUSH, DISARM_TIME)
	if stage.lies:
		rising = 0.0 if sunk else KNOCK_LIFT
	else:
		velocity.y = -KNOCK_LIFT * down
	protection = MERCY
	return Hit.CLONK


## Hang on to someone else's sword for a moment, and then fly off this way.
func lock_blades(way: Vector2) -> void:
	sword.meet()
	stagger(way, 0.0, LOCK_TIME)
	velocity = Vector2.ZERO
	lock = LOCK_TIME
	_recoil = way
	sword.rest = maxf(sword.rest if sword.dark else 0.0, LOCK_TIME + CLASH_TIME)


## Blown off their feet by a blast that hasn't hurt them, at this speed. In the air they can still do everything they
## always can. A dash gets them through it unmoved.
func fling(push: Vector2) -> bool:
	if hp <= 0 or guards() or entry > 0.0:
		return false
	calm()
	lower_arm()
	if stage.lies:
		stagger(push.normalized(), push.length(), 0.0)
		rising = KNOCK_LIFT
		return true
	var speed := push.length()
	var way := push / speed * Vector2(1, down) - Vector2(0, LOFT)
	# In the air right below the blast, away from it and up cancel out.
	if (ground and way.y > -SKIM) or way.is_zero_approx():
		way = Vector2(signf(push.x) if push.x else facing, -SKIM)
	way *= speed / way.length()
	_shove = way.x
	velocity.y = maxf(-FLING_RISE, minf(0.0, velocity.y * down) + way.y) * down
	_cast_step = Vector2.ZERO
	coast = 0.0
	gripping = false
	_jumping = false
	_ledge_grace = 0.0
	air_jump = true
	ground = null
	flung = true
	return true


## A wall that closes in at the end throws them back in this way, 1 or -1. They don't let go of anything, and a dash just
## turns round. Returns false if they're on their way in already.
func bounce(way: float) -> bool:
	if dash > 0.0 and dash_way.x:
		if dash_way.x * way > 0.0:
			return false
		dash_way.x = -dash_way.x
		velocity.x = absf(velocity.x) * way
		heading = dash_way
		facing = way
		return true
	if (velocity.x + _shove + _cast_step.x) * way > BOUNCE * 0.5:
		return false
	tow = null
	velocity.x = maxf(0.0, velocity.x * way) * way
	_shove = way * BOUNCE
	_cast_step = Vector2.ZERO
	flung = true
	if stage.lies:
		Slopes.bounce(self, way)
	else:
		# It shoves whoever is up against a rock up that.
		velocity.y = -maxf(BOUNCE_LIFT, -velocity.y * down) * down
	coast = 0.0
	gripping = false
	_jumping = false
	_ledge_grace = 0.0
	air_jump = true
	ground = null
	return true


## With rock in the way it sends them right through that instead, straight and level, and nothing they do changes that. In the
## open they're let go with 0, and fly on from there like anybody else it throws.
func ram(way: float) -> void:
	if ramming and not way:
		velocity = Vector2.ZERO
		_shove = 0.0
		bounce(ramming)
	dash = 0.0
	ramming = way


## How fast a blast still pushes them sideways, on top of their own speed.
func gust() -> float:
	return _shove if flung else 0.0


## What the two sword buttons do with it in hand: one slashes the moment it's pressed. The other takes the arm back, and from
## there it flies as soon as the button is let go. Slashing or dashing calls that off.
func wield(dt: float, seat: Controls.Seat) -> Blade:
	# A press that comes too early counts as soon as it can.
	if dry and sword.press():
		_fist_buffer = maxf(_fist_buffer, minf(maxf(sword.rest, dash) + dt, 0.3))
	if seat.pressed & Controls.THROW:
		_throw_buffer = maxf(_throw_buffer, minf(maxf(dash, Sword.SLASH_TIME) + dt, 0.3))
	if sword.state == Sword.State.SLASH:
		if sword.age < Sword.SLASH_TIME and dash <= 0.0:
			return Blade.NONE
		sword.finish()
	if dash > 0.0 or busy:
		drawn = 0.0
		return Blade.NONE
	if sword.out > 0.0:
		drawn = 0.0
		# Whoever holds the button draws as soon as there's a beam again.
		if _throw_buffer > 0.0 and seat.held & Controls.THROW:
			_throw_buffer = 2.0 * dt
		return Blade.NONE
	var slashes := (_fist_buffer > 0.0 or sword.owes()) and sword.rest <= 0.0
	var full := WIND_TIME if stage.rules.arc else DRAW_TIME
	if drawn > 0.0 and not slashes:
		var far := wound()
		drawn = minf(1.0, drawn + dt / full)
		if (drawn < 0.9999 and not stage.rules.arc) or seat.held & Controls.THROW:
			return Blade.NONE
		drawn = 0.0
		spend_fire()
		_swing_at_aim()
		sword.fly(center(), aim, height, far)
		_fist_rest = THROW_REST
		return Blade.THROW
	if _throw_buffer > 0.0 and not slashes:
		_throw_buffer = 0.0
		drawn = dt / full
		return Blade.DRAW
	if not slashes:
		return Blade.NONE
	drawn = 0.0
	spend_fire()
	_swing_at_aim()
	_smashed = false
	sword.slash()
	return Blade.SLASH


## Whether they have their arm back for a throw, and aren't about to slash instead.
func aims_throw() -> bool:
	return drawn > 0.0 and _fist_buffer <= 0.0


## How far they've wound up for a throw in an arc, 0 to 1.
func wound() -> float:
	return clampf((drawn * WIND_TIME - TAP) / (WIND_TIME - TAP), 0.0, 1.0)


## How often that has clicked by now. A tap doesn't click at all.
func clicks() -> int:
	if hp <= 0 or not sword or not sword.in_hand() or not stage.rules.arc:
		return 0
	return CLICKS if wound() > 0.9999 else ceili(wound() * (CLICKS - 1) - 0.01)


## How long they have to hold Throw for that.
static func winds_for(how_far: float) -> float:
	return TAP + (WIND_TIME - TAP) * how_far if how_far > 0.0 else 0.0


# How fast they run with their sword in the hand, drawn back or gone, as a share of the usual speed.
func _sword_pace() -> float:
	if not sword:
		return 1.0
	return BARE_PACE if not sword.in_hand() else DRAWN_PACE if drawn >= 0.9999 and not stage.rules.arc else 1.0


func _swing_at_aim() -> void:
	entry = 0.0
	meant = aim
	turn_to(aim)


## Nobody turns a stick and presses Slash on the very same tick, so this soon after it another direction still counts, unless the
## blade has met something by then. Returns whether they've just turned it.
func turns_slash() -> bool:
	if not slashing() or sword.age > LATE_WAY or sword.met or aim.dot(meant) > 0.95:
		return false
	_swing_at_aim()
	return true


## The way their slash or punch goes from now on. They look that way as well.
func turn_to(way: Vector2) -> void:
	swing = way
	heading = way
	if way.x:
		facing = signf(way.x)


## Take a step the way they slash.
func step_in() -> void:
	# On a wall they stay where they are.
	if not gripping:
		_cast_step = swing * STEP_IN


func slashing() -> bool:
	return sword != null and sword.state == Sword.State.SLASH and dash <= 0.0


## Whether their slash gets to someone whose middle is here, or would with this much more reach.
func cuts(at: Vector2, room := 0.0) -> bool:
	return in_reach(at, room).is_finite() and _faces(at)


## Where the closest part of someone is whose middle is here, as seen from their own middle, if a slash that way would get to
## it with this much more reach. INF if not.
func in_reach(at: Vector2, room := 0.0) -> Vector2:
	var bit := _nearest_bit(at, Vector2.ZERO if stage.lies else Vector2(0, Sword.TALL))
	return bit if bit.length() <= sword.reach + room + _girth() and _is_open(at) else Vector2.INF


# Whether there's a way without rock to someone whose middle is here: straight there, or while everybody stands also from one head to
# the other.
func _is_open(at: Vector2) -> bool:
	var level := hand_level()
	return stage.shot_cover(center(), _nearest_bit(at, _spine()), 0.0, false, false, level).fraction > 1 \
		or not stage.lies and stage.shot_cover(center() + Vector2(0, -_spine().y * down), stage.delta(center(), at), 0.0, false, false, level).fraction > 1


## Whether their slash is in the way of someone whose middle is here.
func fends(at: Vector2) -> bool:
	return slashing() and _faces(at)


## Whether they're slashing at whoever is about to come down on their head: upwards, which is also where somebody in a hop
## is seen while the canyon lies on its back. Then a slash to where they come from does it as well.
func wards(other: Fighter) -> bool:
	if other.tow:
		return fends(other.center())
	return slashing() and (absf(swing.angle_to(Vector2(0, -down))) <= UPWARD \
		or (stage.lies and other.velocity.length() > 60.0 and absf(swing.angle_to(-other.velocity)) <= sword.arc))


## Whether their slash hits a sword that's flying at them.
func parries(other: Sword) -> bool:
	return slashing() and other.passes(center()).length() <= sword.reach + other.edge \
		and _ahead(stage.delta(center(), other.last), sword.arc)


## Where their slash has just gone into rock, once per slash.
func carve() -> Vector2:
	if not slashing() or _smashed or sword.age < Sword.LANDS:
		return Vector2.INF
	return _smash(swing * sword.reach)


# The part of someone whose middle is here that's closest, as seen from their own middle, if they reach this far up and down.
func _nearest_bit(at: Vector2, spine: Vector2) -> Vector2:
	var gap := stage.delta(center(), at)
	return Geometry2D.get_closest_point_to_segment(Vector2.ZERO, gap - spine, gap + spine)


# Whether they slash towards someone whose middle is here. It's their box that counts for that, or whoever slashes to the side
# would get everybody who comes down on their head.
func _faces(at: Vector2) -> bool:
	return _ahead(_nearest_bit(at, _spine()), sword.arc)


# Half of the line down the middle of a body, and how far it is from there to the outside.
func _spine() -> Vector2:
	return Vector2.ZERO if stage.lies else Vector2(0, HALF_HEIGHT - HALF_WIDTH)


func _girth() -> float:
	return Slopes.GIRTH if stage.lies else HALF_WIDTH


## How high a cliff has to be to stop their hands and what they throw while the canyon lies on its back.
func hand_level() -> float:
	return height - stage.relief.hill(center()) + Slopes.SHOULDER if stage.lies else -INF


## Whether they're so high up in a hop, or over a hollow, that swords and fists go by under them.
func aloft() -> bool:
	return stage.lies and not ground and daze <= 0.0 and height > stage.relief.at(center()) + Slopes.CLEAR


# Whether that lies within this angle of the way they slash. Right up close everything does.
func _ahead(gap: Vector2, arc: float) -> bool:
	return gap.length() <= Sword.CLOSE or absf(swing.angle_to(gap)) <= arc


# What the fire button does once the gun is empty. Runs after the shots, so the press that fired the last one is spent.
func brawl(dt: float, seat: Controls.Seat) -> Fist:
	_fist_rest = maxf(0.0, _fist_rest - dt)
	if ammo > 0:
		windup = 0.0
		return Fist.NONE
	if windup <= 0.0:
		if _fist_buffer <= 0.0 or _fist_rest > 0.0 or busy:
			return Fist.NONE
		_fist_buffer = 0.0
		_fist_age = 0.0
		_let_go = INF
		windup = 0.01
		return Fist.WINDUP
	_fist_age += dt
	windup = minf(1.0, _fist_age / (JAB_TIME if sword else WINDUP_TIME))
	if not (seat.held & Controls.ATTACK):
		_let_go = minf(_let_go, _fist_age)
	if (_let_go == INF and not sword) or dash > 0.0 or catching > 0.0:
		return Fist.NONE
	if not unarmed and _let_go <= TAP_TIME:
		windup = 0.0
		unarmed = true
		entry = 0.0
		_fist_rest = THROW_REST
		return Fist.THROW
	if windup < 1.0:
		return Fist.NONE
	_lunge()
	return Fist.PUNCH


# What fire and Dash do for a zombie: it rears up where it stands, and then it pounces.
func stalk(dt: float) -> Fist:
	_fist_rest = maxf(0.0, _fist_rest - dt)
	if windup <= 0.0:
		if _fist_buffer <= 0.0 or _fist_rest > 0.0 or busy:
			return Fist.NONE
		_fist_buffer = 0.0
		windup = 0.01
		return Fist.WINDUP
	windup = minf(1.0, windup + dt / REAR_TIME)
	if windup < 1.0:
		return Fist.NONE
	windup = 0.0
	_fist_rest = POUNCE_REST
	spring(pounce_way(), POUNCE_SPEED)
	return Fist.PUNCH


func pounce_way() -> Vector2:
	return Grave.raised(aim, down, facing) if ground else aim


# Thrown off the ground in a high arc, the same one in any gravity.
func spring(way: Vector2, speed: float) -> void:
	velocity = way * speed * sqrt(stage.gravity)
	if way.x:
		facing = signf(way.x)
	thrown = true
	ground = null
	air_jump = false
	coast = 0.0
	_jumping = false
	_ledge_grace = 0.0
	_queued_jump = 0.0
	_shove = 0.0
	_cast_step = Vector2.ZERO


# A zombie that has bitten someone is breathing again, with two shots.
func wake() -> void:
	undead = false
	entry = ENTRY_TIME
	ammo = mini(2, capacity)
	refill_flash = 0.24
	windup = 0.0
	_fist_rest = 0.0
	thrown = false


# Which way a punch would go. On the ground a fist stays level unless it's clearly aimed up or down.
func punch_way() -> Vector2:
	return Vector2(signf(aim.x), 0) if ground and absf(aim.y) < 0.35 and not stage.lies else aim


func _lunge() -> void:
	windup = 0.0
	lunge = LUNGE_TIME
	_fist_rest = LUNGE_TIME + FIST_REST
	_struck = 0
	_smashed = false
	entry = 0.0
	turn_to(punch_way())
	if swing.y * down < 0 and not stage.lies:
		ground = null
	coast = 0.0
	_shove = 0.0
	_cast_step = Vector2.ZERO
	gripping = false
	_jumping = false
	thrown = false


# Whether this punch, dive or jump has got to someone it hasn't hit yet. No fist gets down into a pit.
func reaches(rival: Fighter) -> bool:
	if (lunge > 0.0 or diving or tow) and _struck & (1 << rival.id):
		return false
	var at := rival.center()
	if tow:
		if rival.side == side or (stage.lies and (rival.aloft() or Slopes.sunk(rival))):
			return false
		# Two bodies, and all the way they've come on this tick.
		var gap := stage.delta(center(), at)
		var spine := _spine() * 2.0
		var near := Geometry2D.get_closest_points_between_segments(-hauled, Vector2.ZERO, gap - spine, gap + spine)
		return near[0].distance_to(near[1]) <= 2.0 * _girth() + RAMS
	if lunge > 0.0:
		if stage.lies and rival.height < stage.relief.at(at) - Slopes.STEP:
			return false
		var gap := stage.delta(center(), at)
		var spine := _spine()
		var near := Geometry2D.get_closest_points_between_segments(Vector2.ZERO, swing * FIST_REACH, gap - spine, gap + spine)
		return near[0].distance_to(near[1]) <= FIST_WIDTH + _girth() - HALF_WIDTH \
			and stage.shot_cover(center(), near[1], 0.0, false, false, hand_level()).fraction > 1
	if treads():
		if stage.lies:
			return Slopes.tramples(self, rival)
		var gap := stage.delta(at, pos)
		if not sword:
			return absf(gap.x) <= BOOTS.x and absf(gap.y) <= BOOTS.y
		# How far their feet are above that middle, and how much closer they've come on this tick.
		var above := -gap.y * down
		var closer := (velocity.y - rival.velocity.y) * down / 60.0
		return absf(gap.x) <= SOLES and above <= BOOTS.y and closer > 0.0 and above + closer >= HALF_HEIGHT - SINKS
	return false


## Whether they'd kill whoever they come down on. With swords an ordinary jump does that too, and so does flying to their own.
func treads() -> bool:
	if tow:
		return true
	if diving:
		return hang <= 0.0
	return sword != null and not ground and hang <= 0.0 and dash <= 0.0 and lunge <= 0.0 and daze <= 0.0 \
		and (-rising > HOP_TREAD if stage.lies else velocity.y * down > TREAD)


func landed_on(rival: int) -> void:
	_struck |= 1 << rival


# Where a punch has just gone into rock, once per punch.
func smash() -> Vector2:
	return Vector2.INF if lunge <= 0.0 or _smashed else _smash(swing * FIST_REACH)


func _smash(travel: Vector2) -> Vector2:
	if stage.lies:
		var face := Slopes.face(self, travel)
		_smashed = face.is_finite()
		return face
	var reach := stage.ground.sweep(center(), travel, Vector2.ZERO).x
	if reach > 1:
		return Vector2.INF
	_smashed = true
	return stage.wrap_point(center() + travel * reach)


# Stand for a moment on the head of whoever's middle is here, before springing off it. While the canyon lies on its back
# their feet are this high up.
func perch(at: Vector2, high := 0.0) -> void:
	var crown := stage.delta(pos, at).y - HALF_HEIGHT * down
	calm()
	hang = PERCH_TIME
	velocity = Vector2.ZERO
	if stage.lies:
		Slopes.perch(self, at, high)
		return
	# A ledge beside them can be higher than their head.
	crown = stage.ground.reach_y(box(), crown)
	pos.y = wrapf(center().y + crown, Arena.TOP, stage.bottom) + HALF_HEIGHT * down


# The floor a dive will end on, from wherever its curl comes to rest.
func find_landing() -> Vector2:
	var brake := minf(hang, absf(velocity.x) / CURL_BRAKE)
	var drift := (velocity.x - 0.5 * signf(velocity.x) * CURL_BRAKE * brake) * brake
	drift = stage.ground.reach_x(box(), drift)
	return pos + Vector2(drift, room_below(stage.height, Vector2(drift, 0)) * down)


## Lie on the floor with their middle here.
func lie(middle: Vector2) -> void:
	center_on(middle)
	for p: Arena.Platform in stage.platforms:
		# Rounding must not leave them a hair off a roof.
		if p.solid and overlaps_x(p) and absf(p.surface(down) - pos.y) < TOUCH:
			pos.y = p.surface(down)
	find_footing()
	settle = 0.0


## Go where the floor they lie in goes.
func ride() -> void:
	if ground and not _carried(stage):
		ground = null


## Crawl along right under that floor. A wall stops them, and so does a ledge, a little before it ends.
func burrow(travel: float) -> void:
	if not ground or not travel:
		return
	var was := pos
	var on := ground
	pos.x = wrapf(pos.x + _walk(stage.ground, travel), 0, stage.width)
	var held := (ground != _perch and overlaps_x(ground)) or _step_down(stage)
	if not held or not _goes_on(signf(travel) * LEDGE):
		pos = was
		ground = on
	settle = 0.0


## Which way they'd have to crawl to have floor on both sides of them, or 0.
func inland() -> int:
	return int(_goes_on(LEDGE)) - int(_goes_on(-LEDGE)) if ground else 0


# Whether there's more floor this far to the side, or a wall.
func _goes_on(offset: float) -> bool:
	var x := wrapf(pos.x + offset, 0, stage.width)
	for p: Arena.Platform in stage.platforms:
		if p.solid and x >= p.left() and x <= p.right() and absf(p.surface(down) - pos.y) <= STEP:
			return true
	return stage.ground.hits(Rect2(x - 1.0, pos.y - STEP * down, 2.0, 3.0 * STEP * down).abs())


# How far they'd fall from here, or from somewhere else, before landing on something, up to a limit.
func room_below(limit: float, offset := Vector2.ZERO) -> float:
	var room := absf(stage.ground.reach_y(box(offset), limit * down))
	for p: Arena.Platform in stage.platforms:
		if p.solid and overlaps_x(p, offset.x):
			room = minf(room, fposmod((p.surface(down) - pos.y - offset.y) * down, stage.height))
	return room


## Where their middle would be if they stood on the floor below here. Over an open shaft, or for a grave that rock has
## filled, that's the nearest floor there is, and the one from a tick ago will do for as long as it's there. INF if
## there's none at all.
func floor_below(last: Vector2) -> Vector2:
	align_gravity()
	var way := Vector2.ZERO
	var fall := room_below(stage.height)
	if fall >= stage.height or (grave and stage.ground.hits(box())):
		way = _to_ledge(last)
		if not way.is_finite():
			return way
		fall = room_below(2 * Paths.STEP, way)
	return stage.wrap_point(center() + way + Vector2(0, fall * down))


# The way from here to just above the nearest floor.
func _to_ledge(last: Vector2) -> Vector2:
	var ways := stage.paths()
	var best := ways.node_at(last)
	if not _is_floor(ways, best):
		best = -1
		var closest := INF
		for node: int in ways.height.size():
			if ways.height[node] or not _is_floor(ways, node):
				continue
			var away := stage.delta(center(), ways.point(node)).length_squared()
			if away < closest:
				closest = away
				best = node
	return stage.delta(center(), ways.point(best)) - Vector2(0, down) if best >= 0 else Vector2.INF


# Whether there's room to stand on a step, and something to stand on there and on both sides of it.
static func _is_floor(ways: Paths, node: int) -> bool:
	var column := node % ways.columns
	var row := node - column
	return not (ways.tough[node] or ways.height[node]
		or ways.height[row + posmod(column - 1, ways.columns)] or ways.height[row + posmod(column + 1, ways.columns)])


func _start_dive() -> void:
	calm()
	diving = true
	hang = CURL_TIME
	_dive_left = DIVE_TIME
	_struck = 0
	entry = 0.0
	thrown = false
	gripping = false
	_jumping = false
	coast = 0.0
	_shove = 0.0
	_cast_step = Vector2.ZERO
	_queued_jump = 0.0


# One tick of a dive, or of standing on a head after it.
func _dive(dt: float, arena: Arena) -> Move:
	var falling := hang <= 0.0
	hang = maxf(0.0, hang - dt)
	if not diving:
		if hang <= 0.0:
			velocity = Vector2(0, -JUMP_SPEED * SPRING * down)
			air_jump = true
			_queued_jump = 0.0
		return Move.NONE
	velocity = Vector2(0, DIVE_SPEED * down) if falling else Vector2(move_toward(velocity.x, 0.0, CURL_BRAKE * dt), 0)
	_move(dt, arena)
	if ground:
		calm()
		if falling:
			knee = KNEE_TIME
			return Move.THUD
	elif falling:
		_dive_left -= dt
		if _dive_left <= 0.0:
			calm()
	return Move.NONE


## Whether they've just pressed Jump. While the canyon lies on its back W is for running up the map, so on the keyboard it's
## Space that hops.
func jumps(seat: Controls.Seat) -> bool:
	return bool(seat.pressed & (Controls.HOP if stage.lies and seat.source == Controls.WASD else Controls.JUMP))


func advance(dt: float, seat: Controls.Seat, arena: Arena) -> Move:
	# Flip can expire before this tick's input. Count only grace that survives this tick.
	var roof_before_flip := down != stage.down and (ground != null or _ledge_grace > dt)
	align_gravity()
	var motion := Move.NONE
	knee = maxf(0.0, knee - dt) if ground else 0.0
	reel = maxf(0.0, reel - dt)
	daze = maxf(0.0, daze - dt)
	_steady = maxf(0.0, _steady - dt)
	if lock > 0.0:
		lock = maxf(0.0, lock - dt)
		if lock <= 0.0:
			stagger(_recoil, CLASH_PUSH, CLASH_TIME)
			if not stage.lies:
				velocity.y += _recoil.y * CLASH_PUSH * 0.5
	flung = flung and not (ground or gripping or dash > 0.0 or _committed)
	var axis := (_early if _early else seat.move_axis()) if knee <= 0.0 and daze <= 0.0 else 0.0
	_early = 0.0
	_last_axis = axis
	here += dt
	entry = maxf(0.0, entry - dt)
	cooldown = maxf(0.0, cooldown - dt)
	var shooting := ammo > 0 and bool(seat.pressed & Controls.ATTACK)
	_attack_buffer = 0.12 if shooting else maxf(0.0, _attack_buffer - dt)
	dry = not ammo and bool(seat.pressed & (Controls.ATTACK | Controls.DODGE if undead else Controls.ATTACK))
	_fist_buffer = 0.12 if dry else maxf(0.0, _fist_buffer - dt)
	_throw_buffer = 0.12 if sword and seat.pressed & Controls.THROW else maxf(0.0, _throw_buffer - dt)
	if ammo:
		unarmed = false
	protection = maxf(0.0, protection - dt)
	firm = maxf(0.0, firm - dt)
	absorbed = maxf(0.0, absorbed - dt)
	perfect_flash = maxf(0.0, perfect_flash - dt)
	refill_flash = maxf(0.0, refill_flash - dt)
	haste = maxf(0.0, haste - dt)
	frost = maxf(0.0, frost - dt)
	settle = move_toward(settle, 0.0, maxf(120.0, absf(settle) * 30.0) * dt)
	_shove = move_toward(_shove, 0.0, (DRAG if flung else IMPULSE_DECAY) * dt)
	_cast_step = _cast_step.move_toward(Vector2.ZERO, IMPULSE_DECAY * dt)
	if dash > 0 and dash <= dt:
		if arena.rules.flow and (velocity.x or stage.lies):
			coast = COAST_TIME
		if not _escaping and not stage.lies:
			velocity.y = down * clampf(velocity.y * down, -DASH_RISE, DASH_FALL)
	dash = maxf(0.0, dash - dt)
	recharge = maxf(0.0, recharge - dt)
	catching = maxf(0.0, catching - dt)
	_kick_lock = maxf(0.0, _kick_lock - dt)
	_wall_grace = maxf(0.0, _wall_grace - dt)
	_pushed = move_toward(_pushed, 0.0, dt)
	# A slash that has only just begun doesn't swing round to the wall by itself.
	if _kick_lock <= 0.0 and _wall_grace <= 0.0 and not (slashing() and sword.age <= LATE_WAY):
		outward = 0.0
	_ledge_grace = maxf(0.0, _ledge_grace - dt)
	_queued_jump = maxf(0.0, _queued_jump - dt)
	_queued_dash = maxf(0.0, _queued_dash - dt)
	if dash <= 0.0:
		_fresh_up = maxf(0.0, _fresh_up - dt)
	if lunge > 0.0:
		lunge = maxf(0.0, lunge - dt)
		if lunge <= 0.0:
			velocity = swing * LUNGE_EXIT
	if door_locked and arena.station_at(pos, arena.doors) < 0:
		door_locked = false
	if jumps(seat):
		_queued_jump = 0.12
		_queued_roof_jump = false
		_fresh_up = FRESH_UP
	if tow:
		if not (jumps(seat) or (seat.pressed & Controls.DODGE and recharge <= 0.0)):
			# Where they go is up to their sword.
			return motion
		cast_off()
	if stage.lies:
		return Slopes.run(self, dt, seat)
	# With the beam about to fire they stand or hang still, and only a dash gets them out of it.
	var posed := firing or catching > 0.0 or lock > 0.0 or (posing and not (seat.pressed & Controls.DODGE and recharge <= 0.0)) \
		or (undead and windup > 0.0 and ground != null)
	if ground != null:
		_wall_grace = 0.0
		_kicked = false
		var stands := _carried(arena)
		_ledge_grace = 0.095
		if not stands:
			ground = null
		elif seat.pressed & Controls.DROP and knee <= 0.0 and daze <= 0.0 and not posed:
			var door := arena.station_at(pos, arena.doors)
			if door >= 0 and not door_locked and dash <= 0 and not (seat.pressed & Controls.DODGE):
				if sword:
					_queued_jump = 0.0
				pos = arena.entry(arena.doors[1 - door])
				find_footing()
				transfers += 1
				door_locked = true
				return Move.WARP
			if not _on_rock():
				if sword:
					# A pad drops with Down and Jump together, so that's no jump.
					_queued_jump = 0.0
				ground = null
				pos.y += arena.ground.reach_y(box(), 5.0 * down)
				velocity.y = 190.0 * down
				_ledge_grace = 0.0
				_queued_roof_jump = false
	elif arena.rules.boots and seat.pressed & Controls.DROP and dash <= 0.0 and not busy and not undead \
			and not (gripping and seat.pressed & Controls.JUMP) and room_below(DIVE_ROOM) >= DIVE_ROOM:
		_start_dive()
		motion = Move.DIVE
	if posed:
		velocity = Vector2.ZERO
		coast = 0.0
		_shove = 0.0
		_cast_step = Vector2.ZERO
		if seat.pressed & Controls.DODGE:
			_queued_dash = 0.12
		return motion
	if ramming:
		velocity = Vector2(ramming * BOUNCE, 0)
		_shove = 0.0
		_cast_step = Vector2.ZERO
		_move(dt, arena)
		ground = null
		flung = true
		return motion
	# Rock is never quite straight, so a hand that has hold of it follows it one cell in or out.
	wall = rail_normal(arena, arena.ground.CELL if gripping else 0.0) if not ground else 0.0
	# Once they're no longer rising, a wall they push against holds them for as long as they do, and they can jump off it.
	var rises := velocity.y * down < 0.0
	var free := not ground and dash <= 0.0 and not _committed
	var ready := free and (not rises or rebounds())
	var pushes := absf(axis) > PUSH
	var leans := free and -wall * axis > (LEAN if gripping else PUSH)
	if leans:
		_meet(wall, ready)
		if _kick_lock <= 0.0:
			outward = 0.0
	elif free and _pushed and not (pushes and _pushed * axis > 0.0) and _wall_grace <= 0.0 and _kick_lock <= 0.0:
		# Their stick has left that side just as they get to a wall there.
		var met := rail_normal(arena, minf(absf(velocity.x) * dt, KICK_REACH) * 2.0, _pushed)
		if met * _pushed < 0.0 and met * velocity.x <= 0.0:
			_meet(met, false)
	if pushes:
		_pushed = SLACK * signf(axis)
	if leans and not rises and arena.rules.climb:
		if not gripping:
			air_jump = true
			coast = 0.0
			_shove = 0.0
			_cast_step = Vector2.ZERO
		grip_time = grip_time + dt if gripping else dt
		gripping = true
		outward = wall
		facing = wall
		_ledge_grace = 0.0
	else:
		gripping = false
		grip_time = 0.0
	var kick := hold()
	# Together with a dash, Jump gets them up and away from any rock that's close, even off the floor.
	var off := kick
	var waits := false
	if _queued_jump > 0.0:
		var nearby := rail_normal(arena, KICK_REACH if ground == null or axis != 0 else 0.0)
		if nearby and nearby * axis <= 0:
			off = nearby
		elif off * axis > 0:
			off = 0.0
		if not kick and _ledge_grace <= 0.0:
			if not pushes:
				# The stick may still be on its way from one side to the other.
				waits = _wall_grace > 0.0 and -_pushed * _wall_normal > dt
			elif ready and nearby * axis < 0:
				kick = nearby
			elif ready and velocity.x * axis > 0:
				# A moment too early for the wall they're about to touch. Don't spend the second jump on that.
				waits = _queued_jump > dt and rail_normal(arena, absf(velocity.x) * EARLY) * axis < 0
				if waits:
					_early = axis

	# Ignore pressure held into the wall at takeoff, not a deliberate new input.
	if _kick_lock > 0.0 and ((axis and signf(axis) != _kick_axis) or seat.pressed & (Controls.LEFT | Controls.RIGHT)):
		_kick_lock = 0.0
		outward = wall if gripping else 0.0
	if axis * velocity.x < 0.0 or _kick_lock > 0.0:
		coast = 0.0
	# A zombie's leap goes where its hand pointed.
	if (axis and not (undead and velocity.x)) or ground or dash > 0.0 or _kick_lock > 0.0:
		thrown = false
	if dash <= 0.0 and _kick_lock <= 0.0 and not thrown and not _committed:
		if axis != 0.0:
			if not seat.sprung and not gripping:
				facing = signf(axis)
			if velocity.x * axis < 0:
				velocity.x = 0
		var accel := 6300.0 if ground else 3650.0
		velocity.x = clampf(velocity.x, -430.0, 430.0)
		var speed := SPEED * (0.54 if frost > 0.0 else 1.32 if haste > 0.0 else 1.0) \
				* (SHAMBLE if undead else LADEN if laden else _sword_pace())
		if arena.world == Arena.Rules.World.RUSH:
			speed = minf(430, speed * 1.3)
		if velocity.x * axis > speed:
			accel = 620.0
		var running := move_toward(velocity.x, axis * speed, accel * dt)
		# Forward blends into a run without spending the remaining glide.
		if coast > 0.0:
			coast = maxf(0.0, coast - dt)
			var glide := 470.0 * pow(coast / COAST_TIME, 1.5)
			if glide > absf(running):
				running = signf(velocity.x) * glide
		velocity.x = running
	if (knee > 0.0 or daze > 0.0) and seat.pressed & Controls.DODGE:
		_queued_dash = 0.12
	if (seat.pressed & Controls.DODGE or _queued_dash > 0.0) and recharge <= 0.0 and knee <= 0.0 and daze <= 0.0 and not undead:
		if _committed and axis:
			facing = signf(axis)
		var curled := diving and hang > 0.0
		# A fist that's drawn back stays back.
		lunge = 0.0
		diving = false
		hang = 0.0
		_queued_dash = 0.0
		_lifting = _jumping and velocity.y * down < 0.0 and _fresh_up <= 0.0
		_pointed = _pointing(seat)
		# Straight up along a wall isn't a jump off it.
		_escaping = _queued_jump > 0.0 and off != 0.0 and _pointed != Vector2.UP
		if _escaping:
			facing = off
			_queued_jump = 0.0
			_wall_grace = 0.0
			_ledge_grace = 0.0
			ground = null
			air_jump = true
			_jumping = true
			_kicked = true
		elif not ground and wall * facing < 0:
			facing = wall
		_dash_to(Vector2(facing * 0.84, -0.52 * down) if _escaping else _dash_heading(_pointed, curled), seat)
		dash = DASH_WINDOW
		coast = 0.0
		gripping = false
		grip_time = 0.0
		recharge = DASH_COOLDOWN
		_shove = 0.0
		_cast_step = Vector2.ZERO
		motion = Move.DASH
	elif dash > DASH_WINDOW - LATE_WAY and not _escaping:
		if seat.pressed & Controls.JUMP:
			_lifting = false
		var late := _pointing(seat)
		if late and late.dot(_pointed) < 0.95 and (seat.source >= 0 or seat.pressed & WAYS):
			_pointed = late
			_dash_to(_dash_heading(late, false), seat)
	if dash > 0.0:
		if (seat.pressed & Controls.JUMP or waits) and _queued_jump > 0.0:
			_queued_jump = maxf(_queued_jump, dash + dt)
			# Judge footing at the press, before the dash carries us past the edge.
			_queued_roof_jump = _ledge_grace > 0.0 or (roof_before_flip and not (seat.pressed & Controls.DROP))
		if shooting:
			_attack_buffer = maxf(_attack_buffer, minf(dash + dt + 0.11, 0.30))
		if _move(dt, arena) and motion == Move.NONE:
			motion = Move.LAND
		return motion

	if lunge > 0.0:
		# Set again every tick, so a fist that breaks through rock carries on.
		velocity = swing * LUNGE_SPEED
		return Move.LAND if _move(dt, arena) else motion
	if diving and _queued_jump > 0.0 and (kick or air_jump):
		calm()
	if diving or hang > 0.0:
		var outcome := _dive(dt, arena)
		return outcome if outcome != Move.NONE else motion

	if _queued_jump > 0.0 and not waits and knee <= 0.0 and daze <= 0.0:
		if ground == null and kick:
			motion = Move.KICK
			facing = kick
			velocity = Vector2(425.0 * facing, -JUMP_SPEED * down)
			_kick_lock = KICK_LOCK
			_kick_axis = signf(axis)
			_kicked = true
			_wall_normal = kick
			outward = kick
			gripping = false
			grip_time = 0.0
			air_jump = true
		elif _ledge_grace > 0.0 or _queued_roof_jump:
			var pad := arena.station_at(pos, arena.pods) if ground else -1
			if pad >= 0:
				motion = Move.LAUNCH
				# The same arc in any gravity, for as long as nobody steers.
				var throw := arena.throws[pad] * sqrt(arena.gravity)
				velocity = Vector2(throw.x, -throw.y * down)
				facing = signf(throw.x)
				thrown = true
				coast = 0
			else:
				motion = Move.JUMP
				velocity.y = -JUMP_SPEED * down
		elif air_jump:
			motion = Move.FLIP
			# It never holds up anyone who's already going faster than that.
			velocity.y = -down * maxf(JUMP_SPEED * 0.88, -velocity.y * down if flung else 0.0)
			air_jump = false
		if motion != Move.NONE:
			_jumping = motion != Move.LAUNCH and not flung
			ground = null
			_queued_jump = 0.0
			_ledge_grace = 0.0
			_wall_grace = 0.0
	if _jumping and velocity.y * down < -HOP_CUT and not (seat.held & Controls.JUMP) and _kick_lock <= 0.0:
		velocity.y = -HOP_CUT * down
	var fall := velocity.y * down + GRAVITY * arena.gravity * arena.weight * dt
	velocity.y = down * (minf(fall, maxf(SLIDE, velocity.y * down - BRAKE * dt)) if gripping else minf(920.0, fall))
	if _move(dt, arena):
		return Move.LAND
	return motion


# Where they're pointing for a dash, with up as the way a jump goes.
func _pointing(seat: Controls.Seat) -> Vector2:
	if not stage.rules.dash_ways:
		return Vector2.ZERO
	var held := seat.heading()
	# A key that's only holding up a jump doesn't turn a dash to the side upward.
	if _lifting and seat.source == Controls.WASD and held.x and held.y < 0:
		held = Vector2(signf(held.x), 0)
	# Just after a kick they're still pushing against the wall they've left.
	return Vector2(0, held.y).normalized() if _kick_lock > 0.0 and held.x * _wall_normal < 0.0 else held


# Which way a dash goes: where they're pointing, or else the way they face.
func _dash_heading(held: Vector2, curled: bool) -> Vector2:
	var way := Vector2(facing, 0)
	if not stage.rules.dash_ways:
		# Straight at the ball, even up or down.
		return lure if lure and lure.dot(way) > -HEAD_ON else way
	if held:
		way = Vector2(held.x, held.y * down)
	elif curled:
		# They've only just pressed Down.
		way = Vector2(0, down)
	if lure and (not held or lure.dot(way) > HEAD_ON):
		# Straight at the ball, unless they're pointing somewhere else.
		return lure
	if ground and way.y * down > 0 and _on_rock():
		return Vector2(signf(way.x) if way.x else facing, 0)
	if not ground and wall * way.x < 0:
		# Along the wall they're on, or off it.
		return Vector2(0, signf(way.y)) if way.y else Vector2(wall, 0)
	return way


func _dash_to(way: Vector2, seat: Controls.Seat) -> void:
	dash_way = way
	if way.x:
		facing = signf(way.x)
	velocity = way * (DASH_SPEED if stage.rules.flow else 756.0)
	if _escaping:
		return
	if way.y * down < 0:
		ground = null
		_ledge_grace = 0.0
	elif ground and way.y * down > 0 and _pointed.y > 0 and not _on_rock():
		# Through the thin floor they're on.
		ground = null
		_ledge_grace = 0.0
		pos.y += stage.ground.reach_y(box(), 5.0 * down)
	if _pointed.y < 0 and seat.source == Controls.WASD:
		# That press was for up, not for a jump.
		_queued_jump = 0.0


# Moves them along with whatever they stand on. Returns whether they still do.
func _carried(arena: Arena) -> bool:
	# A lift can carry a pilot along the rock, but never into it.
	pos.x += arena.ground.reach_x(box(), ground.shift_x)
	var rise := ground.surface(down) - pos.y
	var free := arena.ground.reach_y(box(), rise)
	pos.y = ground.surface(down) if free == rise else pos.y + free
	return ground.solid and free == rise and (ground != _perch or _on_rock())


func overlaps_x(p: Arena.Platform, offset := 0.0) -> bool:
	var x := pos.x + offset
	return x >= p.left() - HALF_WIDTH and x <= p.right() + HALF_WIDTH


## Which way a jump takes them with the stick here: off the wall they hold on to or have just left, or 0. That lasts longer
## for whoever turns away from it than for whoever only lets go.
func hold(axis := _last_axis) -> float:
	var way := signf(axis) if absf(axis) > PUSH else 0.0
	if _wall_grace <= (0.0 if way else GRIP_GRACE - SLACK):
		return 0.0
	return _wall_normal if _wall_sure or way * _wall_normal > 0.0 else 0.0


# They push against the wall beside them, which faces that way.
func _meet(side: float, sure: bool) -> void:
	_wall_grace = GRIP_GRACE
	_wall_normal = side
	_wall_sure = sure


## Whether a wall they push against is there to jump off even on their way up: once they've come off another one, or have no
## second jump left. Everybody else needs that one to get onto the ledge above.
func rebounds() -> bool:
	return _kicked or not air_jump


# Which way the wall beside the body faces, or 0. In a narrow shaft that's the one on the side they push towards, or else the one ahead.
func rail_normal(arena: Arena, extra := 0.0, side := _last_axis) -> float:
	var reach := Vector2(extra + TOUCH, CHEST.y - CHEST.x)
	var top := minf(pos.y - CHEST.x * down, pos.y - CHEST.y * down)
	var left := arena.ground.hits(Rect2(Vector2(pos.x - HALF_WIDTH - reach.x, top), reach))
	var right := arena.ground.hits(Rect2(Vector2(pos.x + HALF_WIDTH, top), reach))
	if left and right:
		return -signf(side) if side else -facing
	return 1.0 if left else -1.0 if right else 0.0


func _move(dt: float, arena: Arena) -> bool:
	pos.x = wrapf(pos.x + _walk(arena.ground, (velocity.x + _shove + _cast_step.x) * dt), 0, arena.width)
	var vertical := velocity.y + _cast_step.y
	if ground != null:
		if vertical * down >= 0 and ((ground != _perch and overlaps_x(ground)) or _follow(arena)):
			velocity.y = 0
			return false
		ground = null
	var next_y := pos.y + vertical * dt
	if vertical * down < 0:
		var rise := next_y - pos.y
		var headroom := arena.ground.reach_y(box(), rise)
		if headroom != rise and not _round_corner(arena.ground, rise):
			next_y = pos.y + headroom
			velocity.y = 0
			_cast_step.y = 0
	# Sweep feet against both ends of the lift's motion, not just its new height.
	for p: Arena.Platform in arena.platforms:
		if not p.solid or not overlaps_x(p):
			continue
		var surface := p.surface(down)
		var previous := surface + (p.last_y - p.pos.y)
		# Sweep to the next copy of the face, not across the gap between images.
		if (pos.y - previous) * down > 0:
			surface += arena.height * down
		if (next_y - surface) * down >= 0:
			ground = p
			next_y = surface
	var fall := next_y - pos.y
	if fall * down >= 0:
		# Look just past the move, so skimming along the rock counts as landing on it.
		var room := arena.ground.reach_y(box(), fall + TOUCH * down)
		if absf(room) <= absf(fall):
			if gripping and _lean_out(arena.ground, dt):
				next_y = pos.y + arena.ground.reach_y(box(), fall)
			else:
				ground = _perch
				next_y = pos.y + room
	pos.y = wrapf(next_y - HALF_HEIGHT * down, Arena.TOP, arena.bottom) + HALF_HEIGHT * down
	if ground == null:
		return false
	_perch.pos = pos
	var landed := velocity.y * down > 285.0
	velocity.y = 0
	_cast_step.y = 0
	air_jump = true
	gripping = false
	ground.land()
	return landed


# Move sideways through the rock, stepping onto anything low enough. Returns the distance made.
func _walk(rock: Arena.Ground, travel: float) -> float:
	var made := 0.0
	var climb := STEP if ground else 0.0 if gripping else LIP
	while true:
		made += rock.reach_x(box(Vector2(made, 0)), travel - made)
		if absf(travel - made) < 0.001:
			return made
		var rise := _low_lip(rock, made, signf(travel), climb)
		if not rise:
			velocity.x = 0
			coast = 0.0
			if flung and _shove * travel > 0:
				_shove *= -REBOUND
			return made
		pos.y -= rise * down
		settle += rise * down
		if ground:
			ground = _perch
	return made


# How far to step up to clear the rock just ahead, or 0 if it's a wall.
func _low_lip(rock: Arena.Ground, made: float, way: float, climb: float) -> float:
	if not ground and velocity.y * down < 0:
		return 0.0
	var feet := (pos.y - rock.origin.y) * down
	var rise := feet - floorf((feet - rock.SKIN) / rock.CELL) * rock.CELL
	while rise <= climb:
		var lifted := box(Vector2(made, -rise * down))
		if rock.hits(lifted):
			return 0.0
		if rock.reach_x(lifted, way) == way:
			return rise
		rise += rock.CELL
	return 0.0


# Stay on the ground down a slope or a small step.
func _follow(arena: Arena) -> bool:
	if not _step_down(arena):
		return false
	ground.land()
	return true


# The same without putting any weight on it.
func _step_down(arena: Arena) -> bool:
	var drop := arena.ground.reach_y(box(), STEP * down)
	var footing := _perch if absf(drop) < STEP else null
	if ground == _perch:
		for p: Arena.Platform in arena.platforms:
			var gap := (p.surface(down) - pos.y) * down
			if p.solid and overlaps_x(p) and gap >= 0 and gap <= absf(drop):
				drop = gap * down
				footing = p
	if not footing:
		return false
	ground = footing
	pos.y += drop
	settle -= drop
	_perch.pos = pos
	return true


# Around a ledge no deeper than a cell, instead of landing on it. Returns whether they get past it like that.
func _lean_out(rock: Arena.Ground, dt: float) -> bool:
	var side := (pos.x - rock.origin.x) * wall - HALF_WIDTH
	var out := (ceilf((side + rock.SKIN) / rock.CELL) * rock.CELL - side) * wall
	if rock.reach_x(box(), out) != out or rock.reach_y(box(Vector2(out, 0)), BULGE * down) != BULGE * down:
		return false
	velocity.x = 0
	pos.x = wrapf(pos.x + move_toward(0.0, out, SPEED * dt), 0, stage.width)
	return true


# Slip past a corner the head only just catches, rather than losing the jump to it.
func _round_corner(rock: Arena.Ground, rise: float) -> bool:
	for nudge: float in [2.0, 4.0, 6.0]:
		for way: float in [facing, -facing]:
			if way * _last_axis >= 0 and _slip(rock, nudge * way, rise):
				return true
	# On a wall, lean out around a lip one cell deep.
	return wall and _slip(rock, rock.CELL * wall, rise)


func _slip(rock: Arena.Ground, shift: float, rise: float) -> bool:
	if rock.reach_x(box(), shift) != shift or rock.reach_y(box(Vector2(shift, 0)), rise) != rise:
		return false
	pos.x = wrapf(pos.x + shift, 0, stage.width)
	return true
