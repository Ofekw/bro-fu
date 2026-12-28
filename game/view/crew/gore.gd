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
const Relief := preload("res://game/relief.gd")
const Rules := preload("res://game/rules.gd")
const Scraps := preload("res://game/view/crew/scraps.gd")
const Series := preload("res://game/series.gd")
const Sword := preload("res://game/sword.gd")
const Surfaces := preload("res://game/view/crew/surfaces.gd")
const Terrain := preload("res://game/view/terrain.gd")
const Wreck := preload("res://game/view/crew/wreck.gd")
const BLOOD := preload("res://game/view/crew/blood.gdshader")
const BLOT := preload("res://game/view/crew/blot.gdshader")
const SCRAP := preload("res://game/view/crew/scrap.gdshader")
const STAIN := preload("res://game/view/crew/stain.gdshader")

# A rope is a string of beads. Only the first few come down and leave marks.
const ROPES := 240
const BEADS := 6
const FALLS := 4
const DROPS := 1400
const STAINS := 640
# Blots on the ground of the lying canyon, how many of the latest can still grow, and half the length of the largest.
const BLOTS := 160
const LATEST := 24
const LARGEST := 27.0
const WRECKS := 6
# How many sides a map can have: level, turned to its other face and tipped over.
const SIDES := 3
const LIFE := 1.5
# How much slower a rope's tail is than its front, and roughly how long it stays in one piece.
const LAG := 0.62
const SNAP := 0.26
# When a bead lands that isn't going to.
const NEVER := 9.0
# What an instance that isn't in use looks like.
const NOTHING := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
# In units: how far in front of the rock's edge blood flies, scraps flutter and the first fighter's
# pieces lie, and how much further each of the others' do. The living stand in front of all of it.
const AIR := 0.08
const LITTER := 0.3
const FALLEN := 0.3
const ASIDE := 0.25
# And how far those are who have just been cut in two: in front of everybody alive.
const SHOWN := 4.6
# The same over the lying canyon, whose ground comes up towards the eye.
const OVER := 0.6
# Blood on a surface: how many columns its coat has, how light the top of that is, and how light each
# facet of its run is, from root to tip, on its dark and its light side. A bead goes down it, past lumps
# that look the same behind it (from LUMPS on) as ahead (from AHEAD on). Two drops that have broken off
# come after that, with a gap before each. And which rows of all these are fat enough to shine.
const COLUMNS := 7
const TOP_LIGHT := 0.75
const RUN := [[0.4, 0.5], [0.0, 0.5], [0.2, 0.9], [0.0, 0.5], [0.0, 0.8], [0.0, 0.8], [0.0, 0.5],
	[0.0, 0.5], [0.2, 0.9], [0.0, 0.5], [0.0, 0.8], [0.0, 0.5], [0.0, 0.8], [0.0, 1.0], [0.0, 0.5],
	[], [0.2, 0.5], [0.0, 0.8], [0.0, 1.0], [0.0, 0.5], [], [0.2, 0.5], [0.0, 0.8], [0.0, 1.0], [0.0, 0.5]]
const LUMPS := 1
const AHEAD := 7
const SHINY := [6, 13, 18, 23]
# In pixels: how much of a surface each stain looks after, how far blood runs at most, how far into the
# rock it always looks, and what stands for rock that goes on for longer than that.
const PATCH := 9.0
const FARTHEST := 110.0
const NEAREST := 30.0
const PLENTY := 1000.0
# How quickly the steps of a run get rarer, and how late each of them can be. The same as in stain.gdshader.
# And how long that shows a drop for at most, in seconds.
const SLOW := 2.2
const LATE := 0.6
const LINGER := 1.2
# Blood that lies on a floor: how fat it gets before it spreads, in pixels, how many stretches to either
# side at most and how fast, in pixels a second. And how much of the square of its width a drop covers.
const DEEP := 6.5
const BROAD := 9
const CREEP := 170.0
const SPREAD := 0.16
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
const SHARES := {Wreck.Style.BURST: 1.0, Wreck.Style.HEADLESS: 0.8, Wreck.Style.HALVED: 0.9, Wreck.Style.STOMP: 1.0, Wreck.Style.PUNCH: 0.6, Wreck.Style.BEAM: 0.8, Wreck.Style.CUT: 0.95, Wreck.Style.PANCAKE: 1.2}
# Out from under somebody's boots it goes to every side at once. For each jet of it, while the canyon stands: which way, y up, how
# much of it all goes there and how fast. While it lies there are this many, all round.
const SQUIRTS := [[Vector2(1, 0.10), 0.40, 0.95], [Vector2(0.75, 0.62), 0.20, 0.62]]
const ROUND := 9
# And how far from the middle of him they come out, in pixels.
const EDGE := Vector2(26, 15)
# A blade lets it out in a fan this narrow, against what comes out of any other wound, and so does a neck. And that's out at
# once, as if it had left this many seconds ago.
const FAN := 0.35
const SOONER := 0.05
# Blood that has been out for this long, in seconds, when somebody else is hit has had its moment. From then on it's thin and dark, and
# so is what it leaves on the ground, because the picture belongs to them.
const MOMENT := 0.25
# How long that takes it, and how many seconds what still comes down of it has been drying.
const HUSHES := 0.15
const STALE := 1.5
# A blade makes a spray and no jet, all of it away from whoever swung it. For each of its waves: when it leaves, how many ropes
# next to each other, how fast the one in the middle is, about how wide they are and how fast they rise. On the lying canyon,
# where everybody is seen from above, they're finer, or they'd cover somebody. And how far to either side.
const SPRAYS := [[0.0, 7, 1650.0, 12.0, 90.0], [0.04, 5, 950.0, 12.0, 200.0]]
const FINER := [[0.0, 8, 1700.0, 10.0, 90.0], [0.04, 6, 950.0, 9.5, 200.0]]
const FANNED := 0.22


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
	# The line of the map it's over, while the canyon lies on its back.
	var over := 0.0
	var at: Vector2
	var share: float
	var born: float
	var step := 0
	# How far all of it strays from the jets.
	var wild := 1.0
	var cut := false
	var jets: Array[Jet] = []


# Blood on the ground of the lying canyon.
class Blot:
	# On the map, and the way it came down.
	var at: Vector2
	var along: Vector2
	# Half of it, in pixels.
	var long: float
	var wide: float
	# When it landed or last grew, and how large it was then against now.
	var born: float
	var was := 0.3
	var dice: float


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
	var wide := 0.0
	var fat := 0.0
	# How far it hangs down the face of the rock, and whether it's torn into spikes there.
	var low := 0.0
	var ragged := false
	# When it last grew, which can still be to come, and how fat it was before.
	var since := 0.0
	var thin := 0.0
	# How many more seconds it has been drying.
	var older := 0.0
	# How far down its run had got by then, and whether it had run dry. How far it's on its way to, how far it
	# can get, and how far there's blood enough for. Where it comes out, along a floor or in from the edge of a
	# wall, and whether it gets to an edge it can drip off. And how much rock there is from here. See _survey().
	var before := 0.0
	var dry := false
	var run := 0.0
	var most := 0.0
	var wish := 0.0
	var aside := 0.0
	var leaky := false
	var room := 0.0
	# How many drops can still fall off it, and when the next one does. While there are any, the shader
	# leaves them to _pinch(). That needs to know at the end of which step it is, or 0 if there won't be
	# another, and when the run it worked that out for set out.
	var drips := 0
	var due := 0.0
	var step := 0
	var start := -INF


var surfaces: Surfaces
var wrecks: Array[Wreck] = []
# A Wreck.Style for everyone, for a test that wants to see one.
var forced := -1
# Finds the 3D rock that belongs to a ground, or null. See world.gd.
var rock := Callable()

var _clock := 0.0
# When the blood that's being written left the body.
var _now := 0.0
# And the line of the map it was over then, while the canyon lies on its back.
var _over := 0.0
# When somebody last came apart there, and where.
var _apart := -INF
var _there := Vector2.ZERO
var _dice := RandomNumberGenerator.new()
var _ropes: Pool
var _drops: Pool
var _mess: MultiMesh
var _air_inks: Array[ShaderMaterial] = []
var _mess_inks: Array[ShaderMaterial] = []
var _blots: MultiMesh
var _blot_inks: Array[ShaderMaterial] = []
var _spots: Array[Blot] = []
var _next_blot := 0
# How much is left of all of them. None goes along when the canyon gets up.
var _left := 1.0
# Whether the canyon lay on its back a tick ago.
var _lay := false
var _scraps: Scraps
var _scrap_inks: Array[ShaderMaterial] = []
# The second draw of everything. See _swarm().
var _twins: Array[MultiMeshInstance3D] = []
var _next_stain := 0
var _gushes: Array[Gush] = []
# Blood that runs along the ground of the lying canyon: [when it gets there, where on the map, how wide, which way].
var _strokes: Array[Array] = []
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
# The stains that drip, and those that have to find out where they run to now.
var _leaks: Array[Stain] = []
var _lost: Array[Stain] = []
var _down := 1.0
var _pour := 0.0
# When gravity last turned over.
var _turned := -10.0
# Everything hangs in the air while the map turns.
var _hung := false
var _eye := Vector3(0, 0, 30)
# Whatever came out before this has had its moment, and how long what comes down right now has been drying.
var _hush := -10.0
var _stale := 0.0
var _series: Series
# How much longer the picture was going to stand still when this last looked.
var _froze := 0.0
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
	_drops = Pool.new(_swarm(_liquid(1, 8), DROPS, BLOOD, _air_inks))
	_mess = _swarm(_strip(), STAINS, STAIN, _mess_inks, true, true)
	for slot: int in STAINS:
		# It multiplies the colours of the mesh.
		_mess.set_instance_color(slot, Color.WHITE)
	_blots = _swarm(_blob(), BLOTS, BLOT, _blot_inks, true)
	for slot: int in BLOTS:
		_blots.set_instance_color(slot, Color.WHITE)
	_spots.resize(BLOTS)
	_scraps = Scraps.new(_swarm(Scraps.mesh(), Scraps.MOST, SCRAP, _scrap_inks, true, true), _dice)
	_ends.resize(ROPES * FALLS)
	_slots.resize(STAINS)
	# The stage warms up every shader it finds while the game loads. Nobody is there yet to show it these.
	for shader: Shader in [Model.HAZE, Wreck.HALF]:
		var light := MeshInstance3D.new()
		var ink := ShaderMaterial.new()
		ink.shader = shader
		light.material_override = ink
		light.visible = false
		add_child(light)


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


# A flat puddle with twelve corners, its edge behind it, a gleam on top, and three drops that got further. See blot.gdshader for
# what the numbers say.
static func _blob() -> ArrayMesh:
	var points: Array[Vector3] = []
	var parts: Array[Vector2] = []
	for i: int in 12:
		points.append_array([Vector3(0, 0, 0), Vector3(i, 1, 0), Vector3(i + 1, 1, 0)])
		points.append_array([Vector3(0, 0, 1), Vector3(i, 1, 1), Vector3(i + 1, 1, 1)])
		for part: int in [0, 2]:
			for corner: int in 3:
				parts.append(Vector2(part, i))
	points.append_array([Vector3(-1, 0, 0), Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0)])
	for corner: int in 6:
		parts.append(Vector2(3, 0))
	for drop: int in 3:
		for i: int in range(1, 4):
			points.append_array([Vector3(0, 1, 0), Vector3(i, 1, 0), Vector3(i + 1, 1, 0)])
			for corner: int in 3:
				parts.append(Vector2(4 + drop, i))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array(points)
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array(parts)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# See stain.gdshader: a coat with columns along the edge and three heights, a run with a ridge and two
# sides that ends in a rounded tip, and glints.
static func _strip() -> ArrayMesh:
	var points := PackedVector3Array()
	var marks := PackedVector2Array()
	var cells := PackedColorArray()
	var order := PackedInt32Array()
	for layer: int in [1, 0]:
		var shared := {}
		for column: int in COLUMNS - 1:
			for row: int in 2:
				_facets(points, marks, cells, order, shared, layer, Vector3(column * 2.0 / (COLUMNS - 1) - 1.0, row, 0), 2.0 / (COLUMNS - 1),
					(column + row) % 2 == 0, 0.42 if row else TOP_LIGHT, column * 2 + row)
		for row: int in RUN.size():
			var twin := row - AHEAD + LUMPS if row >= AHEAD and row < AHEAD + 4 else row
			for side: int in RUN[row].size():
				_facets(points, marks, cells, order, shared, layer, Vector3(side - 1, row, 1), 1.0, side == 0, RUN[row][side], 12 + twin * 2 + side)
	for row: int in SHINY:
		var first := points.size()
		for corner: Vector2 in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
			points.append(Vector3(corner.x, row, 2))
			marks.append(Vector2(0, corner.y))
			cells.append(Color.BLACK)
		order.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	return _mesh(points, marks, cells, order)


# Two triangles, "across" wide and one row high. Each has the colour of its last corner, so that can't be
# shared with another. The others can be anybody's. "which" decides on their luck with the light.
static func _facets(points: PackedVector3Array, marks: PackedVector2Array, cells: PackedColorArray, order: PackedInt32Array, shared: Dictionary, layer: int, from: Vector3, across: float, flip: bool, light: float, which: int) -> void:
	var corners := [from, from + Vector3(across, 0, 0), from + Vector3(across, 1, 0), from + Vector3(0, 1, 0)]
	var turns := [0, 1, 3, 1, 2, 3] if flip else [0, 1, 2, 0, 2, 3]
	for i: int in 6:
		var at: Vector3 = corners[turns[i]].snappedf(0.001)
		if i % 3 == 2 or at not in shared:
			shared[at] = points.size()
			points.append(at)
			marks.append(Vector2(layer, 0))
			cells.append(Color((which * 2 + i / 3) % 60 / 64.0, light, 0))
		order.append(shared[at])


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


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	match kind:
		&"ko": _causes[target] = value
		&"hand":
			for wreck: Wreck in wrecks:
				wreck.bury(actor)
		&"map": reset(_series.arena)
		&"dig", &"plough", &"roll":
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
	_lay = arena.lies
	_light()


func _clear() -> void:
	for wreck: Wreck in wrecks:
		wreck.queue_free()
	wrecks.clear()
	_causes.clear()
	_prints.clear()
	Model.fallen.clear()
	Model.wounds.clear()
	Model.soaked.clear()
	_clock = 0.0
	_now = 0.0
	_apart = -INF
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
	_leaks.clear()
	_lost.clear()
	_next_stain = 0
	_mess.visible_instance_count = 0
	_dry_up()
	_left = 1.0
	_turned = -10.0
	for ink: ShaderMaterial in _mess_inks:
		ink.set_shader_parameter(&"turned", _turned)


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
	var turn := surfaces.arena.turn
	if turn:
		if turn.kind == Rules.World.TILT:
			# The ground goes away under all of it.
			if not _hung:
				_gushes.clear()
				_empty_air()
				_scraps.clear()
			_left = move_toward(_left, 0.0, dt * 4.0)
			for wreck: Wreck in wrecks:
				if not wreck.stays():
					wreck.uproot()
					wreck.vanish(dt)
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
		_left = 1.0
		_uproot()
	elif _lay != surfaces.arena.lies:
		_start_over()
	elif surfaces.pour != _pour:
		_turn_over()
	_gush()
	_brush()
	_take(quiet)
	for i: int in range(wrecks.size() - 1, -1, -1):
		var wreck := wrecks[i]
		var alive := wreck.tick(dt)
		if wreck.laden and not wreck.ways and not wreck.parting():
			# Not before his blood, and not while he's still coming apart.
			_scraps.shed(wreck.bro, wreck.crown(), wreck.gash(), wreck.along.x * 30.0, surfaces.down, wreck.over if _lay else NAN)
			wreck.shed()
		for burst: Array in wreck.bursts:
			_spray(wreck, burst[0], burst[1], burst[2], quiet, burst[3])
		for slap: Array in wreck.slaps:
			slapped.emit(slap[0], slap[1], slap[2])
		_bleed(wreck, dt, quiet)
		if not alive:
			wreck.queue_free()
			wrecks.remove_at(i)
	_scraps.tick(dt, surfaces)
	if _series and not _lay:
		for body: Fighter in _series.fighters:
			_tread(body)
	_land()
	if not _lay:
		_reroute()
		_dribble()
		_follow()
	_light()


# Whoever has just fallen. While the picture stands still for a cut there's nothing to see but that, and the blood comes when it
# moves again.
func _take(quiet: bool) -> void:
	for left: Model.Remains in Model.fallen:
		left.wound = _wound(left)
		_burst(left)
	Model.fallen.clear()
	Model.wounds.clear()
	if _series and _series.freeze > 0.0001:
		return
	for wreck: Wreck in wrecks:
		if wreck.ways:
			_hush = _clock - MOMENT
		for way: Vector2 in wreck.ways:
			_spray(wreck, wreck.gash(), way, SHARES[wreck.style], quiet)
		wreck.ways.clear()


# Where the blade went through him. Whoever holds it knows, and one that was thrown is still on its way.
func _wound(left: Model.Remains) -> PackedVector2Array:
	if left.how != &"sword" or not _series:
		return Model.wounds.get(left.id, PackedVector2Array())
	for body: Fighter in _series.fighters:
		if body.id != left.id:
			continue
		for sword: Sword in _series.swords:
			if sword.state == Sword.State.FLYING and sword.has_cut(left.id):
				var to := _series.arena.delta(body.center(), sword.pos)
				to.y += -Relief.RISE * (sword.height - body.height) if left.lies else 0.0
				var at := Vector2(to.x, -to.y) / Model.UNIT
				if not left.lies:
					at.y += 0.5 * left.down
				var along := Vector2(sword.way.x, -sword.way.y)
				return PackedVector2Array([at - along, at + along])
	return PackedVector2Array()


func _light() -> void:
	var arena := surfaces.arena
	var middle := surfaces.middle()
	for ink: ShaderMaterial in _air_inks + _mess_inks + _scrap_inks + _blot_inks:
		ink.set_shader_parameter(&"clock", _clock)
		ink.set_shader_parameter(&"middle", middle)
		ink.set_shader_parameter(&"map", Vector2(arena.width, arena.height))
		ink.set_shader_parameter(&"edge", 1.35 / arena.view.x.x)
	for ink: ShaderMaterial in _air_inks + _mess_inks + _blot_inks:
		ink.set_shader_parameter(&"hush", _hush)
		ink.set_shader_parameter(&"hushed", smoothstep(0.0, HUSHES, _clock - _hush - MOMENT))
	var seen := _seen()
	var watched := mini(seen.size(), SEEN)
	seen.resize(SEEN)
	for ink: ShaderMaterial in _air_inks:
		ink.set_shader_parameter(&"pull", surfaces.pour)
		ink.set_shader_parameter(&"seen", seen)
		ink.set_shader_parameter(&"watched", watched)
	for ink: ShaderMaterial in _mess_inks:
		ink.set_shader_parameter(&"down", surfaces.down)
	for ink: ShaderMaterial in _blot_inks:
		ink.set_shader_parameter(&"left", _left)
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
				var at := body.center()
				if _lay:
					at.y -= Relief.RISE * body.height + 22.0
				seen.append(Vector3(at.x, at.y, SPARED))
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
		ink.set_shader_parameter(&"behind", 1.0 - (OVER if _lay else AIR) / eye.z)
	for ink: ShaderMaterial in _scrap_inks:
		ink.set_shader_parameter(&"share", 1.0 - LITTER / eye.z)
	for wreck: Wreck in wrecks:
		_rank(wreck)
	var sides := PackedVector4Array()
	sides.resize(SIDES * 4)
	for i: int in mini(SIDES, _grounds.size()):
		var stand := Transform3D.IDENTITY
		var ends := Vector2(1, 0)
		var face: Terrain = rock.call(_grounds[i]) if rock.is_valid() else null
		if face and face.visible and (surfaces.arena.turn or not surfaces.arena.lies):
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


func _burst(left: Model.Remains) -> void:
	var wreck := Wreck.new(left, Actors.SIZE * (Actors.TALLER if left.lies else 1.0), surfaces, _dice, _style(left))
	add_child(wreck)
	_rank(wreck)
	wrecks.append(wreck)
	if wrecks.size() > WRECKS:
		wrecks[0].queue_free()
		wrecks.remove_at(0)
	wreck.ways.append(wreck.along if wreck.along else left.impact.normalized())
	if wreck.style == Wreck.Style.BEAM:
		# Out of the other side as well.
		wreck.ways.append(-left.impact.normalized())


# The dead lie behind the living. But whoever was cut in two is in front until that has been seen, though never right before
# the eye.
func _rank(wreck: Wreck) -> void:
	wreck.lane(_eye, minf(SHOWN, _eye.z * 0.25) if wreck.parting() else FALLEN, ASIDE)


# While the picture stands still because somebody died, only the halves of a body move. Nothing ticks then, so this goes by how
# much of that time has passed.
func _process(_dt: float) -> void:
	var left := maxf(0.0, _series.freeze) if _series else 0.0
	if left < _froze:
		for wreck: Wreck in wrecks:
			wreck.slide(_froze - left)
	_froze = left


# How a body goes: by what hit it, and by luck.
func _style(left: Model.Remains) -> Wreck.Style:
	if forced >= 0:
		return forced as Wreck.Style
	if left.bro >= 0 and left.how in [&"slash", &"sword"]:
		return Wreck.Style.CUT
	if left.bro >= 0 and left.how == &"stomp":
		return Wreck.Style.PANCAKE
	if left.lies and left.how in [&"stomp", &"rock", &"roll", &"punch", &"ram"]:
		return Wreck.Style.BURST
	match left.how:
		&"stomp", &"rock", &"roll": return Wreck.Style.STOMP
		&"punch", &"ram": return Wreck.Style.PUNCH
		&"beam": return Wreck.Style.BEAM
		&"spikes", &"walls", &"rally", &"blast": return Wreck.Style.BURST
		&"bite", &"gold": return Wreck.Style.HEADLESS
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
	var neck := wreck.uncorked()
	if quiet:
		share *= 0.45
	if neck:
		# Whoever runs on without his head has to be seen, and there's more of it to come.
		share *= 0.65
	if _lay:
		# Two whole bodies' worth from one spot would stand there like a wall.
		if _clock - _apart < 0.5 and surfaces.arena.delta(_there, at).length() < 100.0:
			share *= 0.5
		_apart = _clock
		_there = at
	if shot == Vector2.ZERO:
		shot = Vector2(0, up)
	if wreck.style == Wreck.Style.STOMP:
		# Out from under the boots.
		off = Vector2(0, up)
		at = wreck.root + off * 8.0
	var gush := Gush.new()
	gush.at = at
	gush.over = wreck.over
	_over = wreck.over
	gush.share = share
	gush.born = _clock
	var flat := wreck.style == Wreck.Style.PANCAKE
	if flat:
		_squirt(gush, at, share)
	elif off:
		_split(gush, at, off, shot, share * 0.75)
	else:
		# Out of the far side, the way the shot was going.
		var behind := _behind(at, shot)
		var fast := 0.66 if _lay else 0.6 if neck else 1.15 if wreck.style == Wreck.Style.PUNCH else 1.0
		var cut := wreck.style == Wreck.Style.CUT
		gush.jets.append(Jet.new(at + shot * 6.0, shot, share * (0.6 if behind else 1.0), fast))
		if behind:
			_split(gush, behind.at + behind.facing * 8.0, behind.facing, shot, share * 0.5, behind.after)
		if cut or neck:
			gush.wild = FAN
			# A thin sheet of it is out already, because the jets only get going on the next tick.
			_now = _clock - SOONER
			for i: int in 5:
				var go := shot * _dice.randf_range(1300, 1900) * fast
				var wide := _dice.randf_range(4, 6) if _lay or not cut else _dice.randf_range(6, 9)
				_rope(at, go.rotated(_dice.randf_range(-0.1, 0.1)), (10.0 if _lay else 13.0) if cut and i == 0 else wide, 0.055 if neck else 0.02, 0.24, 8.0)
			_now = _clock
		if cut:
			# He has been in two for a while, so none of it takes its time.
			gush.cut = true
			gush.born = _clock - SOONER
	_gushes.append(gush)
	if not _lay and wreck.bro < 0:
		_scraps.burst(wreck.player, at, gush.jets.map(func(jet: Jet) -> Vector2: return jet.way), share, surfaces.down)
	if wreck.face.is_finite() and not _lay:
		_scraps.stare(wreck.face, surfaces.down)
		wreck.face = Vector2.INF
	if _series:
		for body: Fighter in _series.fighters:
			var there := surfaces.arena.delta(Vector2(at.x, wreck.over) if _lay else at, body.center())
			# Whoever stands in the way of a jet gets most of it.
			var reach := SPLASH * 0.6
			for jet: Jet in gush.jets:
				reach = maxf(reach, SPLASH * 1.5 * jet.way.dot(there.normalized()))
			var near := 1.0 - there.length() / reach
			if body.hp > 0 and near > 0.0:
				Model.soaked[body.id] = minf(SOAKED, Model.soaked.get(body.id, 0.0) + SOAKED * near * share)
	# Tongues round the root of each jet, which the air stops short, and a little that splashes back, but never at a blade.
	for i: int in roundi(6 * share):
		var jet := gush.jets[i % gush.jets.size()]
		var way := jet.way.rotated(_dice.randf_range(-FANNED, FANNED) if gush.cut else _dice.randf_range(-0.25, 0.25) * gush.wild)
		_now = _clock + jet.late
		_rope(jet.at, way * 1500.0 * jet.fast * _dice.randf_range(0.4, 1.0), _dice.randf_range(10, 15) * (0.65 if gush.cut else 1.0), 0.03, _dice.randf_range(0.16, 0.28), 8.0)
	_now = _clock
	if neck or gush.cut or flat:
		return
	for i: int in roundi(3 * share):
		var way := (off if off else -shot).rotated(_dice.randf_range(-0.7, 0.7) * gush.wild)
		_rope(at + way * 4.0, way * 1500.0 * _dice.randf_range(0.18, 0.32), _dice.randf_range(9, 13), 0.03, _dice.randf_range(0.14, 0.22), 8.0)


func _squirt(gush: Gush, at: Vector2, share: float) -> void:
	if _lay:
		for i: int in ROUND:
			var way := Vector2.from_angle(TAU * (i + _dice.randf_range(0.2, 0.8)) / ROUND) * Vector2(1.0, 0.8)
			# Never as much to every side, or it would look like a star.
			var much := lerpf(0.4, 1.9, pow(_dice.randf(), 2.0))
			gush.jets.append(Jet.new(at + way * EDGE, way.normalized(), share * 0.18 * much, way.length() * lerpf(0.55, 0.85, _dice.randf())))
			_strokes.append([_clock + 0.02, at + way * EDGE * _dice.randf_range(0.1, 0.9), _dice.randf_range(12, 20), Vector2.ZERO])
		return
	for squirt: Array in SQUIRTS:
		for side: float in [-1.0, 1.0]:
			var way := Vector2(squirt[0].x * side, -squirt[0].y * surfaces.down)
			gush.jets.append(Jet.new(at + Vector2(EDGE.x * side, 0), way.normalized(), share * squirt[1], squirt[2]))


# What stops a jet right behind the body, or null.
func _behind(at: Vector2, shot: Vector2) -> Surfaces.Landing:
	if _lay:
		return null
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
		_over = gush.over
		var fine := gush.cut and _lay
		for jet: Jet in gush.jets:
			_now = gush.born + jet.late
			if gush.step == 1:
				if gush.cut:
					_fan(jet)
				else:
					_jet(jet, gush.wild)
				if _lay:
					_splash(jet, gush.cut)
				continue
			if gush.step == 2:
				# Threads that get ahead of the jet.
				for i: int in roundi(5 * jet.share):
					var go := jet.way.rotated(_dice.randf_range(-0.3, 0.3) * gush.wild) * _dice.randf_range(700, 1500) * jet.fast * (1.25 if fine else 1.0)
					_rope(jet.at, go + Vector2(0, up * 90.0), _dice.randf_range(4, 6.5) if fine else _dice.randf_range(5, 8.5), _dice.randf_range(0.05, 0.10), LIFE, 0.0, go.y, gush.cut)
			else:
				# A plume, which leans the same way. It's low, or it would hang in front of everybody.
				for i: int in roundi(5 * jet.share):
					var go := jet.way * jet.fast * _dice.randf_range(250, 650)
					_rope(gush.at, go + Vector2(_dice.randf_range(-60, 60), up * _dice.randf_range(100, 360)) * gush.wild, _wide(6.0, 13.0), _dice.randf_range(0.05, 0.12), LIFE, 0.0, go.y, gush.cut)
			# And half of a mist of small ones.
			for i: int in int((40 if fine else 26) * jet.share):
				var go := Vector2.from_angle(_dice.randf() * TAU) * _dice.randf_range(60, 260)
				if i % 8 or gush.wild < 1.0:
					go = jet.way.rotated(_dice.randf_range(-0.35, 0.35) * (0.8 if gush.cut else gush.wild)) * _dice.randf_range(200, 1300) * jet.fast
				_drop(jet.at, Vector2(go.x, go.y + up * 120.0), _wide(1.6, 5.0) if fine else _wide(2.2, 6.5), _dice.randf_range(0.2, 0.45), _dice.randf_range(2.5, 7.0), _dice.randf() + float(gush.cut))
	_now = _clock
	_gushes = _gushes.filter(func(gush: Gush) -> bool: return gush.step < 3)


# The jet itself: thick ropes, ragged edges, and fat drops that get ahead of it.
func _jet(jet: Jet, wild: float) -> void:
	var side := jet.way.orthogonal()
	var lift := Vector2(0, -90.0 * surfaces.down)
	var start := _now
	var thick := minf(1.0, 0.6 + 0.4 * jet.share) * (0.8 if _lay else 1.0)
	for wave: Vector4 in WAVES:
		_now = start + wave.x
		var count := maxi(1, roundi(wave.y * jet.share * (0.6 if _lay else 1.0)))
		for i: int in count:
			var aside := i - (count - 1) * 0.5
			var go := jet.way.rotated((aside * 0.10 + _dice.randf_range(-0.05, 0.05)) * wild) * wave.z * jet.fast * _dice.randf_range(0.86, 1.08)
			_rope(jet.at + side * aside * 5.0, go + lift, wave.w * thick * (1.0 - 0.16 * absf(aside)), 0.07, LIFE, 0.0, go.y)
	_now = start
	for i: int in roundi(4 * jet.share):
		var aside := _dice.randf_range(0.10, 0.22) * (1.0 if i % 2 else -1.0) * wild
		var go := jet.way.rotated(aside) * _dice.randf_range(600, 950) * jet.fast
		_rope(jet.at, go + lift, _dice.randf_range(11, 15), _dice.randf_range(0.04, 0.08), LIFE, 0.0, go.y)
	for i: int in roundi(7 * jet.share):
		var go := jet.way.rotated(_dice.randf_range(-0.22, 0.22) * wild) * _dice.randf_range(900, 1450) * jet.fast + lift
		_fall(jet.at, Vector3(go.x, go.y, go.y - lift.y), _dice.randf_range(8, 14))


# What comes out of a cut: ropes that fan out, those in the middle first, and soon break into drops of all sizes, and a few that
# hardly get away from him. None is so fat that it would land like a jet.
func _fan(jet: Jet) -> void:
	var side := jet.way.orthogonal()
	var lift := Vector2(0, -surfaces.down)
	var start := _now
	for wave: Array in FINER if _lay else SPRAYS:
		_now = start + wave[0]
		var count := maxi(2, roundi(wave[1] * jet.share * (0.7 if _lay else 1.0)))
		for i: int in count:
			var aside := (i + _dice.randf_range(0.2, 0.8)) / count * 2.0 - 1.0
			var go: Vector2 = jet.way.rotated(aside * FANNED) * wave[2] * jet.fast * (1.0 - 0.5 * absf(aside)) * _dice.randf_range(0.6, 1.05)
			var wide := minf(THICK - 0.5, wave[3] * lerpf(0.45, 1.6, pow(_dice.randf(), 1.6)))
			_rope(jet.at + side * aside * 5.0, go + lift * wave[4], wide, 0.06, LIFE, 0.0, go.y, true)
	_now = start
	for i: int in roundi((5 if _lay else 7) * jet.share):
		var go := jet.way.rotated(_dice.randf_range(-1.6, 1.6) * FANNED) * _dice.randf_range(260, 900) * jet.fast
		_fall(jet.at, Vector3(go.x, go.y + lift.y * _dice.randf_range(60, 260), go.y), _wide(5.0, 14.0) if _lay else _wide(7.5, 15.0), true, true)


# A string of blood. See blood.gdshader, which flies it. With no drag its beads come down and leave
# marks. Otherwise it's gone after "life" seconds. A hasty one is out of a cut, and breaks into long drops much sooner.
func _rope(at: Vector2, go: Vector2, wide: float, delay: float, life := LIFE, drag := 0.0, south := 0.0, hasty := false) -> void:
	var slot := _ropes.take(_now, life)
	var dice := _dice.randf()
	_ropes.swarm.set_instance_transform(slot, Transform3D(Vector3(go.x, go.y, _dice.randf_range(-12, 12)),
		Vector3(_now, life, wide), Vector3(dice + float(hasty), drag, delay), Vector3(at.x, at.y, 0)))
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
		flight.over = _over
		flight.south = south * (1.0 - LAG * back)
		flight.go = (go * (1.0 - LAG * back)).rotated(LAG * 0.14 * sin(back * 5.0 + dice * 40.0))
		flight.born = _now + back * delay
		var luck := _roll(dice, bead)
		flight.wide = wide * (1.0 if bead == 0 else (0.87 if wide > THICK else 0.72) * (lerpf(0.35, 1.35, pow(luck, 1.3)) if hasty else lerpf(0.38, 1.3, luck)))
		flight.dice = dice + float(hasty)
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
		_smack(at, up, thud[2], hard)
		if _lay:
			at = surfaces.shown(at)
		for i: int in clampi(int(hard / 110.0), 1, 9):
			var go := up.rotated(_dice.randf_range(-1.1, 1.1)) * _dice.randf_range(60, 90 + hard * 0.35)
			_drop(at + up * 3.0, go, _wide(3.5, 7.0), _dice.randf_range(0.18, 0.4))
	if wreck.ways:
		# Not before the picture moves again.
		return
	for spout: Wreck.Spout in wreck.spouts:
		var age := wreck.clock - spout.born
		# The neck and the waist gush. An arm or a leg only drips.
		var trunk := spout.joint <= Physique.SKULL
		var flow := maxf(0.0, 1.0 - age / 0.5)
		var pumps := trunk and wreck.pumping(spout)
		if pumps:
			# The heart hasn't noticed yet either. In legs without anybody on them it does after two beats.
			flow = 2.4 * pow(maxf(0.0, sin(age * 19.0 + 0.6)), 2.0) * (1.0 if wreck.uncorked() else 1.0 - smoothstep(0.4, 0.75, age))
		# A fountain goes along with a bro who runs on without his head.
		var fountain := pumps and wreck.uncorked()
		if flow <= 0.0 or not fountain and _clock - wreck.clock < _hush:
			continue
		spout.due += (20.0 if fountain else 12.0 if trunk else 17.0) * flow * dt * (0.5 if quiet else 1.0)
		while spout.due > 0.0:
			spout.due -= 1.0
			var at := wreck.mouth(spout)
			_over = wreck.line(spout)
			var out := wreck.facing(spout)
			var speed := _dice.randf_range(90, 330) * (1.5 if trunk else 1.0) * (0.4 + 0.6 * minf(flow, 1.3))
			if fountain:
				speed = _dice.randf_range(480, 620) * (0.5 + 0.21 * flow)
			var go := Vector3(out.x, -out.y, 0) * speed
			if _lay:
				go.z = out.dot(Surfaces.SOUTH) * speed
				go.y = go.z - Relief.RISE * out.dot(Surfaces.SKY) * speed
			go += wreck.drift(spout) * (0.9 if fountain else 0.55)
			go += Vector3(_dice.randf_range(-40, 40), _dice.randf_range(-40, 40), 0) * (0.6 if fountain else 1.0)
			if trunk:
				_rope(Vector2(at.x, at.y), Vector2(go.x, go.y), _dice.randf_range(7, 11) if fountain else _dice.randf_range(6, 10), _dice.randf_range(0.05, 0.09), LIFE, 0.0, go.z)
			elif _dice.randf() < 0.4:
				_fall(Vector2(at.x, at.y), go, _wide(4.0, 8.0))
			else:
				_drop(Vector2(at.x, at.y), Vector2(go.x, go.y), _wide(3.0, 7.0), _dice.randf_range(0.3, 0.6))


# --- Drops --------------------------------------------------------------------------------------


# Writes one drop, which then flies by itself. See blood.gdshader.
func _drop(at: Vector2, go: Vector2, wide: float, life: float, drag := 0.0, dice := _dice.randf()) -> int:
	var slot := _drops.take(_now, life)
	_drops.swarm.set_instance_transform(slot, Transform3D(Vector3(go.x, go.y, 0), Vector3(_now, life, wide), Vector3(dice, drag, 0), Vector3(at.x, at.y, 0)))
	return slot


# The same, for a drop that lasts until it comes down, and leaves a mark there unless it's too fine. A quick one is out of a cut.
func _fall(at: Vector2, go: Vector3, wide: float, marks := true, quick := false) -> void:
	var flight := Surfaces.Flight.new()
	flight.dice = _dice.randf() + float(quick)
	flight.marks = marks
	flight.slot = _drop(at, Vector2(go.x, go.y), wide, LIFE, 0.0, flight.dice)
	flight.from = at
	flight.go = Vector2(go.x, go.y)
	flight.over = _over
	flight.south = go.z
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
			if landing.facing and flight.marks:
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
	_stale = STALE if flight.born < _hush else 0.0
	_come_down(flight)
	_stale = 0.0


func _come_down(flight: Surfaces.Flight) -> void:
	var landing := flight.landing
	var quick := flight.dice >= 1.0
	if landing.flat:
		if flight.wide >= (5.0 if quick else 8.5) or _dice.randf() < 0.25:
			# Out of a cut they're thin and long, or so many of them would paint the ground red. And most of them are small.
			_stamp(landing.at, flight.wide * (0.45 if quick else 0.7) * lerpf(0.55, 1.35, pow(_dice.randf(), 2.0)), Vector2(flight.go.x, flight.south))
		if flight.wide >= THICK:
			# Some of it bounces.
			_over = landing.at.y
			for i: int in 3:
				var hop := Vector2(flight.go.x * _dice.randf_range(0.1, 0.4), 0) + Vector2.UP.rotated(_dice.randf_range(-1.1, 1.1)) * _dice.randf_range(80, 240)
				_drop(surfaces.shown(landing.at), hop, _wide(3.5, 8.0), _dice.randf_range(0.2, 0.4))
		return
	if landing.ledge and not landing.ledge.panel.solid or not landing.ledge and not surfaces.backed(landing.at, landing.facing):
		# What it was about to hit is gone, so it falls on.
		_fall(landing.at + landing.facing * 2.0, Vector3(flight.go.x, flight.go.y + surfaces.pour * landing.after, 0), flight.wide, true, quick)
		return
	var go := flight.go + Vector2(0, surfaces.pour * landing.after)
	if quick:
		_fleck(landing, flight.wide, go)
		return
	var heavy := flight.wide >= THICK
	var lies := landing.facing.y * surfaces.down < 0.0
	var puddle: Stain = _stains.get(_patch(landing.at, landing.facing, landing.ledge)) if lies else null
	if lies and (heavy or puddle and puddle.fat > 5.0):
		_pool(landing.at, landing.facing, landing.ledge, flight.wide * flight.wide * SPREAD, 1.0 if go.x >= 0.0 else -1.0)
	elif heavy:
		_splat(landing.at, landing.facing, landing.ledge, flight.wide * 1.7, flight.wide * 4.0, flight.wide * 0.75)
	else:
		_splat(landing.at, landing.facing, landing.ledge, flight.wide * 1.15, flight.wide * 2.7)
	if heavy:
		# Some of it bounces.
		var along := go.slide(landing.facing)
		for i: int in 3:
			var hop := along * _dice.randf_range(0.1, 0.6) + landing.facing.rotated(_dice.randf_range(-1.1, 1.1)) * _dice.randf_range(80, 240)
			_drop(landing.at + landing.facing * 3.0, hop, _wide(3.5, 8.0), _dice.randf_range(0.2, 0.4))


# A piece of somebody hits a surface, or all of them if it's "hard" enough.
func _smack(at: Vector2, up: Vector2, ledge: Surfaces.Ledge, hard: float) -> void:
	if _lay:
		if hard > 120.0:
			_stamp(at, clampf(hard / 24.0, 6.0, 20.0), Vector2.ZERO)
		return
	if not ledge:
		# Pieces get a little way into what they hit.
		at = surfaces.flush(at, up)
		if not at.is_finite():
			return
	var whole := hard >= 1000.0
	if up.y * surfaces.down < 0.0 and hard > 320.0:
		_pool(at, up, ledge, 620.0 if whole else hard * 0.25)
	elif whole:
		_splat(at, up, ledge, 52.0, FARTHEST, 22.0)
		for i: int in 6:
			_splat(at + up.orthogonal() * _dice.randf_range(-46, 46), up, ledge, _dice.randf_range(10, 22), _dice.randf_range(20, 90), _dice.randf_range(5, 14))
	else:
		_splat(at, up, ledge, clampf(hard / 60.0, 5.0, 13.0), clampf(hard / 22.0, 8.0, 40.0))


# Blood comes down on the ground of the lying canyon. "at" is its place on the map, and "way" how it was going. What falls
# into a wet blot makes that grow.
func _stamp(at: Vector2, wide: float, way: Vector2) -> void:
	at = surfaces.arena.wrap_point(at)
	var count := _blots.visible_instance_count
	for back: int in mini(count, LATEST):
		var slot := posmod(_next_blot - 1 - back, count)
		var old := _spots[slot]
		if not old or _clock - old.born > 2.5:
			continue
		var off := surfaces.arena.delta(old.at, at)
		if Vector2(off.dot(old.along) / (old.long + wide * 0.5), off.dot(old.along.orthogonal()) / (old.wide + wide * 0.5)).length() > 1.0:
			continue
		var more := minf(sqrt(1.0 + wide * wide / (old.long * old.wide)), LARGEST / old.long)
		if more > 1.01 and _fits(old.at, old.along * old.long * more, old.wide * more):
			old.was = lerpf(old.was, 1.0, 1.0 - exp((old.born - _clock) * 16.0)) / more
			old.long *= more
			old.wide *= more
			old.born = _clock - _stale
			_lay_down(slot)
		return
	var blot := Blot.new()
	blot.at = at
	blot.along = way.normalized() if way.length() > 60.0 else Vector2.from_angle(_dice.randf() * TAU)
	blot.wide = wide
	blot.long = minf(LARGEST, wide * (1.0 + minf(2.6, way.length() / 300.0)))
	while not _fits(at, blot.along * blot.long, blot.wide):
		blot.long *= 0.6
		blot.wide *= 0.6
		if blot.wide < 2.0:
			return
	blot.born = _clock - _stale
	blot.dice = _dice.randf()
	_spots[_next_blot] = blot
	_blots.visible_instance_count = maxi(count, _next_blot + 1)
	_lay_down(_next_blot)
	_next_blot = (_next_blot + 1) % BLOTS


# On the canyon's back there's ground to paint: one long splash the way the blow went, up to the first cliff.
func _splash(jet: Jet, cut := false) -> void:
	var from := Vector2(jet.at.x, _over)
	var high := surfaces.floor_at(from)
	# Fine enough after a cut to lie apart, or they'd look like one red stripe.
	var count := roundi((12 if cut else 11) * jet.share)
	for i: int in count:
		var share := (i + _dice.randf()) / count
		var way := jet.way.rotated(_dice.randf_range(-0.32, 0.32) * (0.3 + share))
		var at := from + way * (8.0 + 130.0 * share)
		if absf(surfaces.floor_at(at) - high) > 16.0:
			break
		high = surfaces.floor_at(at)
		var wide := lerpf(6.5, 2.5, share) * _dice.randf_range(0.6, 1.35) if cut else lerpf(13.0, 4.5, share) * _dice.randf_range(0.75, 1.2)
		_strokes.append([_now + 0.02 + share * 0.12, at, wide, way * lerpf(150.0, 850.0, share)])


func _brush() -> void:
	while _strokes and float(_strokes[0][0]) <= _clock:
		var stroke: Array = _strokes.pop_front()
		_stamp(stroke[1], stroke[2], stroke[3])


# Whether the ground goes on the way it slopes here. Over the edge of a cliff blood would hang in the air.
func _fits(at: Vector2, along: Vector2, wide: float) -> bool:
	var high := surfaces.floor_at(at)
	var steep := surfaces.arena.relief.slope(at)
	var across := along.normalized().orthogonal() * wide
	for way: Vector2 in [along, -along, across, -across]:
		if absf(surfaces.floor_at(at + way) - high - steep.dot(way)) > 9.0:
			return false
	return true


func _lay_down(slot: int) -> void:
	var blot := _spots[slot]
	var high := surfaces.floor_at(blot.at)
	var steep := surfaces.arena.relief.slope(blot.at).limit_length(1.2)
	# The facets of the ground come up to 6 px nearer than the ground they stand for.
	_blots.set_instance_transform(slot, Transform3D(_slanted(blot.along * blot.long, steep), _slanted(blot.along.orthogonal() * blot.wide, steep),
		Vector3(blot.born, blot.was, blot.dice), Vector3(blot.at.x, blot.at.y - Relief.RISE * high, 0.15 * high + 9.0)))


# A way along sloping ground as it shows, in pixels, y down. What goes uphill shows further up, and comes nearer.
static func _slanted(way: Vector2, steep: Vector2) -> Vector3:
	var up := steep.dot(way)
	return Vector3(way.x, way.y - Relief.RISE * up, 0.15 * up)


func _dry_up() -> void:
	_blots.visible_instance_count = 0
	_strokes.clear()
	_next_blot = 0
	_spots.fill(null)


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
			Vector3(flight.dice, 0, 0), Vector3(flight.from.x, flight.from.y, 0)))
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
		_down = surfaces.down
		_turned = _clock
		for ink: ShaderMaterial in _mess_inks:
			ink.set_shader_parameter(&"turned", _turned)
		# Whatever lies about on what's a ceiling now rains down while it's wet.
		for stain: Stain in _stains.values():
			if stain.facing.y * _down > 0.0:
				if _clock - stain.since + stain.older < 6.0:
					_leak(stain)
			elif stain.wish:
				_lost.append(stain)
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
			_fall(at, Vector3(flight.go.x, flight.go.y + before * age, 0), flight.wide, flight.marks, flight.dice >= 1.0)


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
	if _lay != surfaces.arena.lies:
		_start_over()
		return
	if _tipping:
		_carry_over()
	_turn_over()
	for drip: Vector3 in _drips:
		_drip(Vector2(drip.x, drip.y), drip.z)
	_drips.clear()
	for wreck: Wreck in wrecks:
		wreck.uproot()
	_scraps.uproot(surfaces)


# The canyon has fallen onto its back or stands again, and nothing that lay about went along.
func _start_over() -> void:
	_lay = surfaces.arena.lies
	_pour = surfaces.pour
	_down = surfaces.down
	_drips.clear()
	_prints.clear()
	_empty_air()
	_dry_up()
	_scraps.clear()
	for i: int in range(wrecks.size() - 1, -1, -1):
		if not wrecks[i].stays():
			wrecks[i].queue_free()
			wrecks.remove_at(i)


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
	_tipping = turn if turn and turn.kind in [Rules.World.ROLL, Rules.World.FLIP] else null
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
	return turn.quarters == 2 or absf(surfaces.arena.delta(turn.pivot, at).x) < surfaces.arena.height * 0.5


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
		if turn.quarters == 2:
			stain.facing = -stain.facing
			stain.at = turn.pivot - off
		else:
			stain.facing = Vector2(-stain.facing.y, stain.facing.x) * turn.way
			stain.at = turn.pivot + Vector2(-off.y, off.x) * turn.way
		_settle(stain)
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
		stain.before = 0.0
		stain.thin = stain.fat
		_survey(stain, _channel(stain))
		if stain.facing.y:
			stain.low = minf(stain.low, stain.room * 0.6)
		stain.wish = maxf(stain.wide * 2.2, stain.fat * 14.0) * wet
		stain.run = minf(stain.wish, stain.most)
		_slots[stain.slot] = stain
		_stains[stain.key] = stain
		_hold(stain)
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
		return Vector3i(1000 + ledge.index, floori((at.x - ledge.panel.pos.x) / PATCH), int(facing.y))
	return Vector3i(floori(at.x / PATCH), floori(roundf(at.y) / PATCH), int(facing.x * 2.0 + facing.y))


# The stain on a stretch of surface. If there's none yet it's an empty one, which has to _swell() next.
func _spot(at: Vector2, facing: Vector2, ledge: Surfaces.Ledge) -> Stain:
	var key := _patch(at, facing, ledge)
	var stain: Stain = _stains.get(key)
	if stain:
		return stain
	stain = Stain.new()
	stain.slot = _next_stain
	_next_stain = (_next_stain + 1) % STAINS
	var old := _slots[stain.slot]
	if old:
		_marks[old.side].erase(old.key)
	_slots[stain.slot] = stain
	_mess.visible_instance_count = maxi(_mess.visible_instance_count, stain.slot + 1)
	stain.side = _side
	stain.key = key
	stain.ledge = ledge
	stain.facing = facing
	stain.since = _clock
	# In the middle of its stretch, so that they're all equally far apart.
	if ledge:
		var middle := ledge.panel.pos.x
		stain.at = Vector2(clampf((key.y + 0.5) * PATCH, ledge.left + 5.0 - middle, ledge.right - 5.0 - middle), 0.0 if facing.y < 0.0 else ledge.panel.depth)
	else:
		var middle := Vector2((key.x + 0.5) * PATCH, at.y) if facing.y else Vector2(at.x, (key.y + 0.5) * PATCH)
		stain.at = middle if surfaces.backed(middle, facing) else at
	_stains[key] = stain
	_survey(stain, _channel(stain))
	return stain


# Where it is in the world.
static func _where(stain: Stain) -> Vector2:
	return stain.at + stain.ledge.panel.pos if stain.ledge else stain.at


# Blood gets onto a stain, which grows to at least this and runs at least this far. "late" is how long
# the blood takes to get there, and "start" how fat it already is by then.
func _swell(stain: Stain, wide: float, fat: float, low: float, run: float, late := 0.0, start := 0.0) -> void:
	# Where the blood is new, a drop of the old doesn't show.
	var older := _stale if stain.fat <= 2.0 or stain.since < _hush else 0.0
	if stain.fat > 2.0:
		# It's wet already, so the level rises everywhere at once.
		late = 0.0
	stain.before = _ran(stain)
	stain.dry = _clock - stain.since + stain.older > _drying(stain) + 1.0
	stain.thin = maxf(_fatness(stain), start)
	stain.wide = maxf(stain.wide, wide)
	stain.fat = maxf(stain.fat, fat)
	stain.low = maxf(stain.low, minf(low, stain.room * 0.6) if stain.facing.y else low)
	stain.wish = maxf(stain.wish, run)
	stain.run = maxf(stain.run, minf(run, stain.most))
	stain.since = _clock + late
	stain.older = older
	_write(stain)


# From here on it goes on from what it looks like by now, and doesn't get any wetter.
func _settle(stain: Stain) -> void:
	stain.before = _ran(stain)
	stain.dry = false
	stain.thin = _fatness(stain)
	stain.older = minf(stain.older + maxf(0.0, _clock - stain.since), 14.0)
	stain.since = _clock


# A drop out of a cut comes down. The finest leave nothing, and fine ones a thin line, the longer the flatter they came in, where
# there's no blood yet. Any other goes flat and splashes on the way it was going, fat where it hit and thinner from there on. A
# few of those run, some of them a long way. So no two stretches of a floor end up alike.
func _fleck(landing: Surfaces.Landing, wide: float, go: Vector2) -> void:
	var facing := landing.facing
	var steep := maxf(absf(go.dot(facing)) / maxf(go.length(), 1.0), 0.38)
	if wide < 3.0:
		return
	if wide < 6.5:
		var old: Stain = _stains.get(_patch(landing.at, facing, landing.ledge))
		if not old or old.fat < 1.0:
			_splat(landing.at, facing, landing.ledge, wide / steep, 0.0, 0.0, wide * 0.3)
		return
	var along := go.slide(facing)
	var slant := along.length() / maxf(go.length(), 1.0)
	var luck := _dice.randf()
	_splat(landing.at, facing, landing.ledge, wide * 1.8, wide * lerpf(0.4, 11.0, luck * luck * luck), wide * _dice.randf_range(0.55, 0.85))
	var spot := landing.at
	for i: int in roundi(slant * 3.0):
		spot += along.normalized() * wide * _dice.randf_range(0.8, 1.3)
		var next := spot if landing.ledge else surfaces.flush(spot, facing)
		if not next.is_finite() or landing.ledge and (next.x < landing.ledge.left or next.x > landing.ledge.right):
			break
		_splat(next, facing, landing.ledge, wide * (1.1 - 0.25 * i), 0.0, 0.0, wide * (0.42 - 0.1 * i))
	# And some of it leaps on.
	for i: int in 2 + int(wide > 9.0) + int(slant > 0.6):
		var hop := along * _dice.randf_range(0.2, 0.65) + facing.rotated(_dice.randf_range(-1.0, 1.0)) * _dice.randf_range(80, 230)
		_drop(landing.at + facing * 3.0, hop, _wide(2.4, 6.5), _dice.randf_range(0.15, 0.32))


# Blood hits a surface. Where there already is some, it spreads and runs further. "splash" is how far it
# reaches over the face of the rock if there's so much that it tears into spikes, and "thin" how fat a mere spot is.
func _splat(at: Vector2, facing: Vector2, ledge: Surfaces.Ledge, wide: float, run: float, splash := 0.0, thin := 0.0) -> void:
	if not splash:
		wide = minf(wide, 24.0)
	if ledge:
		var margin := minf(wide * 0.4, (ledge.right - ledge.left) * 0.5)
		at.x = clampf(at.x, ledge.left + margin, ledge.right - margin)
	elif not surfaces.backed(at, facing):
		return
	var stain := _spot(at, facing, ledge)
	wide = maxf(3.0 if thin else 5.0, _fit(_where(stain), facing, ledge, wide, splash > 0.0))
	var fat := thin if thin else minf(2.6 + wide * 0.12, 7.0)
	if splash:
		stain.ragged = true
		if facing.x:
			splash = maxf(2.0, minf(splash, (_depth(stain.at, -facing, 40.0) - 3.0) / 1.4))
			if not stain.run:
				# What runs down comes out of the thick of it.
				stain.aside = maxf(stain.aside, splash * (0.25 + 0.55 * fposmod(stain.key.y * 0.618, 1.0)))
				_survey(stain, maxf(stain.most, _dice.randf_range(30.0, FARTHEST) if stain.key.y % 2 == 0 else 0.0))
	elif stain.fat:
		wide = minf(stain.wide + wide * 0.4, 20.0)
		fat = minf(stain.fat + 0.4, 6.0)
	_swell(stain, wide, fat, splash if splash else fat * 0.85, stain.run + run * 0.45 if stain.run else run, 0.0, fat * (0.5 if splash else 0.8))
	if splash:
		_leak(stain)


# Blood that stays on a floor, in square pixels of it. It fills the stretch it came down on and goes both
# ways from there, first the way it was going. Where the floor ends, what's left pours over the edge.
func _pool(at: Vector2, up: Vector2, ledge: Surfaces.Ledge, much: float, lean := 1.0) -> void:
	if not ledge and not surfaces.backed(at, up):
		return
	# A single drop doesn't make anything drip, or there would be no end to it.
	var heavy := much >= THICK * THICK * SPREAD
	var left := much / PATCH
	var ends: Array[Vector2] = [at, at]
	for step: int in BROAD + 1:
		for side: int in 2 if step else 1:
			if left < 0.3 or not ends[side].is_finite():
				continue
			if step:
				var way := -lean if side else lean
				var next := _along(ends[side], way, up, ledge)
				if not next.is_finite():
					_spill(ends[side], way, up, ledge, left, heavy)
					left *= 0.6
				ends[side] = next
				if not next.is_finite():
					continue
			var stain := _spot(ends[side], up, ledge)
			var more := maxf(0.0, minf(left, DEEP * sqrt(1.0 - pow(step / (BROAD + 1.0), 2.0)) - stain.fat))
			if more < 0.3 and stain.fat and step:
				continue
			left -= more
			var fat := stain.fat + more
			_swell(stain, _fit(_where(stain), up, ledge, 20.0), fat, 8.5 * fat / DEEP, 14.0 * fat, step * PATCH / CREEP)
			if heavy:
				_leak(stain)


# The next stretch of the same floor that way, at most two cells further down, or INF where it ends.
func _along(at: Vector2, way: float, up: Vector2, ledge: Surfaces.Ledge) -> Vector2:
	var next := at + Vector2(way * PATCH, 0)
	if ledge:
		return next if next.x > ledge.left + 3.0 and next.x < ledge.right - 3.0 else Vector2.INF
	next = surfaces.arena.wrap_point(next)
	if surfaces.buried(next + up * 2.0):
		return Vector2.INF
	for step: int in 3:
		if surfaces.backed(next, up):
			return next
		next -= up * Surfaces.CELL
	return Vector2.INF


# Blood gets to the end of a floor. It pours down the wall there, unless it's another one that goes up.
func _spill(at: Vector2, way: float, up: Vector2, ledge: Surfaces.Ledge, much: float, heavy: bool) -> void:
	if ledge:
		var end := _spot(at, up, ledge)
		end.aside = 0.0
		_survey(end, ledge.panel.depth)
		_swell(end, 5.0, 3.0, 3.0, end.most)
		if heavy:
			_leak(end)
		return
	if surfaces.buried(at + Vector2(way * PATCH, 0) + up * 2.0):
		return
	var edge := at - up * 5.0
	for i: int in 12:
		if not surfaces.buried(edge + Vector2(way, 0)):
			break
		edge.x += way
	edge = surfaces.flush(edge, Vector2(way, 0))
	if not edge.is_finite():
		return
	var stain := _spot(edge, Vector2(way, 0), null)
	if stain.most < 20.0:
		_survey(stain, _dice.randf_range(40.0, FARTHEST))
	_swell(stain, 12.0, 4.5, 5.0, much * 10.0)
	if heavy:
		_leak(stain)


# How wide blood can be round a spot before it sticks out past a corner.
func _fit(at: Vector2, facing: Vector2, ledge: Surfaces.Ledge, wide: float, splash := false) -> float:
	if ledge:
		return minf(wide, 2.5 * minf(at.x - ledge.left, ledge.right - at.x))
	var side := facing.orthogonal() * 0.4
	while wide > 10.0:
		var held := true
		for end: Vector2 in [at + side * wide, at - side * wide]:
			# A splash can go on over a wall that isn't quite straight.
			held = held and (surfaces.buried(end - facing * 3.0) if splash else surfaces.backed(end, facing))
		if held:
			break
		wide *= 0.7
	return wide


# How far blood would like to run from a stretch, and where on it that starts. It finds its way in bunches, a
# thick one that goes far with thinner ones close by, and hardly ever from a ceiling.
func _channel(stain: Stain) -> float:
	var key := stain.key
	var across := not stain.ledge and stain.facing.y != 0.0
	var step := key.x if across else key.y
	var bunch := floori(step / 7.0)
	var luck := float(absi(hash(Vector3i(bunch, key.y if across else key.x, key.z))) % 9973) / 9973.0
	# Its own luck, against that of the whole bunch.
	var own := fposmod(luck * 313.0 + step * 0.618, 1.0)
	var chance := fposmod(luck * 57.0, 1.0)
	var beside := absi(step - bunch * 7 - 1 - int(luck * 5.0))
	stain.aside = (own - 0.5) * 7.0 if stain.facing.y else 5.5
	if stain.facing.y * surfaces.down > 0.0:
		return lerpf(3.0, 8.0, own) if not beside and chance < 0.4 else 0.0
	if beside > 2 or chance > 0.9 or beside and own > 0.5:
		return 0.0
	if stain.ledge:
		# Most of what's thick gets to the lower edge.
		return stain.ledge.panel.depth * (lerpf(0.25, 0.7, own * 2.0) if beside else 1.0 if own < 0.65 else 0.8)
	return lerpf(8.0, 38.0, own * 2.0) if beside else lerpf(40.0, FARTHEST, own)


# How far the rock goes on that way from a spot in it or right on it, or PLENTY from "far" on.
func _depth(at: Vector2, way: Vector2, far: float) -> float:
	var deep := Surfaces.CELL - fposmod((at - surfaces.arena.ground.origin).dot(way) + 0.5, Surfaces.CELL) + 0.5
	while surfaces.buried(at + way * (deep - Surfaces.CELL * 0.5)):
		if deep >= far:
			return PLENTY
		deep += Surfaces.CELL
	return maxf(0.0, deep - Surfaces.CELL)


# Finds out how much rock there is from a stain, down a wall or in from anything else, and how much of
# "most" its run can have of it.
func _survey(stain: Stain, most: float) -> void:
	if stain.ledge:
		# Only the top of a glass plank is solid.
		stain.room = 6.0 if stain.ledge.panel.kind == Arena.Kind.GLASS else stain.ledge.panel.depth
		stain.most = minf(most, stain.room)
		stain.leaky = stain.most > stain.room - 3.0
		return
	var facing := stain.facing
	var way := Vector2(0, surfaces.down) if facing.x else -facing
	stain.room = _depth(stain.at - facing * 3.0 if facing.x else stain.at, way, NEAREST)
	stain.leaky = false
	if facing.y * surfaces.down > 0.0:
		# It only hangs off a ceiling.
		stain.most = most
		return
	stain.most = 0.0
	if not most:
		return
	# It needs rock on both sides of it too.
	var from := stain.at + (Vector2(stain.aside, 0) if facing.y else -facing * stain.aside)
	var clear := PLENTY
	for off: float in [-5.0, 0.0, 5.0]:
		clear = minf(clear, _depth(from + Vector2(off, 0), way, most + 12.0))
	if clear >= Surfaces.CELL:
		stain.most = minf(most, clear)
		stain.leaky = most > clear - 3.0


# Gravity has turned over, so what ran down a wall runs up it. Finding out how far it can takes too long to do
# for all of them at once.
func _reroute() -> void:
	for i: int in mini(_lost.size(), 20):
		var stain: Stain = _lost.pop_back()
		if _slots[stain.slot] != stain or stain.side != _side:
			continue
		var aside := stain.aside
		var most := maxf(stain.most, _channel(stain))
		stain.aside = aside
		_survey(stain, most)
		stain.run = minf(stain.wish, stain.most)
		stain.start = -INF
		_hold(stain)
		_write(stain)


# What gets to the lower edge of a rock drips off it, and so does a thick coat on a ceiling.
func _leak(stain: Stain) -> void:
	var hangs := stain.facing.y * surfaces.down > 0.0
	if not (stain.fat > 4.0 if hangs else stain.leaky and stain.run >= 4.0 and stain.run > stain.most - 1.0):
		return
	if stain.run >= 3.0:
		# That's at most seven drops, unless there's always something new coming down it.
		stain.drips = 8
	elif not stain.drips:
		stain.drips = _dice.randi_range(2, 5)
		stain.due = _clock + _dice.randf_range(0.0, 0.3)
	if stain not in _leaks:
		_leaks.append(stain)
	_write(stain)


# It doesn't drip any more if there's rock below it now.
func _hold(stain: Stain) -> void:
	if not stain.leaky and stain.facing.y * surfaces.down <= 0.0:
		stain.drips = 0


func _dribble() -> void:
	for i: int in range(_leaks.size() - 1, -1, -1):
		var stain := _leaks[i]
		if _slots[stain.slot] != stain or stain.side != _side:
			stain.drips = 0
		if stain.drips and stain.run >= 3.0:
			_pinch(stain)
		elif stain.drips and _clock >= stain.due:
			stain.drips -= 1
			# Less and less often.
			stain.due = _clock + _dice.randf_range(0.2, 0.5) * maxf(0.5, 3.5 - 0.5 * stain.drips)
			_fall(_foot(stain, stain.aside, 3.0), Vector3(0, 90.0 * surfaces.down, 0), 3.0 + 6.5 * _dice.randf() ** 2)
		if not stain.drips:
			_leaks.remove_at(i)


# Each time the tip of a run breaks off, a drop takes over from it.
func _pinch(stain: Stain) -> void:
	var start := maxf(stain.since, _turned)
	if stain.start != start and stain.drips > 1:
		# There's more blood in it, or it goes the other way now.
		stain.start = start
		stain.step = _steps(stain)
	elif _clock < stain.due:
		return
	elif stain.step:
		_let_go(stain)
		stain.drips -= 1
		stain.step += 1
	else:
		# The shader has forgotten about the last one by now, and won't draw it as well. If drops from above keep
		# the run going, the rest are up to the shader, or there would be no end to it.
		stain.drips = 0
		_write(stain)
		return
	if stain.drips > 1 and stain.step <= _last(stain):
		stain.due = start + _moment(stain, stain.step)
	else:
		stain.step = 0
		stain.due = _clock + LINGER


# A drop as big, as far down and as fast as the tip of the run that the shader has just drawn. The end of its
# string comes after it in little ones.
func _let_go(stain: Stain) -> void:
	var ran := minf(stain.run, 8.0) if stain.facing.y * surfaces.down > 0.0 else stain.run
	var one := _tip(stain, stain.step - 1, _girth(stain) * smoothstep(0.0, 6.0, ran))
	var aside := stain.aside + _wind(stain, ran) * smoothstep(0.0, 14.0, ran)
	var fast := 2.0 * one.y / _strung(stain, stain.step - 1)
	# It takes a moment to appear, so it has to have been on its way for as long.
	_now = _clock - 0.03
	_fall(_foot(stain, aside, ran + one.y - fast * 0.03), Vector3(0, fast * surfaces.down, 0), clampf(2.3 * one.x * one.z, 3.0, 14.0))
	for i: int in int(one.y / 11.0):
		var share := _dice.randf_range(0.35, 0.8)
		_fall(_foot(stain, aside, ran + (one.y - fast * 0.03) * share), Vector3(_dice.randf_range(-6, 6), fast * share * surfaces.down, 0), _dice.randf_range(1.8, 3.4), false)
	_now = _clock


# A spot on the face of the rock under a stain, "aside" from its middle or in from the edge of its wall.
func _foot(stain: Stain, aside: float, low: float) -> Vector2:
	return _where(stain) + (Vector2(aside, 0) if stain.facing.y else -stain.facing * aside) + Vector2(0, low * surfaces.down)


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


# Luck from 0 to 1, always the same for a stain and a number. The shader does the same sums, from here to
# _ran(), and only gets the place in 32 bits.
static func _chance(stain: Stain, n: int) -> float:
	var h := ((floori(Vector2(_place(stain), 0).x * 8.0) & 0xffffffff) * 374761393 + n * 668265263) & 0xffffffff
	h = (h ^ (h >> 13)) * 1274126177 & 0xffffffff
	return ((h ^ (h >> 16)) & 0xffff) / 65536.0


# When step n of its run is over, on what would be an even beat.
static func _beat(stain: Stain, n: int) -> float:
	return n + LATE * _chance(stain, n) if n else 0.0


# Each run has a pace of its own.
static func _pace(stain: Stain) -> float:
	return lerpf(1.5, 3.5, fposmod(_place(stain) * 0.137, 1.0))


# How many seconds it takes to the end of step n. They get rarer and rarer.
static func _moment(stain: Stain, n: int) -> float:
	return (exp(_beat(stain, n) / SLOW) - 1.0) / _pace(stain)


# How many steps are over after so many seconds, and how far into the next one it is.
static func _stepped(stain: Stain, after: float) -> float:
	var even := SLOW * log(1.0 + _pace(stain) * maxf(0.0, after))
	var n := floori(even)
	if even < _beat(stain, n):
		n -= 1
	var from := _beat(stain, n)
	return n + (even - from) / (_beat(stain, n + 1) - from)


# What breaks off past the edge of the rock at the end of step n of a run: half as wide, how far it stretches
# first, and how plump it is.
static func _tip(stain: Stain, n: int, half: float) -> Vector3:
	var gathered := (_beat(stain, n + 1) - _beat(stain, n)) * lerpf(0.5, 1.4, _chance(stain, n + 20)) * 2.4 / _pace(stain)
	var size := minf((0.5 + 1.3 * half) * clampf(sqrt(gathered) * (1.25 - 0.07 * n), 0.7, 1.5), 7.0)
	return Vector3(size, minf(size * lerpf(2.5, 9.0, _chance(stain, n + 40) ** 2), 45.0), lerpf(0.8, 1.2, _chance(stain, n + 70)))


# How many seconds it takes to do that.
static func _strung(stain: Stain, n: int) -> float:
	return minf(lerpf(0.35, 0.8, _chance(stain, n + 60)), 0.6 * (_moment(stain, n + 1) - _moment(stain, n)))


# How far to one side its run has wound its way by there.
func _wind(stain: Stain, ran: float) -> float:
	var place := _place(stain)
	return (0.9 + 0.3 * _girth(stain)) * (sin(ran * 0.13 + place * 1.7) + 0.25 * sin(ran * 0.27 + place * 0.9))


# How many seconds it takes to run dry.
static func _drying(stain: Stain) -> float:
	return lerpf(2.5, 6.0, _chance(stain, 90))


# The last step that ends in a drop. By then it has run dry, and old blood soon does.
func _last(stain: Stain) -> int:
	return floori(_stepped(stain, _drying(stain) - floorf(stain.older * 8.0) * 0.125 - maxf(0.0, _turned - stain.since)))


# How many steps it takes to its end. One will do off a ceiling, or if it was as good as there before.
func _steps(stain: Stain) -> int:
	if stain.facing.y * surfaces.down > 0.0 or _began(stain) > stain.run - 3.0:
		return 1
	return 2 + floori(fposmod(_place(stain) * 0.071, 1.0) * 3.0)


# How far it had got when it last grew. When gravity turns over it starts again.
func _began(stain: Stain) -> float:
	return stain.before if stain.since > _turned else 0.0


# How far a run has got. It gathers at the tip until that's heavy enough to slip on.
func _ran(stain: Stain) -> float:
	if not stain.run:
		return 0.0
	var steps := _steps(stain)
	var after := _clock - maxf(stain.since, _turned)
	if after >= _moment(stain, steps):
		return stain.run
	var stepped := _stepped(stain, after)
	var n := floori(stepped)
	var part := stepped - n
	return lerpf(_began(stain), stain.run, lerpf(_beat(stain, n), _beat(stain, n + 1), part - sin(TAU * part) / TAU) / _beat(stain, steps))


# Half as wide as its run is. The more there is the wider it runs, and what's wide goes far.
func _girth(stain: Stain) -> float:
	if not stain.most:
		return 0.0
	return lerpf(1.4, 3.8, smoothstep(2.6, DEEP, stain.fat)) * lerpf(0.55, 1.35, clampf(stain.most / (stain.room if stain.ledge else 80.0), 0.0, 1.0))


func _fatness(stain: Stain) -> float:
	return lerpf(stain.thin, stain.fat, 1.0 - exp(-maxf(0.0, _clock - stain.since) * 8.0))


func _write(stain: Stain) -> void:
	var at := _where(stain)
	var turn := surfaces.arena.turn
	if turn and _folded[stain.side] and stain.ledge and _shared(stain.ledge.panel.pos, turn):
		_mess.set_instance_transform(stain.slot, NOTHING)
		return
	# Glass and lifts are cut straight down, and rock slopes back from its edge.
	var sheer := stain.ledge != null and stain.ledge.panel.kind in [Arena.Kind.GLASS, Arena.Kind.LIFT]
	_mess.set_instance_transform(stain.slot, Transform3D(Vector3(stain.facing.x, stain.facing.y, stain.wide),
		Vector3(stain.since, -stain.before if stain.dry else stain.before, -stain.run if stain.drips else stain.run),
		Vector3(_place(stain), stain.fat, stain.side + SIDES * floorf(stain.room)),
		Vector3(at.x, at.y, float(sheer) + 2.0 * floorf(stain.older * 8.0))))
	_mess.set_instance_custom_data(stain.slot, Color(-stain.low if stain.ragged else stain.low, _girth(stain), stain.thin, stain.aside))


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
	for slot: int in _blots.visible_instance_count:
		var blot := _spots[slot]
		if blot and surfaces.arena.delta(at, blot.at).length() < radius + blot.long:
			_spots[slot] = null
			_blots.set_instance_transform(slot, NOTHING)
	for stain: Stain in _stains.values():
		if stain.ledge:
			continue
		var far := surfaces.arena.delta(at, stain.at).length()
		if far >= radius + maxf(NEAREST, stain.run) + 12.0:
			continue
		if far < radius + 12.0 and not surfaces.backed(stain.at, stain.facing):
			_shed(stain, stain.at)
			continue
		var room := stain.room
		var most := stain.most
		_survey(stain, most)
		if room == stain.room and most == stain.most:
			continue
		_settle(stain)
		stain.before = minf(stain.before, stain.most)
		stain.run = minf(stain.run, stain.most)
		if stain.facing.y:
			stain.low = minf(stain.low, stain.room * 0.6)
		_write(stain)
		_leak(stain)
	_scraps.undermine(at, radius, surfaces)


func _shed(stain: Stain, at: Vector2) -> void:
	_wipe(stain)
	_drip(at, stain.wide * 0.6)


func _drip(at: Vector2, wide: float) -> void:
	if _lay:
		return
	_fall(at + Vector2(0, 4.0 * surfaces.down), Vector3(_dice.randf_range(-50, 50), 30.0 * surfaces.down, 0), clampf(wide, 4.0, 9.0))
