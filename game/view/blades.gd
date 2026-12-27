## Stand-in swords until the stage has real beams of light: lines in their owner's color over either view. In the 3D one the
## bros hold their own, and have an outline without it. Also what goes with swords: the prize that hangs on the map, and the
## light of one that blows up.
extends Node2D

const Arena = preload("res://game/arena.gd")
const Blade = preload("res://game/view/blade.gd")
const Fighter = preload("res://game/fighter.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Perks = preload("res://game/perks.gd")
const Series = preload("res://game/series.gd")
const Slopes = preload("res://game/slopes.gd")
const Sword = preload("res://game/sword.gd")
const Type = preload("res://game/ui/type.gd")
const Perk = Perks.Perk
const SPARK := 0.2
# How long an ordinary beam is, in pixels.
const LIGHT := 34.0
# How fast a double one turns in the air.
const SPIN := 22.0
# How long the light of a blast is there, how big the plate behind a prize is, and how tall the sign on it.
const FLASH := 0.16
const PLATE := 21.0
const SIGN := 31.0
# How long each of the two rings takes that run outwards from a sword somebody has pointed out, how much later the second one starts,
# how far they get, and how close to the edge of the picture they stay.
const RUNS := 0.45
const LATER := 0.16
const RINGS := Vector2(14, 64)
const EDGE := Vector2(18, 18)
# The golden sword stands in for a fifth player. How much bigger it is on its own, and the light all round it.
const GOLD := 4
const GOLDEN := Color("ffe996")
const SHINE := Color("ffb01c")
const GRAND := 1.25
# One that its owner calls shakes this fast and this far before it sets out. At the end of its way it comes up this much to
# their hand, which is higher than their middle, over this many pixels.
const SHAKES := 90.0
const SHAKE := 3.0
const UP := 28.0
const RISES := 112.0

var series: Series
var in_3d := false
# How much longer each one's sword lights up after they've called it, and where blades have just met.
var _flash: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _sparks: Array[Vector3] = []
# The same for a blade that has knocked another out of a hand, and how high up that was.
var _rings: Array[Vector4] = []
# Where something has just blown up: its middle and how far it reaches, whose it was, and how long ago.
var _blasts: Array[Array] = []
# The swords somebody has just pointed out to their partner, and how long ago.
var _pings: Dictionary[Sword, float] = {}
# Every sword that has been drawn so far, by what's on it, in which order and whose it is.
var _swords: Dictionary[int, ArrayMesh] = {}
# What flies beside one that splits, by whose it is and whether it's giant.
var _beams: Dictionary[int, ArrayMesh] = {}
var _clock := 0.0


func show_match(bout: Series) -> void:
	series = bout
	_flash.fill(0.0)
	_sparks.clear()
	_rings.clear()
	_blasts.clear()
	_pings.clear()
	if series and not series.event.is_connected(_event):
		series.event.connect(_event)
	queue_redraw()


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	match kind:
		&"whistle":
			_flash[actor] = 0.5
		&"clash", &"parry":
			_sparks.append(Vector3(at.x, at.y, SPARK))
		&"disarm":
			var lost := series.fighters[series.players.find(target)].sword
			_rings.append(Vector4(lost.pos.x, lost.pos.y, lost.height, SPARK))
		&"boom":
			_blasts.append([Vector3(at.x, at.y, value), actor, 0.0])
		&"ping":
			_flash[target] = 0.5
			var partner := series.fighters[series.players.find(target)]
			for sword: Sword in [partner.sword, partner.other]:
				if sword and not sword.in_hand():
					_pings[sword] = 0.0
		&"map":
			_blasts.clear()
			_pings.clear()


func _process(dt: float) -> void:
	if not series:
		return
	_clock += dt
	for i: int in _flash.size():
		_flash[i] = maxf(0.0, _flash[i] - dt)
	for i: int in range(_sparks.size() - 1, -1, -1):
		_sparks[i].z -= dt
		if _sparks[i].z <= 0.0:
			_sparks.remove_at(i)
	for i: int in range(_rings.size() - 1, -1, -1):
		_rings[i].w -= dt
		if _rings[i].w <= 0.0:
			_rings.remove_at(i)
	for i: int in range(_blasts.size() - 1, -1, -1):
		_blasts[i][2] += dt
		if _blasts[i][2] >= FLASH:
			_blasts.remove_at(i)
	for sword: Sword in _pings.keys():
		_pings[sword] += dt
		if _pings[sword] >= RUNS + LATER or sword.in_hand():
			_pings.erase(sword)
	queue_redraw()


func _draw() -> void:
	if not series or not series.rules.swords:
		return
	var stage := series.arena
	var zoom := stage.view.get_scale().y
	if series.perks:
		_offer(stage, series.perks.prize)
		for fuse: Perks.Fuse in series.perks.fuses:
			# A ring for how far it'll reach, closing in on the moment it goes off.
			var tint := _color(fuse.sword.by)
			var middle := _show(stage, fuse.at, fuse.sword.height)
			draw_arc(middle, fuse.reach * zoom, 0, TAU, 48, Color(tint, 0.9), 2.0 * zoom, true)
			draw_circle(middle, fuse.reach * zoom * (1.0 - fuse.left / fuse.whole), Color(tint, 0.35))
	for body: Fighter in series.fighters:
		if body.hp <= 0:
			continue
		if in_3d and FighterModel.bro_of(body.id) >= 0:
			pass
		elif body.sword.in_hand():
			_hold(stage, body)
		else:
			_outline(stage, body)
		if body.daze > 0.0:
			for i: int in 3:
				var turn := body.daze * 9.0 + TAU * i / 3.0
				var star := body.center() + Vector2(cos(turn) * 11.0, -24.0 * body.down + sin(turn) * 3.0)
				draw_circle(_show(stage, star, body.height), 2.5 * zoom, Color.WHITE)
	for sword: Sword in _pings:
		_point_out(stage, sword, _pings[sword])
	for sword: Sword in series.swords:
		if not sword.in_hand():
			_loose(stage, sword)
	for blast: Array in _blasts:
		# A ring right where it ends, from the first frame on. The bang itself is in blows.gd, behind everybody, because it
		# flings people about and nobody may lose sight of them.
		var size: float = blast[0].z * zoom
		var fade := 1.0 - float(blast[2]) / FLASH
		var middle := _put(stage, Vector2(blast[0].x, blast[0].y))
		draw_circle(middle, size * 0.55, Color(1, 1, 1, pow(fade, 6.0)))
		draw_arc(middle, size, 0, TAU, 48, Color(_color(blast[1]), fade), (2.0 + 10.0 * fade) * zoom, true)
		draw_arc(middle, size, 0, TAU, 48, Color(1, 1, 1, fade), (0.8 + 5.0 * fade) * zoom, true)
	for spark: Vector3 in _sparks:
		var at := Vector2(spark.x, spark.y)
		var place := _show(stage, at, stage.relief.under(at) + Slopes.HAND) if stage.tilt > 0.0 else stage.on_screen(at)
		draw_circle(place, (6.0 + (SPARK - spark.z) * 160.0) * zoom, Color(1, 1, 1, spark.z / SPARK))
	for ring: Vector4 in _rings:
		# Hollow and small, because nobody is hurt.
		draw_arc(_show(stage, Vector2(ring.x, ring.y), ring.z), (8.0 + (SPARK - ring.w) * 90.0) * zoom, 0, TAU, 32,
				Color(1, 1, 1, ring.w / SPARK), 2.5 * zoom, true)


# Where this place on the map shows. A canyon on its back lifts whatever is this many pixels above its lowest ground.
func _show(stage: Arena, at: Vector2, height: float) -> Vector2:
	return stage.on_screen(at) + stage.rise * height * stage.leant


# The same for something on the ground there. A pit doesn't count: a blast stays where it was when it tears one open.
func _put(stage: Arena, at: Vector2) -> Vector2:
	return _show(stage, at, stage.relief.at(at)) if stage.tilt > 0.0 else stage.on_screen(at)


# A prize is the sign for what it does to your sword, on a dark plate that sways a little.
func _offer(stage: Arena, prize: Perks.Prize) -> void:
	if not prize or stage.turn:
		return
	var zoom := stage.view.get_scale().y
	var grown := minf(1.0, prize.age / Perks.SHOWN)
	var pop := 1.0 + 0.5 * sin(PI * grown) * (1.0 - grown)
	var middle := _put(stage, prize.center(stage.down)) + Vector2(0, sin(_clock * 3.0) * 2.0 * zoom)
	var size := zoom * pop * lerpf(0.4, 1.0, grown)
	draw_circle(middle, (PLATE + 2.5) * size, Look.PAPER)
	draw_circle(middle, PLATE * size, Look.INK)
	draw_set_transform(middle, 0, Vector2.ONE * size)
	Type.draw(self, Icon.perk(prize.perk), Vector2(0, -SIGN * 0.5), SIGN, Look.PAPER, Type.MID)
	draw_set_transform(Vector2.ZERO)


# The one in their right hand, and the other one behind them in their left.
func _hold(stage: Arena, body: Fighter) -> void:
	var sword := body.sword
	var up := Vector2(0.55 * body.facing, -0.83 * body.down)
	if body.other and body.other.in_hand():
		_carry(stage, body, body.center() + Vector2(body.facing * -8.0, 2.0 * body.down), Vector2(-up.x, up.y), -1.0)
	if body.drawn > 0.0:
		_carry(stage, body, body.center() - body.aim * 14.0 * body.drawn, body.aim)
		return
	if sword.state != Sword.State.SLASH:
		_carry(stage, body, body.center() + Vector2(body.facing * 6.0, 2.0 * body.down), up)
		return
	# It comes round from behind their shoulder and stays out there for a moment.
	var side := (signf(body.swing.x) if absf(body.swing.x) > 0.1 else float(body.facing)) * body.down
	var arc := minf(sword.arc, PI)
	var done := clampf(sword.age / Sword.LANDS, 0.0, 1.0)
	var from := body.swing.angle() - arc * side
	var now := from + 2.0 * arc * side * done
	if done > 0.1:
		var middle := _show(stage, body.center(), body.height)
		var fade := Color(_color(GOLD if sword.golden else body.id), 0.45 * clampf(1.0 - sword.age / Sword.SLASH_TIME, 0.0, 1.0))
		var inner := sword.reach * 0.45
		for i: int in 12:
			var one := Vector2.from_angle(lerpf(from, now, i / 12.0))
			var two := Vector2.from_angle(lerpf(from, now, (i + 1) / 12.0))
			var corners := PackedVector2Array([one * sword.reach, two * sword.reach, two * inner, one * inner])
			for k: int in corners.size():
				corners[k] = middle + stage.view.basis_xform(corners[k])
			draw_primitive(corners, [fade, fade, fade, fade], [])
	var way := Vector2.from_angle(now)
	_carry(stage, body, body.center() + way * maxf(4.0, sword.reach - LIGHT * _length(body.kit)), way)


# A sword that starts here and points this way. What's in their other hand is the mirror image, and so is whoever turns round.
func _carry(stage: Arena, body: Fighter, grip: Vector2, way: Vector2, side := 1.0) -> void:
	var place := Transform2D(way.angle(), Vector2(1, side * body.facing * body.down) * LIGHT * stage.view.get_scale().y, 0,
		_show(stage, grip, body.height))
	draw_mesh(_sword(body.kit, GOLD if body.sword.golden else body.id), null, place)


# One that's out of their hand: in the air, or stuck with its point in the rock.
func _loose(stage: Arena, sword: Sword) -> void:
	var kit: Array = series.perks.looks(sword) if series.perks and sword.owner >= 0 else []
	var zoom := stage.view.get_scale().y
	if sword.spare:
		var tail := _show(stage, sword.pos, sword.height) - sword.way * _length(kit) * Perks.PRONG * 0.5 * LIGHT * zoom
		draw_mesh(_beam(kit, sword.owner), null, Transform2D(sword.way.angle(), Vector2.ONE * LIGHT * zoom, 0, tail))
		return
	var spins := sword.hot and Perk.DOUBLE in kit
	var way := sword.way.rotated(sword.age * SPIN) if spins else sword.way
	var size := LIGHT * zoom * (GRAND if sword.golden else 1.0 + _flash[sword.owner])
	# Its middle is halfway along everything there is of it.
	var from := -Blade.HILT * 0.5 if Perk.DOUBLE in kit else (_length(kit) - Blade.HILT) * 0.5
	if sword.golden:
		_shine(_show(stage, sword.pos, sword.height), zoom)
	draw_mesh(_sword(kit, GOLD if sword.golden else sword.owner, sword.hot or sword.state != Sword.State.FLYING), null,
		Transform2D(way.angle(), Vector2.ONE * size, 0, _show(stage, _place(stage, sword), sword.height) - way * from * size))


# Where one that's out of their hand shows on the map, if its owner is calling it.
func _place(stage: Arena, sword: Sword) -> Vector2:
	var at := sword.pos + sword.way.orthogonal() * sin(_clock * SHAKES) * SHAKE * sword.tug
	if sword.called and sword.hot:
		var body := series.fighters[series.players.find(sword.owner)]
		var left := stage.delta(sword.pos, body.center()).length() - sword.length * 0.5 - Sword.PALM
		at.y -= UP * body.down * (1.0 - stage.leant) * (1.0 - smoothstep(0.0, RISES, left))
	return at


# Its rings are at the edge of the picture if it's further out on that side.
func _point_out(stage: Arena, sword: Sword, since: float) -> void:
	var zoom := stage.view.get_scale().y
	var middle := _show(stage, sword.pos, sword.height).clamp(EDGE, Arena.SCREEN - EDGE)
	for late: float in [0.0, LATER]:
		var share := (since - late) / RUNS
		if share <= 0.0 or share >= 1.0:
			continue
		var left := (1.0 - share) * (1.0 - share)
		for layer: Array in [[Look.INK, 10.0], [_color(sword.owner), 5.0]]:
			draw_arc(middle, lerpf(RINGS.y, RINGS.x, left) * zoom, 0, TAU, 40, Color(layer[0], sqrt(left)), layer[1] * lerpf(0.4, 1.0, left) * zoom, true)


# Everybody has to see where the golden one is: it glows, and rays turn slowly round it.
func _shine(middle: Vector2, zoom: float) -> void:
	var swell := 1.0 + 0.12 * sin(_clock * 5.0)
	for far: float in [34.0, 25.0, 17.0]:
		draw_circle(middle, far * swell * zoom, Color(SHINE, 0.2))
	for i: int in 8:
		var way := Vector2.from_angle(_clock * 0.7 + TAU * i / 8.0)
		var far := (44.0 if i % 2 else 34.0) * swell * zoom
		var side := way.orthogonal() * 4.0 * zoom
		draw_primitive(PackedVector2Array([middle + side, middle + way * far, middle - side]),
			[Color(GOLDEN, 0.7), Color(GOLDEN, 0.0), Color(GOLDEN, 0.7)], [])


static func _length(kit: Array) -> float:
	return (Blade.GIANT.x if Perk.GIANT in kit else 1.0) * (Blade.HALF if Perk.DOUBLE in kit else 1.0)


# One that isn't hot only falls, and hurts nobody.
func _sword(kit: Array, id: int, hot := true) -> ArrayMesh:
	# Never 0, or the first player's would be the same as somebody else's with one power-up less.
	var key := (id + 1) << 1 | int(hot)
	for perk: int in kit:
		key = key << 4 | perk + 1
	if key not in _swords:
		_swords[key] = Blade.flat(kit, _color(id), hot)
	return _swords[key]


func _beam(kit: Array, id: int) -> ArrayMesh:
	var key := id << 1 | int(not kit.is_empty())
	if key not in _beams:
		_beams[key] = Blade.beam(kit, _color(id))
	return _beams[key]


# Whoever is without theirs can be seen from afar.
func _outline(stage: Arena, body: Fighter) -> void:
	var middle := _show(stage, body.center(), body.height)
	var line := PackedVector2Array()
	for i: int in 25:
		line.append(middle + stage.view.basis_xform(Vector2.from_angle(TAU * i / 24.0) * Vector2(13, 22)))
	draw_polyline(line, _color(body.id), 2.5 * stage.view.get_scale().y, true)


func _color(id: int) -> Color:
	return GOLDEN if id == GOLD else Look.CREW[id][0]
