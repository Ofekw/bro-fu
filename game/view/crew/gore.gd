extends Node3D

# Blood, and what's left of the fallen. The stage adds this once, ticks it right after the fighters
# have posed and lines it up after them. Fighters leave their bodies in Model.fallen, and it takes
# them apart. It only reads the match, in the simulation's pixels, and rolls dice of its own.

## Part of somebody came down for the first time, or all of them hit something. "hard" is in pixels a
## second.
signal slapped(at: Vector2, hard: float, head: bool)

const Actors := preload("res://game/view/actors.gd")
const Arena := preload("res://game/arena.gd")
const Fighter := preload("res://game/fighter.gd")
const Model := preload("res://game/view/crew/fighter_model.gd")
const Physique := preload("res://game/view/crew/physique.gd")
const Powers := preload("res://game/powers.gd")
const Rules := preload("res://game/rules.gd")
const Scraps := preload("res://game/view/crew/scraps.gd")
const Series := preload("res://game/series.gd")
const Surfaces := preload("res://game/view/crew/surfaces.gd")
const Terrain := preload("res://game/view/terrain.gd")
const Wreck := preload("res://game/view/crew/wreck.gd")
const BLOOD := preload("res://game/view/crew/blood.gdshader")
const SCRAP := preload("res://game/view/crew/scrap.gdshader")
const STAIN := preload("res://game/view/crew/stain.gdshader")

# A rope is a string of beads. Only the first few come down and leave marks.
const ROPES := 240
const BEADS := 6
const FALLS := 4
const DROPS := 1400
const STAINS := 640
const WRECKS := 6
# How many sides a map can have: level, turned to its other face and tipped over.
const SIDES := 3
const LIFE := 1.5
# How much slower a rope's tail is than its front, and roughly how long it stays in one piece.
const LAG := 0.62
const SNAP := 0.2
# When a bead lands that isn't going to.
const NEVER := 9.0
# What an instance that isn't in use looks like.
const NOTHING := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
# In units: how far in front of the rock's edge blood flies, scraps flutter and the first fighter's
# pieces lie, how much further each of the others' do, and where the few drops are that come at the
# camera. The living stand in front of all but those.
const AIR := 0.08
const LITTER := 0.3
const FALLEN := 0.3
const ASIDE := 0.25
const NEAR := 4.2
# A splash on a surface: how many columns its coat has, and how light each facet of its run is, from
# root to tip, on its dark and its light side.
const COLUMNS := 7
const RUN := [[0.4, 0.5], [0.0, 0.5], [0.0, 0.5], [0.0, 1.0], [0.0, 0.5]]
# In pixels: how far blood runs at most, and what stands for rock that goes on for longer than that.
const LONGEST := 46.0
const PLENTY := 1000.0
# From this wide on, in pixels, blood is part of a jet: thick to the end of its tail (see
# blood.gdshader), and it runs wherever it lands.
const THICK := 15.0
# A jet comes in waves, so that it pours before it breaks up. For each: when it leaves, how many ropes
# side by side, how fast they are and how wide.
const WAVES := [Vector4(0.0, 3, 1150, 26), Vector4(0.06, 2, 900, 21), Vector4(0.12, 2, 650, 17)]
# In pixels: how far round a living fighter, and round a flying head, the blood behind them is dark. And
# how many of them that can be.
const SPARED := 28.0
const SPARED_HEAD := 18.0
const SEEN := 8
# In pixels: how near an open wound somebody gets splashed, and how far apart bloody feet leave
# prints. And how much of a body can be splashed, and how many prints there are in one puddle.
const SPLASH := 120.0
const STRIDE := 21.0
const SOAKED := 0.2
const PRINTS := 9
# How many drops come down at most when a canyon has tipped over.
const DRIPS := 80
# How much blood each style starts with, against a body blown apart. The rest comes when it drops.
const SHARES := {Wreck.Style.BURST: 1.0, Wreck.Style.HEADLESS: 0.8, Wreck.Style.HALVED: 0.9, Wreck.Style.STOMP: 1.0, Wreck.Style.PUNCH: 0.6, Wreck.Style.BEAM: 0.8}


# A stream as thick as an arm: where it starts, which way it goes, how much it has of a whole body's
# blood, how fast it is against an ordinary one, and how long after the wound opened it leaves.
class Jet:
	var at: Vector2
	var way: Vector2
	var share: float
	var fast: float
	var late: float

	func _init(from: Vector2, along: Vector2, part: float, speed: float, wait := 0.0) -> void:
		at = from
		way = along
		share = part
		fast = speed
		late = wait


# A wound that has just opened. Writing a whole body's blood takes longer than one tick has, so it comes
# out over four, all of it as if it had left in the first.
class Gush:
	var at: Vector2
	var share: float
	var born: float
	var step := 0
	var jets: Array[Jet] = []


# Instances that fly by themselves once they're written, handed out again when they've finished.
class Pool:
	var swarm: MultiMesh
	var born := PackedFloat32Array()
	var ends := PackedFloat32Array()
	var _now := 0.0
	var _from := 0
	var _spill := 0

	func _init(of: MultiMesh) -> void:
		swarm = of
		born.resize(of.instance_count)
		ends.resize(of.instance_count)

	func clear() -> void:
		ends.fill(0.0)
		swarm.visible_instance_count = 0
		_from = 0

	# Once a tick. Taking free ones from the front keeps the live ones together there, and those that
	# have finished at the back cost nothing.
	func tidy(now: float) -> void:
		_now = now
		_from = 0
		var count := swarm.visible_instance_count
		while count > 0 and ends[count - 1] <= now:
			count -= 1
		swarm.visible_instance_count = count

	# For something that leaves at that moment, which may still be to come.
	func take(leaves: float, life: float) -> int:
		while _from < ends.size() and ends[_from] > minf(leaves, _now):
			_from += 1
		var slot := _from
		if slot == ends.size():
			# Full, so somebody has to go.
			slot = _spill
			_spill = (_spill + 1) % ends.size()
		born[slot] = leaves
		ends[slot] = leaves + life
		swarm.visible_instance_count = maxi(swarm.visible_instance_count, slot + 1)
		return slot


class Stain:
	var slot: int
	# Which side of the map it's on.
	var side: int
	var key: Vector3i
	var ledge: Surfaces.Ledge
	# From the platform's middle, or in the world on rock.
	var at: Vector2
	var facing: Vector2
	var wide: float
	var fat: float
	var since: float
	# How many more seconds it has been drying.
	var older := 0.0
	# How far down its run had got by then, how far it's on its way to, and how far it can get. And how
	# much rock there is from here. See _room().
	var before: float
	var run: float
	var most: float
	var room: float


var surfaces: Surfaces
var wrecks: Array[Wreck] = []
# A Wreck.Style for everyone, for a test that wants to see one.
var forced := -1
# Finds the 3D rock that belongs to a ground, or null. See world.gd.
var rock := Callable()

var _clock := 0.0
# When the blood that's being written left the body.
var _now := 0.0
var _dice := RandomNumberGenerator.new()
var _ropes: Pool
var _drops: Pool
var _mess: MultiMesh
var _air_inks: Array[ShaderMaterial] = []
var _mess_inks: Array[ShaderMaterial] = []
var _scraps: Scraps
var _scrap_inks: Array[ShaderMaterial] = []
# The second draw of everything. See _swarm().
var _twins: Array[MultiMeshInstance3D] = []
var _next_stain := 0
var _gushes: Array[Gush] = []
# When each bead of each rope lands.
var _ends := PackedFloat32Array()
# The drops that are still looking for a place to land. The others wait in "_due" for the sixtieth of a
# second they come down in, and "_swept" is the last of those that's done.
var _falling: Array[Surfaces.Flight] = []
var _due := {}
var _swept := 0
# The grounds of every side of the map, the stains on each, and which side is in play. "_stains" is
# that side's.
var _grounds: Array[Arena.Ground] = []
var _marks: Array[Dictionary] = []
var _side := 0
var _stains := {}
# The turn that's tipping the canyon over, until its blood has changed sides. Which sides have ledges
# folded away while it does, and what drips once it's done: where, and how big.
var _tipping: Arena.Turn
var _folded: Array[bool] = []
var _drips: Array[Vector3] = []
var _slots: Array[Stain] = []
var _down := 1.0
var _pour := 0.0
# Everything hangs in the air while the map turns.
var _hung := false
var _eye := Vector3(0, 0, 30)
var _series: Series
# The power of the shot that got each player.
var _causes := {}
# By fighter: where they last left a print, and how many more their feet are good for.
var _prints := {}


func _init() -> void:
	top_level = true
	_ropes = Pool.new(_swarm(_liquid(BEADS, 5), ROPES, BLOOD, _air_inks, true))
	for ink: ShaderMaterial in _air_inks:
		ink.set_shader_parameter(&"beads", float(BEADS))
		ink.set_shader_parameter(&"lag", LAG)
		ink.set_shader_parameter(&"snap", SNAP)
	# Rounder than a rope, because some come straight at the camera.
	_drops = Pool.new(_swarm(_liquid(1, 8), DROPS, BLOOD, _air_inks))
	_mess = _swarm(_strip(), STAINS, STAIN, _mess_inks)
	_scraps = Scraps.new(_swarm(Scraps.mesh(), Scraps.MOST, SCRAP, _scrap_inks, true, true), _dice)
	_ends.resize(ROPES * FALLS)
	_slots.resize(STAINS)


# Two draws of the same instances: the second shows whatever the wrapped world repeats at the sides.
func _swarm(mesh: Mesh, count: int, shader: Shader, inks: Array[ShaderMaterial], colours := false, custom := false) -> MultiMesh:
	var swarm := MultiMesh.new()
	swarm.transform_format = MultiMesh.TRANSFORM_3D
	swarm.use_colors = colours
	swarm.use_custom_data = custom
	swarm.mesh = mesh
	swarm.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	swarm.instance_count = count
	swarm.visible_instance_count = 0
	for twin: int in 2:
		var ink := ShaderMaterial.new()
		ink.shader = shader
		ink.set_shader_parameter(&"twin", float(twin))
		inks.append(ink)
		var node := MultiMeshInstance3D.new()
		node.multimesh = swarm
		node.material_override = ink
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = swarm.custom_aabb
		add_child(node)
		if twin:
			_twins.append(node)
	return swarm


# See blood.gdshader: a tube for each bead, with five rings from its nose to its tail. The
# second skin is inside out, for the dark line.
static func _liquid(beads: int, sides: int) -> ArrayMesh:
	var points := PackedVector3Array()
	var marks := PackedVector2Array()
	var white := PackedColorArray()
	var order := PackedInt32Array()
	for layer: int in 2:
		for bead: int in beads:
			var first := points.size()
			for back: float in [0.0, 0.16, 0.45, 0.75, 1.0]:
				for side: int in sides:
					points.append(Vector3(cos(TAU * side / sides), back, sin(TAU * side / sides)))
					marks.append(Vector2(layer, bead))
					white.append(Color.WHITE)
			for ring: int in 4:
				for side: int in sides:
					var a := first + ring * sides + side
					var b := first + ring * sides + (side + 1) % sides
					var c := a + sides
					var d := b + sides
					order.append_array([d, a, b, d, c, a] if layer else [d, b, a, d, a, c])
	return _mesh(points, marks, white, order)


# See stain.gdshader: a coat with columns along the edge and three heights, and a run with a spine
# and two sides that end in a rounded tip.
static func _strip() -> ArrayMesh:
	var points := PackedVector3Array()
	var marks := PackedVector2Array()
	var cells := PackedColorArray()
	for layer: int in [1, 0]:
		for column: int in COLUMNS - 1:
			for row: int in 2:
				_facets(points, marks, cells, layer, Vector3(column * 2.0 / (COLUMNS - 1) - 1.0, row, 0), 2.0 / (COLUMNS - 1),
					(column + row) % 2 == 0, 0.42 if row else 0.62)
		for row: int in RUN.size():
			for side: int in 2:
				_facets(points, marks, cells, layer, Vector3(side - 1, row, 1), 1.0, side == 0, RUN[row][side])
	return _mesh(points, marks, cells)


# Two triangles, "across" wide and one row high.
static func _facets(points: PackedVector3Array, marks: PackedVector2Array, cells: PackedColorArray, layer: int, from: Vector3, across: float, flip: bool, light: float) -> void:
	var corners := [from, from + Vector3(across, 0, 0), from + Vector3(across, 1, 0), from + Vector3(0, 1, 0)]
	var order := [0, 1, 3, 1, 2, 3] if flip else [0, 1, 2, 0, 2, 3]
	for i: int in 6:
		points.append(corners[order[i]])
		marks.append(Vector2(layer, 0))
		cells.append(Color((points.size() / 3 % 60) / 64.0, light, 0))


static func _mesh(points: PackedVector3Array, marks: PackedVector2Array, inks: PackedColorArray, order := PackedInt32Array()) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = marks
	arrays[Mesh.ARRAY_COLOR] = inks
	if order:
		arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# Null behind the title and the menus, where nobody bleeds.
func show_match(series: Series) -> void:
	if _series and _series.event.is_connected(_event):
		_series.event.disconnect(_event)
	_series = series
	visible = series != null
	if series:
		series.event.connect(_event)
		reset(series.arena)
	else:
		_clear()
		surfaces = null


func _event(kind: StringName, _actor: int, target: int, at: Vector2, value: int) -> void:
	match kind:
		&"ko": _causes[target] = value
		&"map": reset(_series.arena)
		&"dig":
			_change_sides()
			_undermine(at, value)
		&"fall", &"crumble":
			# A piece of rock has come loose and is no longer part of the ground.
			var box := _series.boulder.box()
			_change_sides()
			_undermine(box.get_center(), box.size.length() * 0.5)


# A clean map.
func reset(arena: Arena) -> void:
	_clear()
	surfaces = Surfaces.new(arena)
	_change_sides()
	_dice.seed = arena.map_seed + 77
	_down = arena.down
	_pour = surfaces.pour
	_light()


func _clear() -> void:
	for wreck: Wreck in wrecks:
		wreck.queue_free()
	wrecks.clear()
	_causes.clear()
	_prints.clear()
	Model.fallen.clear()
	Model.soaked.clear()
	_clock = 0.0
	_now = 0.0
	_swept = 0
	_gushes.clear()
	_empty_air()
	_scraps.clear()
	_hung = false
	_grounds.clear()
	_marks.clear()
	_folded.clear()
	_drips.clear()
	_tipping = null
	_stains = {}
	_slots.fill(null)
	_next_stain = 0
	_mess.visible_instance_count = 0
	for ink: ShaderMaterial in _mess_inks:
		ink.set_shader_parameter(&"turned", -10.0)


func _empty_air() -> void:
	_falling.clear()
	_due.clear()
	_ropes.clear()
	_drops.clear()


func dress(night: bool) -> void:
	for ink: ShaderMaterial in _air_inks + _mess_inks:
		ink.set_shader_parameter(&"edge_ink", Vector3(0.20, 0.0, 0.26) if night else Vector3(0.30, 0.0, 0.18))


func tick(dt: float, quiet := false) -> void:
	if not surfaces:
		return
	surfaces.update()
	_change_sides()
	if surfaces.arena.turn:
		_hung = true
		_take(quiet)
		_light()
		return
	_clock += dt
	_now = _clock
	_ropes.tidy(_clock)
	_drops.tidy(_clock)
	if _hung:
		_hung = false
		_uproot()
	elif surfaces.pour != _pour:
		_turn_over()
	_gush()
	_take(quiet)
	for i: int in range(wrecks.size() - 1, -1, -1):
		var wreck := wrecks[i]
		var alive := wreck.tick(dt)
		for burst: Array in wreck.bursts:
			_spray(wreck, burst[0], burst[1], burst[2], quiet, burst[3])
		for slap: Array in wreck.slaps:
			slapped.emit(slap[0], slap[1], slap[2])
		_bleed(wreck, dt, quiet)
		if not alive:
			wreck.queue_free()
			wrecks.remove_at(i)
	_scraps.tick(dt, surfaces)
	if _series:
		for body: Fighter in _series.fighters:
			_tread(body)
	_land()
	_follow()
	_light()


# Whoever has just fallen.
func _take(quiet: bool) -> void:
	for left: Model.Remains in Model.fallen:
		_burst(left, quiet)
	Model.fallen.clear()


func _light() -> void:
	var arena := surfaces.arena
	var middle := surfaces.middle()
	for ink: ShaderMaterial in _air_inks + _mess_inks + _scrap_inks:
		ink.set_shader_parameter(&"clock", _clock)
		ink.set_shader_parameter(&"middle", middle)
		ink.set_shader_parameter(&"map", Vector2(arena.width, arena.height))
		ink.set_shader_parameter(&"edge", 1.35 / arena.view.x.x)
	var seen := _seen()
	var watched := mini(seen.size(), SEEN)
	seen.resize(SEEN)
	for ink: ShaderMaterial in _air_inks:
		ink.set_shader_parameter(&"pull", surfaces.pour)
		ink.set_shader_parameter(&"seen", seen)
		ink.set_shader_parameter(&"watched", watched)
	for ink: ShaderMaterial in _mess_inks:
		ink.set_shader_parameter(&"down", surfaces.down)
	# Only a picture that's nearly as wide as the map shows anything twice. A canyon tipping over isn't
	# always in the middle of it, though.
	var wide := arena.turn != null or Arena.SCREEN.x / arena.view.x.x + 120.0 > arena.width
	for node: MultiMeshInstance3D in _twins:
		node.visible = wide


# Who blood mustn't swallow: whoever is still in play, and heads that have just come off.
func _seen() -> PackedVector3Array:
	var seen := PackedVector3Array()
	if _series:
		for body: Fighter in _series.fighters:
			if body.hp > 0:
				seen.append(Vector3(body.center().x, body.center().y, SPARED))
			elif body.head:
				seen.append(Vector3(body.head.pos.x, body.head.pos.y, SPARED_HEAD))
	for wreck: Wreck in wrecks:
		var skull := wreck.skull()
		if skull.is_finite():
			seen.append(Vector3(skull.x, skull.y, SPARED_HEAD))
	return seen


# After the camera, the rock and the fighters have moved. What isn't stuck to the rock keeps its own
# distance from the eye.
func line_up(eye: Vector3) -> void:
	_eye = eye
	if not surfaces:
		return
	for ink: ShaderMaterial in _air_inks:
		ink.set_shader_parameter(&"behind", 1.0 - AIR / eye.z)
		ink.set_shader_parameter(&"before", 1.0 - NEAR / eye.z)
	for ink: ShaderMaterial in _scrap_inks:
		ink.set_shader_parameter(&"share", 1.0 - LITTER / eye.z)
	for wreck: Wreck in wrecks:
		wreck.lane(eye, FALLEN, ASIDE)
	var sides := PackedVector4Array()
	sides.resize(SIDES * 4)
	for i: int in mini(SIDES, _grounds.size()):
		var stand := Transform3D.IDENTITY
		var ends := Vector2(1, 0)
		var face: Terrain = rock.call(_grounds[i]) if rock.is_valid() else null
		if face and face.visible:
			stand = face.transform
			ends = face.ends
			# Not set until the side has been cut for the first time.
			var fold: Variant = face.paint.get_shader_parameter(&"fold")
			_fold(i, 1.0 if fold == null else fold.z)
		elif not face and i == _side:
			# The flat picture of the rock never turns.
			ends = Terrain.EVERYWHERE
		var turn := stand.basis
		sides[i * 4] = Vector4(turn.x.x, turn.y.x, turn.z.x, stand.origin.x)
		sides[i * 4 + 1] = Vector4(turn.x.y, turn.y.y, turn.z.y, stand.origin.y)
		sides[i * 4 + 2] = Vector4(turn.x.z, turn.y.z, turn.z.z, stand.origin.z)
		sides[i * 4 + 3] = Vector4(ends.x, ends.y, 0, 0)
	for ink: ShaderMaterial in _mess_inks:
		ink.set_shader_parameter(&"sides", sides)


# --- A knockout ---------------------------------------------------------------------------------


func _burst(left: Model.Remains, quiet: bool) -> void:
	var wreck := Wreck.new(left, Actors.SIZE, surfaces, _dice, _style(left))
	add_child(wreck)
	wreck.lane(_eye, FALLEN, ASIDE)
	wrecks.append(wreck)
	if wrecks.size() > WRECKS:
		wrecks[0].queue_free()
		wrecks.remove_at(0)
	_spray(wreck, wreck.gash(), left.impact.normalized(), SHARES[wreck.style], quiet)
	if wreck.style == Wreck.Style.BEAM:
		# Out of the other side as well.
		_spray(wreck, wreck.gash(), -left.impact.normalized(), SHARES[wreck.style], quiet)


# How a body goes: by what hit it, and by luck.
func _style(left: Model.Remains) -> Wreck.Style:
	if forced >= 0:
		return forced as Wreck.Style
	match left.how:
		&"stomp", &"rock": return Wreck.Style.STOMP
		&"punch": return Wreck.Style.PUNCH
		&"beam": return Wreck.Style.BEAM
		&"spikes", &"walls": return Wreck.Style.BURST
	var roll := _dice.randf()
	match Powers.family(_causes.get(left.id, 0)):
		# Discs cut people in half, saws take heads off, and rockets leave nothing standing.
		Powers.Family.SPIN: return Wreck.Style.HALVED if roll < 0.7 else Wreck.Style.BURST
		Powers.Family.BUZZ: return Wreck.Style.HEADLESS if roll < 0.75 else Wreck.Style.BURST
		Powers.Family.COMET, Powers.Family.LAG: return Wreck.Style.BURST
	# With the head off and hopping about already, the body usually runs on without it.
	var luck := 0.6 if left.headless else 0.3
	if roll < luck:
		return Wreck.Style.HEADLESS
	return Wreck.Style.HALVED if roll < luck + 0.2 else Wreck.Style.BURST


# A wound opens. "shot" is the way it was hit, and a share of 1 is a whole body's worth. "off" is the
# way a surface faces that the body itself was thrown against, or zero.
func _spray(wreck: Wreck, at: Vector2, shot: Vector2, share: float, quiet: bool, off := Vector2.ZERO) -> void:
	var up := -surfaces.down
	if quiet:
		share *= 0.45
	if shot == Vector2.ZERO:
		shot = Vector2(0, up)
	if wreck.style == Wreck.Style.STOMP:
		# Out from under the boots.
		off = Vector2(0, up)
		at = wreck.root + off * 8.0
	var gush := Gush.new()
	gush.at = at
	gush.share = share
	gush.born = _clock
	if off:
		_split(gush, at, off, shot, share * 0.75)
	else:
		# Out of the far side, the way the shot was going.
		var behind := _behind(at, shot)
		gush.jets.append(Jet.new(at + shot * 6.0, shot, share * (0.6 if behind else 1.0), 1.15 if wreck.style == Wreck.Style.PUNCH else 1.0))
		if behind:
			_split(gush, behind.at + behind.facing * 8.0, behind.facing, shot, share * 0.5, behind.after)
	_gushes.append(gush)
	_scraps.burst(wreck.player, at, gush.jets.map(func(jet: Jet) -> Vector2: return jet.way), share, surfaces.down)
	if wreck.face.is_finite():
		_scraps.stare(wreck.face, surfaces.down)
		wreck.face = Vector2.INF
	if _series:
		for body: Fighter in _series.fighters:
			var there := surfaces.arena.delta(at, body.center())
			# Whoever stands in the way of a jet gets most of it.
			var reach := SPLASH * 0.6
			for jet: Jet in gush.jets:
				reach = maxf(reach, SPLASH * 1.5 * jet.way.dot(there.normalized()))
			var near := 1.0 - there.length() / reach
			if body.hp > 0 and near > 0.0:
				Model.soaked[body.id] = minf(SOAKED, Model.soaked.get(body.id, 0.0) + SOAKED * near * share)
	# Tongues round the root of each jet, which the air stops short, and a little that splashes back.
	for i: int in roundi(6 * share):
		var jet := gush.jets[i % gush.jets.size()]
		var way := jet.way.rotated(_dice.randf_range(-0.25, 0.25))
		_now = _clock + jet.late
		_rope(jet.at, way * 1500.0 * jet.fast * _dice.randf_range(0.4, 1.0), _dice.randf_range(10, 15), 0.03, _dice.randf_range(0.16, 0.28), 8.0)
	_now = _clock
	for i: int in roundi(3 * share):
		var way := (off if off else -shot).rotated(_dice.randf_range(-0.7, 0.7))
		_rope(at + way * 4.0, way * 1500.0 * _dice.randf_range(0.18, 0.32), _dice.randf_range(9, 13), 0.03, _dice.randf_range(0.14, 0.22), 8.0)
	# What comes at the camera. Not much, because it's in front of the living.
	if not quiet:
		for i: int in int(4 * share):
			var way := Vector2.from_angle(_dice.randf() * TAU) * _dice.randf_range(60, 330)
			_drop(at, 8.0, Vector3(way.x, way.y + up * 90.0, _dice.randf_range(240, 640)), _wide(5.0, 11.0), _dice.randf_range(0.25, 0.45), 0.0, true)


# What stops a jet right behind the body, or null.
func _behind(at: Vector2, shot: Vector2) -> Surfaces.Landing:
	var flight := Surfaces.Flight.new()
	flight.from = at
	flight.go = shot * 1200.0
	surfaces.follow(flight, 0.04)
	return flight.landing if flight.landing and flight.landing.facing else null


# Blood that can't go on goes both ways along what stops it, a little off it, and most of it the way the
# shot was going. It's slower up and down a wall than along a floor.
static func _split(gush: Gush, at: Vector2, off: Vector2, shot: Vector2, share: float, late := 0.0) -> void:
	for side: Vector2 in [off.orthogonal(), -off.orthogonal()]:
		var lean := shot.dot(side)
		gush.jets.append(Jet.new(at, (side + off * 0.12).normalized(), share * (1.0 + 0.5 * lean), (0.62 if off.x else 0.85) + 0.25 * lean, late))


# The rest of what comes out of each new wound.
func _gush() -> void:
	var up := -surfaces.down
	for gush: Gush in _gushes:
		gush.step += 1
		for jet: Jet in gush.jets:
			_now = gush.born + jet.late
			if gush.step == 1:
				_jet(jet)
				continue
			if gush.step == 2:
				# Threads that get ahead of the jet.
				for i: int in roundi(7 * jet.share):
					var go := jet.way.rotated(_dice.randf_range(-0.35, 0.35)) * _dice.randf_range(700, 1500) * jet.fast
					_rope(jet.at, go + Vector2(0, up * 90.0), _dice.randf_range(5, 8.5), _dice.randf_range(0.05, 0.10))
			else:
				# A plume, which leans the same way.
				for i: int in roundi(9 * jet.share):
					var go := jet.way * jet.fast * _dice.randf_range(100, 480)
					_rope(gush.at, go + Vector2(_dice.randf_range(-80, 80), up * _dice.randf_range(200, 520)), _wide(5.0, 12.0), _dice.randf_range(0.05, 0.12))
			# And half of a mist of small ones.
			for i: int in int(45 * jet.share):
				var go := Vector2.from_angle(_dice.randf() * TAU) * _dice.randf_range(60, 260)
				if i % 4:
					go = jet.way.rotated(_dice.randf_range(-0.5, 0.5)) * _dice.randf_range(200, 1300) * jet.fast
				_drop(jet.at, 0.0, Vector3(go.x, go.y + up * 120.0, 0), _wide(1.8, 5.5), _dice.randf_range(0.2, 0.45), _dice.randf_range(2.5, 7.0))
	_now = _clock
	_gushes = _gushes.filter(func(gush: Gush) -> bool: return gush.step < 3)


# The jet itself: thick ropes, ragged edges, and fat drops that get ahead of it.
func _jet(jet: Jet) -> void:
	var side := jet.way.orthogonal()
	var lift := Vector2(0, -90.0 * surfaces.down)
	var start := _now
	var thick := minf(1.0, 0.6 + 0.4 * jet.share)
	for wave: Vector4 in WAVES:
		_now = start + wave.x
		var count := maxi(1, roundi(wave.y * jet.share))
		for i: int in count:
			var aside := i - (count - 1) * 0.5
			var go := jet.way.rotated(aside * 0.10 + _dice.randf_range(-0.05, 0.05)) * wave.z * jet.fast * _dice.randf_range(0.86, 1.08)
			_rope(jet.at + side * aside * 5.0, go + lift, wave.w * thick * (1.0 - 0.16 * absf(aside)), 0.07)
	_now = start
	for i: int in roundi(4 * jet.share):
		var aside := _dice.randf_range(0.10, 0.22) * (1.0 if i % 2 else -1.0)
		_rope(jet.at, jet.way.rotated(aside) * _dice.randf_range(600, 950) * jet.fast + lift, _dice.randf_range(11, 15), _dice.randf_range(0.04, 0.08))
	for i: int in roundi(7 * jet.share):
		var go := jet.way.rotated(_dice.randf_range(-0.22, 0.22)) * _dice.randf_range(900, 1450) * jet.fast + lift
		_fall(jet.at, Vector3(go.x, go.y, 0), _dice.randf_range(8, 14))


# A string of blood. See blood.gdshader, which flies it. With no drag its beads come down and leave
# marks. Otherwise it's gone after "life" seconds.
func _rope(at: Vector2, go: Vector2, wide: float, delay: float, life := LIFE, drag := 0.0) -> void:
	var slot := _ropes.take(_now, life)
	var dice := _dice.randf()
	_ropes.swarm.set_instance_transform(slot, Transform3D(Vector3(go.x, go.y, _dice.randf_range(-12, 12)),
		Vector3(_now, life, wide), Vector3(dice, drag, delay), Vector3(at.x, at.y, 0)))
	for bead: int in FALLS:
		_ends[slot * FALLS + bead] = NEVER
	_mark(slot)
	if drag:
		return
	for bead: int in FALLS:
		# Where along the rope it is and how fat, as in blood.gdshader.
		var back := (bead + 0.5 + 0.5 * (_roll(dice, bead + 5.0) - 0.5)) / BEADS
		var flight := Surfaces.Flight.new()
		flight.slot = slot
		flight.bead = bead
		flight.from = at
		flight.go = (go * (1.0 - LAG * back)).rotated(LAG * 0.14 * sin(back * 5.0 + dice * 40.0))
		flight.born = _now + back * delay
		flight.wide = wide * (1.0 if bead == 0 else (0.87 if wide > THICK else 0.72) * lerpf(0.38, 1.3, _roll(dice, bead)))
		_seek(flight)


static func _roll(dice: float, k: float) -> float:
	return fposmod(dice * 7.13 + k * 0.618, 1.0)


func _mark(slot: int) -> void:
	var i := slot * FALLS
	_ropes.swarm.set_instance_color(slot, Color(_ends[i], _ends[i + 1], _ends[i + 2], _ends[i + 3]))


# Mostly small, now and then a fat one.
func _wide(low: float, high: float) -> float:
	return lerpf(low, high, pow(_dice.randf(), 2.2))


func _bleed(wreck: Wreck, dt: float, quiet: bool) -> void:
	var missile := wreck.missile()
	if missile:
		# Punched, so it leaves a ribbon behind it.
		var rate := 14.0 if quiet else 30.0
		for i: int in int(wreck.clock * rate) - int((wreck.clock - dt) * rate):
			var go := Vector2(missile.go.x, missile.go.y) * _dice.randf_range(0.25, 0.55)
			_rope(missile.at, go + Vector2(_dice.randf_range(-50, 50), _dice.randf_range(-50, 50)), _dice.randf_range(8, 14), _dice.randf_range(0.03, 0.06))
	for thud: Array in wreck.thuds:
		var at: Vector2 = thud[0]
		var up: Vector2 = thud[1]
		var hard: float = thud[3]
		_splat(at, up, thud[2], clampf(hard / 60.0, 5.0, 13.0), clampf(hard / 22.0, 8.0, 40.0))
		if hard >= 1000.0:
			# All of somebody at once.
			for i: int in 8:
				_splat(at + up.orthogonal() * _dice.randf_range(-46, 46), up, thud[2], _dice.randf_range(6, 13), _dice.randf_range(8, 40))
		for i: int in clampi(int(hard / 110.0), 1, 9):
			var go := up.rotated(_dice.randf_range(-1.1, 1.1)) * _dice.randf_range(60, 90 + hard * 0.35)
			_drop(at + up * 3.0, 0.0, Vector3(go.x, go.y, 0), _wide(3.5, 7.0), _dice.randf_range(0.18, 0.4))
	for spout: Wreck.Spout in wreck.spouts:
		var age := wreck.clock - spout.born
		# The neck and the waist gush. An arm or a leg only drips.
		var trunk := spout.joint <= Physique.SKULL
		var flow := maxf(0.0, 1.0 - age / 0.75)
		if trunk and wreck.pumping(spout):
			# The heart hasn't noticed yet either.
			flow = 2.4 * pow(maxf(0.0, sin(age * 19.0 + 0.6)), 2.0)
		if flow <= 0.0:
			continue
		spout.due += (12.0 if trunk else 17.0) * flow * dt * (0.5 if quiet else 1.0)
		while spout.due > 0.0:
			spout.due -= 1.0
			var at := wreck.mouth(spout)
			var out := wreck.facing(spout)
			var speed := _dice.randf_range(90, 330) * (1.5 if trunk else 1.0) * (0.4 + 0.6 * minf(flow, 1.3))
			var go := Vector3(out.x, -out.y, 0) * speed + wreck.drift(spout) * 0.55
			go += Vector3(_dice.randf_range(-40, 40), _dice.randf_range(-40, 40), 0)
			if trunk:
				_rope(Vector2(at.x, at.y), Vector2(go.x, go.y), _dice.randf_range(6, 10), _dice.randf_range(0.05, 0.09))
			elif _dice.randf() < 0.4:
				_fall(Vector2(at.x, at.y), go, _wide(4.0, 8.0))
			else:
				_drop(Vector2(at.x, at.y), 0.0, Vector3(go.x, go.y, 0), _wide(3.0, 7.0), _dice.randf_range(0.3, 0.6))


# --- Drops --------------------------------------------------------------------------------------


# Writes one drop, which then flies by itself. See blood.gdshader.
func _drop(at: Vector2, depth: float, go: Vector3, wide: float, life: float, drag := 0.0, front := false) -> int:
	var slot := _drops.take(_now, life)
	_drops.swarm.set_instance_transform(slot, Transform3D(go, Vector3(_now, life, wide), Vector3(_dice.randf() * 0.99 + float(front), drag, 0), Vector3(at.x, at.y, depth)))
	return slot


# The same, for a drop that leaves a mark where it comes down.
func _fall(at: Vector2, go: Vector3, wide: float) -> void:
	var flight := Surfaces.Flight.new()
	flight.slot = _drop(at, 0.0, Vector3(go.x, go.y, 0), wide, LIFE)
	flight.from = at
	flight.go = Vector2(go.x, go.y)
	flight.born = _now
	flight.wide = wide
	_seek(flight)


func _seek(flight: Surfaces.Flight) -> void:
	flight.ahead = 0.06 + 0.015 * ((flight.slot * 7 + flight.bead + 1) % 5)
	_falling.append(flight)


func _land() -> void:
	for i: int in range(_falling.size() - 1, -1, -1):
		var flight := _falling[i]
		var age := _clock - flight.born
		if flight.seen >= age + 0.03:
			continue
		surfaces.follow(flight, age + flight.ahead)
		var landing := flight.landing
		if landing:
			_finish(flight)
			if landing.facing:
				var when := maxi(_swept + 1, ceili((flight.born + landing.after) * 60.0))
				if when not in _due:
					_due[when] = []
				_due[when].append(flight)
		elif flight.seen < LIFE:
			continue
		# The last one takes its place.
		var last: Surfaces.Flight = _falling.pop_back()
		if i < _falling.size():
			_falling[i] = last
	while _swept < floori(_clock * 60.0 + 0.01):
		_swept += 1
		for flight: Surfaces.Flight in _due.get(_swept, []):
			_touch(flight)
		_due.erase(_swept)


# It's down.
func _touch(flight: Surfaces.Flight) -> void:
	var landing := flight.landing
	if landing.ledge and not landing.ledge.panel.solid or not landing.ledge and not surfaces.backed(landing.at, landing.facing):
		# What it was about to hit is gone, so it falls on.
		_fall(landing.at + landing.facing * 2.0, Vector3(flight.go.x, flight.go.y + surfaces.pour * landing.after, 0), flight.wide)
	else:
		_splat(landing.at, landing.facing, landing.ledge, flight.wide * 1.15, flight.wide * 2.7)
		if flight.wide >= THICK:
			# More than can stay there: it spreads, and some of it bounces.
			for side: float in [-11.0, 11.0]:
				_splat(landing.at + landing.facing.orthogonal() * side, landing.facing, landing.ledge, flight.wide * 0.7, flight.wide * 2.0)
			var along := Vector2(flight.go.x, flight.go.y + surfaces.pour * landing.after).slide(landing.facing)
			for i: int in 3:
				var go := along * _dice.randf_range(0.1, 0.6) + landing.facing.rotated(_dice.randf_range(-0.9, 0.9)) * _dice.randf_range(90, 300)
				_drop(landing.at + landing.facing * 3.0, 0.0, Vector3(go.x, go.y, 0), _wide(3.5, 8.0), _dice.randf_range(0.2, 0.4))


# Tells the graphics card when a drop will be gone.
func _finish(flight: Surfaces.Flight) -> void:
	var slot := flight.slot
	var pool := _drops if flight.bead < 0 else _ropes
	if pool.born[slot] > flight.born + 0.001:
		# Something newer is using it by now.
		return
	var gone := flight.born + flight.landing.after
	if flight.bead < 0:
		pool.ends[slot] = gone
		pool.swarm.set_instance_transform(slot, Transform3D(Vector3(flight.go.x, flight.go.y, 0), Vector3(flight.born, -flight.landing.after, flight.wide),
			Vector3(0.5, 0, 0), Vector3(flight.from.x, flight.from.y, 0)))
		return
	_ends[slot * FALLS + flight.bead] = gone - pool.born[slot]
	_mark(slot)
	var last := 0.0
	for bead: int in FALLS:
		last = maxf(last, _ends[slot * FALLS + bead])
	pool.ends[slot] = pool.born[slot] + minf(LIFE, last)


# Gravity turned over or changed: every drop that was going to land carries on from where it is.
func _turn_over() -> void:
	var before := _pour
	_pour = surfaces.pour
	if _down != surfaces.down:
		for ink: ShaderMaterial in _mess_inks:
			ink.set_shader_parameter(&"turned", _clock)
	_down = surfaces.down
	var flying := _falling.duplicate()
	for bunch: Array in _due.values():
		flying.append_array(bunch)
	_falling.clear()
	_due.clear()
	if _pour == before:
		# Only what was going to land has to change its mind. The mist can stay.
		for flight: Surfaces.Flight in flying:
			_pluck(flight)
	else:
		_empty_air()
	for flight: Surfaces.Flight in flying:
		var age := maxf(0.0, _clock - flight.born)
		var at := flight.from + flight.go * age + Vector2(0, 0.5 * before * age * age)
		if not surfaces.buried(at):
			_fall(at, Vector3(flight.go.x, flight.go.y + before * age, 0), flight.wide)


# Takes a drop out of the air, or the whole rope that it's part of.
func _pluck(flight: Surfaces.Flight) -> void:
	var pool := _drops if flight.bead < 0 else _ropes
	if pool.born[flight.slot] > flight.born + 0.001:
		# Something newer is using it by now.
		return
	pool.ends[flight.slot] = 0.0
	pool.swarm.set_instance_transform(flight.slot, NOTHING)


# The map has turned its other side round. What's in the air has to land somewhere else, and what
# was lying about falls.
func _uproot() -> void:
	if _tipping:
		_carry_over()
	_turn_over()
	for drip: Vector3 in _drips:
		_drip(Vector2(drip.x, drip.y), drip.z)
	_drips.clear()
	for wreck: Wreck in wrecks:
		wreck.uproot()
	_scraps.uproot(surfaces)


# --- Stains -------------------------------------------------------------------------------------


# Each side of the map keeps its own.
func _change_sides() -> void:
	var ground := surfaces.arena.ground
	var side := _grounds.find(ground)
	if side < 0:
		side = _grounds.size()
		_grounds.append(ground)
		_marks.append({})
		_folded.append(false)
	elif side == _side:
		return
	_side = side
	_stains = _marks[side]
	var turn := surfaces.arena.turn
	_tipping = turn if turn and turn.kind == Rules.World.ROLL else null
	for stain: Stain in _stains.values():
		if stain.ledge:
			# It may have moved since.
			_write(stain)
		elif not surfaces.backed(stain.at, stain.facing):
			# Holes in the rock two sides share reach the one that's out of sight as well.
			_wipe(stain)


# In a canyon that's tipping over, the ledges in the middle fold away on the old side before the new
# side's come out, and blood only shows on them while they're whole. "grown" is how much of their size
# they have by now. As the last of the old ones goes, the rock between them becomes the new side's.
func _fold(side: int, grown: float) -> void:
	if _tipping and side != _side and grown <= 0.0:
		_carry_over()
	if _folded[side] == (grown < 1.0):
		return
	_folded[side] = grown < 1.0
	for stain: Stain in _marks[side].values():
		if stain.ledge:
			_write(stain)


# Whether a spot is in the middle of a canyon that's tipping over, in the square both sides share.
func _shared(at: Vector2, turn: Arena.Turn) -> bool:
	return absf(surfaces.arena.delta(turn.pivot, at).x) < surfaces.arena.height * 0.5


# Blood on the rock both sides share goes along when the canyon tips over. What's still wet runs again
# from there, and what's left without a surface comes down once everything does.
func _carry_over() -> void:
	var turn := _tipping
	_tipping = null
	for stain: Stain in _marks[_grounds.find(turn.from.ground)].values():
		if stain.ledge or not _shared(stain.at, turn):
			continue
		_wipe(stain)
		var off := surfaces.arena.delta(turn.pivot, stain.at)
		stain.facing = Vector2(-stain.facing.y, stain.facing.x) * turn.way
		stain.at = turn.pivot + Vector2(-off.y, off.x) * turn.way
		stain.older = minf(stain.older + _clock - stain.since, 12.0)
		var wet := smoothstep(9.0, 3.0, stain.older)
		var held := _find_surface(stain)
		if _drips.size() < DRIPS and stain.facing.y * surfaces.down > -0.5 and (not held or wet * stain.wide > _dice.randf_range(6.0, 24.0)):
			_drips.append(Vector3(stain.at.x, stain.at.y, stain.wide * (0.45 if held else 0.6)))
		if not held:
			continue
		stain.key = _patch(stain.at, stain.facing, null)
		var other: Stain = _stains.get(stain.key)
		if other and other.wide > stain.wide:
			continue
		if other:
			_wipe(other)
		stain.side = _side
		stain.since = _clock
		stain.before = 0.0
		stain.room = _room(stain.at, stain.facing, null)
		stain.most = minf(_channel(stain.key, stain.facing), stain.room)
		stain.run = minf(stain.wide * 2.2, stain.most) * wet
		_slots[stain.slot] = stain
		_stains[stain.key] = stain
		_write(stain)


# The new side has been tidied up a little, so what a stain was on can be a cell or two away.
func _find_surface(stain: Stain) -> bool:
	for step: int in [0, 1, -1, 2, -2]:
		var at := stain.at + stain.facing * step * Surfaces.CELL
		if surfaces.backed(at, stain.facing):
			stain.at = at
			return true
	return false


# Which stretch of which surface a spot is on. Each has one stain.
static func _patch(at: Vector2, facing: Vector2, ledge: Surfaces.Ledge) -> Vector3i:
	if ledge:
		return Vector3i(1000 + ledge.index, floori((at.x - ledge.panel.pos.x) / 9.0), int(facing.y))
	return Vector3i(floori(at.x / 9.0), floori(roundf(at.y) / 9.0), int(facing.x * 2.0 + facing.y))


# Blood on a surface. Where there already is some, it spreads and runs further.
func _splat(at: Vector2, facing: Vector2, ledge: Surfaces.Ledge, wide: float, run: float) -> void:
	var spot := at
	wide = minf(wide, 24.0)
	if ledge:
		var margin := minf(wide * 0.4, (ledge.right - ledge.left) * 0.5)
		at.x = clampf(at.x, ledge.left + margin, ledge.right - margin)
		spot = Vector2(at.x - ledge.panel.pos.x, 0.0 if facing.y < 0.0 else ledge.panel.depth)
	elif not surfaces.backed(at, facing):
		return
	else:
		# As much as there's room for before the next corner.
		var side := facing.orthogonal() * 0.4
		while wide > 10.0 and not (surfaces.backed(at + side * wide, facing) and surfaces.backed(at - side * wide, facing)):
			wide *= 0.7
	var key := _patch(at, facing, ledge)
	var stain: Stain = _stains.get(key)
	if stain:
		stain.before = _ran(stain)
		stain.wide = maxf(stain.wide, minf(stain.wide + wide * 0.4, 20.0))
		stain.fat = maxf(stain.fat, minf(stain.fat + 0.4, 8.0 if wide > THICK else 6.0))
		stain.run = minf(stain.run + run * 0.45, stain.most)
	else:
		stain = Stain.new()
		stain.slot = _next_stain
		_next_stain = (_next_stain + 1) % STAINS
		var old := _slots[stain.slot]
		if old:
			_marks[old.side].erase(old.key)
		_slots[stain.slot] = stain
		stain.side = _side
		_mess.visible_instance_count = maxi(_mess.visible_instance_count, stain.slot + 1)
		stain.key = key
		stain.ledge = ledge
		stain.at = spot
		stain.facing = facing
		stain.wide = maxf(wide, 5.0)
		stain.fat = 2.6 + wide * 0.12
		stain.room = _room(at, facing, ledge)
		stain.most = minf(_channel(key, facing), stain.room)
		stain.run = minf(run, stain.most)
		_stains[key] = stain
	stain.since = _clock
	stain.older = 0.0
	_write(stain)


# How far blood runs down from a patch, if there's rock for it. It finds its way in few places, never
# two side by side and hardly ever from a ceiling.
func _channel(key: Vector3i, facing: Vector2) -> float:
	var step := key.y if facing.x else key.x
	var bunch := floori(step / 3.0)
	var luck := float(absi(hash(Vector3i(bunch, key.x if facing.x else key.y, key.z))) % 9973) / 9973.0
	if step - bunch * 3 != int(luck * 2.0):
		return 0.0
	var chance := fposmod(luck * 57.0, 1.0)
	var far := fposmod(luck * 313.0, 1.0)
	if facing.y * surfaces.down > 0.0:
		return lerpf(3.0, 8.0, far) if chance < 0.25 else 0.0
	return lerpf(9.0, LONGEST, pow(far, 1.6)) if chance < 0.75 else 0.0


# How far the rock goes on from a spot on its surface: down a wall, or in from anything else.
func _room(at: Vector2, facing: Vector2, ledge: Surfaces.Ledge) -> float:
	if ledge:
		# Only the top of a glass plank is solid.
		return 6.0 if ledge.panel.kind == Arena.Kind.GLASS else ledge.panel.depth
	var way := Vector2(0, surfaces.down) if facing.x else -facing
	var room := 0.0
	while room < LONGEST:
		var spot := at + way * (room + Surfaces.CELL * 0.5)
		if not (surfaces.backed(spot, facing) if facing.x else surfaces.buried(spot)):
			return room
		room += Surfaces.CELL
	return PLENTY


# Feet that have been in fresh blood leave prints until they run out of it.
func _tread(body: Fighter) -> void:
	if body.hp <= 0:
		_prints.erase(body.id)
	if body.hp <= 0 or not body.ground:
		return
	var last: Vector3 = _prints.get(body.id, Vector3(INF, INF, 0))
	if surfaces.arena.delta(Vector2(last.x, last.y), body.pos).length() < STRIDE:
		return
	var ledge: Surfaces.Ledge = null
	for one: Surfaces.Ledge in surfaces.ledges:
		if one.panel == body.ground:
			ledge = one
	var up := Vector2(0, -surfaces.down)
	var puddle: Stain = _stains.get(_patch(body.pos, up, ledge))
	if not puddle and last.z > 0.0:
		_splat(body.pos, up, ledge, 3.0 + 4.0 * last.z / PRINTS, 0.0)
		last.z -= 1.0
	elif puddle and puddle.wide > 8.0 and _clock - puddle.since + puddle.older < 12.0:
		last.z = PRINTS
	_prints[body.id] = Vector3(body.pos.x, body.pos.y, last.z)


func _ran(stain: Stain) -> float:
	return lerpf(stain.before, stain.run, 1.0 - exp(-(_clock - stain.since) * 1.5))


func _write(stain: Stain) -> void:
	var at := stain.at + stain.ledge.panel.pos if stain.ledge else stain.at
	var turn := surfaces.arena.turn
	if turn and _folded[stain.side] and stain.ledge and _shared(stain.ledge.panel.pos, turn):
		_mess.set_instance_transform(stain.slot, NOTHING)
		return
	# Glass and lifts are cut straight down, and rock slopes back from its edge.
	var sheer := stain.ledge != null and stain.ledge.panel.kind in [Arena.Kind.GLASS, Arena.Kind.LIFT]
	_mess.set_instance_transform(stain.slot, Transform3D(Vector3(stain.facing.x, stain.facing.y, stain.wide),
		Vector3(stain.since, stain.before, stain.run), Vector3(_place(stain), stain.fat, stain.side + SIDES * floorf(stain.room)),
		Vector3(at.x, at.y, float(sheer) + 2.0 * floorf(stain.older * 8.0))))


# How far along its surface it is. Each surface starts somewhere else, or they would all look the same.
static func _place(stain: Stain) -> float:
	return stain.at.y + roundf(stain.at.x) * 37.0 if stain.facing.x else stain.at.x + roundf(stain.at.y) * 37.0


func _wipe(stain: Stain) -> void:
	_marks[stain.side].erase(stain.key)
	_slots[stain.slot] = null
	_mess.set_instance_transform(stain.slot, NOTHING)


# Stains ride their platforms, and fall when the glass under them breaks.
func _follow() -> void:
	var moved := {}
	for ledge: Surfaces.Ledge in surfaces.ledges:
		if ledge.shift or ledge.slide or not ledge.panel.solid:
			moved[ledge] = true
	if moved.is_empty():
		return
	for stain: Stain in _stains.values():
		if stain.ledge not in moved:
			continue
		if stain.ledge.panel.solid:
			_write(stain)
		else:
			_shed(stain, stain.ledge.panel.pos + stain.at)


# The ground was shot away here. Whatever stuck to it falls, and nothing runs down where it was.
func _undermine(at: Vector2, radius: float) -> void:
	for stain: Stain in _stains.values():
		if stain.ledge:
			continue
		var far := surfaces.arena.delta(at, stain.at).length()
		if far < radius + 12.0 and not surfaces.backed(stain.at, stain.facing):
			_shed(stain, stain.at)
		elif far < radius + LONGEST + 12.0:
			var room := _room(stain.at, stain.facing, null)
			if room == stain.room:
				continue
			stain.before = minf(_ran(stain), room)
			stain.room = room
			stain.most = minf(stain.most, room)
			stain.run = minf(stain.run, room)
			_write(stain)
	_scraps.undermine(at, radius, surfaces)


func _shed(stain: Stain, at: Vector2) -> void:
	_wipe(stain)
	_drip(at, stain.wide * 0.6)


func _drip(at: Vector2, wide: float) -> void:
	_fall(at + Vector2(0, 4.0 * surfaces.down), Vector3(_dice.randf_range(-50, 50), 30.0 * surfaces.down, 0), clampf(wide, 4.0, 9.0))
