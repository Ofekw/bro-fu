extends "res://lab/stems.gd"
# Stages one moment of a sword fight after another in the real game with nothing else going on, and records every group of
# sounds on its own. It takes stems.gd's flags, --scenes=NAME,NAME and --warm=TICKS before the first one. Each scene
# lasts LENGTH ticks, and whatever it's about happens from BEGINS on. A line {"kind":"scene", "name", "frame"} says where
# each one starts. Whoever isn't in it stands far away and does nothing. Everybody counts as a person.

const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Stage = preload("res://tests/stage.gd")
const Sword = preload("res://game/sword.gd")

const LENGTH := 240
const BEGINS := 60
const FAR := [60.0, 1220.0, 160.0, 1120.0]
const ALL := "slash_deep,slash_glass,slash_steel,slash_hot,clash,clash_air,disarm,disarm_thrown,kill,kill_thrown,punch,punch_bare,boop,throw,fetch,here,parry,dig,swing_DOUBLE,swing_TWIN,swing_GIANT,throw_RETURN,throw_BOUNCE,throw_PIERCE,throw_SPLIT,throw_BLAST,throw_SPLIT+BLAST,throw_RETURN+BLAST,disarm_BLAST,perk_double,perk_twin,perk_giant,perk_split,perk_return,perk_bounce,perk_pierce,perk_blast,prize,jump,dash"

var _scenes: PackedStringArray
var _scene := -1
var _tick := 0
var _done := false


func _initialize() -> void:
	flags["scenes"] = ALL
	flags["warm"] = "90"
	super()


func _physics_process(dt: float) -> bool:
	super(dt)
	if not is_instance_valid(game) or not game.series or game.series.phase != Series.Phase.PLAY or _done:
		return false
	if _scene < 0:
		if not _tick:
			_scenes = flags.scenes.split(",", false)
			for seat: Controls.Seat in game.series.controls.seats:
				seat.source = Controls.WASD
				seat.used = true
		_tick += 1
		if _tick <= flags.warm.to_int():
			return false
		_next()
	else:
		_tick += 1
		if _tick >= LENGTH:
			_next()
	if not _done:
		game.series.elapsed = 1.0 # Nobody gets to sudden death in here.
		_act(_scenes[_scene], _tick)
	return false


func _next() -> void:
	_scene += 1
	_tick = 0
	_done = _scene >= _scenes.size()
	print(JSON.stringify({"kind":"scene", "frame":Engine.get_process_frames(), "name":"end" if _done else _scenes[_scene]}))


# What happens on this tick. The first word says which scene, the rest which kind.
func _act(scene: String, now: int) -> void:
	var begins := now == BEGINS
	var kind := scene.get_slice("_", 1)
	match scene.get_slice("_", 0):
		"slash":
			var who := ["deep", "glass", "steel", "hot"].find(kind)
			if not now:
				_place({who:640.0})
			elif begins:
				_press(who, Controls.ATTACK)
		"clash":
			if not now:
				_place({0:440.0, 1:840.0} if kind == "air" else {0:615.0, 1:665.0})
			elif begins:
				_press(0, Controls.THROW if kind == "air" else Controls.ATTACK, 1)
				_press(1, Controls.THROW if kind == "air" else Controls.ATTACK, 0)
		"disarm", "kill":
			if not now:
				# A thrown one ends up in the wall behind them.
				_place({0:540.0, 1:740.0} if kind == "thrown" else {0:615.0, 1:665.0}, Vector2(800, 896) if kind == "thrown" else Vector2.ZERO)
				_give(1, kind)
				game.series.rules.disarms = scene.begins_with("disarm")
			elif begins:
				_press(0, Controls.THROW if kind == "thrown" else Controls.ATTACK, 1)
		"punch":
			if not now:
				_place({0:622.0, 1:658.0})
				_lose(0)
				if kind == "bare":
					_lose(1)
			elif begins:
				_press(0, Controls.ATTACK, 1)
		"boop":
			if not now:
				_place({0:500.0, 1:658.0})
				_lose(0)
			elif begins:
				var body := _body(0)
				body.center_on(_body(1).center() - Vector2(0, 130))
				body.velocity = Vector2.ZERO
				body.ground = null
		"throw":
			if not now:
				_place({0:500.0}, Vector2.ZERO if "RETURN" in kind else Vector2(800, 896))
				_give(0, kind)
			elif begins:
				_press(0, Controls.THROW)
		"swing":
			if not now:
				_place({0:640.0})
				_give(0, kind)
			elif begins or now == BEGINS + 14 and kind in ["DOUBLE", "TWIN"]:
				_press(0, Controls.ATTACK)
		"fetch", "here":
			if not now:
				_place({0:500.0}, Vector2(800, 896))
				_body(0).sword.drop(Vector2(700, Stage.FLOOR - 24))
			elif begins and scene == "fetch":
				_body(0).center_on(_body(0).sword.pos)
			elif begins:
				_press(0, Controls.THROW)
		"parry":
			if not now:
				_place({0:440.0, 1:760.0}, Vector2(240, 336))
			elif begins:
				_press(0, Controls.THROW, 1)
			elif _body(0).sword.returns:
				_body(0).protection = 1.0 # It flies past them into the wall.
			elif now > BEGINS and _body(0).sword.hot and not _body(0).sword.returns and absf(_body(0).sword.pos.x - _body(1).pos.x) < 75:
				_press(1, Controls.ATTACK, 0)
		"dig":
			if not now:
				_place({0:640.0}, Vector2(664, 760))
			elif begins:
				_press(0, Controls.ATTACK)
		"perk":
			if not now:
				_place({0:640.0})
			elif begins:
				game.series.perks.give(0, Perks.NAMES.find(kind.to_upper()))
		"prize":
			if not now:
				_place({0:640.0})
			elif begins:
				game.series.event.emit(&"prize", -1, -1, Vector2(700, Stage.FLOOR - 60), 0)
		"jump", "dash":
			if not now:
				_place({0:600.0})
			elif begins:
				_press(0, Controls.JUMP if scene == "jump" else Controls.DODGE)


# An empty floor with these people on it, and maybe a wall of dirt from here to there. The rest are far away.
func _place(where: Dictionary, wall := Vector2.ZERO) -> void:
	var series := game.series
	var arena := Stage.room(series.arena)
	Stage.rock(arena, Vector2(240, Stage.FLOOR), Vector2(1040, Stage.FLOOR + 24))
	if wall:
		Stage.rock(arena, Vector2(wall.x, Stage.FLOOR - 96), Vector2(wall.y, Stage.FLOOR), Stage.Ground.DIRT)
	series.freeze = 0.0
	series.rules.disarms = true
	series.perks.fuses.clear()
	series.perks.prize = null
	series.perks._to_come = 0
	for i: int in series.players.size():
		var id: int = series.players[i]
		series.perks.kits[id].clear()
		var body := Fighter.new(id, series.side_of(id), Vector2(where.get(id, FAR[id]), Stage.FLOOR), arena)
		series._replace(i, body)
	game.get(&"_sound").call(&"_forget")


func _body(id: int) -> Fighter:
	return game.series.fighters[game.series.players.find(id)]


# These power-ups, with a + between them.
func _give(id: int, kit: String) -> void:
	for perk: String in kit.split("+"):
		if perk in Perks.NAMES:
			game.series.perks.kits[id].append(Perks.NAMES.find(perk))
	game.series.perks.outfit(_body(id))


# Their sword is a long way off already.
func _lose(id: int) -> void:
	_body(id).sword.drop(Vector2(FAR[id], Stage.FLOOR - 24))


func _press(id: int, bit: int, at := -1) -> void:
	var seat: Controls.Seat = game.series.controls.seats[id]
	var body := _body(id)
	seat.aim = game.series.arena.delta(body.center(), _body(at).center()).normalized() if at >= 0 else Vector2.RIGHT
	body.aim = seat.aim # Only whoever has the mouse is aimed for.
	seat.button(bit, true)
	seat.button(bit, false)