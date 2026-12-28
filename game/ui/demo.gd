extends Node3D
## The fighter beside the settings, who acts out the rule that is chosen. Others join in where a rule
## takes more than one.

const Badge = preload("res://game/ui/badge.gd")
const Bindings = preload("res://game/bindings.gd")
const Bolts = preload("res://game/ui/bolts.gd")
const Canyon = preload("res://game/ui/canyon.gd")
const Card = preload("res://game/view/card.gd")
const Cast = preload("res://game/ui/cast.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Gift = preload("res://game/ui/gift.gd")
const Ingot = preload("res://game/ui/ingot.gd")
const Letters = preload("res://game/ui/letters.gd")
const Lineup = preload("res://game/ui/lineup.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Perks = preload("res://game/perks.gd")
const Plinth = preload("res://game/ui/plinth.gd")
const Powers = preload("res://game/powers.gd")
const Rules = preload("res://game/rules.gd")
const Settings = preload("res://game/settings.gd")
const Shape = preload("res://game/view/shape.gd")
const Star = preload("res://game/ui/star.gd")
const Switch = preload("res://game/ui/switch.gd")
const Sword = preload("res://game/sword.gd")
const Victim = preload("res://game/ui/victim.gd")
const Act = Cast.Act

# Where the fighter stands, how tall it is in pixels, so that what it says fits above its head, and how tall where an act needs
# more room.
const HOME := Vector3(12.8, 0, -0.6)
const SMALL := 130.0
const TINY := 105.0
# How high anything may reach, in units. The words begin above that.
const CEILING := 7.2
# Shots disappear behind the panel here.
const PANEL := 3.0
# How far into its act a fighter is shown when nothing may move.
const POSED := 1.3
# Seconds between two shots, and how much bigger one of the warm-up is.
const APART := 0.28
const BIG := 2.2
# How far out the plates of a shield are, how many there are and how fast they go round.
const RING := 3.0
const PLATES := 8
const SPIN := 0.9
# How far from HOME the wall's face is, and how wide and high the wall is.
const WALL := -2.2
const WIDE := 2.4
const HIGH := 5.6
# How long a fighter stays between two times out, and how long a Bro-Fu takes with the pause after it.
const STAYS := 1.8
const EMBRACE := 3.4
# When the slashes come, how often, and how long each power-up is on show. When nothing may move, it's in the middle of one.
const SLASHES := [0.0, 0.4]
const SWINGS := 1.25
const SHOWN := 2.5
# Where a card that turns the canyon hangs on screen: before his eyes. How far it reaches to each side, and how fast it's there.
const CARD := Vector2(897, 306)
const CARD_HALF := 52.0
const APPEARS := 0.12
# Where the switch hangs on screen and how big, and how long its key glows after a press.
const SWITCH := Vector2(1120, 320)
const SIZE := 1.12
const PRESS := 0.3
# How high the eye climbs when the canyon falls onto its back, how long it is until it falls again, how long it takes to run
# round on it, and how wide and how deep half of that round is.
const RISE := 14.0
const TIPS := 6.1
const LAP := 3.2
const ROUND := Vector2(2.3, 7.0)
# How wide half of a fighter's shadow is there, how high it lies, so that no tile of the ledge sticks out of it, and how high up
# they are when it's as small and faint as it gets.
const SHADE := 2.3
const OVER := 0.13
const ALOFT := 3.0

# A shadow like the ones in a match. Its own alpha is how far in from the edge a point is.
const SHADE_CODE := "
shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never;
uniform vec3 shade : source_color; // what it leaves of a colour
uniform float power = 1.0;
void fragment() {
	ALBEDO = mix(vec3(1.0), shade, power * smoothstep(0.0, 0.28, COLOR.a));
}
"

var canyon: Canyon
var cast: Cast
var bolts: Bolts
# How long this act has been going on, its number for the cast, and the twist the lobby has to act
# out, or 0. And how high the lobby has to put the eye.
var since := 0.0
var place := 10000
var twist := 0
var rise := 0.0
# The rule and its value. A new one starts the act over with a hop.
var _said := []
var _arrived := false
# Whether nothing may move.
var _still := false
# What the fighter wears, what the second one does, and who else is there.
var _wears := 0
var _both_wear := 0
var _others: Array[int] = []
# The power-ups on its sword, the card in front of him, or NORMAL without one, and for how long it has been there, and the sword that
# somebody else has just lost, with the bro it belongs to.
var _kit := []
var _card := Rules.World.NORMAL
var _hangs := 0.0
var _lost: Node3D
var _whose := -1
# Somebody who has been cut in two, the rays of that blow, and whether it has come yet.
var _victim := Victim.new()
var _star := Star.new()
var _slain := false
# How thick the line between two fists is, or 0 without one.
var _thick := 0.0
var _pillar := Lineup.Riser.new()
var _shield := Node3D.new()
var _beam: Node3D
var _shade: MeshInstance3D
var _gift := Gift.new()
# The gold, who has it in their arms, or -1 for nobody, and since when.
var _ingot := Ingot.new()
var _keeper := -1
var _kept := 0.0
# The switch, its two guns, how far it's open and how brightly its key glows.
var _switch := Switch.new()
var _guns: Array[int] = []
var _open := 0.0
var _heat := 0.0
# Where the numbers of the two hang, and a gun on its way to each.
var _stones: Dictionary[int, Vector2] = {}
var _gifts: Array[Vector2] = []


func _init() -> void:
	add_child(_gift)
	add_child(_ingot)
	add_child(_victim)
	add_child(_star)
	_switch.who = 0
	_switch.letters = 10.0


func chores() -> Array[Callable]:
	var list: Array[Callable] = [_build_pillar, _build_shield, _build_beam, _build_shade, _gift.build, _ingot.build]
	return list


# Once a tick, before the cast's own.
func tick(dt: float, still: bool, settings: Settings) -> void:
	_still = still
	var table := settings.page == Settings.Page.CONTROLS
	var said := [settings.page, settings.index, "" if table else settings.value(settings.index)]
	if said != _said:
		_said = said
		place += 1
		since = 0.0
		_arrived = false
		_bury(still)
	elif _arrived or cast.there(0):
		_arrived = true
		since += dt
	if still:
		since = POSED
	_tidy()
	# There is no room for anybody beside the table of keys.
	if not table:
		_act(settings, 0.0 if still else dt)
	_dress()
	_pillar.tick(dt, still)
	if not still:
		_victim.tick(dt)
		_star.tick(dt)


# Another page has the canyon.
func rest(dt: float, still: bool) -> void:
	if _said:
		_said = []
		_tidy()
		_dress()
		_bury(true)
	_pillar.tick(dt, still)


# After the cast's tick: the line between the two fists, the shield round the fighter, the shadow under them and the gold in
# somebody's arms.
func follow() -> void:
	if _beam:
		join(_beam, cast, 2, 0, _thick)
	if _shade:
		_cast_shade()
	if _shield.visible:
		_shield.position = cast.hire(0).model.position + Vector3(0, SMALL / Cast.PIXELS * 0.5, 1.2)
		_shield.rotation.z = -since * SPIN
		_shield.scale = Vector3.ONE * (1.6 - 0.6 * smoothstep(0.0, 0.2, since))
	if _keeper >= 0:
		_ingot.hold(_keeper, cast.hire(_keeper).model, _kept)
	_ingot.finish()


func _tidy() -> void:
	settle(cast.hire(0).model)
	for id: int in _others:
		settle(cast.hire(id).model)
	_others.clear()
	_keeper = -1
	_wears = 0
	_both_wear = 0
	_kit = []
	_card = Rules.World.NORMAL
	if _lost:
		_lost.visible = false
	_thick = 0.0
	twist = 0
	rise = 0.0
	_pillar.up = false
	_shield.visible = false
	_gift.visible = false
	_open = 0.0
	_stones.clear()
	_gifts.clear()


func _dress() -> void:
	var star := cast.hire(0).model
	star.wear(_wears)
	if Bindings.swords:
		star.equip(_kit, Perks.Perk.TWIN in _kit)
	if cast.hired(1):
		cast.hire(1).model.wear(0)
	if cast.hired(2):
		cast.hire(2).model.wear(_both_wear)


func _act(settings: Settings, dt: float) -> void:
	var draft := settings.draft
	var i := settings.index
	var on: bool = _said[2] != "OFF"
	if settings.page == Settings.Page.FORMS:
		_wears = i if i else _pick(draft.forms)
		_shoot(1 if on else 0, dt)
		return
	if settings.page == Settings.Page.WORLDS:
		if i == Rules.World.TILT and on:
			_tip(false, dt)
		elif i and on:
			twist = i
		else:
			_stand()
		return
	if settings.page == Settings.Page.PERKS:
		_show_off(settings, on)
		return
	match settings.rows()[i]:
		&"tilt" when draft.tilt:
			_tip(draft.tilt == Rules.Tilt.ALWAYS, dt)
		&"restless" when on:
			twist = Rules.World.SWING
		&"disarms":
			_cut_down(not on, dt)
		&"ammo":
			_shoot(draft.ammo, dt)
		&"start_form":
			_wears = _pick(255) if draft.start_form == Rules.RANDOM_FORM else draft.start_form
			_shoot(1, dt)
		&"warm_up":
			_shoot(1, dt, BIG if on else 1.0)
		&"start_shield", &"shield":
			_ask(HOME, SMALL)
			_shield.visible = on
		&"respawn":
			# Out, and back after as long as it's set to.
			var out := float(draft.respawn if draft.respawn else draft.return_delay(Rules.Mode.SLAYER if draft.swords else draft.mode))
			if fposmod(since, (out if out > 0.0 else 8.0) + STAYS) < STAYS:
				_stand()
		&"flow":
			_dash(draft.flow)
		&"dash_ways":
			_dash_up(on)
		&"climb":
			_climb(on)
		&"fists":
			_punch(on, dt)
		&"boots":
			_stomp(on, dt)
		&"hop_home":
			_come_home(on)
		&"bro_fu":
			_others = [2]
			_thick = both_arms(cast, [0, 2], place, HOME, 3.7, TINY, fposmod(since, EMBRACE), on)
		&"rally":
			_send_back(on)
		&"zombies":
			_rise(on, dt)
		&"poison":
			_choose(on, draft.forms, dt)
		&"throw_gold":
			_throw_gold(on, dt)
		&"music_volume", &"bets":
			_ask(HOME, SMALL, Act.WIN if on else Act.IDLE)
		&"effects_volume" when draft.swords and on:
			_slash()
		&"effects_volume" when not draft.swords:
			_shoot(1 if on else 0, dt)
		&"rumble":
			_ask(HOME + Vector3(0.012 * draft.rumble * sin(since * 90.0), 0, 0), SMALL)
		_:
			_stand()


func _stand() -> void:
	_ask(HOME, SMALL)


# The fighter looks at the settings unless it's told to turn round.
func _ask(spot: Vector3, tall: float, act := Act.IDLE, side := -1.0) -> Cast.Actor:
	var star := cast.ask(0, place, spot, tall, act, side)
	star.lain = _lies()
	return star


# How far the canyon lies on its back right now, up to 1.
func _lies() -> float:
	return clampf(canyon.rise / RISE, 0.0, 1.0)


# Whether a loop has just got to this moment. It counts a hair early, or a moment that falls right on a tick could come twice.
static func passes(at: float, beat: float, dt: float) -> bool:
	return beat > at - 0.0001 and beat - dt <= at - 0.0001


# Takes back what an act has done to a fighter.
static func settle(model: FighterModel) -> void:
	model.windup = 0.0
	model.hefts = false
	model.arm = 0.0
	model.hum = 0.0
	model.beam = 0.0
	model.rear = 0.0
	model.undead = false
	model.figure.armed = 1.0
	model.figure.climb = 0.0
	model.swing(INF)
	model.rob(INF)
	model.regain(INF)


# The suits that are on.
static func _pool(mask: int) -> Array:
	return range(1, Powers.HEROES.size()).filter(func(suit: int) -> bool: return mask & (1 << (suit - 1)) != 0)


# One of them after another.
func _pick(mask: int) -> int:
	var pool := _pool(mask)
	return pool[int(since / 1.6) % pool.size()] if pool else 0


func _shoot(many: int, dt: float, size := 1.0) -> void:
	var star := _ask(HOME, SMALL).model
	var beat := fposmod(since, 1.4 + many * APART)
	for i: int in many:
		if passes(0.3 + i * APART, beat, dt):
			star.fire()
			bolts.fire(star.transform * star.muzzle(), -1.0, size)


# Two slashes, again and again.
func _slash() -> void:
	var star := _ask(HOME, SMALL).model
	var beat := fposmod(since, SWINGS)
	for at: float in SLASHES:
		if beat >= at:
			star.swing(beat - at)


# Slashes with a power-up, or has a card in front of him that turns the canyon. On the row for all of them it's one after another,
# as long as any is left.
func _show_off(settings: Settings, on: bool) -> void:
	var row := settings.index
	_hangs = since
	if not row and on:
		var pool := range(1, settings.count()).filter(func(each: int) -> bool: return settings.value(each) == "ON")
		row = pool[int(since / SHOWN) % pool.size()]
		_hangs = fposmod(since, SHOWN)
	if settings.card(row) >= 0:
		_card = Perks.TURNS[settings.card(row)] if on else Rules.World.NORMAL
		_stand()
		return
	if row and on:
		_kit = [row - 1]
	_slash()


# The canyon falls onto its back and throws him into the air. What was a wall is now a floor, and he runs into the picture and
# back out. Then it gets up again, unless it's always meant to lie there. He sets out the way he was looking and comes back
# looking at the settings again.
func _tip(always: bool, dt: float) -> void:
	const GOES := 0.5
	const LANDS := 1.15
	const STANDS := 1.65
	const UP := 5.55
	const HIGH := 2.2
	const BOUNCE := 0.8
	rise = RISE
	if not dt:
		_stand()
		return
	var beat := since if always else fposmod(since, TIPS)
	# Slowly at first and then faster and faster, like anything that falls over.
	var fallen := clampf((beat - GOES) / (LANDS - GOES), 0.0, 1.0)
	rise *= (cosh(3.0 * fallen) - 1.0) / (cosh(3.0) - 1.0)
	rise -= BOUNCE * sin(PI * clampf((beat - LANDS) / 0.12, 0.0, 1.0))
	if passes(LANDS, beat, dt):
		canyon.crumble(Vector3(HOME.x, 0, 0.4), 3.0, 10, true)
	var thrown := (beat - LANDS) / (STANDS - LANDS)
	var turn := TAU * (beat - STANDS) / LAP
	if thrown >= 0.0 and thrown < 1.0:
		# He only turns over once there's room for his head.
		_ask(HOME + Vector3(0, HIGH * 4.0 * thrown * (1.0 - thrown), 0), SMALL,
			Act.LEAP if thrown < 0.2 else Act.FLIP if thrown < 0.9 else Act.FALL)
	elif turn >= 0.0 and (always or turn < TAU):
		_ask(HOME + Vector3(-sin(turn) * ROUND.x, 0, (cos(turn) - 1.0) * ROUND.y), SMALL, Act.RUN)
	else:
		_stand()
		if not always:
			rise *= 1.0 - smoothstep(STANDS + LAP, UP, beat)


# Somebody gets cut. That costs them their sword first and their life the next time, or their life right away.
func _cut_down(at_once: bool, dt: float) -> void:
	const CUTS := [0.9, 1.9]
	const LOOP := 4.0
	# Not as far to the right, because his halves need that room.
	const RIVAL := HOME + Vector3(1.8, 0, 0)
	const ASIDE := Vector3(4.4, 0, 0)
	var beat := fposmod(since, LOOP)
	var star := _ask(RIVAL - ASIDE, SMALL, Act.IDLE, 1.0).model
	var deadly: float = CUTS[0] if at_once else CUTS[1]
	var kills := deadly + Sword.LANDS
	for cut: float in CUTS:
		if beat >= cut and cut <= deadly:
			# The blade stands still in whoever it kills, as in a match.
			star.swing(maxf(Sword.LANDS, beat - cut - Victim.STILL) if beat >= kills else beat - cut)
	_others = [2]
	if beat >= kills:
		_slay(RIVAL, dt <= 0.0)
		return
	if _slain:
		_bury(false)
	var rival := cast.ask(2, place, RIVAL, SMALL, Act.IDLE, -1.0).model
	var robbed: float = beat - CUTS[0] - Sword.LANDS
	if robbed >= 0.0:
		_lose(2, RIVAL, robbed, dt)
		rival.figure.armed = 0.0
		rival.rob(robbed, Vector2.RIGHT, Vector2(0.6, -0.8))


# He's cut in two where he stands, and until somebody else is sent in there are only his halves.
func _slay(spot: Vector3, still: bool) -> void:
	# There's less room for them than anywhere else: from the rules to the end of the picture.
	const SHORT := Vector2(0.05, 0.5)
	const ROOM := Vector2(5.5, 20)
	if _slain:
		return
	var rival := cast.ask(2, place, spot, SMALL, Act.IDLE, -1.0).model
	# Without motion he still has to get there.
	if still and absf(rival.position.x - spot.x) > 0.1:
		return
	_slain = true
	_victim.fall(rival, 2, &"slash", Vector2.RIGHT, SHORT, ROOM)
	if still:
		_victim.skip(0.25)
	else:
		_star.kill(spot + Vector3(0, SMALL / Cast.PIXELS * 0.5, -1.0), Victim.large(rival), 2, Vector2.RIGHT)
	rival.visible = false


# What's left of him sinks into the ground, or is gone at once.
func _bury(at_once: bool) -> void:
	_slain = false
	if at_once:
		_victim.clear()
		_star.clear()
	else:
		_victim.sink()


# Somebody's sword whirls out of their hand and sticks in the ground behind them.
func _lose(id: int, from: Vector3, gone: float, dt: float) -> void:
	const WHIRLS := 0.6
	const HIGH := 2.4
	const LANDS := Vector3(2.7, 1.7, -0.8)
	const STICKS := -PI * 0.5 + 0.3
	var bro := maxi(0, FighterModel.bro_of(id))
	if bro != _whose:
		if _lost:
			_lost.queue_free()
		_whose = bro
		_lost = Cast.loose(id)
		add_child(_lost)
	var share := clampf(gone / WHIRLS, 0.0, 1.0)
	var middle := Cast.hands(from, SMALL, Vector2.LEFT).lerp(from + LANDS, share) + Vector3(0, HIGH * 4.0 * share * (1.0 - share), 0)
	Cast.lay(_lost, middle, lerpf(PI * 0.5 - 0.6, STICKS - TAU, share), SMALL)
	if passes(WHIRLS, gone, dt):
		canyon.crumble(Vector3(from.x + LANDS.x, 0, 0.4), 0.6, 4, true)


func _dash(glide: bool) -> void:
	const FROM := 3.6
	const TO := -1.6
	var ends := -FROM if glide else TO
	var beat := fposmod(since, 2.8)
	if beat < 0.4:
		_ask(HOME + Vector3(FROM, 0, 0), SMALL)
	elif beat < 0.6:
		_ask(HOME + Vector3(lerpf(FROM, TO, (beat - 0.4) / 0.2), 0, 0), SMALL, Act.DASH)
	elif beat < 0.95 and glide:
		_ask(HOME + Vector3(lerpf(TO, ends, ease((beat - 0.6) / 0.35, 0.4)), 0, 0), SMALL, Act.SLIDE)
	elif beat < 2.2:
		_ask(HOME + Vector3(ends, 0, 0), SMALL)
	else:
		_ask(HOME + Vector3(lerpf(ends, FROM, (beat - 2.2) / 0.6), 0, 0), SMALL, Act.RUN, 1.0)


# Dashes up to a prize and then down out of the fall. Without the rule a dash only gets under it.
func _dash_up(any_way: bool) -> void:
	const FROM := Vector2(2.67, 0)
	const LOOP := 3.2
	const TAKES := 0.71
	const NEXT := 2.5
	# Until when, what they do, and where they are by then.
	const WAYS := [
		[0.5, Act.IDLE, FROM], [0.75, Act.DASH, Vector2(0.17, 2.5)], [0.95, Act.FALL, Vector2(-0.1, 1.9)],
		[1.06, Act.DASH, Vector2(-0.1, 0)], [1.2, Act.LAND, Vector2(-0.1, 0)], [2.3, Act.IDLE, Vector2(-0.1, 0)],
		[2.8, Act.RUN, FROM], [LOOP, Act.IDLE, FROM],
	]
	const LEVEL := [
		[0.5, Act.IDLE, FROM], [0.7, Act.DASH, Vector2(-1.5, 0)], [2.2, Act.IDLE, Vector2(-1.5, 0)], [2.8, Act.RUN, FROM],
		[LOOP, Act.IDLE, FROM],
	]
	var steps := WAYS if any_way else LEVEL
	var beat := fposmod(since, LOOP)
	var i := steps.find_custom(func(step: Array) -> bool: return beat < step[0])
	var act: Act = steps[i][1]
	var from: Vector2 = steps[i - 1][2]
	var to: Vector2 = steps[i][2]
	var began: float = steps[i - 1][0] if i else 0.0
	var spot := from.lerp(to, (beat - began) / (steps[i][0] - began))
	var actor := _ask(HOME + Vector3(spot.x, spot.y, 0), TINY, act, 1.0 if act == Act.RUN else -1.0)
	if act == Act.DASH:
		actor.aim = Vector2(to.x - from.x, from.y - to.y).normalized()
	# The hand that gets it is as far up as it is to the left.
	var hand := HOME + Vector3(spot.x - 1.47, spot.y + 3.2, 0.6)
	if _gift.offer(HOME + Vector3(-0.9, 5.3, 0.6), hand, beat - TAKES if any_way else -1.0, beat - NEXT):
		if Bindings.swords:
			_kit = [Gift.PERK]
		else:
			_wears = Gift.SUIT


# Jumps at a wall. With the rule it holds on, climbs a bit and slides, and without it it kicks off.
func _climb(grip: bool) -> void:
	_pillar.up = true
	var start := HOME + Vector3(2, 0, 0)
	var hold := HOME + Vector3(WALL + 0.8, 0.7, 0)
	var lets_go := 2.2 if grip else 0.86
	var beat := fposmod(since, lets_go + 1.3)
	var back := (beat - lets_go) / 0.4
	if beat < 0.5 or back >= 1.0:
		_ask(start, SMALL)
	elif beat < 0.76:
		_ask(start.lerp(hold, (beat - 0.5) / 0.26), SMALL, Act.LEAP)
	elif back >= 0.0:
		_ask(hold.lerp(start, back) + Vector3(0, 4.8 * back * (1.0 - back), 0), SMALL, Act.LEAP if back < 0.5 else Act.FALL, 1.0)
	elif grip:
		var climbed := 1.4 * (smoothstep(0.76, 1.04, beat) - smoothstep(1.3, 2.2, beat))
		_ask(hold + Vector3(0, climbed, 0), SMALL, Act.CLING).model.figure.climb = beat - 0.76
	else:
		_ask(hold, SMALL, Act.KICK)


# Throws the empty gun away, winds up and punches.
func _punch(on: bool, dt: float) -> void:
	const FAR := 1.5
	var beat := fposmod(since, 2.7)
	if not on or beat < 1.0 or beat >= 2.3:
		_ask(HOME, SMALL)
	elif beat < 1.28:
		_ask(HOME, SMALL).model.windup = (beat - 1.0) / 0.28
	elif beat < 1.4:
		_ask(HOME - Vector3(FAR * (beat - 1.28) / 0.12, 0, 0), SMALL, Act.LUNGE)
	elif beat < 2.0:
		_ask(HOME - Vector3(FAR, 0, 0), SMALL)
	else:
		_ask(HOME - Vector3(FAR * (2.3 - beat) / 0.3, 0, 0), SMALL, Act.RUN, 1.0)
	if on:
		var model := cast.hire(0).model
		if passes(0.4, beat, dt):
			model.throw()
		model.figure.armed = 0.0 if beat >= 0.4 and beat < 2.3 else 1.0


# Jumps, tucks its legs in and comes down with both boots.
func _stomp(on: bool, dt: float) -> void:
	const UP := 2.9
	var beat := fposmod(since, 2.3)
	var act := Act.IDLE
	var up := 0.0
	if beat >= 0.3 and beat < 0.65:
		act = Act.LEAP
		up = sin((beat - 0.3) / 0.35 * PI * 0.5)
	elif on and beat >= 0.65 and beat < 0.8:
		act = Act.TUCK
		up = 1.0
	elif on and beat >= 0.8 and beat < 0.92:
		act = Act.BOOTS
		up = (0.92 - beat) / 0.12
	elif not on and beat >= 0.65 and beat < 1.0:
		act = Act.FALL
		up = 1.0 - pow((beat - 0.65) / 0.35, 2.0)
	elif beat >= 0.92 and beat < 1.15:
		act = Act.LAND
	if on and passes(0.92, beat, dt):
		canyon.crumble(Vector3(HOME.x, 0, 0.4), 2.0, 8, true)
	_ask(HOME + Vector3(0, UP * up, 0), SMALL, act)


# One is out, the other kneels down and helps them up.
func _come_home(on: bool) -> void:
	const APART_BY := 1.9
	var beat := fposmod(since, 4.0)
	_others = [2]
	var act := Act.IDLE
	if on and beat >= 1.6:
		act = Act.KNEEL if beat < 2.5 else Act.WIN
	cast.ask(2, place, HOME - Vector3(APART_BY, 0, 0), SMALL, act, 1.0)
	if not on or beat < 0.6 or beat >= 2.0:
		_ask(HOME + Vector3(APART_BY, 0, 0), SMALL, Act.WIN if on and beat >= 2.6 else Act.IDLE)


# Dashes straight at a shot. With the rule the fighter ends up with both hands on it, and then it flies back.
# Without it the fighter dashes right through.
func _send_back(on: bool) -> void:
	const FROM := 2.6
	const STARTS := 0.77
	const MEETS := 0.9
	const SENDS := 1.26
	const CATCHES := 0.5
	var ends := CATCHES if on else -2.2
	var stops := MEETS if on else 1.07
	var beat := fposmod(since, 2.8)
	if beat < STARTS:
		_ask(HOME + Vector3(FROM, 0, 0), SMALL)
	elif beat < stops:
		_ask(HOME + Vector3(remap(beat, STARTS, stops, FROM, ends), 0, 0), SMALL, Act.DASH)
	elif on and beat < SENDS:
		_ask(HOME + Vector3(ends, 0, 0), SMALL, Act.CATCH)
	elif beat < 2.3:
		_ask(HOME + Vector3(ends, 0, 0), SMALL)
	else:
		_ask(HOME + Vector3(lerpf(ends, FROM, (beat - 2.3) / 0.5), 0, 0), SMALL, Act.RUN, 1.0)
	var at := Cast.hands(HOME + Vector3(CATCHES, 0, 0), SMALL, Vector2.LEFT)
	if beat < MEETS:
		at.x -= (MEETS - beat) * 14.0
		if at.x > PANEL:
			bolts.hold(0, at, 1.0, 0.85)
	elif on:
		var gone := maxf(0.0, beat - SENDS) * 12.0
		if at.x - gone > PANEL:
			bolts.send_back(0, at, -1.0, SMALL / Cast.PIXELS, (beat - MEETS) / (SENDS - MEETS), gone)


# One is out, points out of the grave, climbs out as a zombie and pounces on the other. That one is out instead, and
# the zombie is itself again.
func _rise(on: bool, dt: float) -> void:
	const APART_BY := 2.1
	const SHORT := 1.0
	const UP := 1.9
	const OUT := 0.7
	const RISES := 1.0
	const LEAPS := 1.9
	const LANDS := 2.25
	const REARS := 2.5
	const POUNCES := 2.9
	const BITES := 3.06
	const TURNS := 4.2
	const LASTS := 4.7
	var beat := fposmod(since, LASTS)
	var here := HOME + Vector3(APART_BY, 0, 0)
	var there := HOME - Vector3(APART_BY, 0, 0)
	var short := HOME + Vector3(SHORT, 0, 0)
	_others = [2]
	if not on or beat < BITES:
		cast.ask(2, place, there, SMALL, Act.IDLE, 1.0)
	if not on or beat < OUT:
		_ask(here, SMALL)
	elif beat >= RISES and beat < LEAPS:
		# It comes up right there, not from the wings.
		var hand := _ask(here, SMALL)
		hand.share = 1.0
		hand.landed = INF
		hand.rises = beat - RISES
		hand.aim = Vector2(-0.7, -0.7)
	elif beat >= LEAPS and beat < LANDS:
		var gone := (beat - LEAPS) / (LANDS - LEAPS)
		_ask(here.lerp(short, gone) + Vector3(0, UP * sin(gone * PI), 0), SMALL, Act.LEAP if gone < 0.5 else Act.FALL)
	elif beat >= LANDS and beat < POUNCES:
		_ask(short, SMALL, Act.LAND if beat < LANDS + 0.12 else Act.IDLE).model.rear = clampf((beat - REARS) / 0.22, 0.0, 1.0)
	elif beat >= POUNCES and beat < BITES:
		_ask(short.lerp(there, (beat - POUNCES) / (BITES - POUNCES)), SMALL, Act.DASH)
	elif beat >= BITES and beat < TURNS:
		_ask(there, SMALL, Act.WIN if beat >= BITES + 0.25 else Act.LAND)
	elif beat >= TURNS:
		_ask(there.lerp(here, (beat - TURNS) / (LASTS - TURNS)), SMALL, Act.RUN, 1.0)
	cast.hire(0).model.undead = on and beat >= LEAPS and beat < BITES
	if on and (passes(RISES, beat, dt) or passes(LEAPS, beat, dt)):
		canyon.crumble(Vector3(here.x, 0, 0.4), 2.0, 8, true)


# One is out, and where its number was, the switch between the next two guns opens. The winner celebrates and waits, and then
# both get the one that's lit.
func _choose(on: bool, mask: int, dt: float) -> void:
	const FIRES := 0.5
	const OUT := 0.65
	const GONE := 1.15
	const CHEERS := 1.7
	const FLICKS := 1.9
	const EACH := 0.5
	const MANY := 3
	const GIVES := 3.35
	const GIVEN := 3.75
	const LASTS := 5.1
	var pool := _pool(mask)
	# Nobody can choose from a single gun, so the plain one joins it.
	if pool.size() == 1:
		pool.append(0)
	on = on and pool
	var beat := fposmod(since, LASTS)
	var lap := int(since / LASTS)
	var here := HOME - Vector3(4.57, 0, 0)
	var there := HOME + Vector3(3.98, 0, 0)
	_others = [2]
	cast.ask(2, place, here, TINY, Act.WIN if on and beat >= OUT + 0.1 and beat < CHEERS else Act.IDLE, 1.0)
	if not on or beat < OUT or beat >= GIVES:
		_ask(there, TINY)
	elif beat < GONE:
		# Right out of the picture.
		var gone := (beat - OUT) / (GONE - OUT)
		_ask(there + Vector3(9.0 * gone, 3.0 * sin(gone * PI * 0.8), 0), TINY, Act.KO)
	if not on:
		return
	if passes(FIRES, beat, dt):
		var star := cast.hire(2).model
		star.fire()
		bolts.fire(star.transform * star.muzzle(), 1.0, 1.0, Bolts.SPEED, 4.4)
	var guns: Array[int] = [pool[lap * 2 % pool.size()], pool[(lap * 2 + 1) % pool.size()]]
	_wears = guns[1] if beat >= GIVEN else pool[(lap * 2 - 1) % pool.size()] if lap else 0
	_both_wear = _wears
	_stones[2] = Vector2(907, SWITCH.y)
	if beat < OUT or (beat >= GIVEN and cast.there(0)):
		_stones[0] = Vector2(1146, SWITCH.y)
	_open = clampf(minf(beat - OUT, GIVEN - beat) / Switch.OPEN, 0.0, 1.0)
	if _open == 0.0:
		_switch.side = 0.0
		return
	if guns != _guns:
		_guns = guns
		_switch.load_guns(guns, dt == 0.0)
	_switch.tick(dt)
	var flicks := clampi(floori((beat - FLICKS) / EACH) + 1, 0, MANY)
	_switch.side = move_toward(_switch.side, flicks % 2, dt / Switch.FLICK)
	_switch.from = (Canyon.ORIGIN + Vector2(there.x * Cast.PIXELS, TINY * -0.5) - SWITCH) / SIZE
	_switch.flown = minf(1.0, (beat - OUT) / Switch.FLY)
	_heat = clampf(1.0 - (beat - FLICKS - (flicks - 1) * EACH) / PRESS, 0.0, 1.0) if flicks else 0.0
	if beat >= GIVES:
		var share := (beat - GIVES) / (GIVEN - GIVES)
		var lit := SWITCH + Vector2((Switch.PLATE.x + Switch.GAP) * 0.5 * SIZE, 0)
		for way: int in [-1, 1]:
			var chest := Canyon.ORIGIN + Vector2((here if way < 0 else there).x * Cast.PIXELS, TINY * -0.55)
			_gifts.append((lit + Vector2(way * 25.0, 0)).lerp(chest, share * share) - Vector2(0, 50.0 * sin(share * PI)))


# Throws the gold to a teammate, who throws it back, and then at a rival's head. It bounces on past them in a high arc,
# and whoever threw it has to run for it. Without the rule nobody can do anything with it but hold it.
func _throw_gold(on: bool, dt: float) -> void:
	const FLIES := 0.2
	# When it flies to the teammate and back, when it flies at the rival, and when it comes down again.
	const PASSES := 1.2
	const ANSWERS := 2.1
	const HURLS := 4.1
	const HITS := HURLS + FLIES
	const LANDS := HITS + 0.95
	# When the teammate makes room for the rival, and when they're back.
	const LEAVES := 2.6
	const COMES := 2.95
	const RETURNS := 6.0
	const LASTS := 6.7
	# When it's run for, and when it's brought back. Each takes this long.
	const CHASES := HITS + 0.2
	const HOMEWARD := LANDS + 0.35
	const RUNS := 0.7
	# Who has it in their arms, from when and until when.
	const ARMS := [[0, -1.0, PASSES], [2, PASSES + FLIES, ANSWERS], [0, ANSWERS + FLIES, HURLS], [0, LANDS, LASTS + 1.0]]
	# How long it takes to take it back over the head, and how long it stays there.
	const HEAVES := 0.28
	const AIMS := 0.08
	const OUT := 0.6
	var beat := fposmod(since, LASTS) if on else 0.0
	var here := HOME - Vector3(3.6, 0, 0)
	var rival := HOME + Vector3(1.5, 0, 0)
	var mate := HOME + Vector3(3.3, 0, 0)
	var far := HOME + Vector3(4.9, 0, 0)
	_others = [1, 2]
	if beat < LEAVES or beat >= RETURNS:
		cast.ask(2, place, mate, TINY, Act.IDLE, -1.0)
	var gone := maxf(0.0, beat - HITS) / OUT
	if beat >= COMES and gone < 1.0:
		cast.ask(1, place, rival + Vector3(10.0 * gone, 2.6 * sin(gone * PI * 0.8), 0), TINY, Act.KO if gone else Act.IDLE, -1.0)
	var away := clampf((beat - CHASES) / RUNS, 0.0, 1.0)
	var home := clampf((beat - HOMEWARD) / RUNS, 0.0, 1.0)
	var runs := fposmod(away, 1.0) > 0.0 or fposmod(home, 1.0) > 0.0
	_ask(here.lerp(far, away - home), TINY, Act.RUN if runs else Act.IDLE, -1.0 if fposmod(home, 1.0) > 0.0 else 1.0)
	for arms: Array in ARMS:
		if beat >= arms[1] and beat < arms[2]:
			_keeper = arms[0]
			_kept = beat - arms[1]
			var model := cast.hire(_keeper).model
			model.figure.armed = 0.0
			model.hefts = true
			model.windup = clampf(1.0 - (arms[2] - AIMS - beat) / HEAVES, 0.0, 1.0)
	if not on:
		return
	var bulk := TINY / Cast.PIXELS
	var head := rival + Vector3(-0.5, 2.6, 0)
	for throw: Array in [
		[PASSES, 0, Ingot.hands(here, bulk, Vector2.RIGHT, 1.0), Ingot.hands(mate, bulk, Vector2.LEFT)],
		[ANSWERS, 2, Ingot.hands(mate, bulk, Vector2.LEFT, 1.0), Ingot.hands(here, bulk, Vector2.RIGHT)],
		[HURLS, 0, Ingot.hands(here, bulk, Vector2.RIGHT, 1.0), head],
	]:
		var flown: float = beat - throw[0]
		if passes(throw[0], beat, dt):
			cast.hire(throw[1]).model.throw()
		if flown >= 0.0 and flown < FLIES + Ingot.TRAILS:
			_ingot.fly(throw[1], throw[2], throw[3], flown, FLIES, bulk)
	if beat >= HITS and beat < LANDS:
		var share := (beat - HITS) / (LANDS - HITS)
		var at := head.lerp(Ingot.hands(far, bulk, Vector2.RIGHT), share)
		_ingot.lay(at + Vector3(0, 18.0 * share * (1.0 - share), 0), bulk, Ingot.Gold.TUMBLE * (beat - HITS))


# What belongs in front of the scene: the numbers over their heads, the switch with what flicks it, and the chosen gun
# on its way to both.
func overlay(on: CanvasItem, key: Menu.Cap) -> void:
	if _open > 0.0:
		_switch.key = key
		if key:
			key.heat = _heat
		on.draw_set_transform(SWITCH, 0.0, Vector2.ONE * SIZE * _open)
		_switch.draw(on)
		on.draw_set_transform(Vector2.ZERO)
	if _card and _hangs > 0.0:
		var half := CARD_HALF * smoothstep(0.0, APPEARS, _hangs)
		if _still:
			Card.paint(on, _card, CARD, half, 0.0)
		else:
			Card.paint(on, _card, CARD + Vector2(0, 4.0 * sin(since * 2.4)), half, Card.share(_hangs))
	var sheet := Pen.Sheet.new(on)
	for id: int in _stones:
		Badge.put(sheet, id, _stones[id], Switch.STONE * SIZE)
	for at: Vector2 in _gifts:
		_switch.chip(sheet, at, 34.0)
	sheet.draw(on)


# One arm goes up, then the other, and a beam joins the two, who stand this far to the right and to the left of
# the spot. Returns how thick the line between their fists is.
static func both_arms(troupe: Cast, pair: Array[int], at_place: int, spot: Vector3, apart: float, tall: float, beat: float,
		on := true) -> float:
	const CALL := 0.4
	const ANSWER := 1.0
	const FIRE := 1.5
	const OVER := 1.83
	var act := Act.LUNGE if on and beat >= FIRE and beat < OVER else Act.IDLE
	for i: int in 2:
		var side := 1.0 if i == 0 else -1.0
		var model := troupe.ask(pair[i], at_place, spot + Vector3(apart * side, 0, 0), tall, act, -side).model
		var up := CALL if i == 0 else ANSWER
		if on and beat >= up and beat < OVER:
			model.arm = beat - up
			model.mate = Vector2(-side, 0)
			model.hum = clampf((beat - ANSWER) / (FIRE - ANSWER), 0.0, 1.0)
			model.beam = OVER - beat if beat >= FIRE else 0.0
	if not on or beat < CALL or beat >= OVER:
		return 0.0
	return 1.6 if beat >= FIRE else 0.4 if beat >= ANSWER else 0.25


# Draws that line. The cast has to be in its places by then.
static func join(beam: Node3D, troupe: Cast, left: int, right: int, thick: float) -> void:
	beam.visible = thick > 0.0
	if beam.visible:
		var one := troupe.hire(left).model
		var other := troupe.hire(right).model
		var from := one.transform * one.fist()
		var way := other.transform * other.fist() - from
		beam.position = from + Vector3(0, 0, 0.6)
		beam.rotation.z = atan2(way.y, way.x)
		beam.scale = Vector3(way.length(), thick, 1)


func _build_pillar() -> void:
	pillar(_pillar, canyon, Vector2(WIDE, HIGH), 420)
	_pillar.stands = HOME + Vector3(WALL - WIDE * 0.5, 0, -0.4)
	add_child(_pillar.node)


# Cuts a pillar of banded rock that rises out of the ledge.
static func pillar(riser: Lineup.Riser, scene: Canyon, size: Vector2, key: int) -> void:
	var wide := size.x / size.y * 100.0
	var outline := Letters.piece(PackedVector2Array([Vector2(0, 7), Vector2(6, 0), Vector2(wide - 5, 0), Vector2(wide, 5),
		Vector2(wide, 100), Vector2(0, 100)]))
	var layers := Plinth.BANDS.map(func(band: Array) -> Array: return [band[0] * size.y, band[1]])
	scene.add(Plinth.hew(outline, size, layers, key), Vector3.ZERO, scene.rock, riser.node)
	riser.deep = size.y + 0.5
	riser.node.visible = false


# The ring of plates that a shield is in a match.
func _build_shield() -> void:
	# They are cut for a ring 30 pixels out, like those in blow_models.gd: the outer edge, the ridge and the inner one.
	var out := [Vector2(3.6, 8.4), Vector2(4.8, 0), Vector2(3.6, -8.4)]
	var top := [Vector2(0.4, 7.6), Vector2(1.2, 0), Vector2(0.4, -7.6)]
	var low := [Vector2(-3.8, 6.8), Vector2(-2.8, 0), Vector2(-3.8, -6.8)]
	var rim := func(spot: Vector2) -> Vector3: return _in_ring(spot, 0.0)
	var ridge := func(spot: Vector2) -> Vector3: return _in_ring(spot, 3.0)
	var back := func(spot: Vector2) -> Vector3: return _in_ring(spot + Vector2(1.6 * signf(spot.x), 1.5 * signf(spot.y)), -1.0)
	var plate := Shape.new()
	for i: int in 2:
		plate.quad(back.call(low[i]), back.call(out[i]), back.call(out[i + 1]), back.call(low[i + 1]), Look.INK)
		plate.quad(rim.call(out[i]), rim.call(out[i + 1]), ridge.call(top[i + 1]), ridge.call(top[i]), Look.GOLD[0])
		plate.quad(ridge.call(top[i]), ridge.call(top[i + 1]), rim.call(low[i + 1]), rim.call(low[i]), Look.GOLD[1])
	plate.tri(rim.call(low[0]), rim.call(out[0]), ridge.call(top[0]), Look.GOLD[1])
	plate.tri(rim.call(out[2]), rim.call(low[2]), ridge.call(top[2]), Look.GOLD[2])
	var mesh := plate.mesh()
	for i: int in PLATES:
		var turn := TAU * i / PLATES
		canyon.add(mesh, Vector3(cos(turn), sin(turn), 0) * RING, canyon.rock, _shield).rotation.z = turn
	_shield.visible = false
	add_child(_shield)


static func _in_ring(spot: Vector2, high: float) -> Vector3:
	return Vector3(spot.x, spot.y, high) * RING / 30.0


func _build_beam() -> void:
	_beam = line(canyon)
	add_child(_beam)


func _build_shade() -> void:
	var soft := ShaderMaterial.new()
	soft.shader = Canyon.shader(SHADE_CODE)
	soft.set_shader_parameter(&"shade", Look.DAY.lying.shadow)
	_shade = canyon.add(Canyon.flare(1.0, Color.WHITE, 1.0), Vector3.ZERO, soft, self)
	_shade.rotation.x = -PI / 2
	_shade.visible = false


# On a canyon that lies on its back a shadow is all that says he stands on it, and not in front of a wall.
func _cast_shade() -> void:
	var lies := _lies()
	_shade.visible = lies > 0.0 and cast.hire(0).model.visible
	if _shade.visible:
		var at := cast.hire(0).model.position
		var high := clampf(at.y / ALOFT, 0.0, 1.0)
		_shade.position = Vector3(at.x, OVER, at.z)
		_shade.scale = Vector3.ONE * SHADE * lerpf(1.0, 0.62, high)
		(_shade.material_override as ShaderMaterial).set_shader_parameter(&"power", lies * lerpf(0.85, 0.4, high))


# A line one unit long and thick, for between two fists.
static func line(scene: Canyon) -> Node3D:
	var beam := Node3D.new()
	var made := Shape.new()
	for band: Array in [[0.34, -0.05, Look.GLOW], [0.16, 0.0, Look.HOT]]:
		var half: float = band[0]
		var z: float = band[1]
		made.quad(Vector3(0, -half, z), Vector3(0, half, z), Vector3(1, half, z), Vector3(1, -half, z), band[2])
	scene.add(made.mesh(), Vector3.ZERO, scene.rock, beam)
	beam.visible = false
	return beam
