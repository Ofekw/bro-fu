## Stand-in swords until the stage has real beams of light: lines in their owner's color over either view. In the 3D one the
## bros hold their own. Also what goes with swords: the prize that hangs on the map, and the light of one that blows up.
extends Node2D

const Arena = preload("res://game/arena.gd")
const Blade = preload("res://game/view/blade.gd")
const Card = preload("res://game/view/card.gd")
const Fighter = preload("res://game/fighter.gd")
const Icon = preload("res://game/ui/icons.gd")
const Lean = preload("res://game/view/lean.gd")
const Look = preload("res://game/view/look.gd")
const Perks = preload("res://game/perks.gd")
const Rays = preload("res://game/view/crew/rays.gd")
const Series = preload("res://game/series.gd")
const Slopes = preload("res://game/slopes.gd")
const Sword = preload("res://game/sword.gd")
const Type = preload("res://game/ui/type.gd")
const Perk = Perks.Perk
const SPARK := 0.2
# How long the light of two swords stays where they've crossed, how far it reaches to either side and how wide it is there, in pixels, and
# how far apart the two of them are at least, in radians. The third number is how far the flash in the middle reaches between them.
const CROSS := 0.13
const LIGHTS := Vector3(42.0, 5.5, 13.0)
const APART := 1.2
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
# As metal its light has this tone.
const PALE := Color("fff6dc")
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
const DOTS := Vector2(5.6, 3.2)
const DOT_EDGE := 1.8
# Everything stands still on the picture on which it cuts somebody, and there its light goes through them, from their hips to their
# neck. So it's drawn up to this far from where it is, and it's back on its way this much later. How high above their middle those are,
# or above their feet while the canyon lies.
const FURTHER := 48.0
const FLIES_ON := 0.1
# The rules have a sword set out from the middle of whoever throws it, but everybody looks at their fist. So that's where its hilt is
# in the picture in which it leaves, and once it has flown this many pixels it's where it really is.
const JOINS := 140.0
const HIPS := Vector2(2.0, 22.0)
const NECK := Vector2(17.0, 42.0)

var series: Series
## Where somebody's throwing fist shows in the picture, by their id.
var fist: Callable
# How much longer each one's sword lights up after they've called it, and where blades have just met.
var _flash: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _sparks: Array[Vector4] = []
# Where two in two hands have just crossed, which way each of them pointed, whose they are, and how long ago that was.
var _crosses: Array[Array] = []
# The same for a blade that has knocked another out of a hand. The third number is how high up it was, for both.
var _rings: Array[Vector4] = []
# Where something has just blown up: its middle and how far it reaches, whose it was, and how long ago.
var _blasts: Array[Array] = []
# The swords somebody has just pointed out to their partner, and how long ago.
var _pings: Dictionary[Sword, float] = {}
# The ones that have just cut somebody: how far from its place each is drawn and how much of that is left, and how much further a
# double one has turned.
var _thrusts: Dictionary[Sword, Vector3] = {}
var _turned: Dictionary[Sword, float] = {}
# How far from its place each one was drawn when it left a fist, and how fast that was.
var _leaves: Dictionary[Sword, Vector3] = {}
# Every sword that has been drawn so far, by what's on it, in which order and whose it is.
var _swords: Dictionary[int, ArrayMesh] = {}
var _metal: Dictionary[int, ArrayMesh] = {}
# What flies beside one that splits, by whose it is and whether it's giant.
var _beams: Dictionary[int, ArrayMesh] = {}
var _clock := 0.0


func show_match(bout: Series) -> void:
	series = bout
	_flash.fill(0.0)
	_sparks.clear()
	_crosses.clear()
	_rings.clear()
	_blasts.clear()
	_pings.clear()
	_thrusts.clear()
	_turned.clear()
	_leaves.clear()
	if series and not series.event.is_connected(_event):
		series.event.connect(_event)
	queue_redraw()


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	match kind:
		&"whistle":
			_flash[actor] = 0.5
		&"clash", &"parry" when kind == &"parry" or value != 1:
			_sparks.append(Vector4(at.x, at.y, series.arena.relief.under(at) + Slopes.HAND if series.arena.tilt > 0.0 else 0.0, SPARK))
		&"disarm":
			var lost := series.fighters[series.players.find(target)].sword
			_rings.append(Vector4(lost.pos.x, lost.pos.y, lost.height, SPARK))
		&"ko":
			if series.how == &"sword":
				for sword: Sword in series.swords:
					if sword.hot and sword.by == actor and sword.has_cut(target):
						_run_through(sword, series.fighters[series.players.find(target)])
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
			_leaves.clear()


## Two swords in two hands cross here, and that's for whoever shows them to say. See Actors.met.
func meet(one: int, other: int, at: Vector2, ways: PackedVector2Array) -> void:
	# Two that lie nearly along each other would be a line and not a cross.
	var angle := ways[0].angle()
	var turn := wrapf(ways[1].angle() - angle, -PI / 2.0, PI / 2.0)
	var more := maxf(0.0, APART - absf(turn)) * (-0.5 if turn < 0.0 else 0.5)
	_crosses.append([at, PackedVector2Array([Vector2.from_angle(angle - more), Vector2.from_angle(angle + turn + more)]), [one, other], 0.0])


func _process(dt: float) -> void:
	if not series:
		return
	_clock += dt
	for i: int in _flash.size():
		_flash[i] = maxf(0.0, _flash[i] - dt)
	for i: int in range(_sparks.size() - 1, -1, -1):
		_sparks[i].w -= dt
		if _sparks[i].w <= 0.0:
			_sparks.remove_at(i)
	for i: int in range(_crosses.size() - 1, -1, -1):
		_crosses[i][3] += dt
		if _crosses[i][3] >= CROSS:
			_crosses.remove_at(i)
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
	for sword: Sword in _thrusts.keys():
		# What series.gd leaves of a freeze can be next to nothing, and that's over.
		if series.freeze <= 0.0001:
			_thrusts[sword].z -= dt / FLIES_ON
		if _thrusts[sword].z <= 0.0 or sword.in_hand():
			_thrusts.erase(sword)
	for sword: Sword in _turned.keys():
		if not sword.hot:
			_turned.erase(sword)
	queue_redraw()


func _draw() -> void:
	if not series:
		return
	var stage := series.arena
	var zoom := stage.view.get_scale().y
	if series.perks:
		_offer(stage, series.perks.prize)
		for fuse: Perks.Fuse in series.perks.fuses:
			# A ring for how far it'll reach, and one that runs out to meet it as it goes off. Nothing in between: people are in there.
			var tint := _color(fuse.sword.by)
			var middle := _show(stage, fuse.at, fuse.sword.height)
			draw_arc(middle, fuse.reach * zoom, 0, TAU, 48, Look.INK, 5.0 * zoom, true)
			draw_arc(middle, fuse.reach * zoom, 0, TAU, 48, tint, 2.5 * zoom, true)
			draw_arc(middle, fuse.reach * zoom * (1.0 - fuse.left / fuse.whole), 0, TAU, 48, Color.WHITE, 4.0 * zoom, true)
	for body: Fighter in series.fighters:
		if body.hp > 0 and body.daze > 0.0:
			for i: int in 3:
				var turn := body.daze * 9.0 + TAU * i / 3.0
				var star := body.center() + Vector2(cos(turn) * 11.0, -24.0 * body.down + sin(turn) * 3.0)
				draw_circle(_show(stage, star, body.height), 2.5 * zoom, Color.WHITE)
	for body: Fighter in series.fighters:
		if body.hp > 0 and body.sword.in_hand() and body.drawn * Fighter.WIND_TIME > Fighter.TAP and series.controls.seats[body.id].used:
			_show_way(stage, body)
	for sword: Sword in _pings:
		_point_out(stage, sword, _pings[sword])
	for sword: Sword in series.swords:
		if sword.in_hand():
			_leaves.erase(sword)
			continue
		if sword not in _leaves or not sword.hot:
			_leaves[sword] = _leaving(stage, sword)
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
	for spark: Vector4 in _sparks:
		draw_circle(_show(stage, Vector2(spark.x, spark.y), spark.z), (6.0 + (SPARK - spark.w) * 160.0) * zoom, Color(1, 1, 1, spark.w / SPARK))
	for cross: Array in _crosses:
		_draw_cross(stage, cross)
	for ring: Vector4 in _rings:
		# Hollow and small, because nobody is hurt.
		draw_arc(_show(stage, Vector2(ring.x, ring.y), ring.z), (8.0 + (SPARK - ring.w) * 90.0) * zoom, 0, TAU, 32,
				Color(1, 1, 1, ring.w / SPARK), 2.5 * zoom, true)


# The light of both stays right where they've crossed for a moment, however far away the two who held them already are. As soon as
# they fly apart it folds up into a glint, or it would look like two more swords.
func _draw_cross(stage: Arena, cross: Array) -> void:
	var zoom := stage.view.get_scale().y
	var middle := stage.on_screen(cross[0])
	var share: float = cross[3] / CROSS
	var folds := smoothstep(0.38, 0.75, share)
	var wide := LIGHTS.y * zoom * lerpf(1.0, 0.45, folds) * (1.0 - smoothstep(0.75, 1.0, share))
	# Thinner than this it would be a row of dots.
	if wide < 2.0:
		return
	var one: Vector2 = stage.view.basis_xform(cross[1][0])
	var other: Vector2 = stage.view.basis_xform(cross[1][1])
	var long := LIGHTS.x * lerpf(1.0, 0.24, folds)
	_sliver(middle, one * long, wide, _color(cross[2][0]))
	_sliver(middle, other * long, wide, _color(cross[2][1]))
	# The flash is only where one blade is on the other, and small, or there'd be no cross left to see.
	var flash := LIGHTS.z * (1.0 - smoothstep(0.6, 1.0, share))
	for way: Vector2 in [(one + other).normalized() * zoom, (one - other).normalized() * zoom]:
		if flash > 1.0:
			_sliver(middle, way * flash, 0.36 * flash * zoom, Color.WHITE)
	_sliver(middle, one * long * 0.86, wide * 0.45, Color.WHITE)
	_sliver(middle, other * long * 0.86, wide * 0.45, Color.WHITE)


# Pointed at both ends, and widest in the middle.
func _sliver(middle: Vector2, reach: Vector2, wide: float, tint: Color) -> void:
	var aside := reach.normalized().orthogonal() * wide
	draw_colored_polygon(PackedVector2Array([Lean.spot(middle - reach), Lean.spot(middle + aside), Lean.spot(middle + reach), Lean.spot(middle - aside)]), tint)


# Where this place on the map shows. A canyon on its back lifts whatever is this many pixels above its lowest ground.
func _show(stage: Arena, at: Vector2, height: float) -> Vector2:
	return Lean.spot(stage.on_screen(at) + stage.rise * height * stage.leant)


# The same for something on the ground there. A pit doesn't count: a blast stays where it was when it tears one open.
func _put(stage: Arena, at: Vector2) -> Vector2:
	return _show(stage, at, stage.relief.at(at) if stage.tilt > 0.0 else 0.0)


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
	var share := Card.share(prize.age)
	var back := stage.world == prize.world
	if back:
		share = 1.0 - share
	# It can only roll the way its other side has grown. The others go the way that's next, so they came the other way.
	var grown := stage.ground.tipped if stage.ground.tipped or not stage.far else stage.far.ground.tipped
	Card.paint(self, prize.world, middle, Card.HALF * size, share, grown if grown else -stage.way if back else stage.way, back)


# One that's out of their hand: in the air, or stuck with its point in the rock.
func _loose(stage: Arena, sword: Sword) -> void:
	var kit: Array = series.perks.looks(sword) if series.perks and sword.owner >= 0 else []
	var zoom := stage.view.get_scale().y
	if sword.spare:
		var tail := _spot(stage, sword) - sword.way * _length(kit) * Perks.PRONG * 0.5 * LIGHT * zoom
		draw_mesh(_beam(kit, sword.owner), null, Transform2D(sword.way.angle(), Vector2.ONE * LIGHT * zoom, 0, tail))
		return
	var spins := sword.hot and Perk.DOUBLE in kit
	var way := sword.way.rotated(sword.age * SPIN + _turned.get(sword, 0.0)) if spins else sword.way
	var size := LIGHT * zoom * (GRAND if sword.golden else 1.0 + _flash[sword.owner])
	# Its middle is halfway along everything there is of it.
	var from := -Blade.HILT * 0.5 if Perk.DOUBLE in kit else (_length(kit) - Blade.HILT) * 0.5
	if sword.golden:
		_shine(_spot(stage, sword), zoom)
		if Rays.solid():
			_solid(kit, Transform2D(way.angle(), Vector2.ONE * size, 0, _spot(stage, sword) - way * from * size))
			return
	var dim := not sword.hot and sleeps(series, sword)
	draw_mesh(_sword(kit, GOLD if sword.golden else sword.owner, not dim and (sword.hot or sword.state != Sword.State.FLYING), dim), null,
		Transform2D(way.angle(), Vector2.ONE * size, 0, _spot(stage, sword) - way * from * size))


## Whether it's no use to anybody, because its owner has the golden sword. So it's turned down, and can't be taken for that one.
static func sleeps(from: Series, sword: Sword) -> bool:
	return sword.owner >= 0 and not sword.golden and from.fighters[from.players.find(sword.owner)].sword != sword


# The golden sword as metal, from the upper end of its hilt. The light comes from up left, so whichever side faces that is bright.
func _solid(kit: Array, place: Transform2D) -> void:
	var up := place.x.orthogonal().dot(Vector2(-0.35, -0.65)) > 0.0
	var key := int(up)
	for perk: int in kit:
		key = key << 4 | perk + 1
	if key not in _metal:
		_metal[key] = Blade.metal(kit, up).done()
	draw_mesh(_metal[key], null, place)
	var gleam := Blade.gleam(kit, _clock)
	if gleam.z > 0.01:
		draw_colored_polygon(place * Transform2D(0, Vector2.ONE * gleam.z, 0, Vector2(gleam.x, gleam.y)) * Blade.star(), Color.WHITE)


# It has just cut them. The rules only ask whether it came close enough, so its light may still be in front of them or beside them.
func _run_through(sword: Sword, body: Fighter) -> void:
	var stage := series.arena
	var zoom := stage.view.get_scale().y
	_thrusts.erase(sword)
	if sword not in _leaves:
		_leaves[sword] = Vector3.ZERO
	var spot := _spot(stage, sword)
	var middle := _show(stage, sword.pos + stage.delta(sword.pos, body.center()), body.height)
	var hips := middle - Vector2(0, lerpf(HIPS.x * body.down, HIPS.y, stage.leant)) * zoom
	var neck := middle - Vector2(0, lerpf(NECK.x * body.down, NECK.y, stage.leant)) * zoom
	var kit: Array = series.perks.looks(sword) if series.perks and sword.owner >= 0 else []
	var long := _length(kit)
	var ends := Vector2(Blade.HILT - long, Blade.HILT + long) * 0.5
	var way := sword.way
	if sword.spare:
		ends = Vector2(-long, long) * Perks.PRONG * 0.5
	elif Perk.DOUBLE in kit:
		way = spot.direction_to((hips + neck) * 0.5)
		ends = Vector2(-1, 1) * (long + Blade.HILT * 0.5)
		_turned[sword] = way.angle() - sword.way.angle() - sword.age * SPIN
	var light := way * LIGHT * zoom
	var near := Geometry2D.get_closest_points_between_segments(spot + light * ends.x, spot + light * ends.y, hips, neck)
	var off := (near[1] - near[0]) / zoom
	if off.length() < FURTHER:
		_thrusts[sword] = Vector3(off.x, off.y, 1.0)


# How far from its place one that has only just been thrown is drawn, so that the middle of its hilt is in the fist it comes from, and
# how fast it flies. Whatever hasn't been thrown is drawn right where it is.
func _leaving(stage: Arena, sword: Sword) -> Vector3:
	if not fist.is_valid() or not sword.hot or sword.called or sword.away > 0.04:
		return Vector3.ZERO
	var from: Vector2 = fist.call(sword.by)
	if not from.is_finite():
		return Vector3.ZERO
	var zoom := stage.view.get_scale().y
	var kit: Array = series.perks.looks(sword) if series.perks and sword.owner >= 0 else []
	var back := _length(kit) * 0.5 * LIGHT
	if sword.spare:
		back *= Perks.PRONG
	elif Perk.DOUBLE in kit:
		back = 0.0
	elif sword.golden:
		back *= GRAND
	var pace := sword.velocity.length()
	# Over the edge of the map, the shortest way counts.
	var off := stage.delta(Vector2.ZERO, (from - _spot(stage, sword)) / zoom + sword.way * back) + sword.way * sword.away * pace
	return Vector3(off.x, off.y, pace) if off.length() < JOINS else Vector3.ZERO


# Where one that's out of their hand shows: it shakes if its owner is calling it, it comes out of the fist that threw it, and it's in
# whoever it has just cut.
func _spot(stage: Arena, sword: Sword) -> Vector2:
	var spot := _show(stage, sword.pos + sword.way.orthogonal() * sin(_clock * SHAKES) * SHAKE * sword.tug, sword.height)
	if sword.hot and sword in _leaves:
		var from := _leaves[sword]
		spot += Vector2(from.x, from.y) * (1.0 - smoothstep(0.0, JOINS, sword.away * from.z)) * stage.view.get_scale().y
	if sword in _thrusts:
		var thrust := _thrusts[sword]
		spot += Vector2(thrust.x, thrust.y) * smoothstep(0.0, 1.0, thrust.z) * stage.view.get_scale().y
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
	var tint := (GOLDEN if body.sword.golden and Rays.gold == Rays.BEAM else _color(body.id)).lerp(Color.WHITE, 0.25)
	for i: int in range(DOT_FIRST, way.size()):
		var at := Vector2(way[i].x, way[i].y)
		var spot := _show(stage, at, stage.relief.at(at) + way[i].z if stage.lies else 0.0)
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
	var solid := Rays.solid()
	var tone := PALE if solid else GOLDEN
	for far: float in [] if Rays.gold == Rays.METAL else [34.0, 25.0, 17.0]:
		draw_circle(middle, far * swell * zoom, Color(PALE if solid else SHINE, 0.2))
	for i: int in 8:
		var way := Vector2.from_angle(_clock * 0.7 + TAU * i / 8.0)
		var far := (44.0 if i % 2 else 34.0) * swell * zoom
		var side := way.orthogonal() * 4.0 * zoom
		draw_primitive(PackedVector2Array([middle + side, middle + way * far, middle - side]),
			[Color(tone, 0.7), Color(tone, 0.0), Color(tone, 0.7)], [])


static func _length(kit: Array) -> float:
	return (Blade.GIANT.x if Perk.GIANT in kit else 1.0) * (Blade.HALF if Perk.DOUBLE in kit else 1.0)


# One that isn't hot only falls, and hurts nobody.
func _sword(kit: Array, id: int, hot := true, dim := false) -> ArrayMesh:
	# Never 0, or the first player's would be the same as somebody else's with one power-up less.
	var key := (id + 1) << 2 | int(dim) << 1 | int(hot)
	for perk: int in kit:
		key = key << 4 | perk + 1
	if key not in _swords:
		_swords[key] = Blade.flat(kit, _color(id), hot, dim)
	return _swords[key]


func _beam(kit: Array, id: int) -> ArrayMesh:
	var key := id << 1 | int(not kit.is_empty())
	if key not in _beams:
		_beams[key] = Blade.beam(kit, _color(id))
	return _beams[key]


func _color(id: int) -> Color:
	return GOLDEN if id == GOLD else Look.CREW[id][0]
