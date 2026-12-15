extends SceneTree

const Arena = preload("res://game/arena.gd")
const Cast = preload("res://game/cast.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")

const STEP := 1.0 / 60


func _initialize() -> void:
	var blink_hits := 0
	for gap: int in range(50, 501, 5):
		if _duel(4, gap).x < Fighter.FULL_HP:
			blink_hits += 1
	var distinct := 0
	var displacements := 0
	var remaining := 1
	for family: int in range(1, 9):
		for range_px: int in range(240, 301, 10):
			remaining = mini(remaining, _duel(32 + family, range_px).x)
		for gap: int in [90, 160, 220, 265, 310, 370, 430, 495]:
			for dodge: int in [-1, 13]:
				if _duel(8 + family, gap, dodge).x != _duel(32 + family, gap, dodge).x:
					distinct += 1
		# Use a direct hit: the second Pincer travels the other way.
		var push := _duel(family, 264)
		var pull := _duel(48 + family, 264)
		if push.y > 0 and pull.y < 0:
			displacements += 1
		else:
			push_error("Family %d push %s / pull %s" % [family, push, pull])
	var traps := 0
	for gap: int in range(10, 251, 20):
		if _duel(8, gap, -1, true).x < Fighter.FULL_HP:
			traps += 1
	print("Skip contacts %d/91; FAN vs STACK different coverage %d/128; push/pull %d/8; retreat zones %d/13" %
		[blink_hits, distinct, displacements, traps])
	if remaining < 0:
		push_error("One stacked volley killed a shielded player")
		quit(1)
	elif blink_hits < 35 or blink_hits > 76 or distinct < 18 or displacements < 8 or traps < 3:
		push_error("No safe blink gaps, redundant patterns, inverted displacement or ineffective lead")
		quit(1)
	else:
		quit()


func _duel(power: int, gap: int, dodge := -1, retreat := false) -> Vector2i:
	var arena := Arena.new(91, 2)
	var lane := 1090 if retreat else 768
	var source := Fighter.new(0, 0, Vector2(lane - gap, Arena.FLOOR_Y), arena)
	source.aim = Vector2.RIGHT
	var target := Fighter.new(1, 1, Vector2(lane, Arena.FLOOR_Y), arena)
	target.shielded = true
	source.power = power
	var pulses: Array[Cast.Pulse] = []
	var seat := Controls.Seat.new()
	if retreat:
		seat.button(Controls.RIGHT, true)
		for frame: int in 6:
			target.advance(STEP, seat, arena)
			seat.pressed = 0
	Cast.fire(source, pulses)
	var before := target.pos.x
	var first_push := 0
	for tick: int in 120:
		arena.advance(STEP)
		seat.button(Controls.DODGE, tick == dodge)
		target.advance(STEP, seat, arena)
		seat.pressed = 0
		if first_push == 0 and not target.shielded:
			first_push = roundi(target.pos.x - before)
		for pulse: Cast.Pulse in pulses:
			if not pulse.dead:
				pulse.advance(STEP, arena)
				pulse.contact(target)
	return Vector2i(int(target.shielded) if target.hp else -1, first_push)
