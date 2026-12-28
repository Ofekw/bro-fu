extends RefCounted

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Eyes = preload("res://game/eyes.gd")
const Fighter = preload("res://game/fighter.gd")
const Foresight = preload("res://game/foresight.gd")
const Habits = preload("res://game/habits.gd")
const Paths = preload("res://game/paths.gd")
const Perks = preload("res://game/perks.gd")
const Rover = preload("res://game/rover.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Sword = preload("res://game/sword.gd")
const DOUBLE_JUMP_RISE := 265.0
# How many steps ahead to look for somewhere to head straight for, furthest first.
const LOOK: Array[int] = [16, 12, 9, 6, 4, 3, 2, 1]
# How far past the middle of a step to steer to push against the wall beside it, which may be set back by half a step.
const PRESSES := 14.0
# How far above our head to look for rock that sticks out over the wall beside us, before we lean on that.
const STICKS_OUT := 48.0
# How long to go without getting any closer before trying something else.
const PATIENCE := 1.2
# And how much longer for every point that it costs to make up for a slip, which is about as long as that takes to climb.
const REGAIN := 1.0 / 200
# From how high up at most to dive at somebody, how far to the side of them, only while they're no faster than this, and once it
# would come down this close to the middle of them.
const DIVE_FROM := 260.0
const DIVE_RANGE := 90.0
const DIVE_PACE := 150.0
const DIVE_ERROR := 12.0
# How long it takes to notice that someone's diving at us.
const NOTICE := 0.2
# How far up to look for loose rock, the odds of noticing it at each decision, and how far short of it to stop.
const LOOK_UP := 340.0
const NOTICE_ROCK := 0.22
const STAND_CLEAR := 72.0
# What to try to stay out of a blast, best first: stand still, run, jump or dash. A side of 1 is away
# from its middle, and up is the way a jump goes.
const ESCAPES: Array[Vector3i] = [
	Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
	Vector3i(1, 0, Controls.JUMP), Vector3i(-1, 0, Controls.JUMP),
	Vector3i(1, 0, Controls.DODGE), Vector3i(-1, 0, Controls.DODGE),
	Vector3i(0, -1, Controls.DODGE), Vector3i(0, 1, Controls.DODGE),
]
const MOVES := Controls.LEFT | Controls.RIGHT | Controls.JUMP | Controls.DODGE | Controls.DROP
# With no way out, how long before looking again.
const STUCK := 0.1
# With a dash that goes any way: how often to dash straight at something worth having at each decision, and how much
# of a dash to count on for that. It beats running if the thing is this far up or down, or with a rival this close to it.
const SNATCH := 0.35
const SNATCH_RANGE := 185.0
const SNATCH_RISE := 40.0
const SNATCH_RACE := 200.0
# How soon before it gets to us to slash at a flying sword, and how often to see one coming.
const BLADE_SOON := 0.11
const SHARP := 0.5
# How far ahead to look before a slash, how much further than it reaches to start one, how close to jab, and how long
# it takes to make up our mind.
const SLASH_LEAD := Sword.LANDS
const SLASH_ROOM := 14.0
const JAB_RANGE := 70.0
const DRAW_TIME := Vector2(0.05, 0.3)
# How far off to throw it, the odds at each decision, the same for somebody who can't send it back, and how well.
const TOSS_NEAR := 110.0
const TOSS_FAR := 460.0
const TOSS_ODDS := 0.03
const TOSS_HELPLESS := 0.12
const TOSS_ERROR := 0.07
# And how much too little or too much they wind it up.
const WIND_ERROR := 0.1
# How much more often with another one in the other hand or if we can fly right after it, and how often to throw one through rock.
const TOSS_FREE := 2.5
const TOSS_BLIND := 0.35
# How far to go for a power-up: this far in any case, and this far with a hand free for it.
const FANCY_NEAR := 110.0
const FANCY_FAR := 520.0
# How long to look around at the start of a round before going for anybody or throwing.
const OPENING := Vector2(0.3, 1.5)
# How often to wait for somebody beside the sword they've lost, and how far from it.
const LURKS := 0.35
const LURK_GAP := 58.0
# Two people with a sword each feel each other out first: from how far off, how far apart they stay, for how long before one
# of them dares to go in, and for how long they keep back after a slash.
const DUEL := 190.0
const DUEL_GAP := Vector2(80, 104)
const PATIENT := Vector2(0.6, 2.0)
const BACK_OFF := Vector2(0.35, 0.8)
# How much sooner to dare it with somebody who has the golden sword.
const HUNT := 0.4
# How often daring means a dash right through them, and how often to dash through a flying sword.
const THROUGH := 0.3
const NIMBLE := 0.25
# How much sooner we have to get to somebody than they can slash again for us to go in, and how far a dash takes us.
const SPENT := 0.12
const DASHES := Fighter.DASH_SPEED * Fighter.DASH_WINDOW
# How far to stay from the walls at the end, while they close in and while they stand still.
const WALLS := 40.0
const STANDING := 24.0
# How close somebody with a sword comes before we run without ours, and how close we'd go for a punch.
const ESCAPE := 130.0
const PUNCHES := 130.0
# Somebody a friend is already busy with looks this much further away.
const TAKEN := 1.7
# Somebody who gets a second chance looks this much further away.
const SPARED := 3.0
# How far ahead to look for a wall while wandering about, and for a rope, which has come closer by the next decision.
const STRIDE := 24.0
const ROPE_STRIDE := 100.0
# How often to dive at somebody underneath, with a sword and without.
const DIVES := 0.5
const DIVES_BARE := 0.8
# How often daring means a jump at their head, how often to try one at any other time, with a sword and without, from how far
# off, and how much room there has to be above us.
const VAULTS := 0.35
const VAULTS_ARMED := 0.06
const VAULTS_BARE := 0.3
const VAULT := Vector2(40, 140)
const HEADROOM := 96.0
# How high the feet have to get to be over the head of somebody on the same ground, with a little to spare, and how fast to come
# down on it. Slower would kill as well, but nobody could see that coming.
const OVERHEAD := 40.0
const STOMPS := 420.0
# How long before we'd land on somebody's head by accident to steer past it, and how far beside them that is.
const SHY := 0.35
const SHY_OF := 36.0
# How long before somebody lands on our head to dash out from under them or to slash up at them, and how far beside us that
# may be.
const DUCK := 0.15
const SLASH_UP := 0.11
const BESIDE := 24.0
# How much closer than this to a sword we needn't get: from there it jumps into our hand.
const NEARLY := 24.0
# After this long without our sword, a punch-up with somebody who has lost theirs too can wait.
const BOUT := 2.5
# Falling faster than this, a gap in the wall goes by too quickly to steer into. A dash gets there from this far off and ends
# this far inside.
const PLUNGE := 260.0
const DASH_IN := 150.0
const INSIDE := 24.0
# How much farther than a blast gets our middle has to be.
const TO_SPARE := 22.0
# How long to punch at the same bit of rock before giving up on it.
const STUBBORN := 4.0
# How far ahead to look for the end of the floor while wandering about, and how many steps down is no harm.
const BRINK: Array[int] = [24, 44, 64]
const KERB := 2

var _rng := RandomNumberGenerator.new()
var _map := 0
var _pilot: Fighter
var _ground: Arena.Ground
var _reaction := 0.0
var _jump_time := 0.0
# The stretch of the way being covered now, and what it takes: a jump, a drop through a thin
# roof, a door, a launch pad, or a hole through the rock.
var _leg := Vector2.INF
var _last_leg := Vector2.INF
# The step in mid-air where the way next turns onto a floor, and which side that's on.
var _mouth := Vector2.INF
var _bend := 0.0
var _leap := false
var _sink := false
var _door := -1
var _pad := -1
var _rock := Vector2.INF
# The launch pad that's throwing us somewhere we want to go.
var _ride := -1
# Whether we're on our way somewhere, the step where we last got closer, how long ago, and how far we've slipped back since.
var _led := false
var _mark := -1
var _stalled := 0.0
var _slipped := 0.0
# Which way to shove our way out if that was too long ago, and for how long.
var _shove := 0.0
var _shove_left := 0.0
# Where to run with the golden sword, and how long before thinking again.
var _haven := Vector2.INF
var _haven_left := 0.0
# How far off a throw goes, in radians, and how much too far, from 0 to 1.
var _askew := 0.0
var _slack := 0.0
# How far away they were a moment ago, on the side of the map it means to throw to.
var _gap := Vector2.ZERO
# Whether to dive at the next good moment.
var _keen := false
# The loose rock we've noticed.
var _wary: Array[Arena.Boulder] = []
# With no way out of a blast: which way we're running, and for how much longer.
var _bolt := 0.0
var _bolt_left := 0.0
var _clock := 0.0
# When to slash whoever has come close, whether we'd see one flying at us, whether whoever we're after has
# lost theirs, and whether we'd wait beside it.
var _draw_on := INF
var _sharp := false
var _lost := false
var _lurks := false
# Takes over while the canyon lies on its back.
var _rover: Rover
# When we dare to go in, whether that's with a dash or a jump at their head, until when we keep back, and whether we'd dash
# through a flying sword.
var _dare_at := INF
var _through := false
var _vaults := false
var _back_until := 0.0
var _nimble := false
# Whose head we're jumping at, and until when. Whose boots are about to land on ours, for how long that's still the same jump,
# and whether we've noticed.
var _vault := -1
var _vault_until := 0.0
var _boots := -1
var _boots_until := 0.0
var _looks := false
# Whether we'd press Throw again if the sword we've thrown misses.
var _deft := false
# When we've looked around for long enough, or less than zero before we've thought about it.
var _opens := -1.0
# How well we fight, and how late we see everyone else.
var _habits: Habits
var _eyes: Eyes
# The swords that hum which we've had a chance to notice, and the ones we have.
var _heard: Array[Perks.Fuse] = []
var _humming: Array[Perks.Fuse] = []
# Whether there's no way on foot to where we're going, and whether that's why we're punching our way to our sword, which was
# here when we began. The bit of rock we're punching at, and since when.
var _cut_off := false
var _digs := false
var _lies_at := Vector2.INF
var _punched := Vector2.INF
var _since := 0.0


func _init(key: int, id: int, skill := Rules.Skill.CRACKED) -> void:
	_rng.seed = key * 1337 + id * 17
	_rng.randf_range(134, 244) # Nobody needs this one any more, but all that follow stay the same.
	_habits = Habits.new(skill, key * 1337 + id * 17)
	if _habits.late > 0:
		_eyes = Eyes.new(_habits.late, _habits.guess)


func reset_intent(map: int) -> void:
	_map = map
	_pilot = null
	_rng.randf_range(1.85, 3.25) # The same goes for this one.
	_reaction = _rng.randf_range(0.06, 0.28)
	_draw_on = INF
	_sharp = false
	_lost = false
	_dare_at = INF
	_vault = -1
	_boots = -1
	_back_until = 0.0
	_nimble = false
	_opens = -1.0
	_bolt_left = 0.0
	_digs = false
	_lies_at = Vector2.INF
	_heard.clear()
	_humming.clear()


func drive(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> void:
	var up := body.hp > 0
	if up and _eyes:
		_eyes.open(game, body)
	if up:
		_habits.watch(dt, game, body)
	_play(dt, game, body, seat)
	if up and _humming and not game.arena.lies and not game.arena.turn:
		_heed(dt, game, body, seat)
	else:
		_bolt_left = 0.0
	if up and _eyes:
		_eyes.close()
	if up and _habits.dives < 1.0 and not game.arena.lies and not game.arena.turn:
		_shies_off(game, body, seat)


# Everything we do, except for staying out of blasts.
func _play(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> void:
	if _map != game.map:
		reset_intent(game.map)
	if game.arena.turn:
		# Everyone's hanging in mid-air.
		seat.release()
		return
	if _pilot != body or _ground != game.arena.ground:
		_pilot = body
		_ground = game.arena.ground
		_ride = -1
		_mark = -1
		_last_leg = Vector2.INF
		_vault = -1
		_jump_time = 0.0
		_leg = Vector2.INF
		_bend = 0.0
		_led = false
		_shove_left = 0.0
		_haven_left = 0.0
	if body.hp <= 0:
		seat.release()
		return
	_reaction -= dt
	_alight(body)
	_jump_time -= dt
	_haven_left -= dt
	_clock += dt
	_watch(dt)
	seat.button(Controls.JUMP, _jump_time > 0)
	seat.button(Controls.DODGE, false)
	seat.bearing = Vector2.ZERO
	seat.button(Controls.DROP, false)
	seat.button(Controls.THROW, false)
	if not game.arena.lies:
		_fences(game, body, seat)
		return
	if not _rover:
		_rover = Rover.new(_rng.randi(), _habits)
	_rover.drive(dt, game, body, seat)


# Go for somebody, wait for the right moment to slash, throw when nothing's in the way, and run for our own sword as soon as it
# has left us.
func _fences(game: Series, body: Fighter, seat: Controls.Seat) -> void:
	var stage := game.arena
	var armed := body.sword.in_hand()
	seat.button(Controls.ATTACK, false)
	seat.button(Controls.THROW, not armed and _habits.calls(game, body))
	if _opens < 0.0:
		_opens = _clock + _rng.randf_range(OPENING.x, OPENING.y) * _habits.opening
	if body.diving or body.daze > 0.0 or body.tow:
		return
	var rival := _victim(game, body)
	if body.drawn > 0.0:
		# It leaves in a moment, so keep pointing to where they'll be.
		if rival:
			var there := _throw_way(stage, body, rival)
			seat.aim = there.normalized().rotated(_askew)
			var far := clampf(body.sword.winds(there.length()) + _slack, 0.0, 1.0)
			seat.button(Controls.THROW, body.wound() < far)
			var how := body.sword.launch_at(there, body.sword.power(far))
			if how:
				seat.aim = body.sword.aim_for(how, far).rotated(_askew)
		return
	# None of this can wait for the next decision.
	if not armed and _deft and Habits.just_missed(game, body):
		_deft = false
		seat.button(Controls.THROW, true)
	var blade := _blade_comes(game, body)
	if blade and _sharp:
		if armed:
			seat.aim = stage.delta(body.center(), blade.pos).normalized()
			seat.button(Controls.ATTACK, not body.sword.hasty())
			_habits.tire()
			return
		_sharp = false
		_jump_time = 0.2
		seat.button(Controls.JUMP, true)
	elif blade and _nimble and body.recharge <= 0.0:
		_nimble = false
		_dash_at(body, seat, -blade.velocity)
		return
	if _ducks(game, body, seat):
		return
	if _vault >= 0 and _comes_down(game, body, seat):
		return
	if rival and _strikes(stage, body, seat, rival):
		return
	if rival and body.slashing():
		_sees_through(stage, body, seat, rival)
		return
	if rival and armed and _keeps_off(game, body, seat, rival):
		return
	if not armed and _slips_in(stage, body, seat):
		return
	if _keen and _overhead(game, body):
		_jump_time = 0.0
		seat.button(Controls.JUMP, false)
		seat.button(Controls.DROP, true)
		return
	if _reaction > 0:
		if _shove_left > 0:
			_barge(body, seat)
		elif _leg.is_finite():
			_hold_course(body, seat)
		return
	_think()
	_sharp = _rng.randf() < SHARP * _habits.sharp and _habits.fresh()
	_nimble = _rng.randf() < NIMBLE * _habits.nimble
	_keen = _rng.randf() < (DIVES if armed else DIVES_BARE) * _habits.dives
	_look_up(stage, body)
	_look_out(game, body)
	var early := _clock < _opens
	if rival:
		seat.aim = stage.delta(body.center(), rival.center()).normalized()
		if armed and not early and _tosses(stage, body, seat, rival):
			return
		if not early and _habits.puzzled <= 0.0 and not body.sword.golden \
				and _rng.randf() < (VAULTS_ARMED if armed else VAULTS_BARE) * _habits.dives and _jumps_at(stage, body, seat, rival):
			return
	var midpoint := stage.width * 0.5
	var clear := (WALLS if game.closing else STANDING) * _habits.wary
	var fleeing := game.edge > 0 and absf(body.pos.x - midpoint) > midpoint - clear - game.edge
	var travel: Vector2
	if fleeing:
		travel = _trek(stage, body, stage.heart, armed)
	elif _habits.puzzled <= 0.0 and Habits.covets(game, body):
		travel = _trek(stage, body, _hilt(stage, game.job.sword), armed)
	elif Habits.revives(game, body):
		var there := game.fallen(body).pos
		if stage.delta(body.pos, there).length() < Habits.THERE:
			_leg = Vector2.INF
			_steer(game, body, seat, Vector2.ZERO, false, false)
			return
		travel = _trek(stage, body, there, armed)
	elif _fancies(game, body):
		travel = _trek(stage, body, game.perks.prize.pos, armed)
	elif _habits.puzzled > 0.0 and not _comes_back(body):
		# Get away from whoever did that until we know where it is, unless we've lost our head too.
		var gap := stage.delta(body.center(), rival.center()) if rival else Vector2.INF
		_ambles(game, body, seat, -signf(gap.x) if gap.length() < DUEL and not _habits.panics() else _stays_up(stage, body, _habits.stroll()))
		return
	elif not armed and not (rival and _comes_back(body)):
		var gap := stage.delta(body.center(), rival.center()) if rival else Vector2.INF
		if rival and _open(body, rival) and rival.daze <= 0.0 and gap.length() < PUNCHES and body.sword.away < BOUT and _sees(stage, body, rival):
			travel = _trek(stage, body, rival.pos)
		else:
			travel = _fetches(stage, body)
			if rival and not _open(body, rival) and gap.length() < ESCAPE:
				# Past them in a dash, or away from them until we can.
				if body.recharge > 0.0 and travel.x * gap.x > 0.0 and not _roped(game, body, -signf(gap.x)):
					travel = Vector2(-signf(gap.x) * 106.0, travel.y)
					_leg = Vector2.INF
					_rock = Vector2.INF
				elif body.recharge <= 0.0 and _rng.randf() < 0.4:
					_dash_at(body, seat, travel)
					return
	elif rival and _habits.spares(rival):
		# Let them get their sword first.
		var gap := stage.delta(body.center(), rival.center())
		_ambles(game, body, seat, -signf(gap.x) if absf(gap.x) < DUEL_GAP.y else _habits.stroll())
		return
	elif rival and _duels(stage, body, rival):
		var gap := stage.delta(body.center(), rival.center())
		var side := signf(gap.x) if gap.x else body.facing
		if _clock < _back_until or body.sword.out > 0.0 or absf(gap.x) < DUEL_GAP.x:
			# With a wall or a rope behind it, it stands its ground.
			var back := -side * STRIDE
			travel = Vector2.ZERO if _roped(game, body, -side) or stage.ground.reach_x(_chest(body), back) != back else Vector2(-side * 106.0, 0)
		elif absf(gap.x) > DUEL_GAP.y:
			travel = Vector2(side * 106.0, 0)
		_steer(game, body, seat, travel, false, false)
		return
	elif body.sword.golden:
		# Every second with it counts, so the best place is far away from everyone.
		travel = _trek(stage, body, _pick_haven(game, body), true)
	elif rival and early and stage.delta(body.center(), rival.center()).length() > DUEL:
		_ambles(game, body, seat, _habits.stroll())
		return
	elif rival:
		var gap := stage.delta(body.center(), rival.center())
		if armed and _open(body, rival) and _lands_at(body, gap.length()) and _rng.randf() < _habits.through and _straight(stage, body, rival.center()):
			_dash_at(body, seat, gap)
			return
		if _through and _dare_at < INF and body.recharge <= 0.0 and absf(gap.x) > 50.0 and absf(gap.x) < 130.0 and absf(gap.y) < 24.0:
			_dare_at = INF
			_dash_at(body, seat, gap)
			return
		if _vaults and _dare_at < INF and _jumps_at(stage, body, seat, rival):
			_dare_at = INF
			return
		travel = _trek(stage, body, _stalks(stage, body, rival), true)
	else:
		_keeps_clear(stage, body, seat, 0.0)
		return
	_steer(game, body, seat, travel, true, fleeing)


# Whether our sword is on its way back, or about to be.
func _comes_back(body: Fighter) -> bool:
	return body.sword.called or body.calling > 0.0


# Whether to run for the prize that's on the map. A power-up that's close is worth it even to somebody who'd lose another for it.
func _fancies(game: Series, body: Fighter) -> bool:
	var prize := game.perks.prize if game.perks else null
	if not prize:
		return false
	var far := game.arena.delta(body.center(), prize.center(body.down)).length()
	return far < FANCY_NEAR or ((prize.world or body.kit.size() < Perks.MOST) and far < FANCY_FAR)


# Wander this way while there's something to wait for, or the other way if that's into a wall or a rope.
func _ambles(game: Series, body: Fighter, seat: Controls.Seat, way: float) -> void:
	if way and (game.arena.ground.reach_x(_chest(body), way * STRIDE) != way * STRIDE or _roped(game, body, way)):
		way = -way
	if _habits.hops(body) and _jump_time < -0.05:
		_jump_time = 0.1
		seat.button(Controls.JUMP, true)
	_steer(game, body, seat, Vector2(way * 106.0, 0), false, false)


# Whether a few steps this way there's a rope, or there's about to be one.
func _roped(game: Series, body: Fighter, way: float) -> bool:
	var half := game.arena.width * 0.5
	return game.arena.paths().shut and (body.pos.x - half) * way > half - game.edge - ROPE_STRIDE


# Which way to wander without walking off the edge: this way, the other way, or not at all.
func _stays_up(stage: Arena, body: Fighter, way: float) -> float:
	if not way or not body.ground:
		return way
	var paths := stage.paths()
	for side: float in [way, -way]:
		if BRINK.all(func(far: int) -> bool: return paths.height[paths.node_at(body.center() + Vector2(side * far, 0))] <= KERB):
			return side
	return 0.0


# On the way down there's no time to think: dash in at the gap in the wall that we have to get through, or right to our sword,
# before we've fallen past it. Returns whether we do.
func _slips_in(stage: Arena, body: Fighter, seat: Controls.Seat) -> bool:
	var pace := body.velocity.y * stage.down
	if pace < PLUNGE or body.ground or body.busy or body.dash > 0.0 or body.recharge > 0.0 or not _habits.brisk or _habits.puzzled > 0.0:
		return false
	var middle := body.center()
	if _led and _bend:
		var side := signf(_bend)
		var gap := stage.delta(middle, _mouth)
		var trip := gap.x + side * INSIDE
		if absf(gap.y) < 40.0 and trip * side > 0.0 and absf(trip) < DASH_IN and body.wall * side >= 0.0 \
				and stage.ground.sweep(middle - Vector2(0, 4 * stage.down), Vector2(trip, 0), Vector2(6, 12)).x > 1:
			_leg = stage.wrap_point(middle + Vector2(trip, 0))
			_dash_at(body, seat, Vector2(side, 0))
			return true
	var sword := body.sword
	if sword.state != Sword.State.STUCK:
		return false
	var off := stage.delta(middle, sword.ends()[0])
	var below := off.y * stage.down
	var spot := _just_short(stage, middle, off)
	if below < -Sword.LEAP or below > 60.0 or absf(off.x) > DASH_IN or body.wall * off.x < 0.0 or not _straight(stage, body, spot):
		return false
	if below < 0 and stage.ground.sweep(middle, stage.delta(middle, spot), Vector2(6, 15)).x <= 1:
		# On the way up our feet don't step over anything.
		return false
	if absf(off.x) - Sword.LEAP < Fighter.SPEED * (below + Sword.LEAP) / pace * 0.7:
		# We'll come past close enough as it is.
		return false
	_leg = stage.wrap_point(middle + off)
	_dash_at(body, seat, off)
	return true


# As far as we have to go to have it jump into our hand.
func _just_short(stage: Arena, middle: Vector2, off: Vector2) -> Vector2:
	return stage.wrap_point(middle + off - off.limit_length(NEARLY))


# Whether it's worth keeping just out of their reach for now. Whoever can't slash back is worth going in for at once, and whoever
# is in the middle of slashing isn't.
func _duels(stage: Arena, body: Fighter, rival: Fighter) -> bool:
	var gap := _on_foot(stage, body.center(), rival.center())
	if _open(body, rival) or gap.length() > DUEL or absf(gap.y) > 48.0 or not _sees(stage, body, rival):
		_dare_at = INF
		return false
	if _clock < _back_until or body.sword.out > 0.0:
		return true
	if _dare_at == INF:
		_dare_at = _clock + _rng.randf_range(PATIENT.x, PATIENT.y) * _habits.patience * (HUNT if rival.sword.golden else 1.0)
		_through = _rng.randf() < THROUGH * _habits.through
		_vaults = not _through and _rng.randf() < VAULTS * _habits.dives
	return _clock < _dare_at or rival.sword.rest > 0.0


# Whoever slashes into nothing has no sword soon, so keep away from them until it goes out, and then go right in. Returns whether we
# keep away.
func _keeps_off(game: Series, body: Fighter, seat: Controls.Seat, rival: Fighter) -> bool:
	var stage := game.arena
	var gap := stage.delta(body.center(), rival.center())
	var far := gap.length()
	if not _habits.keeps_off(rival, far) or not _sees(stage, body, rival):
		if _habits.goes_in:
			_reaction = 0.0
		return false
	if Habits.covets(game, body) or Habits.revives(game, body):
		return false
	var side := signf(gap.x) if gap.x else body.facing
	var stuck := _roped(game, body, -side) or stage.ground.reach_x(_chest(body), -side * STRIDE) != -side * STRIDE
	if body.recharge <= 0.0 and body.dash <= 0.0 and (far < Habits.PRESSED or stuck and far < Habits.CORNERED):
		_leg = Vector2.INF
		_dash_at(body, seat, Vector2(side if stuck else -side, 0))
		return true
	if stuck:
		return false
	_leg = Vector2.INF
	_led = false
	_steer(game, body, seat, Vector2(-side * 106.0, 0), true, false)
	return true


# Whether we can get to them before they can slash back.
func _open(body: Fighter, rival: Fighter) -> bool:
	if rival.daze > 0.0 or not rival.sword.in_hand():
		return true
	var far := body.stage.delta(body.center(), rival.center()).length()
	var reach := body.sword.reach + Fighter.HALF_WIDTH if body.sword.in_hand() else JAB_RANGE
	var takes := Fighter.DASH_WINDOW if _lands_at(body, far) else maxf(0.0, far - reach) / Fighter.SPEED
	return rival.sword.rest > SPENT + takes and takes >= rival.sword.goes_on()


# Whether a dash would take us close enough for a slash to somebody this far away, and running wouldn't be quicker.
func _lands_at(body: Fighter, far: float) -> bool:
	var reach := body.sword.reach + Fighter.HALF_WIDTH
	return body.sword.in_hand() and body.recharge <= 0.0 and absf(far - DASHES) < reach - 8.0 and far > reach + Fighter.SPEED * Fighter.DASH_WINDOW


func _dash_at(body: Fighter, seat: Controls.Seat, way: Vector2) -> void:
	seat.button(Controls.LEFT, way.x < 0)
	seat.button(Controls.RIGHT, way.x > 0)
	_dash_along(body, seat, way)


# Whoever is easiest to get: close, dazed or without a sword, and not already in a fight with somebody else.
func _victim(game: Series, body: Fighter) -> Fighter:
	var best: Fighter
	var least := INF
	for other: Fighter in game.fighters:
		if other.hp <= 0 or other.side == body.side:
			continue
		var far := _on_foot(game.arena, body.center(), other.center()).length()
		if other.daze > 0.0:
			far *= 0.5
		elif not other.sword.in_hand() or other.sword.out > 0.0:
			far *= 0.75
		if _habits.spares(other):
			far *= SPARED
		if other.sword.golden:
			far *= 0.5
		for third: Fighter in game.fighters:
			if third != body and third.hp > 0 and third.side != other.side \
					and game.arena.delta(third.center(), other.center()).length() < PUNCHES:
				far *= TAKEN
		if far < least:
			least = far
			best = other
	return best


# A flying sword that's about to get to us.
func _blade_comes(game: Series, body: Fighter) -> Sword:
	for sword: Sword in game.swords:
		if not sword.hot or game.side_of(sword.by) == body.side:
			continue
		var gap := game.arena.delta(sword.pos, body.center())
		var pace := sword.velocity.length()
		if gap.length() < pace * BLADE_SOON + sword.length and sword.velocity.dot(gap) > 0.92 * pace * gap.length():
			return sword
	return null


# Stay with a slash until the blade has come round: no turning away, no dash, and no running past them either.
func _sees_through(stage: Arena, body: Fighter, seat: Controls.Seat, rival: Fighter) -> void:
	var gap := stage.delta(body.center(), rival.center())
	var side := signf(gap.x) if absf(gap.x) > body.sword.reach * 0.5 else 0.0
	seat.button(Controls.LEFT, side < 0.0)
	seat.button(Controls.RIGHT, side > 0.0)


# Slash or jab at them once they're close enough, though not at once: nobody's that quick.
func _strikes(stage: Arena, body: Fighter, seat: Controls.Seat, rival: Fighter) -> bool:
	var armed := body.sword.in_hand()
	var gap := stage.delta(body.center(), rival.center())
	var soon := _meets(stage, body, rival, gap) if _habits.timing > 0.0 else INF
	gap += rival.estimated_travel(SLASH_LEAD, Fighter.SPEED) - body.estimated_travel(SLASH_LEAD, Fighter.SPEED)
	if _habits.timing > 0.0:
		if not _habits.swings(soon, rival.sword.out > 0.0):
			return false
	else:
		var reach := body.sword.reach + SLASH_ROOM if armed else JAB_RANGE
		if gap.length() > reach or body.windup > 0.0 or (armed and body.sword.rest > 0.0) or not _sees(stage, body, rival):
			_draw_on = INF
			return false
		if _draw_on == INF:
			_draw_on = _clock + _rng.randf_range(DRAW_TIME.x, DRAW_TIME.y)
		if _clock < _draw_on:
			return false
		_draw_on = INF
	_dare_at = INF
	if armed:
		_back_until = _clock + body.sword.takes() + _rng.randf_range(BACK_OFF.x, BACK_OFF.y) * _habits.back_off
	seat.aim = gap.normalized()
	seat.button(Controls.ATTACK, true)
	return true


# How soon they'll be close enough for that, we'll be able to, and it can hurt them. INF if it's too early to say.
func _meets(stage: Arena, body: Fighter, rival: Fighter, gap: Vector2) -> float:
	var armed := body.sword.in_hand()
	if _habits.spares(rival) or body.windup > 0.0 or (armed and body.sword.rest > 0.0):
		return INF
	var reach := body.sword.reach + Fighter.HALF_WIDTH if armed else JAB_RANGE
	var pull := Fighter.GRAVITY * stage.gravity * stage.down * (float(body.ground != null) - float(rival.ground != null or rival.tow != null))
	var soon := Habits.meets(gap, rival.velocity - body.velocity, pull, reach)
	return maxf(soon, rival.protection - Sword.LANDS) if soon < INF and _sees(stage, body, rival) else INF


# Throw it at them if nothing's in the way. Somebody who can't send it back is worth it more often.
func _tosses(stage: Arena, body: Fighter, seat: Controls.Seat, rival: Fighter) -> bool:
	var gap := stage.delta(body.center(), rival.center())
	var far := gap.length()
	if body.sword.state != Sword.State.HAND or far < TOSS_NEAR or far > TOSS_FAR or _habits.spares(rival):
		return false
	if body.sword.golden and not _open(body, rival):
		# They'd only give it away.
		return false
	var odds := TOSS_ODDS if rival.daze <= 0.0 and rival.sword.in_hand() else TOSS_HELPLESS
	if Habits.carefree(body):
		odds *= TOSS_FREE
	if _rng.randf() > odds * _habits.tosses:
		return false
	gap = _throw_way(stage, body, rival)
	if not _throws_clear(stage, body, gap) and not (body.has(Perks.Perk.PIERCE) and _rng.randf() < TOSS_BLIND):
		return false
	_askew = _rng.randf_range(-TOSS_ERROR, TOSS_ERROR) * _habits.wild
	_slack = _rng.randf_range(-WIND_ERROR, WIND_ERROR) * _habits.wild
	seat.aim = gap.normalized().rotated(_askew)
	seat.button(Controls.THROW, true)
	_deft = _rng.randf() < Habits.DEFT * _habits.sharp
	return true


# To where they'll be when it gets there, if they carry on like this.
func _throw_way(stage: Arena, body: Fighter, rival: Fighter) -> Vector2:
	var gap := stage.delta(body.center(), rival.center())
	if body.drawn > 0.0:
		# With its arm back it doesn't change its mind, even if the way over the edge of the map gets shorter.
		gap = _gap + stage.delta(_gap, gap)
	_gap = gap
	var far := body.sword.winds(gap.length())
	var flight := gap.length() / (body.sword.power(far) * cos(Sword.LOFT.y)) + maxf(0.0, Fighter.winds_for(far) - body.drawn * Fighter.WIND_TIME)
	return gap + rival.estimated_travel(flight, Fighter.SPEED)


# Whether nothing is in the way of a throw to the end of this gap.
func _throws_clear(stage: Arena, body: Fighter, gap: Vector2) -> bool:
	var how := body.sword.launch_at(gap, body.sword.power(body.sword.winds(gap.length())))
	return how != Vector2.ZERO and body.sword.clear_to(body.center(), how, gap)


# Where to stand to take it back, by the end that sticks out of the rock. While it's in the air, that's where it's going.
func _hilt(stage: Arena, sword: Sword, end := 0) -> Vector2:
	if sword.state == Sword.State.FLYING:
		return sword.lands()
	return stage.wrap_point(sword.ends()[end] + Vector2(0, Fighter.HALF_HEIGHT * stage.down))


# Head for our own sword. If there's no way to one end of it, try the others, and if there's none at all, punch one.
func _fetches(stage: Arena, body: Fighter) -> Vector2:
	var sword := body.sword
	if _lies_at != sword.pos:
		_lies_at = sword.pos
		_digs = false
	if sword.state == Sword.State.FLYING:
		return _trek(stage, body, _hilt(stage, sword))
	var paths := stage.paths()
	# In a half-dug tunnel there's no telling whether there's another way, so carry on.
	if not _digs or not paths.tough[paths.node_at(body.center())]:
		for end: int in sword.ends().size():
			var travel := _trek(stage, body, _hilt(stage, sword, end))
			if not _cut_off:
				_digs = false
				return travel
		_digs = true
	return _trek(stage, body, _hilt(stage, sword), true)


# Right at them, or to where they have to go: the sword they've lost.
func _stalks(stage: Arena, body: Fighter, rival: Fighter) -> Vector2:
	var lost := rival.sword.state == Sword.State.STUCK
	if lost and not _lost:
		_lurks = _rng.randf() < LURKS * _habits.lurks
	_lost = lost
	if not lost or not _lurks:
		return rival.pos
	var spot := _hilt(stage, rival.sword)
	return stage.wrap_point(spot + Vector2(signf(stage.delta(spot, body.pos).x) * LURK_GAP, 0))


# Start on a new decision.
func _think() -> void:
	_reaction = _rng.randf_range(0.085, 0.19)
	_last_leg = _leg
	_leg = Vector2.INF
	_bend = 0.0
	_rock = Vector2.INF
	_door = -1
	_pad = -1
	_leap = false
	_sink = false
	_led = false
	_rng.randf() # Nobody needs this one any more, but all that follow stay the same.


# Once a flight is over, decide where to go next without waiting.
func _alight(body: Fighter) -> void:
	if _ride >= 0 and not body.thrown:
		_ride = -1
		_reaction = 0.0


# Notice when we've stopped getting anywhere, and break out of it.
func _watch(dt: float) -> void:
	_shove_left -= dt
	if not _led:
		_mark = -1
		_stalled = 0.0
		return
	_stalled += dt
	if _stalled < PATIENCE + _slipped * REGAIN:
		return
	_mark = -1
	_stalled = 0.0
	_shove = 1.0 if _rng.randf() < 0.5 else -1.0
	_shove_left = 0.45


func _barge(body: Fighter, seat: Controls.Seat) -> void:
	seat.button(Controls.LEFT, _shove < 0)
	seat.button(Controls.RIGHT, _shove > 0)
	if _jump_time < -0.05 and (body.ground or body.air_jump and body.velocity.y * body.down > -65):
		_jump_time = 0.34
		seat.button(Controls.JUMP, true)


func _sees(stage: Arena, body: Fighter, rival: Fighter) -> bool:
	return stage.shot_cover(body.center(), stage.delta(body.center(), rival.center())).fraction > 1


# Head for a place to stand by the quickest way, through the rock too if we can dig. Works out what the next stretch takes, and
# returns it.
func _trek(stage: Arena, body: Fighter, feet: Vector2, dig := false) -> Vector2:
	_led = true
	_cut_off = false
	if _ride >= 0:
		var landing := Vector2(stage.landings[_ride].x, stage.landings[_ride].y - Fighter.HALF_HEIGHT)
		var ahead := stage.delta(body.center(), landing)
		if body.velocity.y < 0 or ahead.y > -Fighter.HALF_HEIGHT:
			_mark = -1
			_stalled = 0.0
			_leg = landing
			return ahead
		# Someone's dug out the ground this was heading for.
		_ride = -1
	var paths := stage.paths()
	var goal := paths.inside(feet - Vector2(0, Fighter.HALF_HEIGHT * stage.down))
	var here := paths.node_at(body.center())
	var there := paths.node_at(goal)
	# Someone far away can move a few steps before it changes which way to go.
	var slack := mini(paths.apart(here, there) / 4, 4)
	if paths.tough[here] and not dig and not (_last_leg.is_finite() and _straight(stage, body, _last_leg)):
		# They only just fit in where they are, so no way leads from there. It starts at the nearest open step.
		var out := _open_beside(paths, body, here)
		if out != here:
			paths.ask(out, there, dig, slack)
			_leg = paths.point(out)
			return stage.delta(body.center(), _leg)
	var search := paths.ask(here, there, dig, slack)
	if search and search.goal != there and search.cost[here] >= Paths.NONE:
		# That there's no way to a step beside it says nothing about this one.
		search = paths.ask(here, there, dig)
	if not search and _last_leg.is_finite():
		# Carry on the same way until there's an answer.
		_leg = _last_leg
		return stage.delta(body.center(), _leg)
	if not search or search.cost[here] >= Paths.NONE:
		_cut_off = search != null and not paths.tough[here]
		return _on_foot(stage, body.center(), goal)
	if _mark < 0 or search.cost[here] < 30 or (search.knows(_mark) and search.cost[here] + 12 <= search.cost[_mark]):
		_mark = here
		_stalled = 0.0
		_slipped = 0.0
	elif search.knows(_mark):
		_slipped = maxf(_slipped, search.cost[here] - search.cost[_mark])
	else:
		search.wanted = _mark
	var nodes := PackedInt32Array()
	var node := here
	while node != search.goal and nodes.size() < LOOK[0]:
		var onto := search.way[node]
		if paths.tough[onto]:
			_rock = paths.point(onto)
			break
		if paths.apart(node, onto) > 1:
			_door = paths.doors.get(node, -1)
			_pad = paths.pads.get(node, -1)
			break
		nodes.append(onto)
		node = onto
	_leg = goal
	if nodes.is_empty():
		if _door >= 0 or _pad >= 0:
			_leg = stage.mount(stage.doors[_door] if _door >= 0 else stage.pods[_pad]) - Vector2(0, Fighter.HALF_HEIGHT * stage.down)
		elif _rock.is_finite():
			_leg = _rock
		return stage.delta(body.center(), _leg)
	var chosen := nodes[0]
	for count: int in LOOK:
		if count <= nodes.size() and _straight(stage, body, paths.point(nodes[count - 1])):
			chosen = nodes[count - 1]
			break
	if chosen != search.goal or not _straight(stage, body, goal):
		_leg = paths.point(chosen)
	if paths.rise(here, chosen) > 2:
		# Lean on the wall, to climb it. As long as it hangs over us, though, that would take us in under it.
		var column := chosen % paths.columns
		for i: int in range(nodes.find(chosen), -1, -1):
			var line := nodes[i] - nodes[i] % paths.columns
			if nodes[i] != line + column:
				break
			if paths.holds[nodes[i]] & Paths.WALL:
				var side := 1 if paths.tough[line + posmod(column + 1, paths.columns)] else -1
				var middle := Vector2(_leg.x, body.center().y)
				if _walled(stage, middle, side) and not _overhung(stage, middle, side):
					_leg.x += PRESSES * side
				break
		_catch_hold(paths, body, here)
	_find_mouth(paths, here, nodes)
	_leap = _takes_jump(paths, body, here, nodes)
	if body.ground and body.ground.kind != Arena.Kind.ROCK:
		for i: int in mini(2, nodes.size()):
			_sink = _sink or paths.rise(here, nodes[i]) < 0
	return stage.delta(body.center(), _leg)


# The nearest open step to either side that they can walk to without bumping their head, or this one if there's none.
func _open_beside(paths: Paths, body: Fighter, here: int) -> int:
	var stage := body.stage
	var head := body.center() - Vector2(0, 7 * stage.down)
	for far: int in range(1, 7):
		for side: int in [-1, 1]:
			for up: int in [0, -1, 1]:
				var node := posmod(here / paths.columns + up, paths.rows) * paths.columns + posmod(here % paths.columns + far * side, paths.columns)
				var across := Vector2(stage.delta(body.center(), paths.point(node)).x, 0)
				if not paths.tough[node] and stage.ground.sweep(head, across, Vector2(6, 8)).x > 1:
					return node
	return here


# With no jump left that gets us up there, make for the nearest wall that we can still catch hold of on the way down.
func _catch_hold(paths: Paths, body: Fighter, here: int) -> void:
	var stage := body.stage
	if body.ground or body.air_jump or not stage.rules.climb:
		return
	var speed := minf(0.0, body.velocity.y * body.down)
	if speed * speed > stage.delta(body.center(), _leg).y * body.down * -2.0 * Fighter.GRAVITY * stage.gravity:
		return
	for far: int in 4:
		var row := posmod(here / paths.columns + far * 2 * paths.down, paths.rows) * paths.columns
		for side: int in [-1, 1]:
			var node := row + posmod(here % paths.columns + far * side, paths.columns)
			if paths.holds[node] & Paths.WALL and paths.tough[row + posmod(node + side, paths.columns)] and _straight(stage, body, paths.point(node)):
				_leg = paths.point(node) + Vector2(PRESSES * side, 0)
				return


# The shorter way round the map, or straight across it once there are ropes on the outside.
func _on_foot(stage: Arena, from: Vector2, to: Vector2) -> Vector2:
	var off := stage.delta(from, to)
	if stage.paths().shut:
		off.x = to.x - from.x
	return off


# Whether there's nothing in the way at head height. Feet can step over the rest.
func _straight(stage: Arena, body: Fighter, point: Vector2) -> bool:
	var middle := body.center()
	return stage.ground.sweep(middle - Vector2(0, 7 * stage.down), stage.delta(middle, point), Vector2(6, 8)).x > 1


# Find where the way next comes to a floor from the side, like a tunnel in the wall of a shaft. It may come in a few steps above
# that floor.
func _find_mouth(paths: Paths, here: int, nodes: PackedInt32Array) -> void:
	var from := here
	for node: int in nodes:
		var side := wrapi(node % paths.columns - from % paths.columns, -paths.columns / 2, paths.columns / 2)
		var over := paths.height[node]
		if paths.holds[node] & Paths.FOOT and not paths.holds[from] & Paths.FOOT or side and over < 4 and paths.height[from] > over + 2:
			_mouth = paths.point(from) + Vector2(0, maxi(0, over - 1) * Paths.STEP * paths.down)
			_bend = side
			return
		from = node


# Whether it takes a jump now: up something too tall to step onto, over a gap too wide to run
# off and land across, or a second one because the first is falling short.
func _takes_jump(paths: Paths, body: Fighter, here: int, nodes: PackedInt32Array) -> bool:
	var stage := body.stage
	var level := 0
	var leave := -1
	var peak := -1
	var land := -1
	var top := 0
	for i: int in nodes.size():
		var up := paths.rise(here, nodes[i])
		if paths.holds[nodes[i]] & Paths.FOOT:
			if leave >= 0:
				land = i
				break
			level = up
			continue
		if leave < 0:
			leave = i
		if up - level > top:
			top = up - level
			peak = i
	if not body.ground:
		var speed := body.velocity.y * body.down
		for i: int in nodes.size():
			var gap := stage.delta(body.center(), paths.point(nodes[i]))
			var time := absf(gap.x) / Fighter.SPEED
			var fall := (speed + 0.5 * Fighter.GRAVITY * stage.gravity * time) * time
			if (i == peak or i == land) and fall > gap.y * body.down + 6:
				return true
			if i == land:
				return false
			# Coming down early on the same floor is just as good.
			var up := paths.height[nodes[i]]
			if land > 0 and fall >= gap.y * body.down + up * Paths.STEP and paths.rise(nodes[land], nodes[i]) - up >= -1:
				return false
		return false
	if leave < 0 or leave > 3:
		return false
	if top > 1:
		return true
	var edge := nodes[leave - 1] if leave else here
	if top == 1 and land >= 0:
		# Steps are two cells, but a floor can be a third one down. That's more than a stride.
		var feet := body.pos.y if leave == 0 else _floor(stage, paths.point(edge))
		if (feet - _floor(stage, paths.point(nodes[land]))) * stage.down > Fighter.STEP:
			return true
	var far := nodes[land if land >= 0 else nodes.size() - 1]
	var across := absi(wrapi(far % paths.columns - edge % paths.columns, -paths.columns / 2, paths.columns / 2))
	return across > 1 + 2.5 * sqrt(maxf(0, level - paths.rise(here, far)))


# Where the feet of someone on this step really are. Past its rock, there's a roof to jump onto.
func _floor(stage: Arena, middle: Vector2) -> float:
	var half := Vector2(Fighter.HALF_WIDTH, Fighter.HALF_HEIGHT)
	var drop := stage.ground.reach_y(Rect2(middle - half, half * 2), Paths.STEP * stage.down)
	return middle.y + half.y * stage.down + (drop if absf(drop) < Paths.STEP else 0.0)


# Which way to press to get in at the mouth. It goes by too fast to wait for the next decision.
func _lean(body: Fighter) -> float:
	if not _bend or body.ground:
		return 0.0
	var stage := body.stage
	var gap := stage.delta(_mouth, body.center())
	var below := gap.y * stage.down
	# How far below it we'll be once we've touched the wall and slowed down on it.
	var pace := maxf(0.0, body.velocity.y * stage.down)
	var soon := below + pace * sqrt(maxf(0.0, 8 - Fighter.HALF_WIDTH - gap.x * _bend) / 1825.0)
	if stage.rules.climb:
		soon += pace * pace / (2.0 * Fighter.BRAKE)
	if absf(gap.x) > 12 or below > 48 or soon < -48:
		return 0.0
	var under := Vector2(0, stage.down)
	if below > 16 and not _walled(stage, _mouth + under * below, _bend):
		# Under an overhang, there's nothing to hold on to.
		return 0.0
	# Any earlier, and we'd hang above it. Once we do, it's not worth letting go for a few pixels.
	if body.gripping:
		soon += 12
	return 0.0 if soon < 0 and _walled(stage, _mouth + under * soon, _bend) else _bend


# Whether someone in the middle of a step, at this height, would have rock beside their chest.
func _walled(stage: Arena, middle: Vector2, side: float) -> bool:
	return stage.ground.hits(Rect2(middle + Vector2(8 if side > 0 else -19, -12 if stage.down > 0 else -8), Vector2(11, 20)))


# Whether someone who gets up from the middle of a step would bump their head on the way if they leaned on the rock beside them first.
func _overhung(stage: Arena, middle: Vector2, side: float) -> bool:
	# Feet can step over the rest.
	var box := Rect2(middle - Vector2(Fighter.HALF_WIDTH, 16 if stage.down > 0 else 8), Vector2(Fighter.HALF_WIDTH * 2, 24))
	var up := -STICKS_OUT * stage.down
	var leaning := Rect2(box.position + Vector2(stage.ground.reach_x(box, PRESSES * side), 0), box.size)
	return absf(stage.ground.reach_y(leaning, up)) < absf(stage.ground.reach_y(box, up))


# Between decisions, keep steering for the same spot and ease off in time to stop on it. A step
# has two pixels to spare on either side. Stop further off than that where the way goes down,
# and a heel stays caught on the ledge.
func _hold_course(body: Fighter, seat: Controls.Seat) -> void:
	if _pad >= 0 and _jump_time <= 0 and body.ground and body.dash <= 0 and body.stage.delta(body.stage.pods[_pad], body.pos).length() < 20:
		_ride = _pad
		seat.button(Controls.JUMP, true)
	if _ride >= 0:
		# Steering would cut the flight short.
		seat.button(Controls.LEFT, false)
		seat.button(Controls.RIGHT, false)
		return
	var lean := _lean(body)
	if lean:
		seat.button(Controls.LEFT, lean < 0)
		seat.button(Controls.RIGHT, lean > 0)
		return
	var speed := body.velocity.x
	var away := body.stage.delta(body.center(), _leg).x - speed * absf(speed) / (12600.0 if body.ground else 7300.0)
	seat.button(Controls.LEFT, away < -1.5)
	seat.button(Controls.RIGHT, away > 1.5)


# Whether a dive from here would come down on someone's head.
func _overhead(game: Series, body: Fighter) -> bool:
	if body.ground or body.busy or body.dash > 0:
		return false
	for rival: Fighter in game.fighters:
		if rival.side == body.side or not rival.hp or rival.entry > 0 or rival.protection > 0.3 or rival.dash > 0 \
				or absf(rival.velocity.x) > DIVE_PACE or _habits.spares(rival):
			continue
		var gap := game.arena.delta(body.pos, rival.center())
		var drop := gap.y * body.down
		if drop < 40 or drop > DIVE_FROM or absf(gap.x) > DIVE_RANGE + DIVE_ERROR:
			continue
		if _misses(game.arena, body, rival) < DIVE_ERROR and _sees(game.arena, body, rival):
			return true
	return false


# Jump at somebody's head, if there's room for that and they're about as high as we are. Returns whether we do.
func _jumps_at(stage: Arena, body: Fighter, seat: Controls.Seat, rival: Fighter) -> bool:
	var gap := stage.delta(body.center(), rival.center())
	if not body.ground or absf(gap.x) < VAULT.x or absf(gap.x) > VAULT.y or absf(gap.y) > 40.0 or rival.protection > 0.5 or _habits.spares(rival) \
			or absf(stage.ground.reach_y(body.box(), -HEADROOM * body.down)) < HEADROOM or not _sees(stage, body, rival):
		return false
	_vaults = false
	_vault = rival.id
	_vault_until = _clock + 1.0
	_keen = _rng.randf() < DIVES
	_led = false
	_bend = 0.0
	_pad = -1
	# Only as high as it takes to come down that fast, because that's over soonest.
	var pull := 2.0 * Fighter.GRAVITY
	var rise := OVERHEAD - minf(0.0, gap.y * body.down) + (STOMPS * STOMPS - Fighter.HOP_CUT * Fighter.HOP_CUT) / pull
	_jump_time = (Fighter.JUMP_SPEED - sqrt(maxf(0.0, Fighter.JUMP_SPEED * Fighter.JUMP_SPEED - pull * rise))) / Fighter.GRAVITY
	seat.button(Controls.JUMP, true)
	seat.button(Controls.LEFT, gap.x < 0.0)
	seat.button(Controls.RIGHT, gap.x > 0.0)
	return true


# In the air on our way to somebody's head: stay over it until we come down. Returns whether we still are.
func _comes_down(game: Series, body: Fighter, seat: Controls.Seat) -> bool:
	var stage := game.arena
	for rival: Fighter in game.fighters:
		if rival.id != _vault or rival.hp <= 0 or _clock > _vault_until or body.hang > 0.0 or (body.ground and _clock > _vault_until - 0.9):
			continue
		if _jump_time <= 0.0 and stage.delta(body.center(), rival.center()).y * body.down < Fighter.HALF_HEIGHT:
			# Too late, we're beside them already.
			break
		if _keen and _overhead(game, body):
			_jump_time = 0.0
			seat.button(Controls.JUMP, false)
			seat.button(Controls.DROP, true)
			return true
		_leg = stage.wrap_point(rival.center() + Vector2(rival.velocity.x * 0.12, 0))
		_hold_course(body, seat)
		return true
	_vault = -1
	return false


# About to come down on somebody's head without meaning to: steer past it.
func _shies_off(game: Series, body: Fighter, seat: Controls.Seat) -> void:
	if _vault >= 0 or body.ground or body.busy or body.dash > 0.0:
		return
	var stage := game.arena
	for rival: Fighter in game.fighters:
		if rival.hp <= 0 or rival.side == body.side:
			continue
		var gap := stage.delta(body.pos, rival.center())
		var soon := _drops_to(stage, body, rival, gap.y * body.down - Fighter.HALF_HEIGHT)
		gap.x += (rival.velocity.x - body.velocity.x) * soon
		if soon > SHY or absf(gap.x) > SHY_OF:
			continue
		var side := -signf(gap.x) if absf(gap.x) > 2.0 else body.facing
		if absf(stage.ground.reach_x(body.box(), side * SHY_OF)) < SHY_OF * 0.5:
			side = -side
		seat.button(Controls.LEFT, side < 0.0)
		seat.button(Controls.RIGHT, side > 0.0)
		return


# How long it takes somebody's feet to come down to the head of somebody who's this far below them.
func _drops_to(stage: Arena, above: Fighter, below: Fighter, far: float) -> float:
	if far < -Fighter.SINKS:
		return INF
	far = maxf(0.0, far)
	if above.diving:
		return above.hang + far / Fighter.DIVE_SPEED
	var pace := (above.velocity.y - below.velocity.y) * above.down
	var pull := Fighter.GRAVITY * stage.gravity if below.ground else 0.0
	if pull:
		return (sqrt(pace * pace + 2.0 * pull * far) - pace) / pull
	return far / pace if pace > 0.0 else INF


# Somebody's boots are about to come down on our head: slash up at them, or dash out from under them. Returns whether we do.
func _ducks(game: Series, body: Fighter, seat: Controls.Seat) -> bool:
	if body.slashing() or body.dash > 0.0:
		return false
	var stage := game.arena
	for other: Fighter in game.fighters:
		if other.hp <= 0 or other.side == body.side or other.ground or other.daze > 0.0 or other.dash > 0.0:
			continue
		var gap := stage.delta(body.center(), other.pos)
		var soon := _drops_to(stage, other, body, -gap.y * body.down - Fighter.HALF_HEIGHT)
		if soon > DUCK or absf(gap.x + (other.velocity.x - body.velocity.x) * soon) > BESIDE:
			continue
		var pull := Fighter.GRAVITY * stage.gravity if body.ground else 0.0
		if not other.diving and (other.velocity.y - body.velocity.y) * body.down + pull * soon < Fighter.TREAD:
			# That's too slow to hurt.
			continue
		if _boots != other.id or _clock > _boots_until:
			_boots = other.id
			_looks = _habits.looks()
		_boots_until = _clock + 0.5
		if not _looks:
			continue
		if body.sword.in_hand() and body.sword.rest <= 0.0:
			if soon > SLASH_UP:
				continue
			seat.aim = stage.delta(body.center(), other.center()).normalized()
			seat.button(Controls.ATTACK, true)
			return true
		if body.recharge <= 0.0:
			var side := signf(-gap.x) if gap.x else body.facing
			_dash_at(body, seat, Vector2(-side if _roped(game, body, side) else side, 0))
			return true
	return false


# How far to the side of a rival a dive from here would come down, if they carry on as they are.
func _misses(stage: Arena, body: Fighter, rival: Fighter) -> float:
	var step := 1.0 / 60
	var gap := stage.delta(body.pos, rival.center())
	var deep := gap.y * body.down
	var deepest := deep + rival.room_below(DIVE_FROM)
	var speed := rival.velocity.y * body.down
	var fall := 0.0
	for tick: int in range(1, 36):
		if not rival.ground:
			speed = minf(speed + Fighter.GRAVITY * stage.gravity * step, 900)
			deep = minf(deep + speed * step, deepest)
		if tick * step > Fighter.CURL_TIME:
			fall += Fighter.DIVE_SPEED * step
		if fall >= deep - Fighter.BOOTS.y:
			var ahead := stage.ground.reach_x(rival.box(), rival.velocity.x * tick * step)
			# The curl brakes us to a stop.
			var drift := body.velocity.x * absf(body.velocity.x) / (2 * Fighter.CURL_BRAKE)
			return absf(gap.x + ahead - drift)
	return INF


# Somewhere to run with the golden sword, a long way from everyone who wants it.
func _pick_haven(game: Series, body: Fighter) -> Vector2:
	var stage := game.arena
	if _haven_left > 0 and stage.delta(body.pos, _haven).length() > 60:
		return _haven
	_haven_left = 1.6
	var best := -INF
	for stop: Arena.Platform in stage.circuit:
		var point := stage.mount(stop.pos)
		var trip := stage.delta(body.pos, point)
		if trip.length() < 90:
			continue
		var score := -trip.length() * 0.3
		for rival: Fighter in game.fighters:
			if rival.side == body.side or not rival.hp:
				continue
			var chase := stage.delta(body.pos, rival.pos)
			score += minf(420, stage.delta(point, rival.pos).length()) - maxf(0, trip.normalized().dot(chase.normalized())) * 260
		if score > best:
			best = score
			_haven = point
	return _haven


func _steer(game: Series, body: Fighter, seat: Controls.Seat, travel: Vector2, seeking: bool, fleeing: bool) -> void:
	var stage := game.arena
	var heading := stage.delta(body.center(), _leg).x if _leg.is_finite() else travel.x
	if _keeps_clear(stage, body, seat, heading):
		_leg = Vector2.INF
		_led = false
		_shove_left = 0.0
		return
	if _shove_left > 0:
		_barge(body, seat)
		return
	var door := stage.station_at(body.pos, stage.doors) if body.ground and not body.door_locked else -1
	travel.y *= body.down
	if door >= 0 and door != _door and (_sink or (absf(travel.x) < 55 and travel.y > (60.0 if seeking else DOUBLE_JUMP_RISE / stage.gravity))):
		# Step off the door before dropping, or it'll take us somewhere else.
		travel.x = 58 * body.facing
		_leg = Vector2.INF
	if _leg.is_finite():
		_hold_course(body, seat)
	else:
		seat.button(Controls.LEFT, travel.x < -14)
		seat.button(Controls.RIGHT, travel.x > 14)
	var blocked := body.ground != null and body.rail_normal(stage) * travel.x < 0
	if body.ground and stage.spikes_in <= 0.44:
		for point: Vector2 in stage.spikes:
			var offset := stage.delta(body.pos, stage.mount(point))
			if absf(offset.y) < 12 and absf(offset.x) < 106 and (absf(offset.x) < 42 or travel.x * offset.x > 0):
				_jump_time = 0.34
				seat.button(Controls.JUMP, true)
				return
	if _rock.is_finite() and body.sword.state == Sword.State.HAND and body.sword.rest <= 0:
		var gap := stage.delta(body.center(), _rock)
		if gap.length() < body.sword.reach:
			seat.aim = gap.normalized()
			seat.button(Controls.ATTACK, true)
	elif _rock.is_finite() and not body.sword.in_hand() and _punches_through(stage, body, seat):
		return
	var dodge := _attacked(game, body) and _rng.randf() < 0.42
	# A dash would carry us straight past a launch pad.
	if _ride < 0 and _pad < 0 and absf(travel.x) > (130 if _leg.is_finite() else 285) and (fleeing or _rng.randf() < 0.08):
		dodge = true
	if dodge and body.recharge <= 0:
		seat.button(Controls.DODGE, true)
	elif game.rules.dash_ways and _snatches(game, body, seat):
		return
	elif _ride >= 0:
		return
	elif door >= 0 and door == _door:
		seat.button(Controls.DROP, true)
	elif body.ground and door < 0 and (_sink if _leg.is_finite() else travel.y > 60 and (blocked or absf(travel.x) < 150)):
		seat.button(Controls.DROP, true)
	elif _jump_time < -0.05 and (body.ground or body.hold() != 0 or (body.air_jump and body.velocity.y * body.down > -65)):
		var hop := _leap if _leg.is_finite() else travel.y < -45 or body.hold() != 0 or (not seeking and _rng.randf() < 0.16)
		if blocked or hop:
			_jump_time = 0.34 if _leg.is_finite() or blocked or travel.y < -82 else _rng.randf_range(0.08, 0.28)
			seat.button(Controls.JUMP, true)


# Punch at the nearest bit of the rock that's in our way. Returns whether we do.
func _punches_through(stage: Arena, body: Fighter, seat: Controls.Seat) -> bool:
	var best := Vector2.INF
	for x: int in [-4, 4]:
		for y: int in [-12, -4, 4, 12]:
			var at := stage.wrap_point(_rock + Vector2(x, y))
			var gap := stage.delta(body.center(), at)
			if stage.ground.at(at) and gap.length() < best.length():
				best = gap
	if best.length() > Fighter.FIST_REACH + 8.0:
		return false
	if _punched != _rock:
		_punched = _rock
		_since = _clock
	if _clock - _since > STUBBORN:
		return false
	_stalled = 0.0
	seat.aim = best.normalized()
	seat.button(Controls.ATTACK, body.windup <= 0.0)
	return true


func _dash_along(body: Fighter, seat: Controls.Seat, way: Vector2) -> void:
	seat.bearing = Vector2(way.x, way.y * body.down).normalized()
	seat.button(Controls.DODGE, true)


# Dash straight at something worth having if that's quicker than running there. Returns whether we do.
func _snatches(game: Series, body: Fighter, seat: Controls.Seat) -> bool:
	if body.recharge > 0 or body.busy or _ride >= 0:
		return false
	var way := Vector2.ZERO
	for spot: Vector2 in _wanted(game, body):
		var gap := game.arena.delta(body.center(), spot)
		if gap.length() > SNATCH_RANGE or way and gap.length() > way.length() or not _straight(game.arena, body, spot):
			continue
		var raced := game.fighters.any(func(other: Fighter) -> bool:
			return other.hp > 0 and other.side != body.side and game.arena.delta(other.center(), spot).length() < SNATCH_RACE)
		if raced or absf(gap.y) > SNATCH_RISE:
			way = gap
	if not way or _rng.randf() > SNATCH * _habits.snatch:
		return false
	_dash_along(body, seat, way)
	return true


# Where the things are that we'd like to have right now.
func _wanted(game: Series, body: Fighter) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	if not body.sword.in_hand() and _habits.puzzled <= 0.0:
		var middle := body.center()
		spots.append(_just_short(game.arena, middle, game.arena.delta(middle, body.sword.ends()[0])))
	if game.mode == Series.Mode.PAY and not game.job.carrier:
		spots.append(game.job.cash)
	return spots


# Notice loose rock sooner or later, or at once if it's our own doing.
func _look_up(stage: Arena, body: Fighter) -> void:
	if not stage.boulders:
		_wary.clear()
	for piece: Arena.Boulder in stage.boulders:
		if piece not in _wary and (piece.digger == body.id or _rng.randf() < NOTICE_ROCK):
			_wary.append(piece)


# Hear the swords that hum before they blow up, or not.
func _look_out(game: Series, body: Fighter) -> void:
	if not game.perks:
		return
	if not game.perks.fuses:
		_heard.clear()
	for fuse: Perks.Fuse in game.perks.fuses:
		if fuse in _heard or game.side_of(fuse.sword.by) == body.side:
			continue
		_heard.append(fuse)
		if _habits.hears():
			_humming.append(fuse)


# If what we're about to do would get us caught when a sword blows up, do something else.
func _heed(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> void:
	for fuse: Perks.Fuse in _humming.duplicate():
		if fuse not in game.perks.fuses:
			_humming.erase(fuse)
	var stage := game.arena
	var held := seat.held
	var pressed := seat.pressed
	_bolt_left -= dt
	if _bolt_left > 0:
		_move_on(seat, held, pressed, Vector2(_bolt, 0), 0)
		return
	var from := _caught(stage, body, seat)
	if not from.is_finite():
		return
	_leg = Vector2.INF
	_led = false
	_shove_left = 0.0
	if pressed & Controls.JUMP:
		_jump_time = 0.0
	var off := stage.delta(from, body.center()).x
	var away := signf(off) if off else body.facing
	for escape: Vector3i in ESCAPES:
		if escape.z == Controls.DODGE and (body.recharge > 0 or (escape.y and not game.rules.dash_ways)):
			continue
		_move_on(seat, held, pressed, Vector2(escape.x * away, escape.y), escape.z)
		if not _caught(stage, body, seat).is_finite():
			if escape.z == Controls.JUMP:
				_jump_time = 0.34
			return
	_bolt = away
	_bolt_left = STUCK
	_move_on(seat, held, pressed, Vector2(away, 0), 0)


# Go this way with this button, instead of whichever way we were about to. A jump we're in the middle of goes on.
func _move_on(seat: Controls.Seat, held: int, pressed: int, way: Vector2, button: int) -> void:
	var keys := button | (Controls.RIGHT if way.x > 0 else Controls.LEFT if way.x < 0 else 0)
	seat.held = held & ~MOVES | held & ~pressed & Controls.JUMP | keys
	seat.pressed = pressed & ~MOVES | keys & (~held | button)
	seat.bearing = way if button == Controls.DODGE else Vector2.ZERO


# Where the first humming sword is that catches us if we go on like this, out of those we've noticed, or INF. A dash that's still
# going when it blows up takes all of it.
func _caught(stage: Arena, body: Fighter, seat: Controls.Seat) -> Vector2:
	var near: Array[Perks.Fuse] = []
	var latest := 0.0
	for fuse: Perks.Fuse in _humming:
		var far := stage.delta(fuse.at, body.center()).length()
		# Our own goes quiet once we have it, so that's worth a try if there's time.
		if far < fuse.reach + 160 + 430 * fuse.left and (fuse.sword != body.sword or far > Fighter.SPEED * fuse.left + Sword.LEAP):
			near.append(fuse)
			latest = maxf(latest, fuse.left)
	if not near:
		return Vector2.INF
	var ahead := Foresight.new(body, seat, latest)
	for fuse: Perks.Fuse in near:
		var off := stage.delta(fuse.at, ahead.at(fuse.left))
		if off.length() < fuse.reach + TO_SPARE and fuse.left + 0.03 >= ahead.dashing and stage.shot_cover(fuse.at, off).fraction > 1:
			return fuse.at
	return Vector2.INF


# The piece we've noticed that's going to come down here, or null. Anything in between is shelter.
func _coming_down(stage: Arena, point: Vector2) -> Arena.Boulder:
	if not _wary:
		return null
	var up := Vector2(0, -LOOK_UP * stage.down)
	var cover := stage.shot_cover(point, up, 4)
	if cover.fraction > 1:
		return null
	var there := Rect2(point + up * cover.fraction, Vector2.ZERO).grow(8)
	for piece: Arena.Boulder in _wary:
		if piece in stage.boulders and piece.rock.hits(there):
			return piece
	return null


# Get away from what's about to come down here, or don't walk under it. Returns whether there's anything.
func _keeps_clear(stage: Arena, body: Fighter, seat: Controls.Seat, travel: float) -> bool:
	return _ride < 0 and _wary and _steps_aside(stage, body, seat, travel)


# Their body from the waist up. Whatever is lower than that can be walked over.
func _chest(body: Fighter) -> Rect2:
	var corner := body.center() - Vector2(Fighter.HALF_WIDTH, Fighter.HALF_HEIGHT if body.down > 0 else 0.0)
	return Rect2(corner, Vector2(Fighter.HALF_WIDTH * 2, Fighter.HALF_HEIGHT))


# Get out from under falling rock by the shortest way that's open, or stop short of it. Returns
# whether there is any.
func _steps_aside(stage: Arena, body: Fighter, seat: Controls.Seat, travel: float) -> bool:
	var here := body.center()
	var piece := _coming_down(stage, here)
	if not piece:
		var ahead := Vector2(signf(travel) * STAND_CLEAR, 0)
		if absf(travel) < 14 or not (_coming_down(stage, here + ahead) or _coming_down(stage, here + ahead * 0.5)):
			return false
		seat.button(Controls.LEFT, false)
		seat.button(Controls.RIGHT, false)
		return true
	var off := stage.delta(piece.box().get_center(), here).x
	_clears_out(stage, body, seat, off, piece.box().size.x * 0.5 + Fighter.HALF_WIDTH + 4, piece.wait + 0.2, piece.falling)
	return true


# Get away to one side of something, the nearer one if both are open. It reaches this far either way and we're this far
# off its middle. There's this much time left, and once it's there it can't hurt us during a dash.
func _clears_out(stage: Arena, body: Fighter, seat: Controls.Seat, off: float, reach: float, left: float, there: bool) -> void:
	var near := signf(off) if off else body.facing
	var chest := _chest(body)
	var way := 0.0
	for side: float in [near, -near]:
		var trip := side * reach - off
		if not way and stage.ground.reach_x(chest, trip) == trip:
			way = side
	var shut_in := not way
	if shut_in:
		way = near
	seat.button(Controls.LEFT, way < 0)
	seat.button(Controls.RIGHT, way > 0)
	# A dash goes further, too.
	if body.recharge <= 0 and (there if shut_in else reach - off * way > Fighter.SPEED * left):
		seat.button(Controls.DODGE, true)
	elif _jump_time < -0.05 and (body.ground or body.air_jump) and body.rail_normal(stage) * way < 0:
		_jump_time = 0.34
		seat.button(Controls.JUMP, true)


# Whether a rival's fist or boots are about to land on us.
func _attacked(game: Series, body: Fighter) -> bool:
	for rival: Fighter in game.fighters:
		if rival.side == body.side or not rival.hp:
			continue
		var gap := game.arena.delta(rival.center(), body.center())
		if (rival.lunge > 0 or rival.windup >= 1) and gap.length() < 110:
			return true
		var drop := gap.y * body.down
		if rival.diving and rival.hang <= Fighter.CURL_TIME - NOTICE and absf(gap.x) < 24 and drop > 0 and drop < DIVE_FROM:
			return true
	return false
