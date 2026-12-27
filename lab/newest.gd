extends "res://lab/film.gd"
# film.gd's match, with a caption for every new sound, the way films do it for people who can't hear them.

const Powers = preload("res://game/powers.gd")
const SUITS := ["", "SPIN DOC: A HUBCAP SPINS DOWN", "HYPE MAN: AN AIR HORN", "TAX COMET: A FIREWORK", "SKIP AD: A JINGLE GETS STUCK",
	"BUZZ CEO: A BEE GOES PAST", "CASHBACK: A TILL AND A FROG", "ORB BOSS: A SAUCER WOBBLES DOWN", "LATE FEE: A CUCKOO CLOCK"]
const WORLDS := ["", "LOW GRAVITY: A HARP", "HIGH GRAVITY: AN IRON WEIGHT", "FLIP WORLD: A TOY COW", "TAILWIND: RUNNING FEET", "HEAT HAZE: A RATTLESNAKE",
	"SWING WORLD: A BARN DOOR", "ROLL WORLD: A MILLSTONE"]
const STONE := Color("ffb35c")
const GHOUL := Color("9ff0b8")
const BANG := Color("ff8a6a")
const GOLD := Color("ffd36a")
const STAKE := Color("d9b3ff")
const CLOCK := Color("7ee8ff")


class Subtitles extends Node2D:
	const STAY := 2.4
	const MOST := 4
	# Nobody needs telling twice, so the same words don't come back for this long.
	const AGAIN := 9.0
	# Smaller pieces of rock than this go without saying.
	const BIG := 60
	var film: SceneTree
	var lines: Array[Array] = []
	var said: Dictionary[String, float] = {}
	# What gets said in a moment: words, color and seconds.
	var soon: Array[Array] = []
	var won: Dictionary[int, bool] = {}
	var level := false
	var clock := 0.0
	var _series: Object
	var _open: Object

	func _process(dt: float) -> void:
		clock += dt
		var game: Variant = film.get(&"game")
		if is_instance_valid(game) and game.get(&"series") != _series:
			_series = game.get(&"series")
			if _series:
				_series.connect(&"event", _heard)
		var prize: Object = _series.get(&"pinata") if _series else null
		if prize and prize != _open and prize.call(&"catchable"):
			_open = prize
			_say("A PARTY HORN: IT'S ANYONE'S NOW", Color("b8f26a"))
		for line: Array in soon.duplicate():
			line[2] -= dt
			if line[2] <= 0:
				soon.erase(line)
				_say(line[0], line[1])
		for line: Array in lines:
			line[2] += dt
		lines = lines.filter(func(line: Array) -> bool: return line[2] < STAY)
		queue_redraw()

	func _heard(kind: StringName, actor: int, target: int, _at: Vector2, value: int) -> void:
		var how: StringName = _series.get(&"how")
		var stone: Object = _series.get(&"roller")
		match kind:
			&"rev" when stone.get(&"age") > 0: _say("BONK! “HEY!”", STONE)
			&"rev": _say("BONK! TWO BONGOS: ITS FEET START FIRST", STONE)
			&"roll" when stone.get(&"away"):
				_say("“WAAAAAH!”  AND IT'S OFF", STONE)
				_say_soon("IT SCREAMS WHENEVER ITS FACE COMES ROUND", STONE, 1.1)
			&"roll": _say("BONK! “HEY!”", STONE)
			&"plough": _say("A MOUTH FULL OF ROCK: IT GARGLES", STONE)
			&"slam": _say("ON ITS FACE: “OOF!”", STONE)
			&"boing": _say("LAND ON TOP, AND IT SQUEAKS", STONE)
			&"smash": _say("IT BURSTS. ITS SUNGLASSES LAND LAST", STONE)
			&"ko" when how == &"roll":
				_say("RUN OVER: BUBBLE WRAP POPS", Color("ff6f91"))
				_say_soon("“SORRY!”", STONE, 0.6)
			&"burrow": _say("SOMEBODY SCRABBLES ALONG UNDER THE SAND", GHOUL)
			&"hand": _say("A HAND COMES UP AND DRUMS ITS FINGERS", GHOUL)
			&"rise": _say(["“BROO-HOO-HOOOO!”  A COYOTE WITH A COLD", "A ROOSTER WHO'S LOST HIS VOICE"][_side(actor)], GHOUL)
			&"rear": _say(["“BRRRR-OOOH!”", "“BUK-BUK-BUK... B'GAWWWK!”"][_side(actor)], GHOUL)
			&"bite": _say("CHOMP, SLUUURP. “URP!”", GHOUL)
			&"ko" when how == &"undead": _say("A HEAP OF BONES, THE SKULL LAST", Color("ff6f91"))
			&"fuse": _say("THE ROCK HAS TO SNEEZE: AH... AH... AH...", BANG)
			&"blast": _say("“TCH-CHOO!”", BANG)
			&"fling": _say("WHOEVER GETS THROWN YODELS", BANG)
			&"ko" when how == &"blast": _say("BLACK FROM HEAD TO FOOT: A COUGH", Color("ff6f91"))
			&"carry": _say(["“HUP!”  THE GOLD'S ON A SHOULDER", "CAUGHT: A WOLF WHISTLE", "“YOINK!”"][value], GOLD)
			&"heave": _say("STEAM FROM BOTH EARS: A KETTLE BOILS", GOLD)
			&"hurl": _say("“HNNN-GUH!”  FOUR FAT WHUPS", GOLD)
			&"ko" when how == &"gold": _say("“DOIOIOIOING.”  A HOLLOW HEAD", Color("ff6f91"))
			&"remote": _say("“OOOO-WEEEE!”  THE SWITCH GETS A HOLDER", STAKE)
			&"pick": _say(["LEFT GUN: A RASPBERRY", "RIGHT GUN: “NEE!” ON A KAZOO"][value], STAKE)
			&"bet": _say("%s, AND A %s CALLS" % [["ONE CHIP GOES DOWN", "TWO CHIPS GO DOWN", "THREE CHIPS GO DOWN"][value + 1], ["COYOTE", "ROOSTER", "DONKEY", "GOAT"][_series.call(&"side_of", target)]], STAKE)
			&"paid":
				_say("THE BET PAID: STACKS OF CHIPS, RIFFLED", STAKE)
				won[actor] = true
			&"map" when won:
				won.clear()
				_say_soon("THE SHOT THEY WON CLICKS INTO THE GUN", STAKE, 1.76)
			&"double": _say("LAST FIVE SECONDS, DOUBLE POINTS: 1, 2, 4, 8, 16 DRUMBEATS", CLOCK)
			&"overtime":
				level = true
				_say("STILL LEVEL: SOMEBODY BLOWS UP A BALLOON", CLOCK)
			&"result" when level:
				level = false
				_say("BANG!" if actor >= 0 else "IT RUNS OUT OF AIR", CLOCK)
			&"offer": _say(["A COYOTE CALLS: BRO-FU?", "A ROOSTER CALLS: BRO-FU?"][actor % 2], Color("ffd36a"))
			&"answer": _say("“BRO-F...” AND A HUM THAT CLIMBS", Color("ffd36a"))
			&"beam":
				_say("“...FU!”", Color("ffffff"))
				_say_soon("SMACK! THE FISTS MEET, AND KNUCKLES POP", Color("ffffff"), 0.2)
			&"waver": _say("THE HUM BREAKS OFF", Color("ffd36a"))
			&"snub": _say("LEFT HANGING: A SAD LITTLE NOTE", Color("ffd36a"))
			&"whack": _say(["THE PIÑATA BURSTS: SWEETS EVERYWHERE", "AND AGAIN, A NOTE HIGHER", "A STICK ON PAPER, AND SWEETS RATTLE"][value], Color("b8f26a"))
			&"rally" when value == 1: _say("CAUGHT ON A RACKET, AND SENT BACK", Color("c9a2ff"))
			&"rally" when value == 2: _say("BACK AGAIN, WITH A GRUNT", Color("c9a2ff"))
			&"rally" when value == 3: _say("AND AGAIN: THE CROWD GASPS", Color("c9a2ff"))
			&"rally": _say("%d TIMES NOW, HIGHER EVERY TIME" % value, Color("c9a2ff"))
			&"swat": _say("SWATTED LIKE A FLY", Color("c9a2ff"))
			&"split" when value >= BIG: _say("THE ROOF CRACKS, DROPS AN INCH AND HOLDS", Color("ff9a5c"))
			&"loose" when value >= BIG: _say("LOOSE ROCK RATTLES, THEN LANDS", Color("ff9a5c"))
			&"thud": _say("A DIVE THAT MISSES BREAKS THE FLOOR", Color("ff9a5c"))
			&"pickup": _say(SUITS[Powers.family(value)] if value else "BLOCK SHIELD: A VISOR SNAPS DOWN", Color("7ee8ff"))
			&"omen" when value > 0: _say(WORLDS[value], Color("7ee8ff"))
			&"ko" when how == &"beam": _say("TOAST POPS UP", Color("ff6f91"))
			&"ko" when how == &"rock": _say("A SQUASHED ACCORDION", Color("ff6f91"))
			&"ko" when how == &"rally": _say("THE CROWD IS ON ITS FEET" if _series.cause.get(&"count") > 3 else "THE CROWD GOES “OHHH!”", Color("ff6f91"))

	func _side(id: int) -> int:
		return _series.call(&"side_of", id) % 2

	func _say_soon(words: String, tint: Color, wait: float) -> void:
		soon.append([words, tint, wait])

	func _say(words: String, tint: Color) -> void:
		if clock - said.get(words, -AGAIN) < AGAIN:
			return
		said[words] = clock
		lines.append([words, tint, 0.0])
		if lines.size() > MOST:
			lines.pop_front()

	func _draw() -> void:
		for i: int in lines.size():
			var line: Array = lines[i]
			var seen := clampf(line[2] / 0.08, 0, 1) * clampf((STAY - line[2]) / 0.4, 0, 1)
			var y := 640.0 - (lines.size() - 1 - i) * 27
			var wide: float = Type.draw(self, line[0], Vector2(34, y), 17, Color(line[1], seen), HORIZONTAL_ALIGNMENT_LEFT, 5.0, Color("241433", seen))
			draw_rect(Rect2(26, y - 3, 3, 21), Color(line[1], seen * clampf(wide, 0, 1)))


func _initialize() -> void:
	super()
	var words := Subtitles.new()
	words.film = self
	var layer := CanvasLayer.new()
	layer.layer = 61
	layer.add_child(words)
	root.add_child.call_deferred(layer)
