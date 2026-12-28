extends RefCounted

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const Powers = preload("res://game/powers.gd")
const Family = Powers.Family

const SPEEDS := [838.0, 760.0, 558.0, 590.0, 770.0, 490.0, 690.0, 711.0, 540.0]
const DURATION := [0.94, 1.50, 0.88, 0.89, 0.90, 1.58, 1.80, 1.21, 1.14]
const MUZZLE := 14.0
# The radius of the hole each shot leaves in soft rock. Any of them lets a fighter through.
const CRATERS := [28.0, 26.0, 30.0, 58.0, 26.0, 26.0, 26.0, 26.0, 28.0]
const LAG_CRATER := 52.0
const HEAVY_CRATER := 1.25
# How far past the face a shot goes off.
const BITE := 15.0
# An empty gun, thrown.
const TOSS_SPEED := 620.0
const TOSS_DROP := 420.0
const BUZZ_RATE := 17.0
const BUZZ_SWING := 22.0

class Pulse:
	const BLINK_TIME := 0.11
	const TARGET_RADIUS := 13.0
	const CONTACT_TIE := 0.001
	# How far outside its reach a shot can go past someone and still be a close call.
	const NEAR := 18.0
	const ORBIT_RADIUS := 62.0
	const ORBIT_TIME := 0.40
	# Only the projectile core collides with terrain, not its expanding halo.
	const CORE := 5.0

	var caster: Fighter
	var power: int
	var family: int
	var origin: Vector2
	var pos: Vector2
	var last: Vector2
	var zone: Vector2
	var velocity: Vector2
	var age: float
	var radius := 9.0
	var heavy := false
	var returning := false
	var caught := false
	var primary_volley := -1
	var shield_hits: Array[int] = []
	var charge_claims: Array[int] = []
	# Not empty once any shot from the same press has hit the hanging prize.
	var whacks: Array[int] = []
	var dead := false
	var burst := false
	var blocked := false
	var hidden := false
	# It only shows how a gun fires, so rock isn't in its way. Bouncing is what Cashback has to show.
	var demo := false
	# How low the floor is for that in a picture of a gun, where there's no map at all.
	var deck := INF
	# Someone's empty gun. It drops as it flies, knocks people back a step and leaves no hole.
	var empty_gun := false
	# Where this shot has just gone off against rock or in the air. The series digs it, then clears it.
	var crater := Vector2.INF
	# What it has just done in the air that's worth a sound. The series sends it, then clears it.
	var cue := &""
	# Where it went past the last rival it slipped by.
	var brush: Vector2
	# Whether it has run into the hanging prize.
	var _knocked := false
	var _launch := false
	var _offset: Vector2
	var _direction: Vector2
	var _tempo: float
	var _hit_mask := 0
	var _passed := 0
	# The gap its latest blink jumped, where it can't hit anyone.
	var _leap: Vector2
	var _transfers: int

	func _init(actor: Fighter, at: Vector2, heading: Vector2, wait := 0.0, form := -1) -> void:
		caster = actor
		_transfers = actor.transfers
		power = actor.power if form < 0 else form
		family = Powers.family(power)
		_tempo = Powers.tempo(power)
		_direction = heading
		age = -wait
		origin = actor.stage.wrap_point(at)
		_offset = at - actor.center()
		# The first live sweep starts on the ring, not at its empty center.
		pos = actor.stage.wrap_point(origin + heading * ORBIT_RADIUS) if family == Family.ORBIT else origin
		last = pos
		velocity = heading * SPEEDS[family]
		if family == Family.COMET:
			velocity.y -= 245.0
		if power != 0 and Powers.pattern(power) == Powers.Pattern.HEAVY:
			heavy = true
			radius = 13

	func live() -> bool:
		return not dead and not hidden and age >= 0 and (family != Family.LAG or burst)

	func made_contact() -> bool:
		return _hit_mask != 0

	# Whether it has just run out in the open air without touching anyone.
	func missed() -> bool:
		return age >= DURATION[family] and not (burst or hidden or returning or _knocked or made_contact())

	# Whether the first thing it hits uses it up. The rest go straight through.
	func stops() -> bool:
		return family in [Family.TEMP, Family.BUZZ, Family.CASH]

	func crater_radius() -> float:
		return (LAG_CRATER if family == Family.LAG and burst else CRATERS[family]) * (HEAVY_CRATER if heavy else 1.0)

	func tethered() -> bool:
		return family == Family.SPIN or (family == Family.ORBIT and age < ORBIT_TIME)

	func blink_point(step: float) -> Vector2:
		return origin + _direction * 84 * step

	func lag_point(at_age: float) -> Vector2:
		return origin.lerp(zone, minf(at_age / 0.46, 1.0))

	func advance(dt: float, arena: Arena) -> void:
		# Scale the whole flight, including telegraphs and blinks, not the cooldown.
		dt *= _tempo * (0.5 if arena.world == Arena.Rules.World.SLOW else 1.0)
		var previous_age := age
		var was_burst := burst
		age += dt
		if age < 0:
			if family == Family.ORBIT:
				pos = arena.wrap_point(caster.center() + _offset + _direction * ORBIT_RADIUS)
			return
		if age >= DURATION[family]:
			dead = true
			return
		last = pos
		if _launch and family != Family.ORBIT:
			# Staggered lanes and pincers must not materialize behind a wall.
			var start := arena.wrap_point(origin - _offset)
			var muzzle := _cover(arena, start, _offset, CORE)
			if muzzle.fraction <= 1:
				pos = arena.wrap_point(start + _offset * muzzle.fraction)
				# A close rival can precede the wall, but remote lanes never sweep
				# through the space between the shooter and their intended start.
				hidden = _offset.length() > MUZZLE + 0.01
				last = pos if hidden else start
				_launch = false
				_hit_wall(arena, muzzle)
				return
		if previous_age < 0:
			cue = &"volley"
		match family:
			Family.SPIN:
				if not returning and age >= 0.41:
					returning = true
					cue = &"comeback"
					_hit_mask = 0
					_passed = 0
				if returning:
					velocity = arena.delta(pos, caster.center()).normalized() * 960.0
				pos += velocity * dt
			Family.HYPE:
				radius = (21 if heavy else 14) + 32 * age
				pos += velocity * dt
			Family.COMET:
				if not burst:
					velocity.y += 1170 * dt
					pos += velocity * dt
					burst = age > 0.65
				if burst:
					radius = minf(96 if heavy else 82, radius + 520 * dt)
			Family.SKIP:
				# The gaps between blinks are safe, unlike a continuous beam.
				pos = arena.wrap_point(blink_point(floorf(age / BLINK_TIME)))
				radius = 20 if heavy else 16
			Family.BUZZ:
				# A predictable weave about the chosen line, not a homing shot.
				var wave := _direction.orthogonal() * sin(age * BUZZ_RATE) * BUZZ_SWING
				pos = origin + _direction * SPEEDS[family] * age + wave
				velocity = arena.delta(last, arena.wrap_point(pos)) / dt
			Family.CASH:
				velocity.y += 545 * dt * arena.down
				pos += velocity * dt
			Family.ORBIT:
				if previous_age < ORBIT_TIME:
					var turn := minf(age / ORBIT_TIME, 1.0)
					pos = caster.center() + _offset + _direction.rotated(turn * TAU) * ORBIT_RADIUS
					if previous_age < 0 or hidden:
						# The wake-up placement isn't a sweep from the old launch point.
						last = arena.wrap_point(pos)
					elif _transfers != caster.transfers:
						# Sweep just the live arc at the exit, never the gap between doors.
						var from := _direction.rotated(previous_age / ORBIT_TIME * TAU)
						last = arena.wrap_point(caster.center() + _offset + from * ORBIT_RADIUS)
					_transfers = caster.transfers
				if age > ORBIT_TIME:
					# Finish the circle on the aimed line even between ticks.
					pos += velocity * minf(dt, age - ORBIT_TIME)
			Family.LAG:
				zone = origin + _direction * 270.0
				pos = lag_point(age)
				burst = age >= 0.76
				if burst:
					radius = 84.0 if heavy else 71.0
			_:
				if empty_gun:
					velocity.y += TOSS_DROP * dt * arena.down
				pos += velocity * dt
		var orbiting := family == Family.ORBIT and previous_age < ORBIT_TIME
		if orbiting:
			# Pincer can reach past half a map. Test the actual tether before wrapping.
			var ray := pos - caster.center()
			hidden = _cover(arena, caster.center(), ray).fraction <= 1
		pos = arena.wrap_point(pos)
		if hidden:
			blocked = age >= ORBIT_TIME
			return
		var travel := arena.delta(last, pos)
		var wall := _cover(arena, last, travel, 0.0 if orbiting else CORE, not _launch)
		_launch = false
		if wall.fraction <= 1:
			if orbiting and age < ORBIT_TIME:
				hidden = true
				return
			pos = arena.wrap_point(last + travel * wall.fraction)
			_hit_wall(arena, wall)
		elif burst and not was_burst:
			crater = pos
			cue = &"burst"
		if family == Family.SKIP:
			# Check cover across the gap, but never hit a fighter in it.
			last = pos
			_leap = travel
			hidden = blocked
		if returning and not blocked:
			var home := arena.delta(pos, caster.center())
			if home.length() <= 20 and _cover(arena, pos, home).fraction > 1:
				caught = caster.hp > 0
				dead = true

	func _cover(arena: Arena, from: Vector2, travel: Vector2, core := 0.0, moving := false) -> Arena.ShotHit:
		if not demo or (family == Family.CASH and deck == INF):
			return arena.shot_cover(from, travel, core, moving)
		var hit := Arena.ShotHit.new()
		var gap := deck - core - from.y
		if travel.y > gap:
			hit.fraction = maxf(0.0, gap / travel.y)
			hit.normal_y = -1.0
		return hit

	func _hit_wall(arena: Arena, wall: Arena.ShotHit) -> void:
		if family == Family.CASH and not hidden and wall.normal_y == -arena.down:
			pos.y += wall.carry_y + wall.normal_y * 0.01
			velocity.y = -arena.down * maxf(176, absf(velocity.y))
			cue = &"bounce"
		else:
			blocked = true
			if not hidden and not empty_gun:
				crater = pos + velocity.normalized() * BITE

	func contact_order(actors: Array[Fighter]) -> Array[Fighter]:
		if actors.size() < 3:
			return actors
		# A guard consumes even piercing pulses. Order up to two rivals by the
		# near edge along the sweep, or by distance from a stationary burst.
		var order: Array[Fighter] = []
		var axis := caster.stage.delta(last, pos).normalized()
		var reach := radius + TARGET_RADIUS
		var first := INF
		for body: Fighter in actors:
			if body.side == caster.side or body.hp <= 0:
				continue
			var offset := caster.stage.delta(last, body.center())
			var entry: float
			if axis == Vector2.ZERO:
				entry = offset.length()
			else:
				var across := offset.cross(axis)
				entry = offset.dot(axis) - sqrt(maxf(0.0, reach * reach - across * across))
			var earlier := entry < first
			# At the same contact point, more dash time left means a fresher guard.
			if absf(entry - first) <= CONTACT_TIE and body.dash != order[0].dash:
				earlier = body.dash > order[0].dash
			if earlier:
				order.push_front(body)
				first = entry
			else:
				order.append(body)
		return order

	func contact(target: Fighter) -> Fighter.Hit:
		if not live() or target.side == caster.side:
			return Fighter.Hit.NONE
		# Slow Mail can outlive a KO. A new pilot may block the old wave,
		# but the same seat still can't take damage from it twice.
		if _hit_mask & (1 << target.id) and not (target.entry > 0 and target.dash > 0):
			return Fighter.Hit.NONE
		if target.id in shield_hits and not target.guards():
			return Fighter.Hit.NONE
		if not _reaches(target.center(), TARGET_RADIUS):
			return Fighter.Hit.NONE
		var sweep := caster.stage.delta(last, pos)
		var direction := sweep.normalized() if sweep else velocity.normalized()
		var hit := target.clonk(direction, charge_claims) if empty_gun else target.strike(power, direction, false, charge_claims)
		if hit == Fighter.Hit.NONE:
			return hit
		_hit_mask |= 1 << target.id
		if hit == Fighter.Hit.HURT:
			shield_hits.append(target.id)
		if hit == Fighter.Hit.ABSORB or stops():
			dead = true
		if caster.hp and hit != Fighter.Hit.ABSORB and power != 0 and Powers.effect(power) == Powers.Effect.HASTE:
			caster.haste = 0.98
		return hit

	# Whether its latest move comes this close to a point, with no rock in between.
	func _reaches(middle: Vector2, size: float) -> bool:
		var offset := caster.stage.delta(last, middle)
		var sweep := caster.stage.delta(last, pos)
		var point := Geometry2D.get_closest_point_to_segment(offset, Vector2.ZERO, sweep) if sweep else Vector2.ZERO
		if point.distance_to(offset) > radius + size:
			return false
		return caster.stage.shot_cover(last + point, offset - point).fraction > 1

	# Whether it has just hit the prize hanging here. One press is one hit, however many shots it sends.
	func whacks_prize(middle: Vector2, size: float) -> bool:
		if _knocked or not live() or not _reaches(middle, size):
			return false
		_knocked = true
		dead = stops()
		whacks.append(caster.id)
		return whacks.size() == 1

	# Whether it has just run into an explosive charge. Shots that stop at a fighter stop at one of those too, and leave
	# the rock behind it alone.
	func sets_off(middle: Vector2, size: float) -> bool:
		if not live() or not _reaches(middle, size):
			return false
		if stops():
			dead = true
			crater = Vector2.INF
		return true

	# Which way it pushes something there. A blast pushes outwards.
	func push(middle: Vector2) -> Vector2:
		var sweep := caster.stage.delta(last, pos)
		return (caster.stage.delta(pos, middle) if burst else sweep if sweep else velocity).normalized()

	# Whether it has just gone close by a rival and done nothing: past them, over them in a blink, or
	# straight through someone who only just got back in. True once per rival each way.
	func slips(target: Fighter) -> bool:
		var bit := 1 << target.id
		if target.side == caster.side or target.hp <= 0 or (_hit_mask | _passed) & bit or target.id in shield_hits:
			return false
		var start := last - _leap
		var path := caster.stage.delta(last, pos) + _leap
		var offset := caster.stage.delta(last, target.center()) + _leap
		var along := offset.dot(path)
		if along < 0 or along >= path.length_squared():
			return false
		var point := path * along / path.length_squared()
		if point.distance_to(offset) > radius + TARGET_RADIUS + NEAR:
			return false
		if caster.stage.shot_cover(start + point, offset - point).fraction <= 1:
			return false
		_passed |= bit
		brush = caster.stage.wrap_point(start + point)
		return true


static func fire(actor: Fighter, pulses: Array[Pulse]) -> void:
	actor.begin_cast()
	launch(actor, actor.aim, pulses)


# The gun itself, once it's empty.
static func toss(actor: Fighter, pulses: Array[Pulse]) -> void:
	var gun := Pulse.new(actor, actor.center() + actor.aim * MUZZLE, actor.aim, 0.0, 0)
	gun.velocity = actor.aim * TOSS_SPEED
	gun.empty_gun = true
	gun._launch = true
	pulses.append(gun)


# Everything one press sends out, without spending anything.
static func launch(actor: Fighter, heading: Vector2, pulses: Array[Pulse], demo := false) -> void:
	var origin := actor.center() + heading * MUZZLE
	var first := pulses.size()
	var primary := Pulse.new(actor, origin, heading)
	primary.primary_volley = actor.volley
	primary._launch = true
	primary.demo = demo
	pulses.append(primary)
	if actor.power == 0:
		return
	match Powers.pattern(actor.power):
		Powers.Pattern.FAN:
			for angle: float in [-0.26, 0.26]:
				pulses.append(Pulse.new(actor, origin, heading.rotated(angle)))
		Powers.Pattern.ECHO:
			pulses.append(Pulse.new(actor, origin, heading, 0.37))
		Powers.Pattern.BACK:
			pulses.append(Pulse.new(actor, actor.center() - heading * MUZZLE, -heading))
		Powers.Pattern.STACK:
			for i: int in 2:
				var lane := origin + heading.orthogonal() * (52 if i == 0 else -52)
				var aim := lane.direction_to(origin + heading * 300)
				pulses.append(Pulse.new(actor, lane, aim, 0.21 if i == 0 else 0.51))
		Powers.Pattern.PINCER:
			pulses.append(Pulse.new(actor, origin + heading * 310, -heading, 0.16))
	# All delayed pulses and disc returns belong to this one paid attack.
	for i: int in range(first + 1, pulses.size()):
		pulses[i]._launch = true
		pulses[i].demo = demo
		pulses[i].shield_hits = primary.shield_hits
		pulses[i].charge_claims = primary.charge_claims
		pulses[i].whacks = primary.whacks
