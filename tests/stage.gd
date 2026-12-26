extends RefCounted

# A plain room for tests about moving and fighting, so none of them hang on what the map generator
# makes. It takes over any map in place, including one a match is using.

const Arena = preload("res://game/arena.gd")
const Ground = Arena.Ground
const COLUMNS := 160
const ROWS := 76
const FLOOR := 648.0
## The middle of the roof people fight on.
const MIDDLE := Vector2(640, FLOOR)
## The house rule for each kind of toy.
const TOYS: Array[StringName] = [&"lifts", &"glass", &"pods", &"doors", &"spikes", &"stones", &"charges"]


## Rules that leave just one kind of toy on, so it's on every map with room for it.
static func only(toy: StringName) -> Arena.Rules:
	var rules := Arena.Rules.new()
	for kind: StringName in TOYS:
		rules.set(kind, kind == toy)
	return rules


## 1280x608 of open air with nothing in it. It stays the way up it is, in this match and on every map after.
static func clear(arena: Arena) -> Arena:
	arena.rules.restless = false
	arena.set_world(Arena.Rules.World.NORMAL)
	arena.turn = null
	arena.width = COLUMNS * Ground.CELL
	arena.height = ROWS * Ground.CELL
	arena.bottom = Arena.TOP + arena.height
	arena.view = Transform2D.IDENTITY
	arena.ground = Ground.new(Vector2(0, Arena.TOP), COLUMNS, ROWS)
	arena.strata = PackedInt32Array([0])
	arena._paths = null
	arena.lift = null
	arena.pickups.clear()
	arena.rollers.clear()
	for field: StringName in [&"platforms", &"circuit", &"caches", &"pods", &"throws", &"landings", &"doors", &"spikes", &"charges", &"stones"]:
		arena.set(field, arena.get(field).slice(0, 0))
	# The map it was stands in for every other side, so no prize in here ever starts one growing.
	arena.far = arena._near
	for effect: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.SWING, Arena.Rules.World.ROLL]:
		arena._sides[effect] = arena._near
	arena._surveys.clear()
	return arena


## A 300 px roof in the middle, a walkway joining the left and right edges at the same height, and
## open shafts between them from x 240 to 490 and from 790 to 1040.
static func room(arena: Arena) -> Arena:
	clear(arena)
	arena.platforms.append(Arena.Platform.new(MIDDLE.x, MIDDLE.y, 300, Arena.Kind.ROOF))
	rock(arena, Vector2(0, FLOOR), Vector2(240, FLOOR + 24))
	rock(arena, Vector2(1040, FLOOR), Vector2(1280, FLOOR + 24))
	arena.spawns = [Vector2(540, FLOOR), Vector2(740, FLOOR), Vector2(60, FLOOR), Vector2(1220, FLOOR)]
	arena.reserve_spawns = [Vector2(200, FLOOR), Vector2(1080, FLOOR)]
	arena.heart = MIDDLE
	return arena


## Fill a box with rock. Both corners have to be on the 8 px grid, which starts at (0, 88).
static func rock(arena: Arena, from: Vector2, to: Vector2, material := Ground.BEDROCK) -> void:
	var first := (from - arena.ground.origin) / Ground.CELL
	var size := (to - from) / Ground.CELL
	assert(first == first.round() and size == size.round())
	arena.ground.fill(Rect2i(first, size), material)
