extends Node3D
## The game's name in giant letters of banded rock, standing in the canyon. The hyphen is a shot
## smashing into the F. A bro runs along the tops of the letters, jumps every gap and turns a somersault over the shot.

const Canyon = preload("res://game/ui/canyon.gd")
const Carve = preload("res://game/ui/carve.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Hilts = preload("res://game/view/crew/hilts.gd")
const Letters = preload("res://game/ui/letters.gd")
const Look = preload("res://game/view/look.gd")
const Rays = preload("res://game/view/crew/rays.gd")
const Roster = preload("res://game/view/crew/roster.gd")

const Act = FighterModel.Act

const NAME := "BRO-FU"
# The size of a letter unit, and how much taller the letters stand than the alphabet draws them.
const UNIT := 0.0675
const TALL := UNIT * 100.0
const RISE := 1.24

# The run along the letters: how high it is, where it starts and ends, how fast he goes and how large he is.
const LINE := TALL * RISE - 0.1
const FROM := -23.0
const TO := 41.0
const RUN := 13.0
const RUNNER := 3.0
# Every gap on the way, from where he takes off to where he comes down. He jumps into the picture and out of it again. What's no
# longer than a stride he crosses without breaking into a jump.
const HOPS: Array[Vector2] = [
	Vector2(-20.1, -14.4), Vector2(-11.6, -9.3), Vector2(-6.0, -2.1), Vector2(-1.2, 5.6), Vector2(11.1, 13.9), Vector2(14.9, 20.6),
]
const STRIDE := 4.0
# Which of them goes over the shot. There he turns over once, this long after he's off the ground, and it takes him this long.
const OVER := 3
const PUSH := 0.07
const TURN := 0.36
# What pulls him down again, how long his knees stay bent once he's down, and how much of his speed that leaves him.
const FALLS := 47.0
const SOAKS := 0.14
const BENT := 0.7
# The hit goes off this far before he jumps, so its chips are in the air when he's right above them.
const EARLY := 1.0
# How far into a stride his legs are furthest apart.
const STRETCHED := 0.86

# ONLY FOR THE FILMS: what the hyphen is. 0 is the shot, 1 a sword that sticks in the F, 2 one that he throws there himself, and 3
# one that he takes for a springboard. And its color and its hilt, if they shouldn't be the usual ones, and how thick that is.
static var hyphen := 0
static var ink := Color.TRANSPARENT
static var kind := -1
static var stout := 2.7

# How large that sword is, where it goes into the F, how far from there the middle of its hilt is, and how much that end is turned
# towards us.
const BIG := 4.0
const WOUND := Vector3(4.3, 4.05, -0.7)
const OUT := 2.945
const SKEW := 0.35
# How fast it flies, and from how far away it comes.
const SPEED := 60.0
const AWAY := 28.0
enum { ARRIVES, STICKS, COMES, HELD, LEAVES }

# 2: how long it takes him to stand still on the F, when he holds out his hand, when the sword tears itself loose, when he has it, and
# when he runs on. And how long the name stands there before he comes after his sword again.
const STOPS := 0.24
const CALLS := 0.12
const LOOSE := 0.36
const HAS := 0.62
const GOES := 0.8
const PAUSE := 1.3
# Where he draws it back, and where he throws it out of the picture. That's on the first half of the U, where nothing hides him.
const DRAWS := 7.3
const THROWS := 10.4

# 3: where he steps off the O, how fast he's going up then, where he comes down on the sword and how far that is from the wound, how
# far it gives way, how long that takes, how long it takes to snap back, and how high above the letters it throws him.
const STEPS := -1.45
const SPRINGS := 6.0
const SEAT := Vector3(1.53, 4.4, 0.6)
const LEVER := 2.77
const GIVE := 0.32
const GIVES := 0.15
const SNAPS := 0.07
const LANDS := 5.9
const ABOVE := 1.65

# How long one letter takes to sink into the ledge, and how long after the last one it starts.
const SINK := 0.3
const APART := 0.05

# Whether the name stands on the ledge. It sinks when this turns off and rises when it turns on.
var up := true
var canyon: Canyon
var runner: FighterModel
var _halo := ShaderMaterial.new()
var _spark := ShaderMaterial.new()
var _letters: Array[MeshInstance3D] = []
var _shot := Node3D.new()
# The letter that takes the shot, where it stands and where it is hit.
var _struck: MeshInstance3D
var _stands: Vector3
var _hit: Vector3
var _at := FROM
# How much longer a landing keeps his knees bent, and whether they are.
var _landed := 0.0
var _bent := false
# How brightly the last hit still burns and when the next one comes.
var _flash := 0.0
var _until := 0.3
var _clock := 0.0
var _posed := false
# How long the letters have been sinking for.
var _sunk := 0.0
# The sword that's the hyphen: what it's doing and since when, how far it still has to fly, how hard it trembles and since when, how far
# he's bending it down, and how much of its light is on the letters.
var _sword := Node3D.new()
var _grip: Node3D
var _tail: MeshInstance3D
var _state := ARRIVES
var _since := 0.0
var _flies := AWAY + 0.35 * SPEED
var _twang := 0.0
var _rung := 0.0
var _load := 0.0
var _lit := 0.0
# How long he has been on the F with his hand out, or on the springboard. How long he waits outside of the picture. How fast he's
# going, and where he let go of it.
var _calls := -1.0
var _sprung := -1.0
var _pause := 0.05
var _going := 1.0
var _left_at := Vector3.ZERO
var _stepped := 0.0


func _ready() -> void:
	_halo.shader = canyon.shine
	_spark.shader = canyon.shine
	add_child(_shot)
	_name()
	_hire()


func tick(dt: float, still: bool) -> void:
	if up and runner.bro != FighterModel.bro_of(0):
		_hire()
		_posed = false
	_sink(dt, still)
	if still:
		# With the name down there is nothing to pose until it stands again.
		if up and not _posed:
			_pose()
		elif not up:
			canyon.clear()
		_posed = up
		return
	_posed = false
	_advance(dt)


# Whoever runs along the letters is the bro of the first player, whichever one that is right now.
func _hire() -> void:
	var old := runner
	runner = FighterModel.build(0, 0)
	runner.scale = Vector3.ONE * RUNNER
	runner.position = old.position if old else Vector3(FROM, LINE, -0.5)
	runner.aim = Vector2.RIGHT
	# As in a match, his sword points where he's going.
	runner.wary = true
	runner.figure.thud = 0.8
	add_child(runner)
	if hyphen == 2:
		runner.equip([Rays.Blade.Perk.GIANT])
		# No line round him while his hands are empty.
		FighterModel.band = FighterModel.Band.NEVER
	if hyphen > 0:
		_grasp()
	if old:
		runner.visible = old.visible
		old.queue_free()


# How far the view leans after the runner.
func chase() -> Vector2:
	return Vector2(clampf(_at / 9.0, -1, 1) * 0.55, 0) if up else Vector2.ZERO


# Stands everything at its best moment, for when nothing should move: he's right above the shot, with one long stride.
func _pose() -> void:
	var hop := HOPS[OVER]
	_at = hop.x - 9.0
	while _at < lerpf(hop.x, hop.y, 0.45):
		_advance(1.0 / 60.0)
	for i: int in 12:
		runner.figure.stride = STRETCHED
		runner.perform(Act.RUN, 1.0 / 60.0)


# Lowers the letters into the ledge one after another, or lifts them out again.
func _sink(dt: float, still: bool) -> void:
	var longest := SINK + APART * (_letters.size() - 1)
	var before := _sunk
	_sunk = move_toward(_sunk, 0.0 if up else longest, INF if still else dt)
	visible = _sunk < longest
	if before == _sunk:
		return
	# The shot is out as soon as the letters move, and the runner waits until they stand.
	_shot.visible = _sunk == 0.0
	runner.visible = _shot.visible
	if _shot.visible:
		_at = FROM
		_until = 0.0
		_state = ARRIVES
		_flies = AWAY
	for i: int in _letters.size():
		var share := clampf((_sunk - i * APART) / SINK, 0.0, 1.0)
		if not still and share > 0.0 and before <= i * APART:
			canyon.crumble(_letters[i].position + Vector3(TALL * 0.35, 0, 0.3), TALL * 0.4, 5)
		_letters[i].position.y = -0.1 - (TALL * RISE + 0.8) * ease(share, 2.0)


func _advance(dt: float) -> void:
	_clock += dt
	if _shot.visible:
		_until -= dt
		if _until <= 0.0 and hyphen == 0:
			_until = canyon.random.randf_range(0.75, 1.0)
			_strike(9, 0.7)
		_run(dt)
		if hyphen > 0:
			_fly(dt)
	canyon.fly(dt)
	_burn(dt)


func _run(dt: float) -> void:
	if hyphen == 2:
		var waits := _waits()
		runner.visible = not waits
		if waits or _fetches(dt):
			return
	elif hyphen == 3 and _springs(dt):
		return
	var before := _at
	_going = minf(1.0, _going + dt * 7.0)
	_at += RUN * dt * (BENT if _bent else 1.0) * _going
	_landed = maxf(0.0, _landed - dt)
	if _at > TO:
		_at = FROM
		before = FROM
	var over := HOPS[OVER]
	if before < over.x - EARLY and _at >= over.x - EARLY and hyphen == 0:
		_until = 0.9
		_strike(30, 1.6)
	if before < over.x and _at >= over.x:
		canyon.crumble(Vector3(_at, LINE, 0.1), 0.4, 4, true)
	if before < over.y and _at >= over.y:
		canyon.crumble(Vector3(_at, LINE, 0.1), 0.5, 7, true)
		_tremble(0.05)
	var act := Act.RUN
	var pace := Vector2(RUN / RUNNER, 0)
	var way := Vector2.RIGHT
	var high := 0.0
	var hop := _hop()
	# He comes down on the O with bent knees and pushes off again before he has straightened up.
	_bent = hop == Vector2.ZERO and (_landed > 0.0 or _at > HOPS[OVER - 1].y and _at < over.x)
	if _bent:
		act = Act.LAND
	elif hop:
		var flown := (_at - hop.x) / RUN
		var lasts := (hop.y - hop.x) / RUN
		high = FALLS * 0.5 * flown * (lasts - flown)
		if hop.y - hop.x > STRIDE:
			act = Act.LEAP if flown < lasts * 0.5 else Act.FALL
			if hop == over:
				act = Act.LEAP if flown < PUSH else Act.FLIP if flown < PUSH + TURN else Act.FALL
			# The poses expect the speeds of a match.
			pace.y = clampf(flown / lasts * 2.0 - 1.0, -1, 1) * 20.0
			way = Vector2(RUN, FALLS * (flown - lasts * 0.5) * 0.5).normalized()
			_landed = SOAKS
	runner.aim = runner.aim.lerp(way, 1.0 - exp(-dt * 16.0)).normalized()
	runner.pace = pace
	if hyphen == 2:
		_carries(dt, before)
	runner.perform(act, dt, pace * dt)
	runner.position = Vector3(_at, LINE + high, -0.5)
	if hyphen == 2 and before < THROWS and _at >= THROWS and _state == HELD:
		_left_at = runner.transform * runner.fist()
		runner.throw()
		_state = LEAVES
		_since = 0.0
		_pause = PAUSE


# 2: once he's out of the picture he only comes back after his sword sticks in the F, and has done so for a moment.
func _waits() -> bool:
	if _at > 24.0:
		_at = FROM
	if _at > FROM:
		return false
	runner.position.x = FROM
	return _state != STICKS or _since < _pause


# 2: what he does with his sword while he's running. He draws it back on the last letter.
func _carries(dt: float, _before: float) -> void:
	runner.figure.armed = float(_state == HELD)
	runner.windup = clampf((_at - DRAWS) / (THROWS - DRAWS) * 1.4, 0.0, 1.0) if _state == HELD and _at > DRAWS else 0.0
	if _calls >= 0.0:
		_calls += dt
		runner.seize(_calls - HAS, _there())
		if _calls > HAS + 0.4:
			_calls = -1.0


# The way from him to his sword where it sticks, with y down.
func _there() -> Vector2:
	var hilt := _rest().origin
	return Vector2(hilt.x - _at, LINE + 2.4 - hilt.y)


# 2: he comes to a stop on the F and holds out his hand, and his sword tears itself loose and flies into it.
func _fetches(dt: float) -> bool:
	if _calls < 0.0 and _state == STICKS and _at >= HOPS[OVER].y and _at < 9.0:
		_calls = 0.0
	if _calls < 0.0 or _calls >= GOES:
		return false
	var before := _calls
	_calls += dt
	_landed = 0.0
	_going = 0.0
	_at += RUN * BENT * pow(1.0 - minf(1.0, _calls / STOPS), 1.4) * dt
	runner.figure.armed = float(_calls >= HAS)
	runner.aim = runner.aim.lerp(_there().normalized(), 1.0 - exp(-dt * 24.0)).normalized()
	runner.pace = Vector2.ZERO
	if _calls >= HAS:
		runner.seize(_calls - HAS, _there())
	elif _calls >= CALLS:
		var tug := clampf((_calls - CALLS) / (LOOSE - CALLS), 0.0, 1.0)
		runner.beckon(_calls - CALLS, _there(), tug if _calls < LOOSE else 0.0, _calls - LOOSE if _calls >= LOOSE else -1.0)
	runner.perform(Act.LAND if _calls < SOAKS else Act.IDLE, dt, Vector2.ZERO)
	runner.position = Vector3(_at, LINE, -0.5)
	if before < LOOSE and _calls >= LOOSE:
		_state = COMES
		_strike(16, 0.9)
	if before < HAS and _calls >= HAS:
		_state = HELD
	return true


# 3: he hops off the O down onto the sword, it gives way, and it throws him over to the F.
func _springs(dt: float) -> bool:
	if _sprung < 0.0 and _at >= STEPS and _at < STEPS + 1.0:
		_sprung = 0.0
		_stepped = _at
	if _sprung < 0.0:
		return false
	_sprung += dt
	var drops := (SPRINGS + sqrt(SPRINGS * SPRINGS + 2.0 * FALLS * (LINE - SEAT.y))) / FALLS
	var lifts := sqrt(2.0 * FALLS * (LINE + ABOVE - SEAT.y))
	var flies := lifts / FALLS + sqrt(2.0 * ABOVE / FALLS)
	var act := Act.LEAP
	var pace := Vector2(4, 0)
	var way := Vector2(0.45, -0.9)
	var at := SEAT
	var t := _sprung
	if t < drops:
		at = Vector3(lerpf(_stepped, SEAT.x, t / drops), LINE + SPRINGS * t - FALLS * 0.5 * t * t, lerpf(-0.5, SEAT.z, smoothstep(0.0, 0.24, t)))
		pace.y = clampf(t / drops * 2.0 - 0.6, -1, 1) * 20.0
		act = Act.LEAP if t < 0.14 else Act.FALL
	elif t < drops + GIVES + SNAPS:
		t -= drops
		if _load == 0.0:
			canyon.crumble(Vector3(WOUND.x, WOUND.y, 0.1), 0.4, 5, true)
			_twang = 0.0
		_load = GIVE * (ease(t / GIVES, 0.4) if t < GIVES else 1.0 - pow((t - GIVES) / SNAPS, 2.0))
		at.y -= sin(_load) * LEVER
		act = Act.LAND
	elif t < drops + GIVES + SNAPS + flies:
		t -= drops + GIVES + SNAPS
		if _load:
			_load = 0.0
			_tremble(-0.17)
		at = Vector3(lerpf(SEAT.x, LANDS, t / flies), SEAT.y + lifts * t - FALLS * 0.5 * t * t, lerpf(SEAT.z, -0.5, smoothstep(0.24, 0.5, t)))
		var climbs := lifts - FALLS * t
		pace.y = clampf(-climbs / lifts, -1, 1) * 20.0
		act = Act.LAUNCH if t < 0.2 else Act.FLIP if t < 0.2 + TURN else Act.FALL
		way = Vector2(5.0, -climbs).normalized()
	else:
		_sprung = -1.0
		_at = LANDS
		_landed = SOAKS
		canyon.crumble(Vector3(_at, LINE, 0.1), 0.5, 7, true)
		return false
	_at = at.x
	runner.aim = runner.aim.lerp(way, 1.0 - exp(-dt * 16.0)).normalized()
	runner.pace = pace
	runner.perform(act, dt, pace * dt)
	runner.position = at
	return true


# Lets the sword tremble in the rock.
func _tremble(much: float) -> void:
	_twang = much
	_rung = 0.0


# Where the middle of its hilt is while it sticks, and which way it points.
func _rest() -> Transform3D:
	var sag := _load + _twang * exp(-_rung * 4.5) * sin(_rung * 50.0)
	var way := Basis(Vector3.BACK, sag) * Basis(Vector3.UP, SKEW)
	return Transform3D(way, WOUND - way.x * OUT)


# Where the sword is now: on its way to the F, in it, on its way to his hand, or on its way out of the picture.
func _fly(dt: float) -> void:
	_since += dt
	_rung += dt
	var at := _rest()
	# It's larger as the hyphen than in his hand.
	var big := BIG
	if _state == ARRIVES:
		_flies -= SPEED * dt
		if _flies <= 0.0:
			_flies = 0.0
			_state = STICKS
			_since = 0.0
			_strike(34, 1.6)
			_tremble(0.09)
		at.origin -= at.basis.x * _flies
	elif _state == COMES:
		var share := ease(clampf((_calls - LOOSE) / (HAS - LOOSE), 0.0, 1.0), 1.4)
		var palm := runner.transform * runner.palm()
		# Up out of the gap first, and then over to him, with the hilt in front. All of it stays in front of the letters.
		var over := Vector3(at.origin.x + 0.4, LINE + 2.2, 1.8)
		var goes := (over - at.origin).lerp(palm - over, share)
		var angle := lerp_angle(0.0, Vector2(-goes.x, -goes.y).angle(), smoothstep(0.0, 0.4, share))
		var spot := at.origin.lerp(over, share).lerp(over.lerp(palm, share), share)
		at = Transform3D(Basis(Vector3.BACK, angle) * Basis(Vector3.UP, SKEW * (1.0 - smoothstep(0.0, 0.25, share))), spot)
		big = lerpf(BIG, RUNNER, share)
	elif _state == LEAVES:
		big = RUNNER
		at = Transform3D(Basis.IDENTITY, _left_at + Vector3(SPEED * _since, -1.5 * _since, 0))
		if at.origin.x > 27.0:
			_state = ARRIVES
			_flies = AWAY
	elif _calls >= CALLS:
		at.basis = Basis(Vector3.BACK, 0.05 * minf(1.0, (_calls - CALLS) / 0.15) * sin(_clock * 90.0)) * at.basis
	_sword.visible = _state != HELD
	_tail.visible = _state in [ARRIVES, LEAVES]
	# What it leaves behind it starts at his hand.
	_tail.scale.x = clampf(SPEED * _since / (5.0 * RUNNER), 0.01, 1.0) if _state == LEAVES else 1.0
	_grip.scale = Vector3(Hilts.HEFTY.x, stout, stout).lerp(Hilts.HEFTY, (BIG - big) / (BIG - RUNNER))
	_sword.transform = Transform3D(at.basis * Basis.from_scale(Vector3.ONE * big), at.origin + _struck.position - _stands)


# The hyphen as a sword: a hilt, the light of a giant one, a glow round it, and what it leaves behind it in the air.
func _forge() -> void:
	var color := _color()
	var light := Hilts.beam(color, [Rays.Blade.Perk.GIANT])
	light.position.x = Hilts.MOUTH * Hilts.HEFTY.x
	_sword.add_child(light)
	var ring := PackedVector2Array([Vector2(21, 92), Vector2(140, 92), Vector2(140, 108), Vector2(21, 108)])
	var bar := Letters.piece(ring)
	canyon.add(Canyon.halo(bar, 0.01, 62, Color(color, 0.5)), Vector3(0, 0, -0.2), _halo, _sword)
	canyon.add(Canyon.halo(bar, 0.01, 24, Color(color, 0.75)), Vector3(0, 0, 0.16), _halo, _sword)
	var streak := SurfaceTool.new()
	streak.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [0.16, -0.16]:
		for corner: Array in [[Vector3(0.7, 0, 0), 0.9], [Vector3(0.7, side, 0), 0.0], [Vector3(-5.0, 0, 0), 0.0]]:
			streak.set_color(Color(color.lerp(Color.WHITE, 0.3), corner[1]))
			streak.add_vertex(corner[0])
	_tail = canyon.add(streak.commit(), Vector3(0, 0, -0.05), _halo, _sword)
	_shot.add_child(_sword)


# Its hilt, which is his own if he's the one who throws it.
func _grasp() -> void:
	if _grip:
		_grip.free()
	_grip = Hilts.build(kind if kind >= 0 else Roster.LIST[FighterModel.bro_of(0)].hilt if hyphen == 2 else Hilts.PATROL)
	_sword.add_child(_grip)


func _color() -> Color:
	var usual: Array[Color] = [Look.GLOW, Color("38e8ff"), Roster.INKS[0], Roster.INKS[2]]
	return ink if ink.a > 0.0 else usual[hyphen]


# The gap he's jumping, or nothing while a letter carries him. He's in the first one before it starts and in the last one for as long
# as he's away.
func _hop() -> Vector2:
	for hop: Vector2 in HOPS:
		if (_at > hop.x or hop == HOPS[0]) and (_at < hop.y or hop == HOPS[-1]):
			return hop
	return Vector2.ZERO


# The shot lands harder for a moment and throws chips off the letter.
func _strike(many: int, force: float) -> void:
	var random := canyon.random
	_flash = maxf(_flash, force)
	for i: int in many:
		var way := Vector3(random.randf_range(-0.55, 1.0), random.randf_range(-0.6, 1.2), random.randf_range(-0.1, 0.9)).normalized()
		var at := _hit + Vector3(0.3, random.randf_range(-0.9, 0.9), random.randf_range(-0.2, 0.7))
		canyon.toss(at, way * random.randf_range(3.0, 13.0) * lerpf(0.8, 1.15, minf(force, 1.0)), 0.46, 0.14)


# Flickers the shot and the light it throws on the letters.
func _burn(dt: float) -> void:
	_flash *= exp(-dt * 4.5)
	var flicker := sin(_clock * 31.0) * 0.5 + sin(_clock * 47.0 + 1.0) * 0.5
	var lit := 1.0
	if hyphen > 0:
		var near := clampf(1.0 - _flies / 7.0, 0.0, 1.0) if _state in [ARRIVES, STICKS] else 0.0
		_lit = near if near > _lit else move_toward(_lit, near, dt * 6.0)
		lit = _lit
		flicker *= 0.6
	canyon.rock.set_shader_parameter(&"power", (0.88 + flicker * 0.07 + _flash * 0.4) * lit if _shot.visible else 0.0)
	_halo.set_shader_parameter(&"power", 0.92 + flicker * 0.1 + _flash * 0.3)
	_spark.set_shader_parameter(&"power", 0.8 + flicker * 0.16 + _flash * 0.6)
	if _shot.visible:
		_struck.position = _stands + Vector3(sin(_clock * 83.0), cos(_clock * 71.0) * 0.4, 0) * _flash * 0.035


func _name() -> void:
	var pens := Letters.layout(NAME, 5.0)
	# Room between the F and the U, so both read.
	pens[5] += 9.0
	pens[6] += 9.0
	var left := -pens[-1] * UNIT * 0.5
	var dash := Vector3(left + pens[3] * UNIT, -0.1 + TALL * (RISE - 1.0) * 0.5, 1.2)
	_hit = dash + Vector3(46 * UNIT, TALL * 0.5, 0.2)
	var glow := Look.GLOW
	var hot := Look.HOT
	if hyphen > 0:
		_hit = WOUND + Vector3(0.1, 0, 0.9)
		glow = _color()
		hot = glow.lerp(Look.HOT, 0.7)
	for i: int in NAME.length():
		if NAME[i] == "-":
			continue
		var at := Vector3(left + pens[i] * UNIT, -0.1, 0)
		var rock := Carve.new(20 + i)
		rock.top = TALL
		rock.grain = 0.8
		rock.sway = 0.2
		rock.live = true
		var flash := (_hit - at) / Vector3(1, RISE, 1)
		rock.lamps = [[flash, 4.4, glow], [flash, 1.7, hot]]
		var glyph := Letters.glyph(NAME[i])
		if NAME[i] == "F":
			glyph = _bitten(glyph, Vector2(flash.x / UNIT - 1.0, 100 - flash.y / UNIT), 15.0 if hyphen == 0 else 7.5)
		rock.letter(glyph, Vector3.ZERO, TALL, 3.0, 3.6, 10.0)
		var part := canyon.add(rock.mesh(), at, canyon.rock, self)
		part.scale.y = RISE
		part.rotation.y = [0.05, -0.03, 0.04, 0.0, -0.02, -0.06][i]
		_letters.append(part)
		if NAME[i] == "F":
			_struck = part
			_stands = at
	if hyphen > 0:
		_forge()
	else:
		_energy(dash)


# A letter with a ragged bite taken out of its edge.
func _bitten(glyph: Letters.Glyph, at: Vector2, r: float) -> Letters.Glyph:
	var bite := PackedVector2Array()
	for i: int in 13:
		bite.append(at + Vector2.from_angle(TAU * i / 13.0) * r * (1.25 if i % 2 else 0.72) * canyon.random.randf_range(0.88, 1.12))
	var out := Letters.Glyph.new()
	for ring: PackedVector2Array in Geometry2D.clip_polygons(glyph.pieces[0].rings[0], bite):
		# Outlines run clockwise on screen, which Godot, with y up, calls the other way.
		if Geometry2D.is_polygon_clockwise(ring):
			ring.reverse()
		out.pieces.append(Letters.piece(ring))
	return out


# The hyphen: a bar of energy crossing from one word to the other.
func _energy(at: Vector3) -> void:
	var piece := Letters.glyph("-").pieces[0]
	canyon.add(Canyon.halo(piece, UNIT, 40, Color(Look.HALO, 0.8)), at - Vector3(0, 0, 1.9), _halo, _shot)
	canyon.add(Canyon.halo(piece, UNIT, 15, Color(Look.GLOW, 0.95)), at, _halo, _shot)
	var bar := Carve.new(5)
	bar.bleached = false
	bar.sun = Vector3(0, 0.1, 1).normalized()
	bar.shade = [Look.GLOW, Look.HALO]
	bar.dye = func(_p: Vector3) -> Color: return Look.HOT
	bar.letter(Letters.glyph("-"), Vector3.ZERO, TALL, 1.2, 4.0, 0.0)
	canyon.add(bar.mesh(), at, canyon.rock, _shot)
	canyon.add(Canyon.flare(1.9, Color(Look.GLOW, 0.7), 2.0), _hit, _spark, _shot)
	canyon.add(Canyon.flare(0.9, Look.HOT, 1.2), _hit, _spark, _shot)
