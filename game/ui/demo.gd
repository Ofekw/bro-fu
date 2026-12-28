extends Node3D
## The fighter beside the settings, who acts out the rule that is chosen. Others join in where a rule
## takes more than one.

const Canyon = preload("res://game/ui/canyon.gd")
const Card = preload("res://game/view/card.gd")
const Cast = preload("res://game/ui/cast.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Gift = preload("res://game/ui/gift.gd")
const Look = preload("res://game/view/look.gd")
const Perks = preload("res://game/perks.gd")
const Rules = preload("res://game/rules.gd")
const Settings = preload("res://game/settings.gd")
const Star = preload("res://game/ui/star.gd")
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
# How far into its act a fighter is shown when nothing may move.
const POSED := 1.3
# How long a fighter stays between two times out.
const STAYS := 1.8
# When the slashes come, how often, and how long each power-up is on show. When nothing may move, it's in the middle of one.
const SLASHES := [0.0, 0.4]
const SWINGS := 1.25
const SHOWN := 2.5
# Where a card that turns the canyon hangs on screen: before his eyes. How far it reaches to each side, and how fast it's there.
const CARD := Vector2(897, 306)
const CARD_HALF := 52.0
const APPEARS := 0.12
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
# Who else is there.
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
var _shade: MeshInstance3D
var _gift := Gift.new()


func _init() -> void:
	add_child(_gift)
	add_child(_victim)
	add_child(_star)


func chores() -> Array[Callable]:
	return [_build_shade, _gift.build]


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


# After the cast's tick: the shadow under the fighter.
func follow() -> void:
	if _shade:
		_cast_shade()


func _tidy() -> void:
	settle(cast.hire(0).model)
	for id: int in _others:
		settle(cast.hire(id).model)
	_others.clear()
	_kit = []
	_card = Rules.World.NORMAL
	if _lost:
		_lost.visible = false
	twist = 0
	rise = 0.0
	_gift.visible = false


func _dress() -> void:
	cast.hire(0).model.equip(_kit, Perks.Perk.TWIN in _kit)


func _act(settings: Settings, dt: float) -> void:
	var draft := settings.draft
	var on: bool = _said[2] != "OFF"
	if settings.page == Settings.Page.PERKS:
		_show_off(settings, on)
		return
	match settings.rows()[settings.index]:
		&"tilt" when draft.tilt:
			_tip(draft.tilt == Rules.Tilt.ALWAYS, dt)
		&"restless" when on:
			twist = Rules.World.SWING
		&"disarms":
			_cut_down(not on, dt)
		&"battery":
			_drain(draft.battery)
		&"respawn":
			# Out, and back after as long as it's set to.
			if fposmod(since, draft.return_delay(Rules.Mode.SLAYER) + STAYS) < STAYS:
				_stand()
		&"flow":
			_dash(draft.flow)
		&"dash_ways":
			_dash_up(on)
		&"music_volume":
			_ask(HOME, SMALL, Act.WIN if on else Act.IDLE)
		&"effects_volume" when on:
			_slash()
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
	model.wind(-1.0)
	model.figure.armed = 1.0
	model.figure.climb = 0.0
	model.clash(INF)
	model.swing(INF)
	model.drain(1.0)
	model.rob(INF)
	model.regain(INF)
	model.beckon(0.0, Vector2.RIGHT)
	model.seize(INF, Vector2.RIGHT)


# Two slashes, again and again.
func _slash() -> void:
	var star := _ask(HOME, SMALL).model
	var beat := fposmod(since, SWINGS)
	for at: float in SLASHES:
		if beat >= at:
			star.swing(beat - at)


# What slashes at nothing do to his sword, the first of them at "first" and then one "every" so many seconds: each time it gets
# thinner, the last one puts it out, and after a while it's back. Says when it goes out.
static func waste(model: FighterModel, misses: int, first: float, every: float, beat: float) -> float:
	var dries := first + every * (misses - 1) + Sword.SLASH_TIME
	var gone := 0.0
	for i: int in misses:
		gone += clampf((beat - first - every * i - Sword.SLASH_TIME) / FighterModel.DOUSED, 0.0, 1.0)
	model.drain(1.0 - minf(1.0, gone / (misses - 1)) if misses > 1 else 1.0, beat - dries)
	return dries


# He slashes at nothing until his sword is out, and once it's back he starts again. Without a battery he never has to stop.
func _drain(misses: int) -> void:
	const BEGINS := 0.5
	const EVERY := 0.45
	const RESTS := 0.9
	var star := _ask(HOME, SMALL).model
	if not misses:
		star.swing(0.05 if _still else fposmod(since, EVERY))
		return
	var dries := BEGINS + EVERY * (misses - 1) + Sword.SLASH_TIME
	# Without motion he stands there with one that's out.
	var beat := dries + 0.3 if _still else fposmod(since, dries + Sword.OUT_TIME + RESTS)
	for i: int in misses:
		if beat >= BEGINS + EVERY * i:
			star.swing(beat - BEGINS - EVERY * i)
	waste(star, misses, BEGINS, EVERY, beat)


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
	var bro := FighterModel.bro_of(id)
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
		_kit = [Gift.PERK]


# What belongs in front of the scene: the card that turns the canyon.
func overlay(on: CanvasItem) -> void:
	if _card and _hangs > 0.0:
		var half := CARD_HALF * smoothstep(0.0, APPEARS, _hangs)
		if _still:
			Card.paint(on, _card, CARD, half, 0.0)
		else:
			Card.paint(on, _card, CARD + Vector2(0, 4.0 * sin(since * 2.4)), half, Card.share(_hangs))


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
