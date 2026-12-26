extends SceneTree
# What every generated map promises: a fair start, everything within reach, toys that work but never
# more than one kind of them, and somewhere different each time.

const Arena = preload("res://game/arena.gd")
const Canyon = preload("res://game/canyon.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Paths = preload("res://game/paths.gd")
const Stage = preload("res://tests/stage.gd")

const STEP := 1.0 / 60
const MAPS := 96
const GADGETS := Stage.TOYS

var _failed := false


func _initialize() -> void:
	_check_maps()
	_check_opting_out()
	_check_light()
	_check_lifts()
	_check_pads()
	_check_footing()
	quit(int(_failed))


func _check_maps() -> void:
	var layouts := {}
	var shapes := {}
	var toys: Dictionary[StringName, int] = {}
	var dark := 0
	for key: int in MAPS:
		var arena := Arena.new(key, 2 + key % 3, _allow(GADGETS, key % 2 == 0))
		var problem := _problem(arena)
		var near := _gadgets(arena)
		for kind: StringName in near if near else [&"none"]:
			toys[kind] = toys.get(kind, 0) + 1
		layouts[hash(arena.ground.cells)] = true
		shapes[arena.shape] = true
		dark += int(arena.night)
		if not problem:
			# The far side of the rock keeps the same promises, and so does the canyon on its side.
			var turned := Arena.Rules.World.SWING if key % 4 < 2 else Arena.Rules.World.ROLL
			arena.set_world(turned)
			arena.turn = null
			problem = _trouble(arena, [])
			layouts[hash(arena.ground.cells)] = true
			if _gadgets(arena) not in [[], near]:
				problem = "there's %s, but the map opened with %s" % [_gadgets(arena), near]
			if problem:
				problem = "in %s, %s" % [Arena.Rules.WORLD_NAMES[turned], problem]
		if problem:
			_fail("Seed %d (wide=%s): %s" % [key, arena.rules.wide, problem])
			return
	if layouts.size() < MAPS * 2 or shapes.size() < Canyon.SHAPES:
		_fail("%d maps gave only %d layouts and %d shapes" % [MAPS, layouts.size(), shapes.size()])
	if toys.size() <= GADGETS.size() or toys.values().max() > MAPS / 3:
		_fail("Every kind of toy should turn up now and then, and so should a map without any. Got %s" % toys)
	if dark < 14 or dark > 46:
		_fail("Most maps should be sunlit, with some at night. Got %d dark of %d" % [dark, MAPS])
	print("Arenas: %d distinct sides of %d maps, %d shapes, %d at night, toys %s" % [layouts.size(), MAPS, shapes.size(), dark, toys])


func _problem(arena: Arena) -> String:
	var near := arena.view * Vector2(0, Arena.TOP)
	var far := arena.view * Vector2(arena.width, arena.bottom)
	var room := Rect2(0, Arena.strip, Arena.SCREEN.x, Arena.SCREEN.y - Arena.strip)
	if not room.grow(0.01).encloses(Rect2(near, far - near)):
		return "the whole arena must show, clear of the HUD's strip"
	if _gadgets(arena).size() > 1:
		return "more than one kind of toy: %s" % [_gadgets(arena)]
	var prize := arena.pickups[0]
	var stops: Array[Vector2] = []
	for i: int in 3:
		if stops and arena.delta(prize.pos, stops[-1]).length() < 110:
			return "the prize must move somewhere new each time"
		stops.append(prize.pos)
		prize.take()
	if stops[0] != arena.heart:
		return "the first prize must be in the last safe place"
	for start: Vector2 in arena.spawns:
		# In 3D the scores lie over the top 57 of the screen's 720 lines.
		if start.y > Arena.TOP and (start.y - 32 - Arena.TOP) / arena.height * 720 < 57:
			return "the scores cover the start at %s" % start
	return _trouble(arena, stops)


# What's wrong with the side of the map in play. The places are more that have to be within reach.
# A canyon on its side takes what it gets: its walls weren't made to be floors, and nobody starts a
# round there.
func _trouble(arena: Arena, stops: Array[Vector2]) -> String:
	var tipped := arena.ground.tipped != 0
	var roofs: Array = arena.platforms.filter(func(panel: Arena.Platform) -> bool: return panel.kind == Arena.Kind.ROOF)
	if roofs.size() > (8 if tipped else 3):
		return "too many ledges"
	var share := 1.0 - float(arena.ground.cells.count(0)) / arena.ground.cells.size()
	if share < (0.09 if tipped else 0.12) or share > 0.45:
		return "%.0f%% rock leaves too little to dig or too little air" % (share * 100)
	if absf(arena.heart.x - arena.width * 0.5) > (200 if tipped else 8):
		return "the last safe place must be in the middle"
	var crates: Array[Vector2] = [arena.caches[0].pos, arena.caches[1].pos]
	var apart := arena.delta(crates[0], crates[1])
	if apart.length() < arena.width * 0.15 or not tipped and absf(apart.x) < arena.width * 0.25:
		return "ammo sites must stay distinct"

	# Work it all out again without doors or anything else that comes and goes.
	var paths := Paths.new(arena.ground, roofs)
	var middle := paths.node_at(arena.heart - Vector2(0, 16))
	var home := paths.field(middle)
	var places := arena.spawns + arena.reserve_spawns + crates + stops + arena._crate_shelter
	for stop: Arena.Platform in arena.circuit:
		places.append(stop.pos)
	for place: Vector2 in places:
		if not Fighter.new(0, 0, place, arena).ground or arena.ground.hits(Rect2(place - Vector2(6, 32), Vector2(12, 32))):
			return "nowhere to stand at %s" % place
		var node := paths.node_at(place - Vector2(0, 16))
		var back := Paths.Search.new(paths, node, false)
		while not back.knows(middle):
			back.advance(64)
		if home[node] >= Paths.NONE or back.cost[middle] >= Paths.NONE:
			return "no way to %s and back" % place

	var first := INF
	var last := 0.0
	for i: int in arena.spawns.size():
		var start := arena.spawns[i]
		var race := float(home[paths.node_at(start - Vector2(0, 16))]) * Paths.STEP / Paths.SIDE / Fighter.SPEED
		first = minf(first, race)
		last = maxf(last, race)
		for other: Vector2 in arena.spawns.slice(0, i):
			if arena.delta(start, other).length() < arena.width * (0.12 if tipped else 0.19):
				return "starts are too close"
		for gadget: Vector2 in arena.spikes + arena.doors + arena.pods:
			if arena.delta(start, gadget).length() < 50:
				return "a gadget crowds the start at %s" % start
	if last - first > 0.55 and not tipped:
		return "one start is %.2f s closer to the prize" % (last - first)
	if arena.spawns.size() == 4:
		var partner := arena.delta(arena.spawns[0], arena.spawns[2]).length()
		for rival: int in [1, 3]:
			if arena.delta(arena.spawns[0], arena.spawns[rival]).length() < partner:
				return "partners must start nearer each other than a rival"
	return ""


func _check_opting_out() -> void:
	for key: int in 20:
		var wide := key % 2 == 0
		var live := Arena.new(key, 4, _allow(GADGETS, wide))
		var calm := Arena.new(key, 4, _allow([], wide))
		if _gadgets(calm):
			_fail("Seed %d still has %s after opting out" % [key, _gadgets(calm)])
		if _layout(calm) != _layout(live):
			_fail("Seed %d: opting out must remove gadgets, not reroll the map" % key)
		var toy := _gadgets(live)
		if toy and _places(Arena.new(key, 4, _allow(toy, wide))) != _places(live):
			_fail("Seed %d: without the kinds it hasn't got, its %s changed" % [key, toy[0]])
	for only: StringName in GADGETS:
		var arena: Arena
		var found: Array[StringName] = []
		var key := -1
		while not found and key < 60:
			key += 1
			arena = Arena.new(key, 4, _allow([only], true))
			found = _gadgets(arena)
		if found != [only]:
			_fail("Allowing only %s gave %s on %d maps" % [only, found, key + 1])
		if _layout(arena) != _layout(Arena.new(key, 4, _allow([], true))):
			_fail("Seed %d: allowing only %s moved something else" % [key, only])


# Everything that has to stay put when an option changes.
func _layout(arena: Arena) -> Array:
	var solid := PackedByteArray()
	for cell: int in arena.ground.cells:
		solid.append(int(cell > 0 and cell != Arena.Ground.STONE))
	var spots: Array[Vector2] = arena.spawns + arena.reserve_spawns
	for crate: Arena.Cache in arena.caches:
		spots.append(crate.pos)
	for panel: Arena.Platform in arena.platforms + arena.circuit:
		if panel.kind in [Arena.Kind.ROOF, Arena.Kind.ROCK]:
			spots.append(panel.pos)
	return [solid, spots, arena.special().pos, arena.special().power, arena.special().world]


# Where all of its toys are, the lift and the glass among the ledges.
func _places(arena: Arena) -> Array:
	var spots := arena.pods + arena.doors + arena.spikes + arena.stones
	for part: Variant in arena.platforms + arena.charges:
		spots.append(part.pos)
	return spots


func _gadgets(arena: Arena) -> Array[StringName]:
	var found: Array[StringName] = []
	if arena.lift:
		found.append(&"lifts")
	if arena.platforms.any(func(panel: Arena.Platform) -> bool: return panel.kind == Arena.Kind.GLASS):
		found.append(&"glass")
	for kind: StringName in [&"pods", &"doors", &"spikes", &"stones", &"charges"]:
		if arena.get(kind):
			found.append(kind)
	return found


func _allow(kinds: Array[StringName], wide: bool) -> Arena.Rules:
	var rules := Arena.Rules.new()
	rules.wide = wide
	for kind: StringName in GADGETS:
		rules.set(kind, kind in kinds)
	return rules


func _check_light() -> void:
	for key: int in 12:
		var pinned := _allow(GADGETS, false)
		pinned.light = Arena.Rules.Light.DAY if key % 2 else Arena.Rules.Light.NIGHT
		var forced := Arena.new(key, 4, pinned)
		if forced.night == bool(key % 2):
			_fail("Seed %d ignores a pinned light" % key)
		if _layout(forced) != _layout(Arena.new(key, 4, _allow(GADGETS, false))):
			_fail("Pinning the light must not reroll map %d" % key)


func _check_lifts() -> void:
	var rides := 0
	var fast := 0
	for key: int in 24:
		var arena := Arena.new(key, 2, _allow([&"lifts"], key % 2 == 0))
		var lift := arena.lift
		if not lift:
			continue
		rides += 1
		var riders: Array[Fighter] = []
		for side: int in [-1, 0, 1]:
			riders.append(Fighter.new(0, 0, lift.pos + Vector2(side * lift.width * 0.5, 0), arena))
		var idle := Controls.Seat.new()
		for tick: int in 300:
			arena.advance(STEP)
			for body: Fighter in riders:
				body.advance(STEP, idle, arena)
				if body.ground != lift or arena.ground.hits(Rect2(body.pos - Vector2(6, 32), Vector2(12, 32))):
					_fail("Seed %d: the lift pushed a rider off or into the rock" % key)
					return
		var seat := Controls.Seat.new()
		# A rising sine lift is fastest as it crosses its midpoint.
		for tick: int in 300:
			arena.advance(STEP)
			var crossing := lift.last_y > lift.home.y and lift.pos.y <= lift.home.y
			seat.button(Controls.DROP, crossing)
			riders[1].advance(STEP, seat, arena)
			if crossing:
				if riders[1].ground or riders[1].pos.y <= lift.pos.y:
					_fail("Seed %d: a rising lift caught Drop again" % key)
				fast += int((lift.last_y - lift.pos.y) * 60 > 280)
				break
	print("Lifts: %d ridden, %d of them dropped from above 280 px/s" % [rides, fast])
	if rides < 6 or not fast:
		_fail("Too few lifts, or none that rise fast")


# A pad throws whoever jumps on it to the same faraway place whatever the gravity.
func _check_pads() -> void:
	var throws := 0
	for key: int in 24:
		var arena := Arena.new(key, 2, _allow([&"pods"], true))
		if arena.pods.is_empty():
			continue
		throws += 1
		var landing := Vector2(arena.landings[0].x, arena.landings[0].y)
		for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLOAT, Arena.Rules.World.HEAVY]:
			arena.set_world(world)
			var body := Fighter.new(0, 0, arena.pods[0], arena)
			var seat := Controls.Seat.new()
			seat.button(Controls.JUMP, true)
			if body.advance(STEP, seat, arena) != Fighter.Move.LAUNCH:
				_fail("Seed %d: Jump on a pad must launch" % key)
				return
			for tick: int in 240:
				seat.pressed = 0
				body.advance(STEP, seat, arena)
				if body.ground:
					break
			if not body.ground or arena.delta(arena.pods[0], body.pos).length() < 150:
				_fail("Seed %d, world %d: the pad went nowhere, %s to %s" % [key, world, arena.pods[0], body.pos])
			if arena.delta(landing, body.pos).length() > 48:
				_fail("Seed %d, world %d: the pad aims for %s but lands on %s" % [key, world, landing, body.pos])
			landing = body.pos
	print("Pads: %d thrown from" % throws)
	if throws < 12:
		_fail("Too few maps have room for a pad")


# No shot takes the rock out from under a pad, a door or a bed of spikes and leaves it in the air.
func _check_footing() -> void:
	for key: int in 24:
		var arena := Arena.new(key, 2, _allow([&"pods", &"doors", &"spikes"], key % 2 == 0))
		for feet: Vector2 in arena.pods + arena.doors + arena.spikes:
			arena.dig(feet + Vector2(0, 20), 48.0)
			if not Fighter.new(0, 0, feet, arena).ground:
				_fail("Seed %d: a shot leaves a gadget in the air at %s" % [key, feet])
				return


func _fail(message: String) -> void:
	_failed = true
	push_error(message)
