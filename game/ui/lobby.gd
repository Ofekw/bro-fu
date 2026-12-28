extends Node3D
## The 3D side of the title and the menus: one canyon where things rise out of the ledge and
## sink back into it from page to page.

const Canyon = preload("res://game/ui/canyon.gd")
const Cast = preload("res://game/ui/cast.gd")
const Demo = preload("res://game/ui/demo.gd")
const Fencing = preload("res://game/ui/fencing.gd")
const Icon = preload("res://game/ui/icons.gd")
const Lineup = preload("res://game/ui/lineup.gd")
const Moves = preload("res://game/ui/moves.gd")
const Podium = preload("res://game/ui/podium.gd")
const Row = preload("res://game/ui/row.gd")
const Rules = preload("res://game/rules.gd")
const Settings = preload("res://game/settings.gd")
const Title = preload("res://game/ui/title.gd")
const Act = Cast.Act

enum View { NONE, TITLE, MODES, FIGHTERS, RESULTS, SETTINGS, GUIDE }

# How tall the fighter on the chosen block is, in pixels.
const STAR := 150.0
# How far into its act a fighter is shown when nothing may move.
const POSED := 1.3
# How fast the eye climbs at most when the canyon falls onto its back, and how fast it comes down again, in units a second.
const CLIMBS := 75.0
const SINKS := 30.0
# When a fighter slashes, in seconds after turning round.
const SLASHES := [0.25, 0.65]
# How often whoever has the golden sword tries it out.
const SHOWS_OFF := 2.8

# What to show. The interface sets these before every refresh.
var view := View.NONE
var chosen := 0
# The settings, while they are open.
var settings: Settings

var canyon := Canyon.new()
var title := Title.new()
var modes := Row.new()
var cast := Cast.new()
var lineup := Lineup.new()
var podium := Podium.new()
var demo := Demo.new()
var moves: Moves = Fencing.new()
# The game on each block.
var _games := Rules.modes()
# What is left to make. Behind the title it is one thing a tick, so the game opens without a wait,
# and all of it at once as soon as a page needs it.
var _chores: Array[Callable] = []
# How many of those only the fighters page and the results need, and how many of them only the results do.
# The other pages don't wait for them.
var _late := 0
var _last := 0
# How long the fighter has been on this block.
var _since := 0.0
var _place := -1


func _ready() -> void:
	add_child(canyon)
	title.canyon = canyon
	canyon.add_child(title)
	modes.setup(canyon, _games.map(Icon.mode))
	canyon.add_child(modes)
	for i: int in modes.count():
		_chores.append(modes.carve)
	canyon.add_child(cast)
	lineup.canyon = canyon
	lineup.cast = cast
	canyon.add_child(lineup)
	podium.canyon = canyon
	podium.cast = cast
	canyon.add_child(podium)
	_chores.append(cast.hire.bind(0))
	demo.canyon = canyon
	demo.cast = cast
	canyon.add_child(demo)
	_chores.append_array(demo.chores())
	moves.canyon = canyon
	moves.cast = cast
	canyon.add_child(moves)
	_chores.append_array(moves.chores())
	var later: Array[Callable] = [cast.hire.bind(1), cast.hire.bind(2), cast.hire.bind(3)]
	later.append_array(lineup.chores())
	var last := podium.chores()
	_last = last.size()
	later.append_array(last)
	_late = later.size()
	_chores.append_array(later)


# The row of blocks on this page, if it has one.
func row() -> Row:
	return modes if view == View.MODES else null


# Makes the next thing that is left to make, for a moment when nobody is playing or looking.
func prepare() -> void:
	if _chores:
		_chores.pop_front().call()


# Empties the canyon at once, so the next page finds nothing left of the last one.
func clear() -> void:
	for part: Node3D in [title, modes, lineup, podium]:
		part.set(&"up", false)
		part.call(&"tick", 0.0, true)
	demo.rest(0.0, true)
	cast.clear()
	moves.rest(0.0, true)
	canyon.bold = true
	canyon.deep = false
	canyon.rise = 0.0
	canyon.rest()


func refresh(dt: float, still: bool, pull: Vector2, camera: Camera3D) -> void:
	var blocks := row()
	# Whoever runs along the title's letters is the one who hops on to the next page.
	if view != View.TITLE and title.up and title.runner.visible and absf(title.runner.position.x) < 21.0:
		cast.take(0, title.runner.position, Title.RUNNER)
	title.up = view == View.TITLE
	# How much of what is left this page can do without.
	var spare := _chores.size() if title.up else _late if blocks or view in [View.SETTINGS, View.GUIDE] else _last if view == View.FIGHTERS else 0
	while _chores:
		prepare()
		if _chores.size() <= spare:
			break
	canyon.bold = view in [View.TITLE, View.RESULTS]
	canyon.deep = view == View.GUIDE
	modes.up = view == View.MODES
	lineup.up = view == View.FIGHTERS
	podium.up = view == View.RESULTS
	if blocks:
		blocks.chosen = chosen
	modes.tick(dt, still)
	lineup.tick(dt, still)
	podium.tick(dt, still)
	var chase := title.chase()
	if cast.hired(0):
		cast.hire(0).model.gild(view == View.MODES and _games[chosen] == Rules.Mode.PAY)
	if blocks:
		var place := int(view) * 100 + chosen
		_since = POSED if still else _since + dt if place == _place and cast.there(0) else 0.0
		_place = place
		var spot := blocks.blocks[chosen].top()
		chase = Vector2((chosen - (blocks.count() - 1) * 0.5) * 0.35, 0)
		_act_mode(spot)
	else:
		_place = -1
		if lineup.up:
			chase = Vector2((lineup.place() - 1.5) * 0.35, 0)
		elif podium.up:
			chase = podium.lean()
	if view == View.SETTINGS:
		demo.tick(dt, still, settings)
		_place = demo.place
		_since = demo.since
		if demo.twist:
			_act_world(demo.twist, Demo.HOME, Demo.SMALL, Demo.CEILING, -1.0, dt)
		if demo.twist == Rules.World.SWING:
			chase.x += sin(_since * 1.7) * 3.0
	else:
		demo.rest(dt, still)
	canyon.rise = demo.rise if still else move_toward(canyon.rise, demo.rise, dt * (CLIMBS if demo.rise > canyon.rise else SINKS))
	if view == View.GUIDE:
		moves.tick(dt, still)
	else:
		moves.rest(dt, still)
	cast.tick(dt, still)
	demo.follow()
	if still:
		canyon.rest()
	else:
		canyon.tick(dt, pull, chase)
	title.tick(dt, still)
	canyon.frame(camera)


# What the fighter does on each mode's block.
func _act_mode(spot: Vector3) -> void:
	match _games[chosen]:
		Rules.Mode.SLAYER:
			# Two slashes one way, then two the other.
			var round_ := fposmod(_since, 2.6)
			var star := cast.ask(0, _place, spot, STAR, Act.IDLE, -1.0 if round_ < 1.3 else 1.0)
			var beat := fposmod(round_, 1.3)
			for at: float in SLASHES:
				if beat >= at:
					star.model.swing(beat - at)
		Rules.Mode.PAY:
			# Smaller, and not with it over his head, or the golden sword would be out of the picture.
			var star := cast.ask(0, _place, spot, STAR * 0.76)
			var beat := fposmod(_since, SHOWS_OFF) - SHOWS_OFF * 0.5
			if beat >= 0.0:
				star.model.swing(beat)
		_:
			cast.ask(0, _place, spot, STAR, Act.WIN)


# What a world does to a fighter this many pixels tall. "ceiling" is where one who falls up lands.
func _act_world(kind: int, spot: Vector3, tall: float, ceiling: float, side: float, dt: float) -> void:
	match kind:
		Rules.World.FLOAT:
			_hop(spot, tall, side, 2.5, 1.9, 2.1)
		Rules.World.HEAVY:
			_hop(spot, tall, side, 1.2, 0.34, 1.0)
			var landed := 0.3 + 0.34
			var beat := fposmod(_since, 1.2)
			if beat >= landed and beat - dt < landed:
				canyon.crumble(Vector3(spot.x, 0, 0.4), 2.2, 6, true)
		Rules.World.FLIP:
			# It stands, falls up on to its head, stands there and comes back.
			var beat := fposmod(_since, 3.0)
			var way := smoothstep(0.7, 1.05, beat) - smoothstep(2.2, 2.55, beat)
			var half := tall / Cast.PIXELS * 0.5
			var middle := lerpf(spot.y + half, ceiling - half, way)
			var down := -1.0 if way > 0.4 else 1.0
			var star := cast.ask(0, _place, Vector3(spot.x, middle - half * down, spot.z), tall, Act.IDLE if way in [0.0, 1.0] else Act.FALL, side)
			star.down = down
		_:
			cast.ask(0, _place, spot, tall, Act.IDLE, side)


# Hops on the spot every so often, "aloft" seconds at a time and that many units high.
func _hop(spot: Vector3, tall: float, side: float, every: float, aloft: float, high: float) -> void:
	var share := (fposmod(_since, every) - 0.3) / aloft
	var act := Act.IDLE
	if share > 0.0 and share < 1.0:
		spot.y += high * 4.0 * share * (1.0 - share)
		act = Act.LEAP if share < 0.5 else Act.FALL
	elif share >= 1.0 and share * aloft < aloft + 0.16:
		act = Act.LAND
	cast.ask(0, _place, spot, tall, act, side)
