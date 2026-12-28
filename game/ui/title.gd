extends Node3D
## The game's name in giant letters of banded rock, standing in the canyon. The hyphen is a shot
## smashing into the F, and a fighter leaps over it.

const Canyon = preload("res://game/ui/canyon.gd")
const Carve = preload("res://game/ui/carve.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Letters = preload("res://game/ui/letters.gd")
const Look = preload("res://game/view/look.gd")

const NAME := "BRO-FU"
# The size of a letter unit, and how much taller the letters stand than the alphabet draws them.
const UNIT := 0.0675
const TALL := UNIT * 100.0
const RISE := 1.24

# The run along the letters: how high it is, where it starts and ends, and where the leap over
# the shot does. Time nearly stops in mid-air.
const LINE := TALL * RISE - 0.1
const FROM := -27.0
const TO := 27.0
const LEAP := -0.6
const LANDING := 6.3
const ARC := 0.45
const RUN := 26.0
const SLOW := 0.065
const RUNNER := 4.7
# The hit goes off this far before the leap, so its chips have spread by the time it hangs.
const EARLY := 4.6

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
var _landed := 0.0
# How fast time runs, how brightly the last hit still burns and when the next one comes.
var _tempo := 1.0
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
	add_child(runner)
	if old:
		runner.visible = old.visible
		old.queue_free()


# How far the view leans after the runner.
func chase() -> Vector2:
	return Vector2(clampf(_at / 9.0, -1, 1) * 0.55, 0) if up else Vector2.ZERO


# Stands everything at its best moment, for when nothing should move.
func _pose() -> void:
	_at = LEAP - 9.0
	while _at < lerpf(LEAP, LANDING, 0.5):
		_advance(1.0 / 60.0)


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
	var aloft := smoothstep(LEAP - 0.9, LEAP + 1.0, _at) * (1.0 - smoothstep(LANDING - 1.7, LANDING - 0.1, _at))
	_tempo = lerpf(1.0, SLOW, aloft) if _shot.visible else 1.0
	_clock += dt * maxf(_tempo, 0.3)
	if _shot.visible:
		_until -= dt * _tempo
		if _until <= 0.0:
			_until = canyon.random.randf_range(0.75, 1.0)
			_strike(9, 0.7)
		_run(dt)
	canyon.fly(dt * maxf(_tempo, 0.1))
	_burn(dt)


func _run(dt: float) -> void:
	var before := _at
	_at += RUN * _tempo * dt
	if _at > TO:
		_at = FROM
		runner.position.x = FROM
		return
	if before < LEAP - EARLY and _at >= LEAP - EARLY:
		_until = 0.9
		_strike(30, 1.6)
	var slow := dt * maxf(_tempo, 0.34)
	var share := inverse_lerp(LEAP, LANDING, _at)
	var act := FighterModel.Act.RUN
	var pace := Vector2(RUN / RUNNER, 0)
	_landed = maxf(0.0, _landed - dt)
	if share > 0.0 and share < 1.0:
		act = FighterModel.Act.LEAP
		pace = Vector2(8, lerpf(-16, -9, share))
		_landed = 0.12
	elif _landed > 0.0:
		act = FighterModel.Act.LAND
	runner.pace = pace
	runner.perform(act, slow, pace * slow)
	runner.position = Vector3(_at, LINE + ARC * 4.0 * clampf(share * (1.0 - share), 0, 1), -0.5)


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
	_flash *= exp(-dt * 4.5 * maxf(_tempo, 0.12))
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
