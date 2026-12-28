## Stand-in swords until the stage has real beams of light: lines in their owner's color over either view. In the 3D one the
## bros hold their own, and have an outline without it. Also what goes with swords: the prize that hangs on the map, and the
## light of one that blows up.
extends Node2D

const Arena = preload("res://game/arena.gd")
const Blade = preload("res://game/view/blade.gd")
const Fighter = preload("res://game/fighter.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Perks = preload("res://game/perks.gd")
const Rules = preload("res://game/rules.gd")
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
# A prize for the canyon is a square card with a small mesa on it, and all of it turns the way the canyon will. How far it is from its
# middle to each side, how wide its rim is, and its tone, the one of the big words. It stands there, turns, stays that way and goes
# back, and that takes this long. Then from how far away that's seen, in halves of the card, how many degrees over it is on its back,
# and what the mesa is made of.
const CARD := 22.0
const RIM := 4.0
const CARD_TONE := Color("b7a2ff")
const WAITS := 0.7
const TURNS := 0.6
const HOLDS := 0.8
const RETURNS := 0.35
const VIEW := 3.0
const LYING := 56.0
const MESA: Array[Rect2] = [Rect2(-0.76, 0.08, 0.5, 0.7), Rect2(0.24, 0.08, 0.5, 0.7), Rect2(-0.54, -0.34, 1.08, 0.48), Rect2(-0.2, -0.72, 0.54, 0.44)]
# The golden sword stands in for a fifth player. How much bigger it is on its own, and the light all round it.
const GOLD := 4
const GOLDEN := Color("ffe996")
const SHINE := Color("ffb01c")
const GRAND := 1.25
# One that its owner calls shakes this fast and this far before it sets out. At the end of its way it comes up this much to
# their hand, which is higher than their middle, or than their feet while the canyon lies, over this many pixels.
const SHAKES := 90.0
const SHAKE := 3.0
const UP := Vector2(28.0, 41.0)
const RISES := 112.0
# A line of light draws it in, from its hilt to their palm: how thick its dark edge, its color and its white core are at the sword and
# at the palm.
const LINE: Array[Vector2] = [Vector2(10.0, 4.5), Vector2(6.0, 2.0), Vector2(2.5, 0.8)]
# Whoever winds up for a throw sees the first stretch of its way: a dot of light every so many pixels from this one on, for this
# share of the way until it's back where they aim. How big the first and the last of them are, and the dark edge round them.
const DOT_GAP := 22.0
const DOT_FIRST := 2
const DOT_SHARE := 0.55
const DOTS := Vector2(4.2, 2.2)
const DOT_EDGE := 1.6

var series: Series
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
		if body.hp > 0 and body.daze > 0.0:
			for i: int in 3:
				var turn := body.daze * 9.0 + TAU * i / 3.0
				var star := body.center() + Vector2(cos(turn) * 11.0, -24.0 * body.down + sin(turn) * 3.0)
				draw_circle(_show(stage, star, body.height), 2.5 * zoom, Color.WHITE)
	if series.rules.arc:
		for body: Fighter in series.fighters:
			if body.hp > 0 and body.sword.in_hand() and body.drawn * Fighter.WIND_TIME > Fighter.TAP and series.controls.seats[body.id].used:
				_show_way(stage, body)
	for sword: Sword in _pings:
		_point_out(stage, sword, _pings[sword])
	for sword: Sword in series.swords:
		if not sword.in_hand():
			_draw_in(stage, sword)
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


# A prize is the sign for what it does to your sword, on a dark plate that sways a little. One for the canyon is a card.
func _offer(stage: Arena, prize: Perks.Prize) -> void:
	if not prize or stage.turn:
		return
	var zoom := stage.view.get_scale().y
	var grown := minf(1.0, prize.age / Perks.SHOWN)
	var pop := 1.0 + 0.5 * sin(PI * grown) * (1.0 - grown)
	var middle := _put(stage, prize.center(stage.down)) + Vector2(0, sin(_clock * 3.0) * 2.0 * zoom)
	var size := zoom * pop * lerpf(0.4, 1.0, grown)
	if prize.world:
		_show_card(stage, prize, middle, size)
		return
	draw_circle(middle, (PLATE + 2.5) * size, Look.PAPER)
	draw_circle(middle, PLATE * size, Look.INK)
	draw_set_transform(middle, 0, Vector2.ONE * size)
	Type.draw(self, Icon.perk(prize.perk), Vector2(0, -SIGN * 0.5), SIGN, Look.PAPER, Type.MID)
	draw_set_transform(Vector2.ZERO)


# The card does what the canyon is about to do. If that has turned already, it turns back.
func _show_card(stage: Arena, prize: Perks.Prize, middle: Vector2, size: float) -> void:
	var stays := WAITS + TURNS + HOLDS
	var now := fmod(prize.age, stays + RETURNS)
	var share := smoothstep(WAITS, WAITS + TURNS, now) - smoothstep(stays, stays + RETURNS, now)
	if stage.world == prize.world:
		share = 1.0 - share
	# It can only roll the way its other side has grown.
	var grown := stage.ground.tipped if stage.ground.tipped or not stage.far else stage.far.ground.tipped
	var way := grown if grown else stage.way
	var rim := PackedVector2Array()
	for part: Rect2 in [Rect2(-1, -1, 2, 2)] + MESA:
		var corners := PackedVector2Array()
		for corner: Vector2 in [part.position, Vector2(part.end.x, part.position.y), part.end, Vector2(part.position.x, part.end.y)]:
			corners.append(middle + _turned(corner, prize.world, share, way) * CARD * size)
		var tone := Look.INK if rim else CARD_TONE
		draw_primitive(corners, [tone, tone, tone, tone], [])
		if not rim:
			rim = corners + corners.slice(0, 1)
	draw_polyline(rim, Look.INK, RIM * size, true)


# Where a point of the card shows once it has turned this much. A swing turns it like a door, a roll tips it over that way, and TILT
# lays it on its back, away from whoever looks at it.
static func _turned(spot: Vector2, effect: Rules.World, share: float, way: int) -> Vector2:
	match effect:
		Rules.World.SWING:
			var over := PI * share
			return Vector2(spot.x * cos(over), spot.y) * VIEW / (VIEW + spot.x * sin(over) * way)
		Rules.World.ROLL:
			return spot.rotated(PI * 0.5 * share * way)
		_:
			var over := deg_to_rad(LYING) * share
			return Vector2(spot.x, spot.y * cos(over)) * VIEW / (VIEW - spot.y * sin(over))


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
		Transform2D(way.angle(), Vector2.ONE * size, 0, _spot(stage, sword) - way * from * size))


# Where one that's out of their hand shows, if its owner is calling it.
func _spot(stage: Arena, sword: Sword) -> Vector2:
	var spot := _show(stage, sword.pos + sword.way.orthogonal() * sin(_clock * SHAKES) * SHAKE * sword.tug, sword.height)
	if sword.called and sword.hot:
		var body := series.fighters[series.players.find(sword.owner)]
		var left := stage.delta(sword.pos, body.center()).length() - sword.length * 0.5 - Sword.PALM
		spot += _up(stage, body) * (1.0 - smoothstep(0.0, RISES, left))
	return spot


# Where a throw would go if they let go of it now.
func _show_way(stage: Arena, body: Fighter) -> void:
	var zoom := stage.view.get_scale().y
	var wound := body.wound()
	var how := series.sets_out(body, body.aim, wound)
	var pace := how.length()
	var high := body.height - stage.relief.at(body.center()) + Slopes.HAND if stage.lies else 0.0
	var steps := int(pace * body.sword.lasts(wound, high) * DOT_SHARE / DOT_GAP)
	var way := body.sword.path(body.center(), how, DOT_GAP / pace, steps, high, body.hand_level())
	var tint := (GOLDEN if body.sword.golden else _color(body.id)).lerp(Color.WHITE, 0.25)
	for i: int in range(DOT_FIRST, way.size()):
		var at := Vector2(way[i].x, way[i].y)
		var spot := _show(stage, at, stage.relief.at(at) + way[i].z) if stage.lies else stage.on_screen(at)
		var size := lerpf(DOTS.x, DOTS.y, float(i) / steps) * zoom
		draw_circle(spot, size + DOT_EDGE * zoom, Look.INK, true, -1.0, true)
		draw_circle(spot, size, tint, true, -1.0, true)


# How much higher than their middle somebody's hands show, or than their feet while the canyon lies.
func _up(stage: Arena, body: Fighter) -> Vector2:
	return Vector2(0, -lerpf(UP.x * body.down, UP.y, stage.leant) * stage.view.get_scale().y)


# A line of light runs from the palm of whoever calls their sword to its hilt and draws it in. While they only just hold the button
# it reaches out for it. So everybody sees whose it is, and whoever is in between that it's coming.
func _draw_in(stage: Arena, sword: Sword) -> void:
	var share := float(sword.hot) if sword.called else sword.tug
	if share <= 0.0 or sword.spare or sword.golden:
		return
	var body := series.fighters[series.players.find(sword.owner)]
	var zoom := stage.view.get_scale().y
	var hilt := _spot(stage, sword) - sword.way * sword.length * 0.5 * zoom
	var shoulder := _show(stage, body.center(), body.height) + _up(stage, body)
	# It comes the shortest way. If that goes over the edge of the map, this is where they'd be on its side of that, and it shows on both.
	var way := stage.view.basis_xform(stage.delta(sword.pos, body.center())) + stage.rise * (body.height - sword.height) * stage.leant
	var beyond := _show(stage, sword.pos, sword.height) + way + _up(stage, body)
	_line(hilt, beyond, share, zoom, _color(sword.owner))
	if beyond.distance_to(shoulder) > 1.0:
		_line(hilt + shoulder - beyond, shoulder, share, zoom, _color(sword.owner))


func _line(hilt: Vector2, shoulder: Vector2, share: float, zoom: float, tint: Color) -> void:
	var out := (hilt - shoulder).normalized()
	var palm := shoulder + out * Sword.PALM * zoom
	var reach := (hilt - palm).dot(out) * share
	if reach <= 0.0:
		return
	var end := palm + out * reach
	var aside := out.orthogonal() * 0.5 * zoom
	for i: int in LINE.size():
		var color: Color = [Look.INK, tint, Color.WHITE][i]
		var faint := Color(color, 0.6)
		draw_primitive(PackedVector2Array([palm - aside * LINE[i].y, end - aside * LINE[i].x, end + aside * LINE[i].x, palm + aside * LINE[i].y]),
			PackedColorArray([faint, color, color, faint]), PackedVector2Array())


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


func _color(id: int) -> Color:
	return GOLDEN if id == GOLD else Look.CREW[id][0]
