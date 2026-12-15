extends RefCounted

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const Powers = preload("res://game/powers.gd")
const Family = Powers.Family

const SPEEDS := [838.0, 760.0, 558.0, 590.0, 770.0, 490.0, 690.0, 711.0, 540.0]
const DURATION := [0.84, 1.50, 0.88, 0.89, 0.90, 1.58, 1.80, 1.21, 1.14]

class Pulse:
	const TARGET_RADIUS := 13.0
	const CONTACT_TIE := 0.001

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
	var damage := 1
	var returning := false
	var caught := false
	var primary_volley := -1
	var stack_hits: Array[int] = []
	var dead := false
	var burst := false
	var _offset: Vector2
	var _direction: Vector2
	var _hit_mask := 0

	func _init(actor: Fighter, at: Vector2, heading: Vector2, wait := 0.0) -> void:
		caster = actor
		power = actor.power
		family = Powers.family(power)
		_direction = heading
		age = -wait
		origin = at.clamp(Vector2(14, 98), Vector2(1266, 660))
		_offset = origin - actor.center()
		pos = origin
		last = pos
		velocity = heading * SPEEDS[family]
		if family == Family.COMET:
			velocity.y -= 245.0
		if power != 0 and Powers.pattern(power) == Powers.Pattern.HEAVY:
			damage = 2
			radius = 13

	func live() -> bool:
		return not dead and age >= 0 and (family != Family.LAG or burst)

	func advance(dt: float, arena: Arena, actors: Array[Fighter]) -> void:
		age += dt
		if age < 0:
			return
		if age >= DURATION[family]:
			dead = true
			return
		last = pos
		match family:
			Family.SPIN:
				if not returning and (age >= 0.41 or pos.x < 14 or pos.x > 1266 or pos.y < 95 or pos.y > 667):
					returning = true
					_hit_mask = 0
				if returning:
					velocity = pos.direction_to(caster.center()) * 960.0
				pos += velocity * dt
				if returning and pos.distance_to(caster.center()) <= 20:
					caught = caster.hp > 0
					dead = true
			Family.HYPE:
				radius = 14 + 32 * age
				pos += velocity * dt
			Family.COMET:
				if not burst:
					velocity.y += 1170 * dt
					pos += velocity * dt
					burst = age > 0.65 or pos.y >= Arena.FLOOR_Y or pos.x < 10 or pos.x > 1270
					pos = pos.clamp(Vector2(12, 98), Vector2(1268, Arena.FLOOR_Y - 6))
				if burst:
					radius = minf(82, radius + 520 * dt)
			Family.SKIP:
				# The gaps between blinks are safe, unlike a continuous beam.
				pos = origin + _direction * 84 * floorf(age / 0.11)
				last = pos
				radius = 16
			Family.BUZZ:
				if age > 0.15:
					var enemy := nearest(caster, pos, actors)
					if enemy:
						var turn := velocity.angle_to(enemy.center() - pos)
						velocity = velocity.rotated(clampf(turn, -3.8 * dt, 3.8 * dt))
				pos += velocity * dt
			Family.CASH:
				velocity.y += 545 * dt
				pos += velocity * dt
				if pos.x < 14 or pos.x > 1266:
					velocity.x *= -1
					pos.x = clampf(pos.x, 14, 1266)
				if pos.y < 98:
					velocity.y = absf(velocity.y)
				for panel: Arena.Platform in arena.platforms:
					if panel.solid and pos.x >= panel.left() and pos.x <= panel.right():
						if last.y <= panel.last_y - 6 and pos.y >= panel.pos.y - 6:
							pos.y = panel.pos.y - 6
							velocity.y = -maxf(176, absf(velocity.y))
			Family.ORBIT:
				if age <= 0.40:
					pos = caster.center() + _offset + _direction.rotated(age * TAU / 0.40) * 62.0
				else:
					pos += velocity * dt
			Family.LAG:
				if age < dt + 0.0001:
					var foe := nearest(caster, origin, actors)
					var reach := 270.0
					if foe:
						var lead := foe.center() + foe.velocity.limit_length(330) * 0.66
						reach = clampf((lead - origin).dot(_direction), 100, 540)
					zone = (origin + _direction * reach).clamp(Vector2(22, 112), Vector2(1258, 655))
				pos = origin.lerp(zone, minf(age / 0.46, 1.0))
				burst = age >= 0.76
				if burst:
					radius = 71.0
			_:
				pos += velocity * dt
		if family != Family.SPIN and family != Family.ORBIT and family != Family.COMET:
			if pos.x < -80 or pos.x > 1360 or pos.y < 20 or pos.y > 760:
				dead = true

	func contact_order(actors: Array[Fighter]) -> Array[Fighter]:
		if actors.size() < 3:
			return actors
		# A guard consumes even piercing pulses. Order up to two rivals by the
		# near edge along the sweep, or by distance from a stationary burst.
		var order: Array[Fighter] = []
		var axis := last.direction_to(pos)
		var reach := radius + TARGET_RADIUS
		var first := INF
		for body: Fighter in actors:
			if body.side == caster.side or body.hp <= 0:
				continue
			var offset := body.center() - last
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
		if not live() or target.side == caster.side or (_hit_mask & (1 << target.id)):
			return Fighter.Hit.NONE
		if not stack_hits.is_empty() and stack_hits[target.id] >= 2:
			return Fighter.Hit.NONE
		var point := pos
		if last != pos:
			point = Geometry2D.get_closest_point_to_segment(target.center(), last, pos)
		if point.distance_to(target.center()) > radius + TARGET_RADIUS:
			return Fighter.Hit.NONE
		var hit := target.strike(caster.pos.x, power, damage, signf(velocity.x))
		if hit == Fighter.Hit.NONE:
			return hit
		_hit_mask |= 1 << target.id
		if not stack_hits.is_empty() and hit != Fighter.Hit.ABSORB:
			stack_hits[target.id] += 1
		if hit == Fighter.Hit.ABSORB or family in [Family.TEMP, Family.BUZZ, Family.CASH]:
			dead = true
		if hit != Fighter.Hit.ABSORB and power != 0 and Powers.effect(power) == Powers.Effect.HASTE:
			caster.haste = 0.98
		return hit


	static func nearest(actor: Fighter, at: Vector2, actors: Array[Fighter], cone := false) -> Fighter:
		var result: Fighter
		var best := INF
		for other: Fighter in actors:
			if other.side == actor.side or other.hp <= 0:
				continue
			var delta := other.center() - at
			if cone and delta.x * actor.facing < delta.length() * 0.46 and delta.length() > 32:
				continue
			if delta.length_squared() < best:
				best = delta.length_squared()
				result = other
		return result


static func fire(actor: Fighter, actors: Array[Fighter], pulses: Array[Pulse]) -> void:
	var heading := Vector2(actor.facing, 0)
	var enemy := Pulse.nearest(actor, actor.center(), actors, true)
	if enemy and actor.pos.distance_to(enemy.pos) > 6:
		heading = actor.pos.direction_to(enemy.pos)
	var origin := actor.center() + heading * 14
	actor.cooldown = Powers.interval(actor.power)
	actor.volley += 1
	var primary := Pulse.new(actor, origin, heading)
	primary.primary_volley = actor.volley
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
			pulses.append(Pulse.new(actor, actor.center() - heading * 14, -heading))
		Powers.Pattern.STACK:
			# Share a two-hit budget per opponent across all three beats and returns.
			primary.stack_hits = [0, 0, 0, 0]
			for i: int in 2:
				var lane := origin + heading.orthogonal() * (52 if i == 0 else -52)
				lane.y = clampf(lane.y, 98, 660)
				var aim := lane.direction_to(origin + heading * 300)
				var echo := Pulse.new(actor, lane, aim, 0.21 if i == 0 else 0.51)
				echo.stack_hits = primary.stack_hits
				pulses.append(echo)
		Powers.Pattern.PINCER:
			pulses.append(Pulse.new(actor, origin + heading * 310, -heading, 0.16))
