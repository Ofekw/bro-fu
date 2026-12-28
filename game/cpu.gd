extends RefCounted

const Arena = preload("res://game/arena.gd")
const Blast = preload("res://game/blast.gd")
const Cast = preload("res://game/cast.gd")
const Controls = preload("res://game/controls.gd")
const Eyes = preload("res://game/eyes.gd")
const Fighter = preload("res://game/fighter.gd")
const Foresight = preload("res://game/foresight.gd")
const Grave = preload("res://game/grave.gd")
const Habits = preload("res://game/habits.gd")
const Head = preload("res://game/head.gd")
const Paths = preload("res://game/paths.gd")
const Perks = preload("res://game/perks.gd")
const Rally = preload("res://game/rally.gd")
const Rover = preload("res://game/rover.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Sword = preload("res://game/sword.gd")
const REPLY_TIME := 0.22
const CLOSE_RANGE := 120.0
const FOLLOW_UP_RANGE := 200.0
const SIGHT_TIME := 0.16
const DOUBLE_JUMP_RISE := 265.0
# How many steps ahead to look for somewhere to head straight for, furthest first.
const LOOK: Array[int] = [16, 12, 9, 6, 4, 3, 2, 1]
# Shots kept back for the fight when there's rock to clear.
const RESERVE := 2
# How long to go without getting any closer before trying something else.
const PATIENCE := 1.2
# With an empty gun: go for a punch inside this range, or throw the gun inside the next.
const PUNCH_RANGE := 150.0
# A punch keeps its direction for this long before it comes, so whoever it's meant for can step out of its way.
const PUNCH_KEEP := 0.2
const THROW_RANGE := 230.0
const BRAWL_RANGE := 260.0
# With the gold in our arms: keep it for at least this long, then throw it at a rival inside this range. Closer than the
# next, they're about to get us, so throw it at them or over to a teammate. The odds are for each decision, with nobody
# that close and with somebody. Rivals who haven't been back for as long as the last one have nothing to fear yet.
const GOLD_KEEP := 0.35
const GOLD_RANGE := 270.0
const GOLD_CLOSE := 160.0
const GOLD_PASS := 320.0
const GOLD_ODDS := 0.05
const GOLD_PRESSED := 0.5
const GOLD_NEW := 2.0
# How close thrown gold gets before anyone dashes to catch it, how far back it has to be for that while a rival is still
# about to throw it, how well it has to be aimed at us (1 is dead on), and the odds of a dash at each decision.
const GOLD_ALERT := 170.0
const GOLD_SOON := 0.55
const GOLD_TRUE := 0.85
const GOLD_CATCH := 0.35
# Dive at nobody faster than this, once it would come down this close to the middle of them. To get there, steer over
# anyone below who's this far to the side.
const DIVE_PACE := 150.0
const DIVE_ERROR := 12.0
const DIVE_RANGE := 90.0
# How long it takes to notice that someone's diving at us.
const NOTICE := 0.2
# Go for the hanging piñata in passing inside this range, or take a shot at it inside the next.
const SWAT_RANGE := 140.0
const PLINK_RANGE := 300.0
# How far to go after one that has burst.
const STEAL_RANGE := 330.0
# How far up to look for loose rock, the odds of noticing it at each decision, and how far short of it to stop.
const LOOK_UP := 340.0
const NOTICE_ROCK := 0.22
const STAND_CLEAR := 72.0
# How far off rock over a rival's head can be to shoot at it, how long it takes to come down on them, and how
# far it has to reach on either side of there, so they can't just step out from under it.
const QUARRY_RANGE := 440.0
const DROP_TIME := 0.8
const LID := 56.0
# How long they have to stay under it before it's worth two shots.
const SETTLED := 0.4
# The odds of noticing at each decision that a rival or our own side has lit a charge, and how far from its middle to
# stay.
const NOTICE_FUSE := 0.15
const NOTICE_OURS := 0.6
# The same for a round stone that comes rolling, from how far off we look out for it, and how close to us it can come.
const NOTICE_STONE := 0.07
const SEE_STONE := 340.0
const BERTH := Arena.Roller.RADIUS + 6
# How far from us a round stone can be to send it at a rival, and how soon it has to get to them.
const BOWL_RANGE := 380.0
const BOWL_TIME := 1.1
const RING := Blast.REACH + Cast.Pulse.TARGET_RADIUS + 8
# What to try to stay out of a blast or a stone's way, best first: stand still, run, jump or dash. A side of 1 is away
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
# How far from a charge our own side has to be, and stay, to light it. That can come this long before the first shot at
# anyone: the fuse is all the warning they need.
const CLEAR := Blast.REACH * 1.5
const EARLY := 0.9
# How often to put an arm up when a teammate asks for The Bro-Fu, and how long to keep a person waiting for a rival to
# get between us before doing it anyway.
const LOYAL := 0.95
const BRO_WAIT := 0.75
# Count a rival as between us this far from the line. Closer together than this, there's no room for one.
const BRO_ERROR := 16.0
const BRO_ROOM := 120.0
# How many dash through one that's coming for them. More of them jump or run, and the rest see it too late.
const BRO_BRAVE := 0.3
const BRO_ALERT := 0.5
# With Return to Sender on: how often to dash straight at a shot instead of away from it, how often to go for one
# that has been sent back at each decision, and how much of the reach a dash has for that to count on.
const BOLD_CATCH := 0.6
const RALLY_CATCH := 0.9
const RALLY_REACH := 0.8
# With a dash that goes any way: how often to dash straight at something worth having at each decision, and how much
# of a dash to count on for that. It beats running if the thing is this far up or down, or with a rival this close to it.
const SNATCH := 0.35
const SNATCH_RANGE := 185.0
const SNATCH_RISE := 40.0
const SNATCH_RACE := 200.0
# How often to dodge a shot by going up or down instead of through it.
const SIDESTEP := 0.35
# How close a zombie gets before it pounces, and how far off it can be, in radians.
const POUNCE_RANGE := 150.0
const POUNCE_ERROR := 0.1
# Come up from under the ground early for someone this close.
const LEAP_RANGE := 300.0
# In a sword fight: how soon before it gets to us to slash at a flying sword, and how often to see one coming.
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
# In an arc also how much too little or too much they wind it up.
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
# How high the feet have to get to be over the head of somebody on the same ground, with a little to spare.
const OVERHEAD := 40.0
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
var _line_up := 0.0
var _countering := false
var _backstep := 0.0
var _reach := 0.0
var _loaded := true
var _spotted := Vector2.ZERO
var _refill_for: Arena.Platform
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
# Whether we're on our way somewhere, the step where we last got closer, and how long ago.
var _led := false
var _mark := -1
var _stalled := 0.0
# Which way to shove our way out if that was too long ago, and for how long.
var _shove := 0.0
var _shove_left := 0.0
# Where to run with the gold, and how long before thinking again.
var _haven := Vector2.INF
var _haven_left := 0.0
# Whoever the gold in our arms is about to be thrown at, and how far off we'll be, in radians.
var _meant_for: Fighter
var _askew := 0.0
var _slack := 0.0
# In an arc: how far away they were a moment ago, on the side of the map it means to throw to.
var _gap := Vector2.ZERO
# Whether an arm is back for a punch, how long since it went back or came forward, and how close to get first.
var _fist := false
var _fist_age := 1.0
var _swing_at := 0.0
# When it lets go of the punch, once it has made up its mind.
var _swing_on := INF
# Whether to jump up and dash through the piñata as soon as it's in reach.
var _smash := false
# Whether to dive at the next good moment.
var _keen := false
# The loose rock and the burning charges we've noticed.
var _wary: Array[Arena.Boulder] = []
var _fuses: Array[Blast] = []
var _rolling: Array[Arena.Roller] = []
# With no way out of a blast: which way we're running, and for how much longer.
var _bolt := 0.0
var _bolt_left := 0.0
# Floating rock that rivals are under, and since when.
var _lids: Dictionary[Arena.Ground.Island, float] = {}
var _clock := 0.0
# How much longer to hold an arm up for The Bro-Fu, and how long before asking for it again.
var _arm_left := 0.0
var _ask_in := INF
# How long a teammate has been asking, and how long to take before answering.
var _asked := 0.0
var _answer_at := 0.0
# Whether we've seen two rivals about to fire theirs, and how we take it: 0 is brave, 1 is lost.
var _spooked := false
var _nerve := 0.0
# How far off this leap or pounce goes.
var _miss := 0.0
# How far beside someone they want to come up out of the ground.
var _beside := 0.0
# Whether we're the one choosing the next gun, and how long before we take the other one.
var _zapper := false
var _zap_in := INF
# With a sword: when to slash whoever has come close, whether we'd see one flying at us, whether whoever we're after has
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
	_reach = _rng.randf_range(134, 244)
	_habits = Habits.new(skill, key * 1337 + id * 17)
	if _habits.late > 0:
		_eyes = Eyes.new(_habits.late, _habits.guess)


func reset_intent(map: int) -> void:
	_map = map
	_pilot = null
	_loaded = true
	_spotted = Vector2.ZERO
	_line_up = _rng.randf_range(1.85, 3.25)
	_reaction = _rng.randf_range(0.06, 0.28)
	_arm_left = 0.0
	_ask_in = INF
	_asked = 0.0
	_zapper = false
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
	var fences := game.rules.swords and body.hp > 0
	if fences and _eyes:
		_eyes.open(game, body)
	if fences:
		_habits.watch(dt, game, body)
	_play(dt, game, body, seat)
	if (_fuses or _rolling or (_humming and not game.arena.lies)) and body.hp > 0 and not game.arena.turn:
		_heed(dt, game, body, seat)
	else:
		_bolt_left = 0.0
	if fences and _eyes:
		_eyes.close()
	if fences and _habits.dives < 1.0 and not game.arena.lies and not game.arena.turn:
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
		_countering = false
		_backstep = 0.0
		_refill_for = null
		_leg = Vector2.INF
		_bend = 0.0
		_led = false
		_shove_left = 0.0
		_haven_left = 0.0
		_fist = false
	if body.hp <= 0:
		if body.grave:
			_climbs_out(dt, game, body, seat)
		else:
			_hop_home(dt, game, body, seat)
		seat.button(Controls.BRO, _reaches_up(dt, game, body))
		flick(dt, game, body, seat)
		return
	if body.ammo and not _loaded:
		_line_up = _rng.randf_range(0.2, 0.48)
	_loaded = body.ammo > 0
	_reaction -= dt
	_alight(body)
	_jump_time -= dt
	_line_up -= dt
	_haven_left -= dt
	_fist_age += dt
	_clock += dt
	_watch(dt)
	seat.button(Controls.JUMP, _jump_time > 0)
	seat.button(Controls.DODGE, false)
	seat.bearing = Vector2.ZERO
	seat.button(Controls.DROP, false)
	seat.button(Controls.BRO, _reaches_up(dt, game, body))
	if game.arena.lies and game.rules.swords:
		if not _rover:
			_rover = Rover.new(_rng.randi(), _habits)
		_rover.drive(dt, game, body, seat)
		return
	if game.rules.swords:
		_fences(game, body, seat)
		return
	if body.undead:
		_prowls(game, body, seat)
		return
	if body.diving:
		# A jump or a dash would call it off.
		_fist = false
		seat.button(Controls.ATTACK, false)
		return
	# A committed shot has its own beat, independent of the next decision.
	var release := _backstep != 0.0 and _line_up <= 0.0
	if _fist:
		_fist = _holds_fist(game, body, seat)
		_fist_age = _fist_age if _fist else 0.0
		seat.button(Controls.ATTACK, _fist)
	else:
		seat.button(Controls.ATTACK, release and _clear_shot(body, seat, game.nearest_rival(body)))
	if body.heave > 0.0 and _meant_for and _meant_for.hp > 0:
		_leads(body, seat)
	if release:
		_backstep = 0.0
	if _smash:
		_swat(game, body, seat)
	if _clears_line(game, body, seat):
		return
	# A good moment for a dive is gone before the next decision.
	if _keen and not _backstep and game.rules.boots and _overhead(game, body):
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
	_look_up(game.arena, body)
	_look_out(game, body)
	var rival := game.nearest_rival(body)
	if rival and not game.carrying(body) and not _backstep and not release and not body.arm and not _fist and not body.windup:
		_aim_at(game, body, seat, rival)
		if game.rules.fists:
			_square_up(game, body, seat, rival)
	if game.pinata and game.pinata.hanging() and not game.carrying(body) and not _backstep and not _countering:
		_eye_up(game, body, seat, rival)
	if (game.arena.ground.islands or game.arena.charges or game.arena.stones or game.arena.rollers) and not game.carrying(body) and not _backstep and not _countering:
		_undermine(game, body, seat, rival)
	if game.mode == Series.Mode.PAY:
		_chase_pay(game, body, seat, rival)
		return
	if game.job:
		_run_job(game, body, seat)
		return
	if not rival:
		_keeps_clear(game.arena, body, seat, 0.0)
		return
	var stage := game.arena
	var delta := stage.delta(body.pos, rival.pos)
	var pad := stage.special()
	var prize := pad != null and _seek_prize(game, body, pad)
	var dry := not body.ammo
	var bold := _brawls(game, body, rival)
	var detour := not bold and (dry or (body.ammo == 1 and body.capacity >= 4 and not prize))
	var crate := _supply(game, body) if detour else null
	if crate and prize:
		if _length(stage, body, stage.face(pad.pos)) <= _length(stage, body, stage.face(crate.pos)) + 120:
			crate = null
	var stray := _stray(game, body, rival) if game.rules.hop_home or game.rules.zombies else Vector2.INF
	var seeking := prize or crate != null or stray.is_finite()
	var midpoint := stage.width * 0.5
	var fleeing := game.edge > 0 and absf(body.pos.x - midpoint) > midpoint - 85 - game.edge
	var travel := delta
	if fleeing:
		travel = _trek(stage, body, stage.heart, true)
	elif body.arm > 0 or _asked > 0:
		travel = _lines_up(game, body)
		_leg = stage.wrap_point(body.center() + travel)
		seeking = true
	elif _backstep:
		travel = Vector2(_backstep, 0)
		# Suppress incidental hops too: a launch would carry us off the shown line.
		seeking = seeking or _on_pad(body, seat)
	elif _countering:
		travel = Vector2(0, -90 * body.down)
	elif stray.is_finite():
		travel = _trek(stage, body, stray)
	elif crate:
		travel = _trek(stage, body, stage.face(crate.pos))
	elif prize:
		travel = _go_for(game, body, pad)
	elif bold:
		travel = _trek(stage, body, rival.pos)
	elif absf(delta.x) < _reach and _sees(stage, body, rival):
		travel.x = -signf(delta.x) * 106 if absf(delta.x) < 88 or body.ammo == 0 else 0.0
	else:
		travel = _trek(stage, body, rival.pos, body.ammo > RESERVE)
	var idle := not (_backstep or _countering or seeking or fleeing or _shove_left > 0)
	if game.rules.boots and idle and not body.ground and not _danger(game, body) and not _coming_down(stage, body.center()):
		var side := _prey(game, body)
		if side:
			_leg = Vector2.INF
			seat.button(Controls.LEFT, side < -4)
			seat.button(Controls.RIGHT, side > 4)
			return
	_steer(game, body, seat, travel, seeking, fleeing)


# Knocked out, but our head's still in play: hop it home to a teammate or, once nobody can bring it home, after a rival.
func _hop_home(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> void:
	var head := body.head
	var other := game.heads_for(body) if head else null
	if not other:
		seat.release()
		return
	_reaction -= dt
	if _reaction > 0:
		return
	_reaction = _rng.randf_range(0.085, 0.19)
	var stage := game.arena
	var gap := stage.delta(head.pos, other.center())
	# Go the way a body would from here, looking a few steps ahead.
	var paths := stage.paths()
	var here := paths.node_at(head.pos - Vector2(0, (Fighter.HALF_HEIGHT - Head.HALF.y) * stage.down))
	var there := paths.node_at(other.center())
	var search := paths.ask(here, there, false, mini(paths.apart(here, there) / 4, 4))
	var goal := gap
	var gulf := 0
	if search and search.cost[here] < Paths.NONE:
		var node := here
		for i: int in 8:
			var onto := search.way[node]
			if node == search.goal or paths.tough[onto] or paths.apart(node, onto) > 1:
				break
			node = onto
			goal = stage.delta(head.pos, paths.point(node))
			gulf += int(not paths.holds[node] & Paths.FOOT and paths.rise(here, node) >= 0)
	# A leap steers itself to them within reach. Otherwise it's for what a hop can't get up or over. Close up, a teammate
	# only has to be touched, but a rival has to be hit.
	var reach := absf(gap.x) < 340 and -gap.y * stage.down < 220 and stage.shot_cover(head.pos, gap).fraction > 1
	var wind := (head.lost or gap.length() > 70) and (reach or gulf > 3 or -goal.y * stage.down > 32)
	seat.button(Controls.JUMP, head.windup < 1.0 and (wind or head.windup > 0.0))
	var way := 0.0 if reach and (wind or head.leaping) else goal.x
	seat.button(Controls.LEFT, way < -6)
	seat.button(Controls.RIGHT, way > 6)


# Out first, so we choose the next gun, during the break too. Half the time it's the one that isn't lit. The dice are
# its own, so that nothing else we do depends on it.
func flick(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> void:
	var ours := game.picks(body.id)
	if ours and not _zapper:
		var dice := RandomNumberGenerator.new()
		dice.seed = game.arena.map_seed * 31 + body.id
		_zap_in = dice.randf_range(0.5, 1.2) if dice.randf() < 0.5 else INF
	_zapper = ours
	_zap_in -= dt
	seat.button(Controls.DODGE, ours and _zap_in <= 0.0 and _zap_in > -dt)


# Knocked out on a night map: crawl along under the ground until someone is near, and away from walls that close in. Then
# come up and leap at them.
func _climbs_out(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> void:
	var grave := body.grave
	var stage := game.arena
	var rival := game.nearest_rival(body)
	var travel := 0.0
	var ready := grave.out > 0.0
	if not grave.seen():
		_reaction = _rng.randf_range(0.25, 0.7)
		_miss = _rng.randf_range(-POUNCE_ERROR, POUNCE_ERROR)
		_beside = _rng.randf_range(-90, 90)
	else:
		_reaction -= dt
		if rival:
			var gap := stage.delta(grave.pos, rival.center())
			seat.aim = _arc(stage, grave.pos, rival, Grave.LEAP_SPEED)
			travel = gap.x + _beside
			ready = ready or gap.length() < LEAP_RANGE and stage.shot_cover(grave.pos, gap).fraction > 1
	var off := grave.pos.x - stage.width * 0.5
	if game.edge > 0 and absf(off) > stage.width * 0.5 - 85 - game.edge:
		travel = -off
	seat.button(Controls.LEFT, travel < -12)
	seat.button(Controls.RIGHT, travel > 12)
	seat.button(Controls.JUMP, ready and _reaction <= 0.0)


# A zombie goes for whoever's nearest, and pounces once they're close enough.
func _prowls(game: Series, body: Fighter, seat: Controls.Seat) -> void:
	var stage := game.arena
	var rival := game.nearest_rival(body)
	seat.button(Controls.ATTACK, false)
	if rival and body.windup > 0:
		seat.aim = _arc(stage, body.center(), rival, Fighter.POUNCE_SPEED)
		return
	if _reaction > 0:
		if _shove_left > 0:
			_barge(body, seat)
		elif _leg.is_finite():
			_hold_course(body, seat)
		return
	_think()
	_look_up(stage, body)
	_look_out(game, body)
	if not rival:
		_keeps_clear(stage, body, seat, 0.0)
		return
	if stage.delta(body.center(), rival.center()).length() < POUNCE_RANGE and _sees(stage, body, rival):
		_miss = _rng.randf_range(-POUNCE_ERROR, POUNCE_ERROR)
		seat.aim = _arc(stage, body.center(), rival, Fighter.POUNCE_SPEED)
		seat.button(Controls.ATTACK, true)
		return
	_steer(game, body, seat, _trek(stage, body, rival.pos), true, false)


# Which way to leap from here to come down on someone, by the flatter of the two ways there are. It's the same in any
# gravity.
func _arc(stage: Arena, from: Vector2, rival: Fighter, speed: float) -> Vector2:
	var gap := stage.delta(from, rival.center())
	gap += rival.estimated_travel(minf(gap.length() / speed, 0.3), Fighter.SPEED)
	var far := maxf(absf(gap.x), 1.0)
	var square := speed * speed
	var root := square * square - Fighter.GRAVITY * (Fighter.GRAVITY * far * far - 2.0 * gap.y * stage.down * square)
	var slope := (square - sqrt(maxf(0.0, root))) / (Fighter.GRAVITY * far)
	return Vector2(1.0 if gap.x >= 0 else -1.0, -slope * stage.down).normalized().rotated(_miss)


# In a sword fight: go for somebody, wait for the right moment to slash, throw when nothing's in the way, and run for our own
# sword as soon as it has left us.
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
			if game.rules.arc:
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
			seat.button(Controls.ATTACK, true)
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
	var pad := stage.special()
	var travel: Vector2
	if fleeing:
		travel = _trek(stage, body, stage.heart, armed)
	elif _habits.puzzled <= 0.0 and Habits.covets(game, body):
		travel = _trek(stage, body, _hilt(stage, game.job.sword), armed)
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
	elif pad and _seek_prize(game, body, pad):
		travel = _go_for(game, body, pad)
	elif rival and _habits.spares(rival):
		# Let them get their sword first.
		var gap := stage.delta(body.center(), rival.center())
		_ambles(game, body, seat, -signf(gap.x) if absf(gap.x) < DUEL_GAP.y else _habits.stroll())
		return
	elif rival and _duels(stage, body, rival):
		var gap := stage.delta(body.center(), rival.center())
		var side := signf(gap.x) if gap.x else body.facing
		if _clock < _back_until or body.sword.out > 0.0 or absf(gap.x) < DUEL_GAP.x:
			travel = Vector2.ZERO if _roped(game, body, -side) else Vector2(-side * 106.0, 0)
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
	if below < -Sword.LEAP or below > 60.0 or absf(off.x) > DASH_IN or body.wall * off.x < 0.0 or not _straight(stage, body, _just_short(stage, middle, off)):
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
		_back_until = _clock + Sword.SLASH_TIME / body.sword.pace + _rng.randf_range(BACK_OFF.x, BACK_OFF.y) * _habits.back_off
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
	if stage.rules.arc:
		_slack = _rng.randf_range(-WIND_ERROR, WIND_ERROR) * _habits.wild
	seat.aim = gap.normalized().rotated(_askew)
	seat.button(Controls.THROW, true)
	_deft = _rng.randf() < Habits.DEFT * _habits.sharp
	return true


# To where they'll be when it gets there, if they carry on like this.
func _throw_way(stage: Arena, body: Fighter, rival: Fighter) -> Vector2:
	var gap := stage.delta(body.center(), rival.center())
	var flight := gap.length() / body.sword.speed + (1.0 - body.drawn) * Fighter.DRAW_TIME
	if stage.rules.arc:
		if body.drawn > 0.0:
			# With its arm back it doesn't change its mind, even if the way over the edge of the map gets shorter.
			gap = _gap + stage.delta(_gap, gap)
		_gap = gap
		var far := body.sword.winds(gap.length())
		flight = gap.length() / (body.sword.power(far) * cos(Sword.LOFT.y)) + maxf(0.0, Fighter.winds_for(far) - body.drawn * Fighter.WIND_TIME)
	return gap + rival.estimated_travel(flight, Fighter.SPEED)


# Whether nothing is in the way of a throw to the end of this gap.
func _throws_clear(stage: Arena, body: Fighter, gap: Vector2) -> bool:
	if not stage.rules.arc:
		return stage.shot_cover(body.center(), gap).fraction > 1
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


# Where to stand to reach a loose head that's worth it: a teammate's to pick up, or a rival's to boot away.
func _stray(game: Series, body: Fighter, rival: Fighter) -> Vector2:
	for other: Fighter in game.fighters:
		var head := other.head
		if not head or (head.lost and other.side == body.side):
			continue
		var near := game.arena.delta(body.center(), head.pos).length()
		var worth := near < 90 or game.arena.delta(body.pos, rival.pos).length() > 240
		if other.side != body.side:
			worth = _reach >= 189 and near < 170 and head.bootable(body.id)
		if worth:
			return head.pos + Vector2(0, Head.HALF.y * body.down)
	return Vector2.INF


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
	_smash = false
	_keen = _rng.randf() < 0.6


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
	if _stalled < PATIENCE:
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


# How far it is to somewhere on foot, or in a straight line until that's worked out.
func _length(stage: Arena, body: Fighter, feet: Vector2) -> float:
	var paths := stage.paths()
	var here := paths.node_at(body.center())
	var search := paths.ask(here, paths.node_at(feet - Vector2(0, Fighter.HALF_HEIGHT * stage.down)))
	if not search:
		return stage.delta(body.pos, feet).length()
	return search.cost[here] * Paths.STEP / float(Paths.SIDE) if search.cost[here] < Paths.NONE else 4000.0


# Head for a place to stand by the quickest way, through the rock too if there are shots to
# spare. Works out what the next stretch takes, and returns it.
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
	var search := paths.ask(here, there, dig, mini(paths.apart(here, there) / 4, 4))
	if body.sword and search and search.goal != there and search.cost[here] >= Paths.NONE:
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
	elif not search.knows(_mark):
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
	if paths.holds[chosen] & Paths.WALL and paths.rise(here, chosen) > 2:
		# Lean on the wall, to climb it or come out on top of it.
		var line := chosen - chosen % paths.columns
		_leg.x += 9 if paths.tough[line + posmod(chosen + 1, paths.columns)] else -9
	_find_mouth(paths, here, nodes)
	_leap = _takes_jump(paths, body, here, nodes)
	if body.ground and body.ground.kind != Arena.Kind.ROCK:
		for i: int in mini(2, nodes.size()):
			_sink = _sink or paths.rise(here, nodes[i]) < 0
	return stage.delta(body.center(), _leg)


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


# Find where the way next comes to a floor from the side, like a tunnel in the wall of a shaft.
func _find_mouth(paths: Paths, here: int, nodes: PackedInt32Array) -> void:
	var from := here
	for node: int in nodes:
		if paths.holds[node] & Paths.FOOT and not paths.holds[from] & Paths.FOOT:
			_mouth = paths.point(from)
			_bend = wrapi(node % paths.columns - from % paths.columns, -paths.columns / 2, paths.columns / 2)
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
	if absf(gap.x) > 12 or absf(below) > 48:
		return 0.0
	if below > 16 and not _walled(stage, below):
		# Under an overhang, there's nothing to climb back up.
		return 0.0
	# On the way down, don't touch the wall until our chest is past it, or we'll hang there.
	var room := maxf(0.0, 8 - Fighter.HALF_WIDTH - gap.x * _bend)
	var soon := below + maxf(0.0, body.velocity.y * stage.down) * sqrt(room / 1825.0)
	return 0.0 if soon < 0 and _walled(stage, soon) else _bend


# Whether someone this far below the mouth would have rock beside their chest.
func _walled(stage: Arena, below: float) -> bool:
	var top := below - 12 if stage.down > 0 else -below - 8
	return stage.ground.hits(Rect2(_mouth + Vector2(8 if _bend > 0 else -11, top), Vector2(3, 20)))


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


func _on_pad(body: Fighter, seat: Controls.Seat) -> bool:
	if not body.ground:
		return false
	if body.stage.station_at(body.pos, body.stage.pods) >= 0:
		return true
	# Don't turn a shot already buffered before this tell into a point-blank hit.
	if body.dash <= 0 or not body.tracks_aim(seat):
		return false
	# A buffered jump checks the pad before moving on the first non-dash tick.
	var hz := Engine.physics_ticks_per_second
	var remaining := (ceilf(body.dash * hz) - 1) / hz
	var exit := body.stage.wrap_point(body.pos + body.velocity * remaining)
	return body.stage.station_at(exit, body.stage.pods) >= 0


func _clear_shot(body: Fighter, seat: Controls.Seat, rival: Fighter) -> bool:
	if not rival:
		return false
	var gap := body.stage.delta(body.center(), rival.center())
	var lane := seat.aim * maxf(Cast.MUZZLE, gap.length() - Cast.Pulse.TARGET_RADIUS)
	if Cast.Powers.family(body.power) == Cast.Family.BUZZ:
		# Buzz can hit the supporting roof even on a level shot.
		var trough := PI * (0.5 if seat.aim.x * body.down < 0 else 1.5) / Cast.BUZZ_RATE
		var reach := Cast.MUZZLE + Cast.SPEEDS[Cast.Family.BUZZ] * trough
		if reach < lane.length():
			var low := seat.aim * reach + seat.aim.orthogonal() * sin(trough * Cast.BUZZ_RATE) * Cast.BUZZ_SWING
			if body.stage.shot_cover(body.center(), low, Cast.Pulse.CORE).fraction <= 1:
				return false
	return body.stage.shot_cover(body.center(), lane, Cast.Pulse.CORE).fraction > 1


func _aim_at(game: Series, body: Fighter, seat: Controls.Seat, rival: Fighter) -> void:
	var delta := game.arena.delta(body.pos, rival.pos)
	var distance := delta.length()
	var fire := false
	if _line_up <= 0:
		var committed := _countering
		_countering = false
		if _loaded and body.cooldown <= 0 and rival.dash <= 0 and rival.protection <= 0 and rival.entry <= 0 and distance < _reach + 150:
			# The sight is hidden during cooldown. Show a close shot before firing.
			var step_range := FOLLOW_UP_RANGE if body.volley or body.dash > 0 else CLOSE_RANGE
			if not game.job and distance < step_range:
				_backstep = -106 * (signf(delta.x) if delta.x else body.facing)
				_line_up = REPLY_TIME if distance < CLOSE_RANGE or body.dash > 0 else SIGHT_TIME
				# A pursuer can match the retreat. Make room vertically as well.
				if distance < 88 and (body.ground or body.air_jump) and _jump_time <= 0 and not _on_pad(body, seat):
					_jump_time = REPLY_TIME
					seat.button(Controls.JUMP, true)
			else:
				if committed:
					seat.button(Controls.ATTACK, _clear_shot(body, seat, rival))
					return
				fire = true
	elif not game.job and body.volley == 0 and _line_up > REPLY_TIME and distance < _reach + 240:
		# Break off the opening race to jump a shot and line up a reply.
		if _incoming(game, body, true):
			_countering = true
			_line_up = REPLY_TIME
	var flight: float = distance / (Cast.SPEEDS[Cast.Powers.family(body.power)] * Cast.Powers.tempo(body.power))
	if game.arena.world == Arena.Rules.World.SLOW:
		flight *= 2
	var lead := rival.estimated_travel(minf(flight, 0.4), 340) * _rng.randf_range(0.45, 1.03)
	var ray := delta + lead
	if _backstep and body.dash <= 0:
		ray -= _backstep_travel(body, bool(seat.pressed & Controls.JUMP))
	if ray:
		seat.aim = ray.normalized().rotated(_rng.randf_range(-0.11, 0.11))
	if fire:
		seat.button(Controls.ATTACK, _clear_shot(body, seat, rival))


# Whether to go in with bare hands instead of running for a crate. The cautious half only do that to
# someone who can't shoot back.
func _brawls(game: Series, body: Fighter, rival: Fighter) -> bool:
	if not game.rules.fists or body.ammo:
		return false
	if rival.ammo and _reach < 189 and not game.carrying(rival):
		return false
	return game.arena.delta(body.pos, rival.pos).length() < BRAWL_RANGE and _sees(game.arena, body, rival)


# With nothing in the gun, throw it from a distance or get an arm back for a punch close up.
func _square_up(game: Series, body: Fighter, seat: Controls.Seat, rival: Fighter) -> void:
	if body.ammo or body.busy or _fist or _fist_age < 0.45:
		return
	var apart := game.arena.delta(body.pos, rival.pos).length()
	if apart > THROW_RANGE or not _sees(game.arena, body, rival):
		return
	var close := body.unarmed or apart < PUNCH_RANGE
	if not close and _rng.randf() > 0.3:
		return
	_fist = close
	_fist_age = 0.0
	_swing_on = INF
	_swing_at = _rng.randf_range(60, 100)
	seat.button(Controls.ATTACK, true)


# Keep the arm back until the punch will land.
func _holds_fist(game: Series, body: Fighter, seat: Controls.Seat) -> bool:
	var rival := game.nearest_rival(body)
	if body.ammo or not rival or game.carrying(body):
		return false
	# Something stopped it from ever going back.
	if _fist_age > 0.45 and body.windup <= 0:
		return false
	if _swing_on < INF:
		return _fist_age < _swing_on
	# Point to where they'll be when the punch gets there.
	var wait := maxf(PUNCH_KEEP, Fighter.WINDUP_TIME * (1.0 - body.windup))
	var way := game.arena.delta(body.center(), rival.center()) + _drift(rival, wait + Fighter.LUNGE_TIME * 0.5) - _drift(body, wait)
	if way:
		seat.aim = way.normalized()
	if wait <= PUNCH_KEEP and way.length() < _swing_at and rival.dash <= 0 and _sees(game.arena, body, rival):
		_swing_on = _fist_age + PUNCH_KEEP
	return true


# How far someone gets in a moment if they just keep going. A fall ends on the floor.
func _drift(body: Fighter, wait: float) -> Vector2:
	var way := body.velocity * wait
	if not body.ground and not body.gripping:
		way.y += 0.5 * Fighter.GRAVITY * body.stage.gravity * wait * wait * body.down
	way.x = body.stage.ground.reach_x(body.box(), way.x)
	if way.y * body.down > 0:
		way.y = body.room_below(way.y * body.down, Vector2(way.x, 0)) * body.down
	return way


# Whether to hold an arm up for The Bro-Fu: because a teammate asks, or to ask one when there's a rival between us.
func _reaches_up(dt: float, game: Series, body: Fighter) -> bool:
	var pair := game.bro(body.id)
	if not pair or pair.spent or game.carrying(body):
		_asked = 0.0
		return false
	if _ask_in == INF:
		_ask_in = _rng.randf_range(1.2, 4.0)
	_ask_in -= dt
	if pair.hum > 0:
		return true
	# Finish the shot or the punch first.
	if body.hp > 0 and (_backstep or _fist or not body.free_arm()):
		return false
	if _arm_left > 0:
		_arm_left -= dt
		return true
	if game.fighters[pair.mate(body.id)].arm > 0:
		if _asked == 0:
			_answer_at = _rng.randf_range(0.15, 0.4) if _rng.randf() < LOYAL else INF
		_asked += dt
		# A person who asks always gets their beam in the end.
		var picky := game.controls.seats[pair.mate(body.id)].source == Controls.CPU or _asked < _answer_at + BRO_WAIT
		if _asked < _answer_at or (picky and _off_line(game, pair, 0.5) > BRO_ERROR):
			return false
		_arm_left = 2.0
		return true
	_asked = 0.0
	if _ask_in > 0 or _off_line(game, pair, 0.0) > BRO_ERROR * 1.5 or _off_line(game, pair, 0.7) > BRO_ERROR:
		return false
	_arm_left = _rng.randf_range(1.2, 2.0)
	_ask_in = _arm_left + _rng.randf_range(2.5, 6.0)
	return true


# Where to run to get a rival onto the line between us, while either of us has an arm up.
func _lines_up(game: Series, body: Fighter) -> Vector2:
	var best := INF
	var side := 0.0
	for shift: float in [0.0, -40.0, 40.0, -90.0, 90.0]:
		# Only go for something that's clearly better.
		var off := _off_line(game, game.bro(body.id), 0.35, body, shift) + (6.0 if shift else 0.0)
		if off < best:
			best = off
			side = shift
	return Vector2(side, 0)


# How far the nearest rival between two teammates will be from their line in a moment, if everyone just keeps going.
# With a mover, it's as if they'd gone this far to the side by then instead.
func _off_line(game: Series, pair: Series.BroFu, wait: float, mover: Fighter = null, shift := 0.0) -> float:
	var ends: Array[Vector2] = [pair.from, pair.to]
	for i: int in 2:
		var mate := game.fighters[pair.ids[i]]
		if mate == mover:
			ends[i].x += shift
		elif mate.hp > 0 and not mate.posing:
			ends[i].x += mate.velocity.x * wait
	var half := (ends[1] - ends[0]) * 0.5
	var long := half.length()
	var best := INF
	if long < BRO_ROOM * 0.5:
		return best
	for rival: Fighter in game.fighters:
		if rival.id in pair.ids or not rival.hp or rival.entry > 0:
			continue
		var gap := game.arena.delta((ends[0] + ends[1]) * 0.5, rival.center()) + Vector2(rival.velocity.x * wait, 0)
		if absf(gap.dot(half)) < long * long:
			best = minf(best, absf(gap.cross(half)) / long)
	return best


# Two rivals with an arm up each are about to burn whatever is between them. Jump over a level line, run out from
# under a steep one, or dash through the fire just as it comes. Returns whether that's all we should do now.
func _clears_line(game: Series, body: Fighter, seat: Controls.Seat) -> bool:
	var pair: Series.BroFu
	for other: Series.BroFu in game.bros:
		if not body.id in other.ids and (other.beam > 0 or other.hum * Series.BroFu.HUM_TIME >= NOTICE):
			pair = other
	if not pair:
		_spooked = false
		return false
	if not _spooked:
		_spooked = true
		_nerve = _rng.randf()
	if _nerve > BRO_ALERT:
		return false
	var half := (pair.to - pair.from) * 0.5
	var long := half.length()
	var way := half.normalized()
	var gap := game.arena.delta((pair.from + pair.to) * 0.5, body.center())
	var along := absf(gap.dot(way))
	var reach := Fighter.HALF_WIDTH * absf(way.y) + Fighter.HALF_HEIGHT * absf(way.x) + Series.BroFu.WIDE
	if along > long + 12 or absf(gap.cross(way)) > reach + (14 if body.ground else 30):
		return false
	if _nerve < BRO_BRAVE and body.recharge <= 0:
		if not pair.beam or along < long * (1.0 - pair.front) - 40:
			return false
		seat.button(Controls.DODGE, true)
		return true
	if absf(way.x) > 0.7:
		# Any earlier, and we'd come down on it while it burns.
		if (pair.beam or pair.hum > 0.55) and _jump_time < -0.05 and (body.ground or body.wall or body.air_jump):
			_backstep = 0.0
			_jump_time = 0.34
			seat.button(Controls.JUMP, true)
			return true
		return false
	var off := gap.x - gap.y * way.x / way.y
	if body.ground and body.rail_normal(game.arena) * off < 0:
		off = -off
	_backstep = 0.0
	seat.button(Controls.LEFT, off < 0)
	seat.button(Controls.RIGHT, off >= 0)
	return true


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
		if drop < 40 or drop > BRAWL_RANGE or absf(gap.x) > DIVE_RANGE + DIVE_ERROR:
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
	# Only as high as it takes to come down hard enough, because that's over soonest.
	var pull := 2.0 * Fighter.GRAVITY
	var rise := OVERHEAD - minf(0.0, gap.y * body.down) + (Fighter.TREAD * Fighter.TREAD - Fighter.HOP_CUT * Fighter.HOP_CUT) / pull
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
	var deepest := deep + rival.room_below(BRAWL_RANGE)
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


# How far to the side the nearest head below us is, or zero if there's none to steer over.
func _prey(game: Series, body: Fighter) -> float:
	var best := 0.0
	for rival: Fighter in game.fighters:
		if rival.side == body.side or not rival.hp or rival.entry > 0:
			continue
		var gap := game.arena.delta(body.pos, rival.center())
		var drop := gap.y * body.down
		if drop < 20 or drop > BRAWL_RANGE or absf(gap.x) > DIVE_RANGE or best and absf(gap.x) > absf(best):
			continue
		if _sees(game.arena, body, rival):
			best = gap.x
	return best


# Every hit on the piñata pays for itself: shoot at it when there's nobody better to aim for, and dash
# through it in passing.
func _eye_up(game: Series, body: Fighter, seat: Controls.Seat, rival: Fighter) -> void:
	var stage := game.arena
	var gap := stage.delta(body.center(), game.pinata.pos)
	var far := gap.length()
	_smash = far < SWAT_RANGE and body.ammo < body.capacity
	if not body.ammo or body.cooldown > 0 or body.busy or seat.held & Controls.ATTACK:
		return
	if rival and stage.delta(body.pos, rival.pos).length() < PLINK_RANGE and _sees(stage, body, rival):
		return
	# The last hit sends it flying, so leave that until we can get there first.
	if far > (SWAT_RANGE if game.pinata.bands == 1 else PLINK_RANGE):
		return
	var family := Cast.Powers.family(body.power)
	if (family == Cast.Family.LAG and far < 200) or stage.shot_cover(body.center(), gap, Cast.Pulse.CORE).fraction <= 1:
		return
	var flight: float = far / (Cast.SPEEDS[family] * Cast.Powers.tempo(body.power))
	seat.aim = stage.delta(body.center(), game.pinata.soon(flight)).normalized()
	seat.button(Controls.ATTACK, true)


# Dash through the piñata, after a jump up to it if dashes only go sideways.
func _swat(game: Series, body: Fighter, seat: Controls.Seat) -> void:
	if not game.pinata or not game.pinata.hanging() or body.recharge > 0 or body.busy or _ride >= 0:
		return
	var gap := game.arena.delta(body.center(), game.pinata.pos)
	if game.rules.dash_ways:
		if gap.length() < SNATCH_RANGE and _straight(game.arena, body, game.pinata.pos):
			_dash_along(body, seat, gap)
		return
	var up := -gap.y * body.down
	if absf(up) < game.pinata.reach() + 8 and absf(gap.x) < 110 and gap.x * body.facing > -6:
		seat.button(Controls.DODGE, true)
	elif body.ground and absf(gap.x) < 100 and up > 0 and up < 180:
		_jump_time = 0.2
		seat.button(Controls.JUMP, true)


# The way to the prize: onto its spot, or after it once it's flying.
func _go_for(game: Series, body: Fighter, pad: Arena.Pickup) -> Vector2:
	if game.pinata and game.pinata.loose:
		return _reach_for(game.arena, body, game.pinata.soon(0.2))
	_smash = game.pinata != null
	return _trek(game.arena, body, game.arena.face(pad.pos), body.ammo > RESERVE)


# The way to something in the air. Close in on foot, then jump or fall straight at it.
func _reach_for(stage: Arena, body: Fighter, point: Vector2) -> Vector2:
	var travel := stage.delta(body.center(), point)
	if travel.length() > 110 or not _straight(stage, body, point):
		return _trek(stage, body, point + Vector2(0, Fighter.HALF_HEIGHT * stage.down), body.ammo > RESERVE)
	if absf(travel.x) < 48 and absf(travel.y) > 32:
		travel.y = signf(travel.y) * maxf(70, absf(travel.y))
	return travel


func _backstep_travel(body: Fighter, jumping: bool) -> Vector2:
	var step_x := signf(_backstep) * Fighter.SPEED * _line_up
	if body.ground and not jumping:
		return Vector2(step_x, 0)
	var speed := -Fighter.JUMP_SPEED if jumping else body.velocity.y * body.down
	var fall := (speed + 0.5 * Fighter.GRAVITY * body.stage.gravity * _line_up) * _line_up
	# Count only a fixed floor under the whole retreat, not a passing lift or ledge.
	if speed > 0:
		var stage := body.stage
		fall = minf(fall, maxf(absf(stage.ground.reach_y(body.box(), fall * body.down)), absf(stage.ground.reach_y(body.box(Vector2(step_x, 0)), fall * body.down))))
		for roof: Arena.Platform in stage.platforms:
			if roof.kind != Arena.Kind.ROOF or not body.overlaps_x(roof) or not body.overlaps_x(roof, step_x):
				continue
			var gap := (roof.surface(body.down) - body.pos.y) * body.down
			if gap < 0:
				gap += stage.height
			fall = minf(fall, gap)
	return Vector2(step_x, fall * body.down)


func _chase_pay(game: Series, body: Fighter, seat: Controls.Seat, rival: Fighter) -> void:
	var holder := game.job.carrier
	var stage := game.arena
	var travel := stage.delta(body.center(), game.job.cash)
	if not holder:
		# A drop can hover over a gap.
		travel = _reach_for(stage, body, game.job.cash)
	elif holder == body:
		# Keep running even if the other team is on its way back.
		travel = _trek(stage, body, _pick_haven(game, body))
		if body.laden and game.job.held > GOLD_KEEP:
			_throws_gold(game, body, seat, rival)
	else:
		var bold := holder.side != body.side and _brawls(game, body, holder)
		var crate := _supply(game, body) if not body.ammo and not bold else null
		if crate:
			travel = _trek(stage, body, stage.face(crate.pos))
		elif holder.side == body.side:
			if rival and stage.delta(holder.pos, rival.pos).length() < 330:
				holder = rival
			if stage.delta(body.pos, holder.pos).length() > 110:
				travel = _trek(stage, body, holder.pos)
		elif absf(travel.x) > 150 or not _sees(stage, body, holder):
			travel = _trek(stage, body, holder.pos, body.ammo > RESERVE)
		else:
			travel += holder.estimated_travel(0.25, 340)
	_steer(game, body, seat, travel, true, false)


# Throw the gold at the nearest rival, or over to a teammate who has more room than we do.
func _throws_gold(game: Series, body: Fighter, seat: Controls.Seat, rival: Fighter) -> void:
	if not rival or body.busy or body.dash > 0:
		return
	var stage := game.arena
	var gap := stage.delta(body.center(), rival.center())
	var pressed := gap.length() < GOLD_CLOSE and _sees(stage, body, rival)
	if _rng.randf() > (GOLD_PRESSED if pressed else GOLD_ODDS):
		return
	var open := rival.dash <= 0 and rival.protection <= 0 and rival.entry <= 0 and rival.here > GOLD_NEW
	if gap.length() < GOLD_RANGE and open and _lobs(body, seat, rival):
		return
	if not pressed:
		return
	for mate: Fighter in game.fighters:
		if mate == body or mate.side != body.side or mate.hp <= 0 or mate.undead:
			continue
		var close := game.nearest_rival(mate)
		var free := not close or stage.delta(mate.center(), close.center()).length() > gap.length() + 60
		if free and stage.delta(body.center(), mate.center()).length() < GOLD_PASS and _lobs(body, seat, mate):
			return


# Start to throw it to someone, if there's nothing in between. Returns whether we did.
func _lobs(body: Fighter, seat: Controls.Seat, other: Fighter) -> bool:
	if body.heave > 0:
		return true
	_meant_for = other
	_askew = _rng.randf_range(-0.08, 0.08)
	var way := _leads(body, seat)
	if not way or body.stage.shot_cover(body.center(), way, Series.Objective.Gold.HALF.y).fraction <= 1:
		return false
	seat.button(Controls.ATTACK, true)
	return true


# Aim the gold at where they'll be once it has got there, and return how far that is.
func _leads(body: Fighter, seat: Controls.Seat) -> Vector2:
	var wait := (1.0 - body.heave) * Fighter.HEAVE_TIME
	var way := body.stage.delta(body.center(), _meant_for.center()) - body.estimated_travel(wait, 340)
	way += _meant_for.estimated_travel(wait + way.length() / Series.Objective.Gold.SPEED, 340)
	if way:
		seat.aim = way.normalized().rotated(_askew)
	return way


# Which way gold flies that a rival has thrown at us or is about to, or zero if there is none.
func _gold_comes(game: Series, body: Fighter) -> Vector2:
	if not game.job:
		return Vector2.ZERO
	var gold: Series.Objective.Gold = game.job.gold
	var holder := game.job.carrier
	var from: Vector2
	var way: Vector2
	if gold and gold.hot and gold.thrower.side != body.side:
		from = gold.pos
		way = gold.velocity.normalized()
	elif holder and holder.side != body.side and holder.heave > GOLD_SOON:
		from = holder.center()
		way = holder.aim
	else:
		return Vector2.ZERO
	var gap := game.arena.delta(from, body.center())
	var near := gap.length() < GOLD_ALERT and gap.normalized().dot(way) > GOLD_TRUE
	return way if near and game.arena.shot_cover(from, gap).fraction > 1 else Vector2.ZERO


# Somewhere to run with the gold, a long way from everyone who wants it.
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


func _run_job(game: Series, body: Fighter, seat: Controls.Seat) -> void:
	var job := game.job
	var relay := game.mode == Series.Mode.RUN
	var arena := game.arena
	var stop := job.stop
	var travel := arena.delta(body.pos, job.target)
	var gap := travel.length()
	var holding := not relay and job.covers(body)
	var goal := job.target
	var support := false
	for ally: Fighter in game.fighters:
		if ally == body or ally.side != body.side or not ally.hp:
			continue
		var lead := arena.delta(ally.pos, job.target).length()
		support = lead < minf(312, gap) or (is_equal_approx(lead, gap) and ally.id < body.id)
	# One partner runs, the other covers a firing lane or lines up the next stop.
	var offered := arena.special()
	var tempted := support and offered and _seek_prize(game, body, offered)
	if tempted:
		goal = arena.face(offered.pos)
	elif support and (relay or job.remaining < 1.4):
		goal = job.preview
	elif relay and job.inside & (1 << body.id):
		# Step out of a gate that opened around us, to cross it on the way back.
		travel = Vector2(85.0 * body.facing, 0)
		goal = Vector2.INF
	elif holding:
		travel = Vector2(0 if absf(travel.x) < job.half_width - 12 else travel.x, 0)
		goal = Vector2.INF
	if body.ammo or _refill_for != stop:
		_refill_for = null
	if not body.ammo and job.owner == Series.Objective.CONTESTED and holding:
		_refill_for = stop
	if not body.ammo and (_refill_for or support or gap > 140):
		var crate := _supply(game, body)
		if crate and (_refill_for or _length(arena, body, arena.face(crate.pos)) < minf(gap + 40, 265)):
			goal = arena.face(crate.pos)
			tempted = false
	if tempted:
		travel = _go_for(game, body, offered)
	elif goal.is_finite():
		travel = _trek(arena, body, goal, body.ammo > RESERVE)
	_steer(game, body, seat, travel, true, false)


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
	var digs := body.sword.state == Sword.State.HAND and body.sword.rest <= 0 if body.sword else body.ammo > 0 and body.cooldown <= 0 and not body.laden
	if digs and _rock.is_finite():
		var gap := stage.delta(body.center(), _rock)
		if gap.length() < (body.sword.reach if body.sword else 110.0):
			seat.aim = gap.normalized()
			seat.button(Controls.ATTACK, true)
	elif _rock.is_finite() and body.sword and not body.sword.in_hand() and _punches_through(stage, body, seat):
		return
	var gold := _gold_comes(game, body)
	if gold and body.recharge <= 0 and not body.undead and _rng.randf() < GOLD_CATCH:
		# In a dash they catch it.
		seat.button(Controls.LEFT, gold.x > 0)
		seat.button(Controls.RIGHT, gold.x < 0)
		_dash_along(body, seat, -gold)
		return
	var shot := _incoming(game, body)
	var dodge := (shot or _attacked(game, body)) and _rng.randf() < (RALLY_CATCH if shot is Rally else 0.42)
	var catch := game.rules.rally and shot and dodge and (shot is Rally or _rng.randf() < BOLD_CATCH)
	# A dash would carry us straight past a launch pad.
	if _ride < 0 and _pad < 0 and absf(travel.x) > (130 if _leg.is_finite() else 285) and (fleeing or (not body.arm and _rng.randf() < 0.08)):
		dodge = true
	if dodge and body.recharge <= 0 and not body.undead:
		if catch:
			seat.button(Controls.LEFT, shot.velocity.x > 0)
			seat.button(Controls.RIGHT, shot.velocity.x < 0)
		if game.rules.dash_ways and catch:
			_dash_along(body, seat, -shot.velocity)
		elif game.rules.dash_ways and shot and _rng.randf() < SIDESTEP:
			# Up from the ground, and either way in the air.
			var off := shot.velocity.orthogonal() * (1 if shot.velocity.x * body.down > 0 else -1)
			_dash_along(body, seat, -off if not body.ground and _rng.randf() < 0.5 else off)
		seat.button(Controls.DODGE, true)
	elif game.rules.dash_ways and _snatches(game, body, seat):
		return
	elif _ride >= 0:
		return
	elif door >= 0 and door == _door:
		seat.button(Controls.DROP, true)
	elif body.ground and door < 0 and (_sink if _leg.is_finite() else travel.y > 60 and (blocked or absf(travel.x) < 150)):
		seat.button(Controls.DROP, true)
	elif _jump_time < -0.05 and (body.ground or body.wall != 0 or (body.air_jump and body.velocity.y * body.down > -65)):
		var hop := _leap if _leg.is_finite() else travel.y < -45 or body.wall != 0 or (not seeking and _rng.randf() < 0.16)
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
	if body.undead or body.recharge > 0 or body.busy or body.arm or _ride >= 0 or _fist or _countering or _backstep or game.carrying(body):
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
	if body.sword and not body.sword.in_hand() and _habits.puzzled <= 0.0:
		var middle := body.center()
		spots.append(_just_short(game.arena, middle, game.arena.delta(middle, body.sword.ends()[0])))
	if game.pinata and game.pinata.catchable():
		spots.append(game.pinata.soon(0.1))
	if game.mode == Series.Mode.PAY and not game.job.carrier and (not game.job.gold or game.job.gold.catchable(body)):
		spots.append(game.job.cash)
	for crate: Arena.Cache in game.arena.caches:
		if body.ammo < 2 and crate.cooldown <= 0 and body.id not in crate.visitors:
			spots.append(game.arena.face(crate.pos) + Arena.Pickup.CONTACT_OFFSET * body.down)
	for mate: Fighter in game.fighters:
		if mate.side == body.side and mate.head and mate.head.loose() and not mate.head.lost:
			spots.append(mate.head.pos)
	return spots


# Notice loose rock sooner or later, or at once if it's our own doing.
func _look_up(stage: Arena, body: Fighter) -> void:
	if not stage.boulders:
		_wary.clear()
	for piece: Arena.Boulder in stage.boulders:
		if piece not in _wary and (piece.digger == body.id or _rng.randf() < NOTICE_ROCK):
			_wary.append(piece)


# The same for burning charges and rolling stones.
func _look_out(game: Series, body: Fighter) -> void:
	for shot: Cast.Pulse in game.pulses:
		var blast := shot as Blast
		if not blast or blast in _fuses:
			continue
		var odds := NOTICE_OURS if blast.caster.side == body.side else NOTICE_FUSE
		if blast.caster.id == body.id or _rng.randf() < odds:
			_fuses.append(blast)
	for stone: Arena.Roller in game.arena.rollers:
		var far := game.arena.delta(stone.pos, body.center()).length()
		if stone in _rolling:
			# It can come as a surprise again when it's been all the way round.
			if far > SEE_STONE * 1.5 and stone.digger != body.id:
				_rolling.erase(stone)
		elif stone.digger == body.id or far < SEE_STONE and _rng.randf() < NOTICE_STONE:
			_rolling.append(stone)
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


# If what we're about to do would get us caught in a blast or run over, do something else.
func _heed(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> void:
	for blast: Blast in _fuses.duplicate():
		if blast not in game.pulses:
			_fuses.erase(blast)
	for fuse: Perks.Fuse in _humming.duplicate():
		if fuse not in game.perks.fuses:
			_humming.erase(fuse)
	var stage := game.arena
	for stone: Arena.Roller in _rolling.duplicate():
		if stone not in stage.rollers:
			_rolling.erase(stone)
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
		if escape.z == Controls.DODGE and (body.recharge > 0 or body.undead or (escape.y and not game.rules.dash_ways)):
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


# Where the first burning charge or rolling stone is that catches us if we go on like this, out of those we've noticed,
# or INF. A dash that's still going when it gets to us takes all of it.
func _caught(stage: Arena, body: Fighter, seat: Controls.Seat) -> Vector2:
	var pace := 0.5 if stage.world == Arena.Rules.World.SLOW else 1.0
	var near: Array[Blast] = []
	var latest := 0.0
	for blast: Blast in _fuses:
		var over := (Blast.FUSE + Blast.LASTS - blast.age) / pace
		if stage.delta(blast.pos, body.center()).length() < RING + 160 + 430 * over:
			near.append(blast)
			latest = maxf(latest, over)
	var coming: Array[Arena.Roller] = []
	for stone: Arena.Roller in _rolling:
		if stage.delta(stone.pos, body.center()).length() < 460:
			coming.append(stone)
			latest = maxf(latest, Arena.Roller.FORESEEN)
	var humming: Array[Perks.Fuse] = []
	for fuse: Perks.Fuse in _humming:
		var far := stage.delta(fuse.at, body.center()).length()
		# Our own goes quiet once we have it, so that's worth a try if there's time.
		if far < fuse.reach + 160 + 430 * fuse.left and (fuse.sword != body.sword or far > Fighter.SPEED * fuse.left + Sword.LEAP):
			humming.append(fuse)
			latest = maxf(latest, fuse.left)
	if not near and not coming and not humming:
		return Vector2.INF
	var ahead := Foresight.new(body, seat, latest)
	for stone: Arena.Roller in coming:
		# While it spins on the spot it does nobody any harm.
		var time := maxf(ahead.dashing, stone.rev if stone.grounded else 0.0)
		while time < Arena.Roller.FORESEEN:
			if _run_over(stage.delta(stone.at(time), ahead.at(time))):
				return stone.pos
			time += Foresight.BEAT * 0.5
	for blast: Blast in near:
		var over := (Blast.FUSE + Blast.LASTS - blast.age) / pace
		var time := maxf(0.0, (Blast.FUSE - blast.age) / pace)
		while time < over + Foresight.BEAT:
			if _in_reach(stage, blast.pos, stage.delta(blast.pos, ahead.at(time)), RING):
				if time + 0.03 < ahead.dashing:
					break
				return blast.pos
			time += Foresight.BEAT
	for fuse: Perks.Fuse in humming:
		var off := stage.delta(fuse.at, ahead.at(fuse.left))
		if off.length() < fuse.reach + TO_SPARE and fuse.left + 0.03 >= ahead.dashing and stage.shot_cover(fuse.at, off).fraction > 1:
			return fuse.at
	return Vector2.INF


# Whether a round stone gets us when we're this far off its middle.
func _run_over(off: Vector2) -> bool:
	var half := Vector2(Fighter.HALF_WIDTH, Fighter.HALF_HEIGHT)
	return Vector2.ZERO.clamp(off - half, off + half).length() < BERTH


# Whether a blast there gets this far off its middle. Rock that's still there once it has blown its own hole is shelter.
func _in_reach(stage: Arena, middle: Vector2, off: Vector2, ring: float) -> bool:
	var rim := off.limit_length(Cast.LAG_CRATER)
	return off.length() < ring and stage.shot_cover(middle + rim, off - rim).fraction > 1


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


# Light the charge a rival is heading for. With no shot at anyone, bring down what's hanging over them. One hit is
# enough if that's cracked. It takes two if it isn't, so then they have to stay there, and we need shots to spare.
func _undermine(game: Series, body: Fighter, seat: Controls.Seat, rival: Fighter) -> void:
	var stage := game.arena
	var spots: Dictionary[Arena.Ground.Island, Vector2] = {}
	var ready := _loaded and body.cooldown <= 0 and not body.busy and not seat.held & Controls.ATTACK
	if ready and _line_up <= EARLY and (_lights(game, body, seat) or _bowls(game, body, seat)):
		return
	if ready and _line_up <= 0 and not (rival and stage.delta(body.pos, rival.pos).length() < _reach + 150 and _sees(stage, body, rival)):
		for other: Fighter in game.fighters:
			if other.hp and other.side != body.side and other.entry <= 0 and other.protection <= 0:
				var travel := _ahead(other)
				var lid := _lid(stage, other, travel)
				if lid and lid == _lid(stage, other, travel - LID) and lid == _lid(stage, other, travel + LID):
					spots[lid] = _overhead_of(stage, other, travel)
	for lid: Arena.Ground.Island in _lids.keys():
		if lid not in spots:
			_lids.erase(lid)
	for lid: Arena.Ground.Island in spots:
		_lids[lid] = _lids.get(lid, _clock)
		if lid.hits > (2 if body.ammo > RESERVE + 1 and _clock - _lids[lid] >= SETTLED else 1):
			continue
		var ours := game.fighters.filter(func(other: Fighter) -> bool: return other.hp > 0 and other.side == body.side)
		if ours.any(func(other: Fighter) -> bool: return lid in [_lid(stage, other, 0), _lid(stage, other, _ahead(other))]):
			continue
		for target: Vector2 in [spots[lid], lid.hole] if lid.cracked else [spots[lid]]:
			var way := stage.delta(body.center(), target).normalized()
			if stage.ground.island_at(_hits_hanging(stage, body.center(), way * QUARRY_RANGE)) == lid:
				seat.aim = way
				seat.button(Controls.ATTACK, true)
				return


# Shoot a charge that catches a rival if they carry on, unless one of us is or will be near it too. Returns whether
# there was one.
func _lights(game: Series, body: Fighter, seat: Controls.Seat) -> bool:
	var stage := game.arena
	for charge: Arena.Charge in stage.charges:
		var way := stage.delta(body.center(), charge.pos)
		if way.length() > QUARRY_RANGE or stage.shot_cover(body.center(), way.limit_length(way.length() - Arena.Charge.SIZE), Cast.Pulse.CORE).fraction <= 1:
			continue
		var caught := false
		for other: Fighter in game.fighters:
			if not other.hp:
				continue
			var gap := stage.delta(charge.pos, other.center())
			var later := gap + _drift(other, Blast.FUSE)
			if other.side != body.side:
				caught = caught or (other.entry <= 0 and other.protection <= 0 and _in_reach(stage, charge.pos, later, Blast.REACH))
			elif minf(gap.length(), later.length()) < CLEAR:
				caught = false
				break
		if caught:
			seat.aim = way.normalized()
			seat.button(Controls.ATTACK, true)
			return true
	return false


# Shoot a round stone that then rolls over a rival before it gets to one of us. Returns whether there was one.
func _bowls(game: Series, body: Fighter, seat: Controls.Seat) -> bool:
	var stage := game.arena
	var middles := stage.stones.duplicate()
	for stone: Arena.Roller in stage.rollers:
		middles.append(stone.pos)
	for middle: Vector2 in middles:
		var way := stage.delta(body.center(), middle)
		var far := way.length()
		if far > BOWL_RANGE or absf(way.x) < Arena.Roller.RADIUS:
			continue
		if stage.shot_cover(body.center(), way * maxf(0.0, 1 - (Arena.Roller.RADIUS + 10) / far), Cast.Pulse.CORE).fraction <= 1:
			continue
		var first := _first_over(game, body, middle, signf(way.x))
		if first and first.side != body.side:
			seat.aim = way.normalized()
			seat.button(Controls.ATTACK, true)
			return true
	return false


# Who a round stone runs over first if it's sent off this way, as far as anyone can tell.
func _first_over(game: Series, body: Fighter, middle: Vector2, side: float) -> Fighter:
	var stage := game.arena
	var stone: Arena.Roller
	for other: Arena.Roller in stage.rollers:
		if other.pos == middle and not other.lies:
			stone = other.sent(side, body.id)
	if not stone:
		stone = stage.try_roll(middle, side)
	var time := maxf(0.1, stone.rev)
	while time < stone.rev + BOWL_TIME:
		var there := stone.at(time)
		for other: Fighter in game.fighters:
			if other.hp and other != body and other.entry <= 0 and other.protection <= 0 \
					and _run_over(stage.delta(there, other.center() + _drift(other, time))):
				return other
		time += Arena.Roller.BEAT * 2
	return null


# How far to the side they'll be by the time rock is down, if they carry on.
func _ahead(other: Fighter) -> float:
	return other.estimated_travel(DROP_TIME, 340).x


# The rock that hangs over someone once they've gone this far to the side, or as far as they can.
func _lid(stage: Arena, other: Fighter, travel: float) -> Arena.Ground.Island:
	return stage.ground.island_at(_overhead_of(stage, other, travel))


# Where that rock is, a little way in, or somewhere in the air if there isn't any.
func _overhead_of(stage: Arena, other: Fighter, travel: float) -> Vector2:
	var chest := _chest(other)
	var from := chest.get_center() + Vector2(stage.ground.reach_x(chest, travel), 0)
	return _hits_hanging(stage, from, Vector2(0, -LOOK_UP * stage.down))


# The same for something that flies this way. Anything else it hits first keeps the rock safe.
func _hits_hanging(stage: Arena, from: Vector2, way: Vector2) -> Vector2:
	var hit := stage.ground.sweep(from, way, Vector2.ONE * Cast.Pulse.CORE)
	if hit.x > 1:
		return from
	var spot := from + way * hit.x - Vector2(hit.y, hit.z) * 8
	if not stage.ground.island_at(spot) or stage.shot_cover(from, way, Cast.Pulse.CORE).fraction < hit.x:
		return from
	return spot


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
	if body.recharge <= 0 and not body.undead and (there if shut_in else reach - off * way > Fighter.SPEED * left):
		seat.button(Controls.DODGE, true)
	elif _jump_time < -0.05 and (body.ground or body.air_jump) and body.rail_normal(stage) * way < 0:
		_jump_time = 0.34
		seat.button(Controls.JUMP, true)


# The crate that's quickest to get to, once it's full again and allowing for partners who need it.
func _supply(game: Series, body: Fighter) -> Arena.Cache:
	var stage := game.arena
	var best := INF
	var chosen: Arena.Cache
	for crate: Arena.Cache in stage.caches:
		if body.id in crate.visitors or (body.ammo and crate.cooldown > 0.6):
			continue
		var length := _length(stage, body, stage.face(crate.pos))
		var cost := length + maxf(0.0, crate.cooldown - 0.5) * 270
		for ally: Fighter in game.fighters:
			if ally != body and ally.side == body.side and ally.hp and not ally.ammo and stage.delta(ally.pos, crate.pos).length() < minf(250, length):
				cost += 340
		if cost < best:
			best = cost
			chosen = crate
	return chosen


func _seek_prize(game: Series, body: Fighter, pad: Arena.Pickup) -> bool:
	# Read the new beacon on one decision beat, then commit on the next.
	var spotted := _spotted == pad.pos
	_spotted = pad.pos if pad.cooldown <= Arena.PRIZE_PREVIEW else Vector2.ZERO
	var flying := game.pinata != null and game.pinata.loose
	var spot := game.pinata.pos if flying else pad.pos
	var gap := game.arena.delta(body.pos, spot).length()
	# One that's flying past is anyone's.
	var chance := flying and gap < STEAL_RANGE
	if not pad.shield and not chance and (not spotted or (body.power and _loaded and not pad.world)):
		return false
	# Hold a firing lane instead of piling onto a teammate who's already closer.
	if game.pairs:
		for ally: Fighter in game.fighters:
			if ally == body or ally.side != body.side or not ally.hp:
				continue
			if game.arena.delta(ally.pos, spot).length() < minf(258, gap):
				return false
	elif game.sides.size() > 2 and pad.shield and _reach > 200:
		return pad.cooldown < 0.3
	return true


func _danger(game: Series, body: Fighter) -> bool:
	return _incoming(game, body) != null or _attacked(game, body)


# The first shot that's on its way to us, or null. At the start of a race to shoot first we look farther ahead for
# one to jump, but not for one that would turn after us.
func _incoming(game: Series, body: Fighter, opening := false) -> Cast.Pulse:
	for p: Cast.Pulse in game.pulses:
		if p.caster.side == body.side or p.age < 0.0 or p.hidden or (opening and p is Rally):
			continue
		var gap := game.arena.delta(p.pos, body.center())
		var near := 365.0 if opening else (p as Rally).reach() * RALLY_REACH if p is Rally else 144.0
		if gap.dot(p.velocity) <= 0 or gap.length() >= near:
			continue
		if opening and absf(gap.cross(p.velocity.normalized())) >= 85 + p.radius:
			continue
		if game.arena.shot_cover(p.pos, gap).fraction > 1:
			return p
	return null


# Whether a rival's fist, boots or teeth are about to land on us.
func _attacked(game: Series, body: Fighter) -> bool:
	for rival: Fighter in game.fighters:
		if rival.side == body.side or not rival.hp:
			continue
		var gap := game.arena.delta(rival.center(), body.center())
		if rival.undead and rival.thrown and gap.length() < 130 and gap.dot(rival.velocity) > 0:
			return true
		if (rival.lunge > 0 or rival.windup >= 1) and gap.length() < 110:
			return true
		var drop := gap.y * body.down
		if rival.diving and rival.hang <= Fighter.CURL_TIME - NOTICE and absf(gap.x) < 24 and drop > 0 and drop < BRAWL_RANGE:
			return true
	return false
