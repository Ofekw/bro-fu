extends Node3D
## The game's name in giant letters of banded rock, standing in the canyon. The hyphen is a shot
## smashing into the F. A bro runs along the tops of the letters, jumps every gap and turns a somersault over the shot.

const Canyon = preload("res://game/ui/canyon.gd")
const Carve = preload("res://game/ui/carve.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Letters = preload("res://game/ui/letters.gd")
const Look = preload("res://game/view/look.gd")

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
	for i: int in _letters.size():
		var share := clampf((_sunk - i * APART) / SINK, 0.0, 1.0)
		if not still and share > 0.0 and before <= i * APART:
			canyon.crumble(_letters[i].position + Vector3(TALL * 0.35, 0, 0.3), TALL * 0.4, 5)
		_letters[i].position.y = -0.1 - (TALL * RISE + 0.8) * ease(share, 2.0)


func _advance(dt: float) -> void:
	_clock += dt
	if _shot.visible:
		_until -= dt
		if _until <= 0.0:
			_until = canyon.random.randf_range(0.75, 1.0)
			_strike(9, 0.7)
		_run(dt)
	canyon.fly(dt)
	_burn(dt)


func _run(dt: float) -> void:
	var before := _at
	_at += RUN * dt * (BENT if _bent else 1.0)
	_landed = maxf(0.0, _landed - dt)
	if _at > TO:
		_at = FROM
		before = FROM
	var over := HOPS[OVER]
	if before < over.x - EARLY and _at >= over.x - EARLY:
		_until = 0.9
		_strike(30, 1.6)
	if before < over.x and _at >= over.x:
		canyon.crumble(Vector3(_at, LINE, 0.1), 0.4, 4, true)
	if before < over.y and _at >= over.y:
		canyon.crumble(Vector3(_at, LINE, 0.1), 0.5, 7, true)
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
	runner.perform(act, dt, pace * dt)
	runner.position = Vector3(_at, LINE + high, -0.5)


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
	canyon.rock.set_shader_parameter(&"power", 0.88 + flicker * 0.07 + _flash * 0.4 if _shot.visible else 0.0)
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
		rock.lamps = [[flash, 4.4, Look.GLOW], [flash, 1.7, Look.HOT]]
		var glyph := Letters.glyph(NAME[i])
		if NAME[i] == "F":
			glyph = _bitten(glyph, Vector2(flash.x / UNIT - 1.0, 100 - flash.y / UNIT), 15.0)
		rock.letter(glyph, Vector3.ZERO, TALL, 3.0, 3.6, 10.0)
		var part := canyon.add(rock.mesh(), at, canyon.rock, self)
		part.scale.y = RISE
		part.rotation.y = [0.05, -0.03, 0.04, 0.0, -0.02, -0.06][i]
		_letters.append(part)
		if NAME[i] == "F":
			_struck = part
			_stands = at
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
