extends "res://tests/record.gd"
# Every sword power-up in turn: somebody runs to it, takes it and uses it, with its name on the screen. Then a quiz for the
# ears: which one was that? It takes record.gd's flags and wants a deathmatch for two without a moving camera:
#   --mode=slayer --seats=2 --seconds=80 --rules=swords:true,restless:false,tilt:0,dynamic_camera:false,respawn:1,warm_up:false,music_volume:6,light:1
# Without a window it only says what happens when.

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Stage = preload("res://tests/stage.gd")
const Sword = preload("res://game/sword.gd")
const Type = preload("res://game/ui/type.gd")
const DIRT := Stage.Ground.DIRT
const BEDROCK := Stage.Ground.BEDROCK

const ZOOM := 2.2
const FLOOR := 584.0
const ROOF := 384.0
const LEFT := 376.0
const RIGHT := 904.0
const LOOK := Vector2(640, FLOOR - 64)
# Ticks until the rock has been built and the dust has settled.
const SETTLE := 100
const RUN_AT := 0.25
const BLINK := 0.13
const LEVEL := Vector2(1, 0)

# Which one, where they start and how far they have to go for it, how long it takes, and what they do when.
const TOUR := [
	[Perks.Perk.DOUBLE, 470.0, 84.0, 4.3, [[2.0, "slash", LEVEL], [2.6, "slash", LEVEL], [3.2, "throw", LEVEL]]],
	[Perks.Perk.TWIN, 470.0, 84.0, 4.3, [[2.0, "slash", LEVEL], [2.35, "slash", LEVEL], [2.95, "throw", LEVEL], [3.5, "slash", LEVEL]]],
	[Perks.Perk.GIANT, 470.0, 84.0, 4.6, [[2.0, "slash", LEVEL], [2.8, "slash", LEVEL], [3.55, "throw", LEVEL]]],
	[Perks.Perk.SPLIT, 400.0, 84.0, 4.5, [[1.8, "jump", LEVEL], [2.0, "throw", LEVEL], [2.95, "home", LEVEL], [3.05, "jump", LEVEL], [3.25, "throw", LEVEL]]],
	[Perks.Perk.RETURN, 362.0, 44.0, 5.0, [[2.0, "throw", LEVEL], [3.45, "throw", LEVEL]]],
	[Perks.Perk.BOUNCE, 500.0, 84.0, 4.3, [[2.0, "throw", Vector2(0.82, -0.57)]]],
	[Perks.Perk.PIERCE, 400.0, 84.0, 4.3, [[2.0, "throw", LEVEL]]],
	[Perks.Perk.BLAST, 480.0, 84.0, 5.2, [[2.0, "throw", LEVEL]]],
]
# The one that comes back needs a little more room, and the rival jumps over the one that blows up.
const WIDER := 352.0
const HOP := 0.35
const DODGE := 2.04
const PILLARS := [560.0, 720.0]
const QUIZ := [Perks.Perk.BOUNCE, Perks.Perk.TWIN, Perks.Perk.RETURN, Perks.Perk.GIANT]
const OPENING := 1.5
const QUESTION := 3.7
const ANSWER := 2.4

var board := Board.new()
var turn := -1
var step := 0
var clock := 0.0
var settled := 0
var taken := false
var jumped := -INF
var asked := -1
var quizzing := false


class Board extends Node2D:
	const DARK := Color("241433")
	const PAPER := Color("fff6df")
	const GOLD := Color("ffd36a")
	var title := ""
	var words := ""
	var age := 0.0
	var shade := 1.0
	## The quiz: what's asked, all the answers, and which one is right once it's told.
	var heading := ""
	var names: PackedStringArray = []
	var right := -1

	func say(a: String, b := "") -> void:
		title = a
		words = b
		age = 0.0

	func _process(dt: float) -> void:
		age += dt
		queue_redraw()

	func _draw() -> void:
		if heading:
			draw_rect(Rect2(0, 0, 1280, 720), DARK)
			Type.draw(self, heading, Vector2(640, 150), 40, PAPER, Type.MID)
			for i: int in names.size():
				var at := Vector2(400 + 480 * (i % 2), 290 + 84 * (i / 2))
				var told := right >= 0
				var tint := GOLD if i == right else Color(PAPER, 0.22 if told else 0.8)
				if i == right:
					draw_rect(Rect2(at.x - 170, at.y - 14, 340, 62), Color(GOLD, 0.16))
				Type.draw(self, names[i], at, 34, tint, Type.MID)
			return
		if title:
			var seen := clampf(age / 0.1, 0, 1)
			var rise := (1.0 - seen) * 14.0
			Type.draw(self, title, Vector2(640, 590 + rise), 48, Color(PAPER, seen), Type.MID, 7.0, Color(DARK, seen))
			Type.draw(self, words, Vector2(640, 655 + rise), 20, Color(GOLD, seen), Type.MID, 5.0, Color(DARK, seen))
		if shade > 0:
			draw_rect(Rect2(0, 0, 1280, 720), Color(DARK, shade))


func _initialize() -> void:
	super()
	var layer := CanvasLayer.new()
	layer.layer = 61
	layer.add_child(board)
	root.add_child.call_deferred(layer)
	physics_frame.connect(_before_tick)
	# The film keeps every other picture, so only those get drawn.
	process_frame.connect(func() -> void: RenderingServer.render_loop_enabled = Engine.get_process_frames() % 2 == 0)


# Just before the game's own tick.
func _before_tick() -> void:
	if not is_instance_valid(game) or not game.series:
		return
	if quizzing:
		_quiz(1.0 / 60)
		return
	var series := game.series
	if turn < 0 and series.phase != Series.Phase.PLAY:
		return
	if not settled:
		_build()
	settled += 1
	series.arena.view = Transform2D(0, Vector2.ONE * ZOOM, 0, Vector2(640, 400) - LOOK * ZOOM)
	series.elapsed = minf(series.elapsed, 5.0)
	var rival := series.fighters[1]
	if turn < 0 or TOUR[turn][0] != Perks.Perk.BLAST or not rival.hp:
		rival.hp = 0
		rival.return_in = 9.0
	if settled < SETTLE:
		return
	clock += 1.0 / 60
	if turn < 0 or clock >= float(TOUR[turn][3]):
		if turn == TOUR.size() - 1:
			_begin_quiz()
			return
		turn += 1
		_deal()
	_play()


func _build() -> void:
	var series := game.series
	var arena := series.arena
	Stage.clear(arena)
	_fill(arena, LEFT)
	arena.spawns = [Vector2(640, FLOOR), Vector2(80, 280), Vector2(120, 280), Vector2(160, 280)]
	arena.reserve_spawns = [Vector2(200, 280), Vector2(1240, 320)]
	arena.heart = Vector2(640, FLOOR)
	for i: int in 2:
		game.controls.seats[i].release()
		game.controls.seats[i].source = 90 + i
	series.perks.prize = null
	series.perks.set(&"_to_come", 0)
	_put(series.fighters[0], Vector2(480, FLOOR))
	_put(series.fighters[1], Vector2(80, 280))
	if game.hud:
		game.hud.visible = false
	series.event.connect(_told)


# The room: rock all round with an arch over it. A blast or a slash has made holes in it since the last time.
func _fill(arena: Arena, left: float) -> void:
	arena.ground.fill(Rect2i(0, 0, Stage.COLUMNS, Stage.ROWS), Stage.Ground.AIR)
	arena.ground.scars.fill(0)
	for box: Array in [
		[Vector2(0, FLOOR), Vector2(1280, 696), DIRT], [Vector2(0, FLOOR + 56), Vector2(1280, 696), BEDROCK],
		[Vector2(0, 280), Vector2(left, FLOOR), DIRT], [Vector2(0, 280), Vector2(left - 72, FLOOR), BEDROCK],
		[Vector2(RIGHT, 320), Vector2(1280, FLOOR), DIRT], [Vector2(RIGHT + 88, 320), Vector2(1280, FLOOR), BEDROCK],
		[Vector2(left, ROOF - 32), Vector2(RIGHT, ROOF), DIRT],
	]:
		Stage.rock(arena, box[0], box[1], box[2])


func _put(body: Fighter, at: Vector2) -> void:
	body.pos = at - Vector2(0, 2)
	body.velocity = Vector2.ZERO


# The next one comes up, and everything is as it was.
func _deal() -> void:
	var series := game.series
	var arena := series.arena
	var perk: Perks.Perk = TOUR[turn][0]
	var start: float = TOUR[turn][1]
	_fill(arena, WIDER if perk == Perks.Perk.RETURN else LEFT)
	if perk == Perks.Perk.PIERCE:
		for x: float in PILLARS:
			Stage.rock(arena, Vector2(x, FLOOR - 120), Vector2(x + 72, FLOOR), DIRT)
	var star := series.fighters[0]
	series.perks.kits[0].clear()
	series.perks.fuses.clear()
	for sword: Object in series.swords.duplicate():
		if sword.get(&"spare"):
			series.swords.erase(sword)
		else:
			sword.call(&"home")
	series.perks.outfit(star)
	_put(star, Vector2(start, FLOOR))
	star.facing = 1.0
	if perk == Perks.Perk.BLAST:
		var rival := series.fighters[1]
		rival.hp = Fighter.FULL_HP
		rival.return_in = 0.0
		rival.protection = 0.0
		rival.entry = 0.0
		_put(rival, Vector2(RIGHT - 28, FLOOR))
		rival.facing = -1.0
		rival.sword.pos = Vector2(80, 276) # Already lost, so this one goes all the way.
		rival.sword.go(Sword.State.STUCK)
	var prize := Perks.Prize.new(Vector2(start + float(TOUR[turn][2]), FLOOR), perk)
	series.perks.prize = prize
	series.event.emit(&"prize", -1, -1, prize.center(arena.down), perk)
	board.say("")
	clock = 0.0
	step = 0
	taken = false
	jumped = -INF
	print(JSON.stringify({"kind":"turn", "frame":Engine.get_process_frames(), "name":Perks.NAMES[perk]}))


func _play() -> void:
	var long: float = TOUR[turn][3]
	var seat := game.controls.seats[0]
	board.shade = maxf(1.0 - clock / BLINK, (clock - long + BLINK) / BLINK)
	if turn == TOUR.size() - 1 and clock > long - 0.6:
		game.rules.music_volume = 0
		game.series.rules.music_volume = 0
	seat.button(Controls.ATTACK | Controls.THROW, false)
	seat.button(Controls.RIGHT, clock >= RUN_AT and not taken)
	seat.button(Controls.JUMP, clock - jumped < HOP)
	game.controls.seats[1].button(Controls.JUMP, turn == TOUR.size() - 1 and clock >= DODGE and clock < DODGE + HOP)
	var steps: Array = TOUR[turn][4]
	if step >= steps.size() or clock < float(steps[step][0]):
		return
	# A right stick aims without walking.
	(game.controls.get(&"_right_sticks") as Dictionary)[seat.source] = (steps[step][2] as Vector2).normalized()
	match steps[step][1]:
		"slash": seat.button(Controls.ATTACK, true)
		"throw": seat.button(Controls.THROW, true)
		"jump":
			seat.button(Controls.JUMP, true)
			jumped = clock
		"home": game.series.fighters[0].sword.home()
	step += 1


func _told(kind: StringName, actor: int, _target: int, at: Vector2, value: int) -> void:
	if kind == &"perk" and actor == 0:
		taken = true
		board.say(Perks.NAMES[value], Perks.HINTS[value])
	if turn >= 0:
		print("%6.2f %-8s %d %s %s" % [clock, kind, actor, at.round(), value], " ", game.series.how if kind == &"ko" else &"")


# --- The quiz ------------------------------------------------------------------------------------


func _begin_quiz() -> void:
	quizzing = true
	clock = 0.0
	game.set_physics_process(false)
	board.shade = 1.0
	board.heading = "NOW ONLY YOUR EARS"
	for perk: int in Perks.NAMES.size():
		board.names.append(Perks.NAMES[perk])
	print(JSON.stringify({"kind":"quiz", "frame":Engine.get_process_frames()}))


func _quiz(dt: float) -> void:
	clock += dt
	var sound: Node = game.get(&"_sound")
	var now := int(floorf((clock - OPENING) / QUESTION))
	if now >= QUIZ.size():
		print(JSON.stringify({"kind":"end", "frame":Engine.get_process_frames()}))
		quit()
		return
	if now > asked:
		asked = now
		board.heading = "%d OF %d: WHICH ONE IS THIS?" % [asked + 1, QUIZ.size()]
		board.right = -1
		var clip := StringName("perk_" + str(Perks.NAMES[QUIZ[asked]]).to_lower())
		if sound:
			sound.call(&"_soon", clip, game.series.arena.view.affine_inverse() * Vector2(640, 360))
		print(JSON.stringify({"kind":"ask", "frame":Engine.get_process_frames(), "name":clip}))
	elif asked >= 0 and clock - OPENING - asked * QUESTION >= ANSWER:
		board.right = QUIZ[asked]
	if sound:
		sound.call(&"tick", dt, game.series)
