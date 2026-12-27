extends SceneTree

const Main = preload("res://game/main.gd")
const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Cast = preload("res://game/cast.gd")
const Cpu = preload("res://game/cpu.gd")
const Series = preload("res://game/series.gd")
const Slopes = preload("res://game/slopes.gd")
const Powers = preload("res://game/powers.gd")
const Lineup = preload("res://game/ui/lineup.gd")
const Perks = preload("res://game/perks.gd")
const STEP := 1.0 / 60.0
const SCHEMES := ["cpu", "late", "person", "guest", "pilot", "rush", "guard", "kite", "wall", "sample", "idle", "surge", "tape"]
const ROBOTS := ["cpu", "late", "person"]
const MODES := ["last", "slayer", "desk", "run", "pay"]
const BUTTONS := [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_B, JOY_BUTTON_DPAD_DOWN,
	JOY_BUTTON_LEFT_SHOULDER]
## The same with swords: F is Slash and B is Throw.
const SWORD_BUTTONS := [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X,
	JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_Y]
const KEYS := [KEY_A, KEY_D, KEY_W, KEY_F, KEY_SPACE, KEY_S, KEY_E]
const CODES := "LRJFDSB"

var game: Main
var styles := PackedStringArray()
var rules := "last"
var options := Main.Rules.new()
var key := 108
var duration := 300
var detail := false
var mixed := false
var capture := ""
var capture_frame := 0
var frame := 0
var map_start := 0
var peak := 0
var totals := {}
var held := [0, 0, 0, 0]
var tape := {}
var headings: Dictionary[Vector2i, Vector2] = {}
# What everyone pressed on each tick, for --record and --replay.
var record := ""
var replay := {}
var _pressed := {}
var cursor := Vector2(640, 404)
var wall_dash := [-1, -1, -1, -1]
# How long each guest who's out has been watching their partner without a sword.
var _watched := {}
var captured := false
var presets := {}
# The power-ups each seat starts a sword fight with, as in --kits=HOOK+BLAST,,GIANT.
var kits: Array[Array] = []
var film: Film
var ledger: Ledger
var where := {}
var crowd := 0
var busy := {}


# The pictures a --plan file asks for. tools\capture.py writes the plan; ticks are absolute frames.
class Film:
	const MARKS := "0123456789+-"
	const ROWS := ["0e11131519110e", "040c040404040e", "1e01010e10101f", "1e01010601011e",
		"021212121f0202", "1f10101e01011e", "0e10101e11110e", "1f010204040404",
		"0e11110e11110e", "0e11110f01010e", "0004041f040400", "0000001f000000"]
	const GUTTER := 4

	var stills := {}
	var sheets: Array[Dictionary] = []
	var clip := {}
	var last := 0
	var _wanted := {}
	var _drawn := {}

	static func read(path: String) -> Film:
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is not Dictionary:
			return null
		var film := Film.new()
		for tick: String in data.stills:
			film.stills[tick.to_int()] = data.stills[tick]
			film._wanted[tick.to_int()] = true
		for sheet: Dictionary in data.sheets:
			sheet.ticks = sheet.ticks.map(func(tick: float) -> int: return int(tick))
			var cell := Vector2i(sheet.cell[0], sheet.cell[1])
			var rows := ceili(sheet.ticks.size() / float(sheet.columns))
			var size := Vector2i(int(sheet.columns), rows) * (cell + Vector2i.ONE * GUTTER) + Vector2i.ONE * GUTTER
			sheet.page = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
			sheet.page.fill(Color("20242c"))
			film.sheets.append(sheet)
			for tick: int in sheet.ticks:
				film._wanted[tick] = true
		if data.clip:
			film.clip = data.clip
			for tick: int in range(int(data.clip.first), int(data.clip.last) + 1):
				film._wanted[tick] = true
		# Draw a little before each picture too, so labels, trails and shaders have settled.
		for tick: int in film._wanted:
			film.last = maxi(film.last, tick)
			for before: int in range(maxi(1, tick - int(data.warm)), tick + 1):
				film._drawn[before] = true
		return film

	# The first versions in 3D had only the shared transform.
	static func on_screen(bout: Series, point: Vector2) -> Vector2:
		var arena: Variant = bout.arena
		return arena.on_screen(point) if arena.has_method(&"on_screen") else arena.view * point

	func draws(tick: int) -> bool:
		return _drawn.has(tick)

	func wants(tick: int) -> bool:
		return _wanted.has(tick)

	func take(tick: int, shot: Image, bout: Series) -> Error:
		if stills.has(tick):
			var error := shot.save_png(stills[tick])
			if error != OK:
				return error
		if clip and tick >= clip.first and tick <= clip.last:
			var error := shot.save_jpg("%s/%d.jpg" % [clip.folder, tick - int(clip.first)], 0.95)
			if error != OK:
				return error
		for sheet: Dictionary in sheets:
			var place: int = sheet.ticks.find(tick)
			if place < 0:
				continue
			var crop := Vector2i(sheet.crop[0], sheet.crop[1])
			var middle := Vector2(sheet.at[0], sheet.at[1])
			for body: Fighter in bout.fighters:
				if body.id == int(sheet.follow) - 1:
					# Knocked out, there may be a loose head or a grave to follow. Older versions have neither.
					var head: Object = body.get("head")
					var grave: Object = body.get("grave")
					middle = on_screen(bout, head.center() if head else grave.pos if grave else body.center())
			var corner := (Vector2i(middle) - crop / 2).clamp(Vector2i.ZERO, shot.get_size() - crop)
			var cell := shot.get_region(Rect2i(corner, crop))
			var size := Vector2i(sheet.cell[0], sheet.cell[1])
			if size != crop:
				cell.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS if size < crop else Image.INTERPOLATE_NEAREST)
			_label(cell, "%+d" % (tick - int(sheet.zero)) if tick != int(sheet.zero) else "0")
			var columns := int(sheet.columns)
			@warning_ignore("integer_division")
			var spot := Vector2i(place % columns, place / columns) * (size + Vector2i.ONE * GUTTER)
			sheet.page.blit_rect(cell, Rect2i(Vector2i.ZERO, size), spot + Vector2i.ONE * GUTTER)
		return OK

	func finish() -> Error:
		for sheet: Dictionary in sheets:
			var error: Error = sheet.page.save_png(sheet.file)
			if error != OK:
				return error
		return OK

	func _label(cell: Image, line: String) -> void:
		var top := cell.get_height() - 20
		cell.fill_rect(Rect2i(0, top, line.length() * 12 + 6, 20), Color("20242c"))
		for i: int in line.length():
			var rows: String = ROWS[MARKS.find(line[i])]
			for y: int in 7:
				var mask := rows.substr(y * 2, 2).hex_to_int()
				for x: int in 5:
					if mask & (16 >> x):
						cell.fill_rect(Rect2i(4 + i * 12 + x * 2, top + 3 + y * 2, 2, 2), Color.WHITE)


# What --stats adds up over a match. tools\measure.py turns it into answers.
class Ledger:
	# Few people react within a quarter of a second. A plain shot flies about REACH pixels in that time.
	const REACH := 210.0
	const LULL := 120
	const ACTIONS := [&"go", &"cast", &"hit", &"absorb", &"ko", &"throw", &"clonk", &"punch", &"clash", &"dive", &"stomp",
		&"punt", &"butt", &"rescue", &"whack", &"answer", &"beam", &"rally", &"fuse", &"blast", &"rise", &"pounce", &"bite",
		&"hurl", &"rev", &"roll", &"slash", &"draw", &"parry", &"knock", &"boop", &"fetch", &"disarm"]

	var kos: Array[Dictionary] = []
	var rounds: Array[Dictionary] = []
	var casts := {}
	var prizes := {}
	# How long each prize took to win, and who ended up with the ones that burst out of a piñata.
	var fetches: Array[float] = []
	var spills := {"burst":0, "kept":0, "stolen":0}
	# How long each one that burst was in the air before someone had it.
	var scrambles: Array[float] = []
	var waits: Array[Dictionary] = []
	# Every arm that went up or down for The Bro-Fu, and every beam that came of it.
	var arms: Array[Dictionary] = []
	# Which way every dash went, and what was taken: how often, how often in a dash, and in one that wasn't level.
	var dashes := {"level":0, "up":0, "down":0, "rising":0, "falling":0}
	var takes := {"ammo":[0, 0, 0], "prize":[0, 0, 0], "head":[0, 0, 0], "gold":[0, 0, 0], "shot":[0, 0, 0]}
	var _rush := {}
	# What became of the gold: how often it was thrown, picked up, caught from a teammate or snatched from a rival, and how
	# often whoever got it wasn't the last one to have it.
	var gold := {"hurl":0, "found":0, "caught":0, "snatched":0, "swaps":0}
	var _bearer := -1
	# Every time somebody had it, and for how many ticks.
	var reigns: Array[Dictionary] = []
	var _reign := {}
	# Where everyone was when it was last thrown.
	var _lob := {}
	# Every shot that was sent back, and how many times that made.
	var rallies: Array[Dictionary] = []
	# Every hand that came out of the ground, what the zombie it belonged to got up to, and whoever was left with a lost
	# head after that ("pop") and bowled someone over with it ("butt").
	var zombies: Array[Dictionary] = []
	# Who came home, and whom a leaping head bowled over.
	var rescues: Array[Dictionary] = []
	var butts: Array[Dictionary] = []
	# Who had the choice of the next map's gun when a round was over, for how long, and whether they made one.
	var picks: Array[Dictionary] = []
	var bets: Array[Dictionary] = []
	var _remote: Object
	var time := {"play":0, "alive":0, "out":0, "head":0, "dry":0, "lull":0, "high":0, "undead":0, "picking":0, "unarmed":0,
		"still":0, "stuck":0}
	# Where everyone was when they last got anywhere and when that was, then where they were a tick ago and since when they've
	# been running against something.
	var _posts := {}
	# How often each of these happened in a sword fight.
	var blades := {"slash":0, "draw":0, "throw":0, "stick":0, "fetch":0, "clash":0, "parry":0, "knock":0, "boop":0,
		"disarm":0, "whistle":0, "ping":0, "perk":0, "unperk":0, "prize":0, "recall":0, "hook":0, "unhook":0, "ricochet":0, "hum":0,
		"boom":0, "pit":0, "tumble":0, "kip":0}
	# Every time someone was without their sword: for how long, and whether they fetched it, went down or the round was over.
	var strays: Array[Dictionary] = []
	var _bare := {}
	# What everyone's sword was doing a tick ago, and where everyone was when each one was last thrown or sent back.
	var _stance := {}
	var _flung := {}
	var space := {"faced":0, "gap":0.0, "near":0, "ganged":0, "shots":0, "swarmed":0,
		"moving":0, "most":0, "size":0.0, "smallest":999.0}
	var _shots := {}
	# When each fighter last drew a fist back or tipped into a dive.
	var _tells := {}
	var _reared := {}
	# How far each punch turned in its last 0.2 seconds, and which way every raised fist has pointed so far.
	var turns: Array[int] = []
	var _ways := {}
	# When each piece of falling rock came loose, and when a round stone was last sent on its way.
	var _loose := {}
	var _sent := 0
	# The world change everyone was last warned about.
	var _warned := 0
	var _dash := {}
	var _entered := {}
	# For everyone who's out: how long they've been away, for how long they've had nothing to do by now, and the longest
	# they've been kept waiting like that.
	var _away := {}
	var _idle := {}
	var _longest := {}
	var _go := 0
	var _action := 0
	var _rang := -1
	var _burster := -1
	var _burst := 0

	static func form(power: int) -> String:
		if power == 0:
			return Powers.HEROES[0]
		return "/".join([Powers.HEROES[Powers.family(power)], Powers.PATTERNS[Powers.pattern(power)],
			Powers.EFFECTS[Powers.effect(power)]])

	func _gets_gold(bout: Series, actor: int, how: int) -> void:
		_take(bout, "gold", actor)
		gold[["found", "caught", "snatched"][how]] += 1
		gold.swaps += int(_bearer not in [-1, actor])
		_bearer = actor

	func tick(frame: int, bout: Series) -> void:
		if bout.phase != Series.Phase.PLAY:
			return
		time.play += 1
		time.lull += int(frame - _action > LULL)
		if bout.job:
			# Who was ahead halfway through a map, and with five seconds to go.
			var left := bout.rules.seconds - bout.elapsed - 0.00001
			if left <= bout.rules.seconds * 0.5 and not rounds.back().has("half"):
				rounds.back().half = bout.job.points.duplicate()
			if left <= 5.0 and not rounds.back().has("late"):
				rounds.back().late = bout.job.points.duplicate()
			if bout.job.sword:
				var has_it: int = bout.job.carrier.id if bout.job.carrier else -1
				if _reign.get("by") != has_it or _reign.map != bout.map:
					_reign = {"by":has_it, "map":bout.map, "ticks":0}
					if has_it >= 0:
						reigns.append(_reign)
				_reign.ticks += 1
		var size := Fighter.HALF_HEIGHT * 2 * bout.arena.view.get_scale().y
		space.size += size
		space.smallest = minf(space.smallest, size)
		var moving := bout.pulses.size()
		var scene: Dictionary = rounds.back().space
		for body: Fighter in bout.fighters:
			if body.hp <= 0:
				_end_stray(frame, body.id, "ko")
				_posts.erase(body.id)
				time.out += 1
				# A loose head is still playing whenever it isn't tumbling through the air, and so is whoever crawls along under the
				# ground or has a hand out of it. Older versions have none of these.
				var head: Object = body.get(&"head")
				var grave: Object = body.get(&"grave")
				var dug: Variant = grave.get(&"dug") if grave else null
				var acting: bool = (head != null and (head.grounded or not head.tumbling)) or (dug != null and dug > 0) \
						or (grave != null and grave.out > 0)
				time.head += int(acting)
				# And whoever is out first may have the next map's gun to choose.
				var remote: Object = bout.get(&"remote")
				var booth: Object = bout.get(&"bets")
				var picking: bool = not acting and ((remote != null and remote.holder == body.id) or (booth != null and booth.waiting(body.id)))
				time.picking += int(picking)
				_away[body.id] = _away.get(body.id, 0) + 1
				_idle[body.id] = 0 if acting or picking else _idle.get(body.id, 0) + 1
				_longest[body.id] = maxi(_longest.get(body.id, 0), _idle[body.id])
				continue
			if _away.has(body.id):
				_entered[body.id] = frame
				_end_wait(body.id)
			moving += 1
			time.alive += 1
			scene.alive += 1
			_watch_steps(frame, bout, body)
			var undead: bool = body.get(&"undead") == true
			time.undead += int(undead)
			if body.windup > 0 and not undead:
				var ways: Array = _ways.get_or_add(body.id, [])
				ways.append(body.punch_way())
			elif body.lunge <= 0:
				_ways.erase(body.id)
			var blade: Object = body.get(&"sword")
			if blade != null and not blade.in_hand():
				time.unarmed += 1
				_bare.get_or_add(body.id, frame)
			else:
				_end_stray(frame, body.id, "fetch")
			if blade != null:
				_stance[body.id] = "dazed" if body.daze > 0 else "unarmed" if not blade.in_hand() \
						else "slashing" if body.slashing() else "spent" if blade.rest > 0 else "ready"
			time.dry += int(blade == null and body.ammo == 0 and not undead)
			_dash[body.id] = body.recharge <= 0
			time.high += int((bout.arena.height * 0.5 - body.center().y) * body.down > bout.arena.height / 6.0)
			if body.dash > 0:
				_rush[body.id] = _way(body)
			elif _rush.has(body.id):
				dashes[_rush[body.id]] += 1
				_rush.erase(body.id)
			var gaps: Array[float] = []
			for rival: Fighter in bout.fighters:
				if rival.hp > 0 and rival.side != body.side:
					gaps.append(bout.arena.delta(body.center(), rival.center()).length())
			var near := gaps.filter(func(gap: float) -> bool: return gap < REACH).size()
			if gaps:
				space.faced += 1
				space.gap += gaps.min()
			space.near += int(near > 0)
			space.ganged += int(near > 1)
			var shots := 0
			for shot: Cast.Pulse in bout.pulses:
				if shot.caster.side != body.side and bout.arena.delta(body.center(), shot.pos).length() < REACH:
					shots += 1
			space.shots += shots
			space.swarmed += int(shots > 1)
			scene.swarmed += int(shots > 1)
		space.moving += moving
		space.most = maxi(space.most, moving)
		scene.play += 1
		scene.moving += moving
		scene.most = maxi(scene.most, moving)

	# Two seconds within a step of the same place is standing around, and half a second of running without getting anywhere is
	# being stuck.
	func _watch_steps(frame: int, bout: Series, body: Fighter) -> void:
		if bout.arena.get(&"turn"):
			_posts.erase(body.id)
			return
		var at := body.center()
		var post: Array = _posts.get_or_add(body.id, [at, frame, at, frame])
		if at.distance_to(post[0]) > 24:
			post[0] = at
			post[1] = frame
		var seat := bout.controls.seats[body.id]
		var lies: bool = bout.arena.get(&"lies") == true
		var runs: bool = seat.call(&"lean") != Vector2.ZERO if lies else body.ground and seat.move_axis()
		if not runs or body.daze > 0 or at.distance_to(post[2]) > 0.5:
			post[3] = frame
		post[2] = at
		time.still += int(frame - post[1] >= 120)
		time.stuck += int(frame - post[3] >= 30)

	func note(frame: int, bout: Series, kind: StringName, actor: int, target: int, at: Vector2, data: int) -> void:
		if kind in ACTIONS:
			_action = frame
		if blades.has(kind) and bout.rules.get(&"swords"):
			blades[kind] += 1
			if kind in [&"slash", &"draw", &"parry", &"hum"]:
				_tells[actor] = frame
			if kind in [&"throw", &"parry"]:
				_flung[actor] = _spots(bout)
			if rounds:
				rounds.back()[str(kind)] = rounds.back().get(str(kind), 0) + 1
		if kind in [&"burrow", &"hand", &"rise", &"pounce", &"bite"] or (kind in [&"pop", &"butt"] and _lost(bout, actor)):
			zombies.append({"kind":kind, "by":actor, "on":target, "map":bout.map, "t":(frame - _go) / 60.0})
		match kind:
			&"remote":
				_remote = bout.get(&"remote")
			&"map":
				if _remote and _remote.holder >= 0:
					var seat := bout.controls.seats[_remote.holder]
					picks.append({"by":_remote.holder, "map":bout.map - 1, "had":_remote.held, "chosen":_remote.chosen,
						"pick":_remote.pick, "cpu":seat.source == Controls.CPU})
				_remote = null
			&"go":
				_go = frame
				_rang = -1
				_burster = -1
				_shots.clear()
				_loose.clear()
				_tells.clear()
				_entered.clear()
				_posts.clear()
				_bearer = -1
				rounds.append({"map":bout.map, "night":bout.arena.get(&"night") == true, "winner":-1, "prize":-1, "gun":form(bout.fighters[0].power),
					"space":{"play":0, "alive":0, "swarmed":0, "moving":0, "most":0}})
			&"cast":
				casts[form(data)] = casts.get(form(data), 0) + 1
				var spots := _spots(bout)
				for shot: Cast.Pulse in bout.pulses:
					if not _shots.has(shot):
						_shots[shot] = {"frame":frame, "spots":spots}
			&"windup", &"dive", &"hand", &"heave":
				_tells[actor] = frame
			&"rear":
				_reared[actor] = frame
			&"pounce":
				# Until it pounces, a zombie bites by leaping or running into someone, and its hand came up long before.
				_tells[actor] = _reared[actor]
			&"punch":
				var ways: Array = _ways.get(actor, [])
				if ways.size() >= 12:
					var now: Vector2 = bout.fighters[bout.players.find(actor)].swing
					turns.append(roundi(rad_to_deg(absf(now.angle_to(ways[-12])))))
			&"ammo":
				_take(bout, "ammo", actor)
			&"rescue":
				_take(bout, "head", actor)
				rescues.append({"by":actor, "on":target, "map":bout.map, "t":(frame - _go) / 60.0})
			&"butt":
				butts.append({"by":actor, "on":target, "map":bout.map, "t":(frame - _go) / 60.0})
			&"hurl":
				_lob = _spots(bout)
				gold.hurl += 1
			&"carry":
				_gets_gold(bout, actor, data)
			&"throw", &"fetch":
				if bout.job and bout.job.sword and bout.fighters[bout.players.find(actor)].sword == bout.job.sword:
					if kind == &"throw":
						gold.hurl += 1
					elif data == 1:
						_gets_gold(bout, actor, bout.job.take)
			&"rally":
				_take(bout, "shot", actor)
				_shots[bout.cause] = {"frame":frame, "spots":_spots(bout)}
				rallies.append({"by":actor, "on":target, "map":bout.map, "t":(frame - _go) / 60.0, "count":data})
			&"fuse":
				_shots[bout.cause] = {"frame":frame}
			&"loose":
				_loose[bout.get(&"boulder")] = frame
			&"rev":
				_sent = frame
			&"roll":
				# They could see it coming since it began to spin.
				if not bout.roller.away:
					_sent = frame
			&"offer", &"answer", &"waver", &"snub", &"beam":
				if kind == &"answer":
					_tells[actor] = frame
					_tells[target] = frame
				arms.append({"kind":kind, "by":actor, "map":bout.map, "t":(frame - _go) / 60.0, "off":_off_line(bout, actor),
					"out":bout.fighters[bout.players.find(actor)].hp <= 0, "long":data})
			&"gong":
				_rang = frame
			&"whack":
				if data == 0:
					_burster = _side(bout, actor)
					_burst = frame
					spills.burst += 1
			&"pickup", &"world", &"omen":
				# With a warning first, the world changes a second after its prize was taken.
				if actor >= 0 and not (kind == &"world" and data == _warned):
					var prize: String = form(data) if kind == &"pickup" else Main.Rules.WORLD_NAMES[data]
					prizes[prize] = prizes.get(prize, 0) + 1
					_take(bout, "prize", actor)
					var side := _side(bout, actor)
					if rounds.back().prize < 0:
						rounds.back().prize = side
						rounds.back().lead = _lead(bout, side)
						rounds.back().first = "suit" if kind == &"pickup" else "world"
					if _rang >= 0:
						fetches.append((frame - _rang) / 60.0)
					if _burster >= 0:
						spills["kept" if side == _burster else "stolen"] += 1
						scrambles.append((frame - _burst) / 60.0)
					_rang = -1
					_burster = -1
				if kind == &"omen":
					_warned = data
			&"ko":
				var report := {"map":bout.map, "t":(frame - _go) / 60.0, "by":actor, "on":target,
					"life":(frame - _entered.get(target, _go)) / 60.0}
				var how: Variant = bout.get(&"how") # Older versions of the game don't say.
				if bout.fighters[bout.players.find(target)].get(&"undead") == true:
					report.undead = true
				if how in [&"slash", &"sword", &"punch", &"stomp", &"bite", &"beam", &"rock", &"roll", &"blast", &"gold"]:
					var told := int(_tells.get(actor, frame))
					if how == &"rock":
						told = _loosened(bout, target)
					elif how == &"roll":
						told = _sent
					elif how == &"blast":
						told = _shots[bout.cause].frame if bout.cause else told
					report.how = str(how)
					report.dash = _dash.get(target, false)
					report.warning = frame - told
					if how in [&"slash", &"sword"]:
						report.merge(_duel(bout, actor, target))
					if how == &"gold" and _lob.has_all([actor, target]):
						report.away = roundi(bout.arena.delta(_lob[actor], _lob[target]).length())
				elif actor < 0:
					report.how = "grid" if bout.edge > 0.0 else "spikes"
				else:
					report.how = "rally" if how == &"rally" else "shot"
					if report.how == "shot":
						report.form = form(data)
					report.dash = _dash.get(target, false)
					report.merge(_trace(frame, bout, actor, target, at))
				kos.append(report)
			&"result":
				for id: int in _away.keys():
					_end_wait(id)
				for id: int in _bare.keys():
					_end_stray(frame, id, "ko" if bout.fighters[bout.players.find(id)].hp <= 0 else "over")
				rounds.back().merge({"seconds":(frame - _go) / 60.0, "winner":actor, "scores":bout.scores.duplicate()}, true)
				if bout.job:
					rounds.back().points = bout.job.points.duplicate()
				var booth: Object = bout.get(&"bets")
				for id: int in booth.asked if booth else {}:
					bets.append({"map":bout.map, "by":id, "had":booth.asked[id], "on":booth.backed.get(id, -1), "won":actor})

	# How somebody was caught who has just been cut: what their own sword was doing, whether it came from behind, how many
	# rivals were around them, and for a thrown one how far off that was and how often it had been sent back.
	func _duel(bout: Series, actor: int, target: int) -> Dictionary:
		var body: Fighter = bout.fighters[bout.players.find(target)]
		var from: Fighter = bout.fighters[bout.players.find(actor)]
		var report := {"stance":_stance.get(target, "ready"), "near":0,
			"behind":body.facing * bout.arena.delta(body.center(), from.center()).x < 0}
		for rival: Fighter in bout.fighters:
			if rival.hp > 0 and rival.side != body.side and bout.arena.delta(body.center(), rival.center()).length() < 130:
				report.near += 1
		if bout.how == &"sword" and _flung.has(actor) and _flung[actor].has_all([actor, target]):
			report.range = roundi(bout.arena.delta(_flung[actor][actor], _flung[actor][target]).length())
			for sword: Object in bout.swords:
				if sword.by == actor and sword.has_cut(target):
					report.returns = sword.returns
		return report

	static func _lost(bout: Series, id: int) -> bool:
		var head: Object = bout.fighters[bout.players.find(id)].get(&"head")
		return head != null and head.get(&"lost") == true

	# Which way someone is dashing, with up as the way a jump goes.
	func _way(body: Fighter) -> String:
		# Up to 15 degrees off still looks level, or upright. Older versions only go sideways.
		var way: Variant = body.get(&"dash_way")
		if way == null or absf(way.y) < 0.26:
			return "level"
		if absf(way.x) < 0.26:
			return "down" if way.y * body.down > 0 else "up"
		return "falling" if way.y * body.down > 0 else "rising"

	func _take(bout: Series, what: String, id: int) -> void:
		var body := bout.fighters[bout.players.find(id)]
		var dashing := body.dash > 0 or what == "shot" # Only a dash sends a shot back, and the catch ends it.
		takes[what][0] += 1
		takes[what][1] += int(dashing)
		takes[what][2] += int(dashing and _way(body) != "level")

	func _end_wait(id: int) -> void:
		waits.append({"on":id, "seconds":_away[id] / 60.0, "idle":_longest[id] / 60.0})
		for counter: Dictionary in [_away, _idle, _longest]:
			counter.erase(id)

	func _end_stray(frame: int, id: int, how: String) -> void:
		if _bare.has(id):
			strays.append({"by":id, "seconds":(frame - _bare[id]) / 60.0, "end":how})
			_bare.erase(id)

	# Where everyone who's in is standing.
	func _spots(bout: Series) -> Dictionary:
		var spots := {}
		for body: Fighter in bout.fighters:
			if body.hp > 0:
				spots[body.id] = body.center()
		return spots

	# When the rock that has just landed on them came loose.
	func _loosened(bout: Series, target: int) -> int:
		# Older versions of the game don't know the type.
		for piece: Variant in bout.arena.get(&"boulders"):
			if piece.struck & (1 << target) and _loose.has(piece):
				return _loose[piece]
		return 0

	# Follows the shot that landed back to when it was fired.
	func _trace(frame: int, bout: Series, actor: int, target: int, at: Vector2) -> Dictionary:
		var found: Cast.Pulse
		var closest := INF
		for shot: Cast.Pulse in bout.pulses:
			var gap := bout.arena.delta(shot.pos, at).length()
			if shot.caster.id == actor and shot._hit_mask & (1 << target) and gap < closest:
				found = shot
				closest = gap
		if not _shots.has(found):
			return {}
		var fired: Dictionary = _shots[found]
		var report := {"warning":frame - int(fired.frame)}
		if not fired.spots.has(target):
			return report
		var gaps := {}
		for id: int in fired.spots:
			if _side(bout, id) != _side(bout, target):
				gaps[id] = bout.arena.delta(fired.spots[target], fired.spots[id]).length()
		report.range = gaps.get(actor, 0.0)
		report.rivals = gaps.size()
		report.nearest = report.range <= gaps.values().min()
		return report

	func _side(bout: Series, id: int) -> int:
		return bout.fighters[bout.players.find(id)].side

	# How many more fighters a side has standing than the next best one.
	func _lead(bout: Series, side: int) -> int:
		var standing := {}
		for body: Fighter in bout.fighters:
			standing[body.side] = standing.get(body.side, 0) + int(body.hp > 0 and body.get(&"undead") != true)
		var own: int = standing[side]
		standing.erase(side)
		return own - standing.values().max()

	# How far the rival nearest to a pair's line is from it, or -1 with nobody between the two of them.
	func _off_line(bout: Series, actor: int) -> int:
		var pair: Variant = bout.call(&"bro", actor) # Older versions of the game have no pairs.
		var half: Vector2 = (pair.to - pair.from) * 0.5
		var best := -1
		for rival: Fighter in bout.fighters:
			var gap := bout.arena.delta((pair.from + pair.to) * 0.5, rival.center())
			var off := roundi(absf(gap.cross(half.normalized())))
			if rival.id not in pair.ids and rival.hp > 0 and absf(gap.dot(half.normalized())) < half.length() and (best < 0 or off < best):
				best = off
		return best


	func report(bout: Series) -> Dictionary:
		return {"event":"stats", "sides":bout.players.map(func(id: int) -> int: return _side(bout, id)),
			"kos":kos, "rounds":rounds, "casts":casts, "prizes":prizes, "fetches":fetches, "spills":spills,
			"scrambles":scrambles, "waits":waits, "arms":arms, "rallies":rallies, "zombies":zombies, "rescues":rescues, "butts":butts,
			"picks":picks, "bets":bets, "turns":turns, "dashes":dashes, "takes":takes, "gold":gold, "reigns":reigns, "blades":blades, "strays":strays, "time":time, "space":space}


# A CPU whose hands lag behind its eyes. Playing it against a plain one shows what quick reactions win.
class Late extends Cpu:
	const LAG := 12

	var _hands := Controls.Seat.new(Controls.CPU)
	var _queue: Array[Dictionary] = []

	func drive(dt: float, bout: Series, body: Fighter, seat: Controls.Seat) -> void:
		if _pilot != body:
			seat.release()
			_hands.release()
			_queue.clear()
		_hands.pressed = 0
		_decides(dt, bout, body, seat)
		_queue.append({"held":_hands.held, "aim":_hands.aim, "bearing":_hands.get(&"bearing"), "stick":_hands._stick})
		if _queue.size() <= LAG:
			return
		_press(_queue.pop_front(), seat)


	func _press(past: Dictionary, seat: Controls.Seat) -> void:
		for i: int in CODES.length():
			seat.button(1 << i, bool(past.held & (1 << i)))
		seat.aim = past.aim
		seat.set(&"bearing", past.bearing)
		seat.motion(past.stick, false)


	func _decides(dt: float, bout: Series, body: Fighter, _seat: Controls.Seat) -> void:
		super.drive(dt, bout, body, _hands)


# The same hands, on somebody who's used to them. In a sword fight it plays for where everyone will be once its hands do what
# it wants, if they all carry on as they are. That's how people do it: nobody slashes at where a rival was a moment ago.
class Person extends Late:
	const DRAWN := 6
	# How often it slashes at somebody who comes close, and by how many seconds it gets the moment wrong.
	const EAGER := 0.9
	const TIMING := 0.08
	# How many seconds until it slashes again.
	const PAUSE := Vector2(0.4, 0.9)
	# How often it presses Jump at the right moment when it falls into a pit.
	const KIPS := 0.5

	# What was changed to show it that, as [whose, which variable, what it was].
	var _real: Array[Array] = []
	var _soon := Controls.Seat.new(Controls.CPU)

	func _init(key: int, id: int) -> void:
		super(key, id)
		_habits.eager = EAGER
		_habits.timing = TIMING
		_habits.set(&"pause", PAUSE) # capture.py plays older versions with this file too, and they don't have it.
		_habits.kips = KIPS


	func _decides(dt: float, bout: Series, body: Fighter, seat: Controls.Seat) -> void:
		if not bout.rules.swords or _pilot != body or _queue.size() < LAG or body.hp <= 0 or bout.phase != Series.Phase.PLAY:
			super(dt, bout, body, seat)
			return
		var drawn := _draws(body, seat)
		if drawn >= DRAWN:
			# By then it's on its way, so there's nothing to do but watch.
			_hands.button(Controls.ATTACK, false)
			return
		if drawn > 0:
			_pretend(body, &"drawn", drawn / float(DRAWN))
		var wait := LAG * STEP
		for who: Fighter in bout.fighters:
			if who.hp <= 0:
				continue
			if who == body and who.stage.lies:
				_runs_on(who, seat)
				continue
			if who == body:
				_plays_on(who, seat)
			else:
				_carries_on(who, wait)
				_pretend(who, &"recharge", maxf(0.0, who.recharge - wait))
				_pretend(who.sword, &"rest", maxf(0.0, who.sword.rest - wait))
			for clock: StringName in [&"daze", &"protection", &"dash", &"lock", &"knee", &"reel"]:
				_pretend(who, clock, maxf(0.0, float(who.get(clock)) - wait))
		for sword: Sword in bout.swords:
			if sword.hot and bout.side_of(sword.by) != body.side:
				var way := sword.velocity * wait
				way *= minf(1.0, body.stage.shot_cover(sword.pos, way, 2.0).fraction)
				_pretend(sword, &"pos", body.stage.wrap_point(sword.pos + way))
		super(dt, bout, body, seat)
		while _real:
			var was: Array = _real.pop_back()
			was[0].set(was[1], was[2])


	func _pretend(what: Object, which: StringName, value: Variant) -> void:
		_real.append([what, which, what.get(which)])
		what.set(which, value)


	# For how many ticks it will have had its arm back to throw, or 0.
	func _draws(body: Fighter, seat: Controls.Seat) -> int:
		if not body.sword.in_hand():
			return 0
		var ticks := DRAWN if body.drawn > 0.0 else 0
		var before := seat.held
		for i: int in LAG:
			if _queue[i].held & ~before & Controls.THROW:
				ticks = LAG - i
			before = _queue[i].held
		return ticks


	# Everybody else keeps going, with whatever is left of a dash or a push.
	func _carries_on(who: Fighter, wait: float) -> void:
		var fast := minf(who.dash, wait)
		var slow := wait - fast
		var speed := who.velocity
		var way := speed * fast
		if fast > 0.0:
			speed = speed.limit_length(Fighter.SPEED)
		way += speed * slow
		var stands := who.ground != null
		if not who.stage.lies and not stands and not who.gripping:
			var pull := Fighter.GRAVITY * who.stage.gravity * who.down
			way.y += 0.5 * pull * slow * slow
			speed.y += pull * slow
		_put(who, way, speed, stands, wait)


	# It knows what its own hands are about to do.
	func _plays_on(who: Fighter, seat: Controls.Seat) -> void:
		var up := -who.down
		var pull := Fighter.GRAVITY * who.stage.gravity * STEP
		var top := Fighter.SPEED * who._sword_pace()
		var way := Vector2.ZERO
		var speed := who.velocity
		var stands := who.ground != null
		var grace := who._ledge_grace
		var flips := who.air_jump
		var dash := who.dash
		var recharge := who.recharge
		var rest := who.sword.rest
		var numb := maxf(who.daze, maxf(who.lock, who.knee))
		var before := seat.held
		for past: Dictionary in _queue:
			var pressed: int = past.held & ~before
			before = past.held
			numb = maxf(0.0, numb - STEP)
			rest = maxf(0.0, rest - STEP)
			recharge = maxf(0.0, recharge - STEP)
			if dash > 0.0 and dash <= STEP:
				speed.y = -up * clampf(-speed.y * up, -Fighter.DASH_RISE, Fighter.DASH_FALL)
			dash = maxf(0.0, dash - STEP)
			grace = 0.095 if stands else maxf(0.0, grace - STEP)
			if numb <= 0.0 and rest <= 0.0 and pressed & Controls.ATTACK:
				rest = Sword.REST
			if numb <= 0.0 and recharge <= 0.0 and pressed & Controls.DODGE:
				var heading: Vector2 = past.bearing if past.bearing else Vector2(who.facing, 0)
				speed = Vector2(heading.x, -heading.y * up) * Fighter.DASH_SPEED
				dash = Fighter.DASH_WINDOW
				recharge = Fighter.DASH_COOLDOWN
				stands = stands and speed.y * up <= 0.0
			if dash > 0.0:
				way += speed * STEP
				continue
			var axis := 0.0
			if numb <= 0.0:
				axis = float(bool(before & Controls.RIGHT)) - float(bool(before & Controls.LEFT))
				if pressed & Controls.JUMP and (grace > 0.0 or flips):
					flips = flips and grace > 0.0
					speed.y = Fighter.JUMP_SPEED * up * (1.0 if grace > 0.0 else 0.88)
					stands = false
					grace = 0.0
			if speed.x * axis < 0.0:
				speed.x = 0.0
			speed.x = move_toward(clampf(speed.x, -430.0, 430.0), axis * top, (6300.0 if stands else 3650.0) * STEP)
			if not before & Controls.JUMP and speed.y * up > 340.0:
				speed.y = 340.0 * up
			speed.y = 0.0 if stands else -up * minf(920.0, pull - speed.y * up)
			way += speed * STEP
		_pretend(who, &"air_jump", flips)
		_pretend(who, &"recharge", recharge)
		_pretend(who.sword, &"rest", rest)
		_put(who, way, speed, stands, LAG * STEP)


	# The same while the canyon lies on its back. There it really runs, hops, dashes and punches the way its hands are about to,
	# and is put back afterwards like everybody else.
	func _runs_on(who: Fighter, seat: Controls.Seat) -> void:
		for mine: Dictionary in who.get_property_list():
			if mine.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				_real.append([who, mine.name, who.get(mine.name)])
		_real.append([who._perch, &"pos", who._perch.pos])
		var rest := who.sword.rest
		_soon.held = seat.held
		for past: Dictionary in _queue:
			_soon.pressed = 0
			_press(past, _soon)
			rest = maxf(0.0, rest - STEP)
			if _soon.pressed & Controls.ATTACK and rest <= 0.0 and not who.busy:
				rest = Sword.REST
			if past.aim:
				who.aim = past.aim
			if who.ground:
				who.prey = -1
			who.advance(STEP, _soon, who.stage)
			if not who.sword.in_hand() and who.stage.rules.fists:
				who.brawl(STEP, _soon)
		who.landing = Slopes.touchdown(who)
		_pretend(who.sword, &"rest", rest)


	# Show it somebody this far from where they are, on whatever they come down on until then.
	func _put(who: Fighter, way: Vector2, speed: Vector2, stands: bool, wait: float) -> void:
		var stage := who.stage
		way += _slides(Vector2(who._shove, 0), wait) + _slides(who._cast_step, wait)
		if stage.lies:
			var spot := stage.wrap_point(who.center() + way)
			if stands and not Slopes.sunk(who):
				# Nobody just runs into a pit.
				spot = stage.relief.beside(spot, Slopes.LIP)
			_pretend(who, &"pos", spot + Vector2(0, Fighter.HALF_HEIGHT * who.down))
			if stands:
				_pretend(who, &"height", stage.relief.under(spot))
			return
		var down := who.down
		# Running, they step up onto whatever isn't much higher.
		var rise := 0.0
		if stands:
			way.y = 0.0
			for step: float in [24.0, 8.0]:
				if not stage.ground.hits(who.box(Vector2(0, -step * down)).grow(-1.0)):
					rise = step
					break
		way.x = stage.ground.reach_x(who.box(Vector2(0, -rise * down)), way.x)
		var fall := way.y * down
		if stands:
			var room := who.room_below(rise + 24.0, Vector2(way.x, -rise * down))
			stands = room < rise + 24.0
			fall = room - rise if stands else 0.0
		elif fall > 0.0:
			var room := who.room_below(fall, Vector2(way.x, 0))
			stands = room < fall
			fall = room
		else:
			fall = -absf(stage.ground.reach_y(who.box(Vector2(way.x, 0)), way.y))
		if stands:
			speed.y = 0.0
			_pretend(who, &"air_jump", true)
		if stands != (who.ground != null):
			_pretend(who, &"ground", who._perch if stands else null)
		_pretend(who, &"velocity", speed)
		_pretend(who, &"pos", stage.wrap_point(who.center() + Vector2(way.x, fall * down)) + Vector2(0, Fighter.HALF_HEIGHT * down))


	# How far a push takes somebody that fades the way they all do.
	func _slides(push: Vector2, wait: float) -> Vector2:
		var time := minf(wait, push.length() / Fighter.IMPULSE_DECAY)
		return push.normalized() * (push.length() - 0.5 * Fighter.IMPULSE_DECAY * time) * time


# Writes down what a brain makes its seat do, or makes the seat do it again. On another version of the game, that shows what the
# same presses lead to there.
class Recording extends Cpu:
	static var tick := 0

	var _who: int
	var _notes: Dictionary
	var _brain: Cpu

	func _init(who: int, notes: Dictionary, brain: Cpu = null) -> void:
		super(0, who)
		_who = who
		_notes = notes
		_brain = brain


	func drive(dt: float, bout: Series, body: Fighter, seat: Controls.Seat) -> void:
		var when := Vector2i(tick, _who)
		if _brain:
			_brain.drive(dt, bout, body, seat)
			_notes[when] = [seat.held, seat.pressed, seat.aim, seat.bearing, seat._stick]
		elif when in _notes:
			var note: Array = _notes[when]
			seat.held = note[0]
			seat.pressed |= note[1]
			seat.aim = note[2]
			seat.bearing = note[3]
			seat.motion(note[4], false)
		else:
			seat.release()


	func reset_intent(map: int) -> void:
		if _brain:
			_brain.reset_intent(map)


# Only events from this script reach the game, so a real pad, key or mouse can't join a capture.
class Gate extends Node:
	func _input(event: InputEvent) -> void:
		if not event.has_meta(&"drive"):
			get_viewport().set_input_as_handled()


func _initialize() -> void:
	_run.call_deferred()


func _parse() -> bool:
	var steps := ""
	var aims := ""
	styles = "rush,cpu,guard,cpu".split(",")
	for arg: String in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--seats": styles = value.split(",")
			"--mode": rules = value
			"--detail": detail = true
			"--mixed": mixed = true
			"--stats": ledger = Ledger.new()
			"--where":
				for tick: String in value.split(","):
					where[tick.to_int()] = true
			"--capture": capture = arg.trim_prefix("--capture=")
			"--plan":
				film = Film.read(arg.trim_prefix("--plan="))
				if not film:
					return false
			"--set":
				for entry: String in value.split(","):
					if entry.count(":") != 1:
						return false
					presets[entry.get_slice(":", 0)] = str_to_var(entry.get_slice(":", 1))
			"--moves": steps = value
			"--kits":
				for seat: String in value.split(","):
					var kit: Array = Array(seat.split("+", false)).map(func(perk: String) -> int: return Perks.NAMES.find(perk))
					if -1 in kit:
						return false
					kits.append(kit)
			"--aim": aims = value
			"--record": record = arg.trim_prefix("--record=")
			"--replay":
				var file := FileAccess.open_compressed(arg.trim_prefix("--replay="), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
				if not file:
					return false
				replay = file.get_var()
			"--rules":
				for entry: String in value.split(","):
					var setting := StringName(entry.get_slice(":", 0))
					var raw := entry.get_slice(":", 1)
					if entry.count(":") != 1 or (not raw.is_valid_int() and raw not in ["true", "false"]):
						return false
					var option: Variant = raw.to_int() if raw.is_valid_int() else raw == "true"
					if options.get(setting) is int:
						option = int(option)
					if not options.accepts(setting, option):
						return false
					options.set(setting, option)
			"--seed", "--seconds", "--frame":
				if not value.is_valid_int():
					return false
				if arg.begins_with("--seed"):
					key = value.to_int()
				elif arg.begins_with("--seconds"):
					duration = value.to_int()
				else:
					capture_frame = value.to_int()
			_:
				if not _takes(arg):
					return false
	if key < 0 or key > 999999 or rules not in MODES or duration < 1 or duration > 900:
		return false
	if styles.size() < 2 or styles.size() > 4:
		return false
	for style: String in styles:
		if style not in SCHEMES:
			return false
	if (film or not capture.is_empty()) and DisplayServer.get_name() == "headless":
		return false
	if not capture.is_empty() and capture.get_extension() not in ["jpg", "png"]:
		return false
	if capture_frame < 0 or (capture_frame > 0 and capture.is_empty()):
		return false
	for change: String in steps.split(",", false):
		var parts := change.split(":")
		if parts.size() != 3 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
			return false
		var tick := parts[0].to_int()
		var id := parts[1].to_int() - 1
		if tick < 1 or tick > duration * 60 or id < 0 or id >= styles.size() or styles[id] != "tape":
			return false
		var mask := 0
		for letter: String in parts[2]:
			var bit := CODES.find(letter)
			if bit < 0:
				return false
			mask |= 1 << bit
		tape[Vector2i(tick, id)] = mask
	for change: String in aims.split(",", false):
		var parts := change.split(":")
		if parts.size() != 4 or not parts[0].is_valid_int() or not parts[1].is_valid_int() or not parts[2].is_valid_float() or not parts[3].is_valid_float():
			return false
		var tick := parts[0].to_int()
		var id := parts[1].to_int() - 1
		if tick < 1 or tick > duration * 60 or id < 0 or id >= styles.size() or styles[id] != "tape":
			return false
		var aim := Vector2(parts[2].to_float(), parts[3].to_float())
		if not aim.is_finite() or (not (mixed and id == 0) and maxf(absf(aim.x), absf(aim.y)) > 1):
			return false
		headings[Vector2i(tick, id)] = aim
	return true


# Whether an argument belongs to a script built on this one, such as clutter.gd.
func _takes(_arg: String) -> bool:
	return false


func _run() -> void:
	if not _parse():
		push_error("Use --seed=0..999999 --mode=last|slayer|desk|run|pay --seats=2..4 styles %s --rules=ammo:1,wide:false. Tape: --moves=frame:seat:buttons --aim=frame:seat:x:y. Swords: --kits=HOOK+BLAST,,GIANT. Capture requires graphics and .png." % str(SCHEMES))
		quit(2)
		return
	if film or not capture.is_empty():
		AudioServer.set_bus_mute(0, true)
		root.unfocusable = true
		await process_frame
	game = preload("res://game/main.tscn").instantiate()
	game.settings_path = ""
	game.controls_path = ""
	game.rules = options
	game.set(&"swords", options.swords) # A version from before the sword game was the normal one doesn't have this.
	for setting: String in presets:
		if setting not in game:
			push_error("Main has no variable named " + setting)
			game.free()
			quit(2)
			return
		game.set(setting, presets[setting])
	root.add_child(game)
	root.add_child(Gate.new())
	# Drive the production tick at exactly 60 Hz, independent of the display clock.
	game.set_physics_process(false)
	game.next_seed = key
	_tap(KEY_ENTER)
	# Every Tab is one game further in the menu, which has fewer of them with swords.
	var games := Main.Rules.modes(options.swords)
	for i: int in posmod(games.find(MODES.find(rules)) - games.find(game.mode), games.size()):
		_tap(KEY_TAB)
	_tap(KEY_ENTER)
	for id: int in styles.size():
		if styles[id] in ROBOTS:
			_tap(KEY_C)
		else:
			_send(id, 3, true)
			_send(id, 3, false)
	_tap(KEY_ENTER)
	_tap(KEY_ENTER)
	if not game.series or game.series.players.size() != styles.size() or game.series.mode != MODES.find(rules):
		push_error("Viewport events did not produce the requested lobby")
		quit(1)
		return
	var match_now := game.series
	for id: int in styles.size():
		match styles[id]:
			"late": game._brains[id] = Late.new(key, id)
			"person", "guest": game._brains[id] = Person.new(key, id)
		if replay:
			game._brains[id] = Recording.new(id, replay)
		elif record:
			game._brains[id] = Recording.new(id, _pressed, game._brains[id])
		# Computers go easy on people, so tell them who stands in for one.
		match_now.controls.seats[id].set(&"used", styles[id] != "cpu")
	match_now.event.connect(_event)
	print(JSON.stringify({"event":"start", "seed":key, "mode":rules, "seats":styles, "mixed":mixed}))
	for id: int in mini(kits.size(), styles.size()):
		for perk: int in kits[id]:
			match_now.perks.give(id, perk)
	for i: int in duration * 60:
		frame = i + 1
		Recording.tick = frame
		for body: Fighter in match_now.fighters:
			var id := body.id
			if styles[id] in ROBOTS:
				continue
			if styles[id] in ["pilot", "guest"]:
				_pilot(body, match_now)
				continue
			var next := 0
			if styles[id] == "tape":
				var stamp := Vector2i(frame, id)
				if headings.has(stamp):
					_aim(id, headings[stamp])
				next = tape.get(stamp, held[id])
			elif match_now.phase == Series.Phase.PLAY and body.hp > 0:
				next = _decide(body, styles[id], match_now)
			for bit: int in BUTTONS.size():
				if (held[id] ^ next) & (1 << bit):
					_send(id, bit, bool(next & (1 << bit)))
			held[id] = next
		if replay and match_now.phase == Series.Phase.PLAY and match_now.freeze > 0.0001:
			# The game doesn't ask computers for anything while the picture stands still, and on the other version it may not have.
			for body: Fighter in match_now.fighters:
				if body.hp > 0 and match_now.controls.seats[body.id].source == Controls.CPU:
					game._brains[body.id].drive(STEP, match_now, body, match_now.controls.seats[body.id])
		game.tick(STEP)
		if match_now.phase == Series.Phase.PLAY:
			peak = maxi(peak, match_now.pulses.size())
			_note_crowd(match_now)
		if ledger:
			ledger.tick(frame, match_now)
		if where.has(frame):
			_locate(match_now)
		if film:
			if not await _expose(match_now):
				quit(1)
				return
			if frame == film.last:
				break
		if not capture.is_empty() and not captured:
			if frame == capture_frame or (capture_frame == 0 and totals.has("ko")):
				await RenderingServer.frame_post_draw
				var shot := root.get_texture().get_image()
				var error := shot.save_jpg(capture, 0.85) if capture.ends_with(".jpg") else shot.save_png(capture)
				if error != OK:
					push_error("Capture failed: " + error_string(error))
					quit(1)
					return
				captured = true
				print(JSON.stringify({"event":"capture", "frame":frame, "map":match_now.map}))
		if match_now.phase == Series.Phase.DONE:
			break
	if record:
		var file := FileAccess.open_compressed(record, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		if not file:
			push_error("Could not write %s: %s" % [record, error_string(FileAccess.get_open_error())])
			quit(1)
			return
		file.store_var(_pressed)
		file.close()
	if ledger:
		print(JSON.stringify(ledger.report(match_now)))
	var summary := {"event":"summary", "complete":match_now.phase == Series.Phase.DONE,
		"frame":frame, "seconds":snappedf(frame * STEP, 0.01), "maps":match_now.map,
		"score":_scores(), "winner":_side(match_now.winner), "peak_pulses":peak, "busy":busy, "counts":totals}
	print(JSON.stringify(summary))
	if film:
		var error := film.finish() if frame == film.last else ERR_DOES_NOT_EXIST
		if error != OK:
			push_error("Capture plan not finished: " + error_string(error))
			quit(1)
			return
	game.queue_free()
	if not capture.is_empty():
		await create_timer(0.15).timeout
		if not captured:
			push_error("Capture frame or first KO not reached")
			quit(1)
			return
	quit()


# Rendering is off away from the wanted ticks. Those still yield now and then to clear freed nodes.
func _expose(bout: Series) -> bool:
	RenderingServer.render_loop_enabled = film.draws(frame)
	if not RenderingServer.render_loop_enabled:
		if frame % 60 == 0:
			await process_frame
		return true
	await RenderingServer.frame_post_draw
	if film.wants(frame):
		var error := film.take(frame, root.get_texture().get_image(), bout)
		if error != OK:
			push_error("Could not save frame %d: %s" % [frame, error_string(error)])
			return false
	return true


# The busiest tick has the most shots flying past the most living fighters.
func _note_crowd(bout: Series) -> void:
	var middle := Vector2.ZERO
	var count := bout.pulses.size()
	for pulse: Cast.Pulse in bout.pulses:
		middle += pulse.pos / maxi(1, count)
	for body: Fighter in bout.fighters:
		count += int(body.hp > 0)
	if bout.pulses and count > crowd:
		crowd = count
		var spot := Film.on_screen(bout, middle)
		busy = {"frame":frame, "map":bout.map, "screen":[roundi(spot.x), roundi(spot.y)]}


# Where each living fighter and each shot is on the screen, and how many pixels tall it is there.
func _locate(bout: Series) -> void:
	var zoom := bout.arena.view.get_scale().y
	var report := {"event":"where", "frame":frame, "map":bout.map, "fighters":[], "shots":[]}
	for body: Fighter in bout.fighters:
		if body.hp > 0:
			report.fighters.append(_spot(body.id, Film.on_screen(bout, body.center()), Fighter.HALF_HEIGHT * 2 * zoom))
	for pulse: Cast.Pulse in bout.pulses:
		report.shots.append(_spot(pulse.caster.id, Film.on_screen(bout, pulse.pos), pulse.radius * 2 * zoom))
	print(JSON.stringify(report))


func _spot(id: int, at: Vector2, tall: float) -> Dictionary:
	return {"player":id + 1, "at":[snappedf(at.x, 0.1), snappedf(at.y, 0.1)], "tall":snappedf(tall, 0.1)}


func _event(kind: StringName, actor: int, target: int, at: Vector2, data: int) -> void:
	var match_now := game.series
	totals[kind] = totals.get(kind, 0) + 1
	if ledger:
		ledger.note(frame, match_now, kind, actor, target, at, data)
	if kind == &"go":
		map_start = frame
	if not detail and kind not in [&"go", &"ko", &"warning", &"point", &"move", &"carry", &"drop", &"result", &"done"]:
		return
	var report := {"event":kind, "frame":frame, "t":snappedf(frame * STEP, 0.01),
		"map":match_now.map, "in_map":frame - map_start}
	if kind in [&"go", &"map"]:
		report.seed = match_now.arena.map_seed
		var offer := match_now.arena.special()
		report.opening = _offer(offer)
		if match_now.arena.get(&"lies"):
			report.lies = true
	elif kind in [&"result", &"done"]:
		report.winner = _side(actor)
		report.score = _scores()
		if match_now.job:
			report.points = match_now.job.points
	else:
		if actor >= 0:
			report.player = actor + 1
			if detail and kind in [&"cast", &"perfect", &"pickup", &"ammo", &"return"]:
				var body := match_now.fighters[match_now.players.find(actor)]
				report.ammo = body.ammo
				report.shield = body.shielded
				if kind == &"cast":
					report.aim = [snappedf(body.aim.x, 0.001), snappedf(body.aim.y, 0.001)]
		if target >= 0:
			report.target = target + 1
		if kind in [&"world", &"omen", &"bang"]:
			report.world = Main.Rules.world_name(data)
		if kind == &"point":
			report.score = _scores()
		if kind == &"rescue":
			report.caught = bool(data)
		if kind == &"rally":
			report.count = data
		if kind in [&"split", &"loose", &"crash"]:
			report.cells = data
		if kind in [&"prize", &"perk", &"unperk"]:
			report.perk = Perks.NAMES[data]
		if kind == &"touch":
			report.kills = bool(data)
		if kind == &"disarm":
			report.how = [&"slash", &"sword", &"blast"][data]
		if kind == &"recall":
			report.called = data == 1
		if kind == &"unhook":
			report.arrived = data == 1
		if kind == &"clash":
			report.how = [&"punch", &"slash", &"sword"][data]
		if kind in [&"cast", &"ko", &"pickup", &"hit", &"catch", &"absorb", &"perfect", &"dodge", &"miss",
				&"volley", &"comeback", &"burst", &"bounce"]:
			var grid := actor < 0 or (kind in [&"absorb", &"perfect"] and target < 0)
			var how: Variant = match_now.get(&"how")
			if how:
				report.how = how
			if how not in [&"slash", &"sword", &"throw", &"rally", &"punch", &"stomp", &"bite", &"beam", &"rock", &"roll", &"blast", &"gold"]:
				report.form = "GRID" if grid else Powers.title(data)
		if detail:
			var spot := Film.on_screen(match_now, at)
			report.xy = [roundi(at.x), roundi(at.y)]
			report.screen = [roundi(spot.x), roundi(spot.y)]
	if match_now.job and kind in [&"go", &"move"]:
		var stop := match_now.job.target
		report.goal = [roundi(stop.x), roundi(stop.y)]
	print(JSON.stringify(report))


func _offer(item: Arena.Pickup) -> String:
	if not item:
		return "OFF"
	if item.world:
		return Main.Rules.WORLD_NAMES[item.world]
	if not item.power:
		return "SHIELD"
	return ("SHIELD + " if item.shield else "") + Powers.title(item.power)


func _scores() -> Dictionary:
	var result := {}
	for side: int in game.series.sides:
		result[_side(side)] = game.series.scores[side]
	return result


func _side(id: int) -> String:
	if id < 0:
		return "-"
	return Lineup.SIDES[id] if styles.size() == 4 and game.series.sides.size() == 2 else "P%d" % (id + 1)


# The copy of a spot that's in the picture. Older versions never moved the picture, so they have just the one.
func _in_view(arena: Arena, point: Vector2) -> Vector2:
	return arena.call(&"nearest", point) if arena.has_method(&"nearest") else point


# The computer at a person's controls, so the screen shows what it shows people.
func _pilot(body: Fighter, bout: Series) -> void:
	var seat := game.controls.seats[body.id]
	# Older versions have no graves, no Bro-Fu, no choice of guns and no bets.
	var picks: bool = bout.has_method(&"picks") and bout.call(&"picks", body.id)
	if bout.phase == Series.Phase.RESULT and picks:
		game._brains[body.id].call(&"flick", STEP, bout, body, seat)
	elif bout.phase != Series.Phase.PLAY:
		seat.release()
	elif body.hp > 0 or body.head or body.get(&"grave") or picks or (bout.has_method(&"bro") and bout.call(&"bro", body.id)):
		game._brains[body.id].drive(STEP, bout, body, seat)
		if styles[body.id] == "guest" and seat.pressed & Controls.DODGE and seat.bearing:
			# A pad dashes the way it's pushed. Only a computer can say where to without that.
			for key: int in [Controls.LEFT, Controls.RIGHT]:
				seat.button(key, false)
			seat.motion(seat.bearing, false)
		if seat.source >= 0 and bout.rules.get(&"swords"):
			# It points with the right stick. Without that it would only ever slash the way it runs.
			_aim(body.id, seat.aim)
	elif styles[body.id] == "guest":
		_point_out(body, bout, seat)
	if bout.phase == Series.Phase.PLAY and bout.get(&"bets") and body.id in bout.get(&"bets").asked:
		_back(body, bout, seat)


# Someone who's out lets go of everything. When their partner's sword has been gone for a moment, they show them where it is, and
# again a little later.
func _point_out(body: Fighter, bout: Series, seat: Controls.Seat) -> void:
	seat.release()
	var partner := bout.teammate(body)
	var gone: bool = partner != null and partner.get(&"sword") != null and not partner.sword.in_hand()
	_watched[body.id] = _watched.get(body.id, 0.0) + STEP if gone else 0.0
	if _watched[body.id] > 0.7:
		_watched[body.id] = -1.1
		seat.button(Controls.ATTACK, true)
		seat.button(Controls.ATTACK, false)


# Someone who's out lets go of the keys they ran with, then after about a second pushes towards whoever has most
# shots left.
func _back(body: Fighter, bout: Series, seat: Controls.Seat) -> void:
	for key: int in [Controls.LEFT, Controls.RIGHT, Controls.JUMP, Controls.DROP]:
		seat.button(key, false)
	seat.raised = false
	var bets: Object = bout.get(&"bets")
	var way := Vector2.ZERO
	var asked: Dictionary = bets.get(&"asked")
	if bets.call(&"waiting", body.id) and asked[body.id] > 1.0 + 0.3 * body.id:
		var best: Fighter
		for other: Fighter in bout.fighters:
			if other.id in bets.get(&"row") and (not best or other.ammo > best.ammo):
				best = other
		var side: int = bets.call(&"way_to", best.id)
		way = Vector2(side, 0) if side else Vector2.UP
	seat.motion(way, false)


func _decide(body: Fighter, style: String, bout: Series) -> int:
	var left := body.pos.x < bout.arena.width * 0.5
	var outward := Controls.LEFT if left else Controls.RIGHT
	var tick := frame - map_start
	match style:
		"idle": return 0
		"surge":
			var closing := bout.elapsed + STEP - Series.SHRINK
			var beat := roundi(closing / Series.SURGE_PERIOD)
			var dodge := beat > 0 and absf(closing - beat * Series.SURGE_PERIOD) < STEP * 0.5
			return outward | (Controls.DODGE if dodge else 0)
		"wall":
			if wall_dash[body.id] == frame:
				return Controls.DODGE | Controls.ATTACK
			if body.wall != 0 and body.recharge <= 0:
				wall_dash[body.id] = frame + 3
				return Controls.JUMP | outward
			if body.ground and body.rail_normal(bout.arena, Fighter.KICK_REACH) == (1 if left else -1):
				return Controls.JUMP | Controls.DODGE | outward
			return outward
	var foe := bout.nearest_rival(body)
	if not foe:
		return 0
	var offer := bout.arena.special()
	var seeking := offer != null and (body.ammo == 0 or (not body.shielded and style in ["sample", "rush"]))
	# Older versions never hang the prize up.
	var pinata: Variant = bout.get(&"pinata") if seeking else null
	var lift: Vector2 = bout.arena.delta(body.center(), pinata.pos) if pinata else Vector2.ZERO
	var mouse := mixed and body.id == 0
	# A mouse aims at whichever copy of its rival is in the picture.
	var delta := _in_view(bout.arena, foe.pos) - _in_view(bout.arena, body.pos) if mouse else bout.arena.delta(body.pos, foe.pos)
	var aim := delta + foe.velocity.limit_length(325) * minf(delta.length() / 900, 0.24)
	if pinata and pinata.hanging() and body.ammo and lift.length() < 300:
		delta = lift
		aim = lift
	_aim(body.id, bout.arena.view * (_in_view(bout.arena, body.center()) + aim) if mouse else aim.normalized())
	var travel := lift if pinata else offer.pos - body.pos if seeking else delta
	if not body.ammo and (not offer or not offer.power or offer.cooldown > 1.0):
		var best := INF
		for crate: Arena.Cache in bout.arena.caches:
			if body.id in crate.visitors:
				continue
			var offset := bout.arena.delta(body.pos, bout.arena.face(crate.pos))
			var cost := offset.length() + crate.cooldown * 250
			if cost < best:
				best = cost
				seeking = true
				travel = offset
	travel.y *= body.down
	var mask := 0
	if not seeking and style == "kite" and absf(delta.x) < 200 and tick % 40 < 24:
		travel.x *= -1
	if absf(travel.x) > (12 if seeking else 116):
		mask |= Controls.RIGHT if travel.x > 0 else Controls.LEFT
	if travel.y < -32 and tick % 32 < 18:
		mask |= Controls.JUMP
	if travel.y > 66 and absf(travel.x) < 152 and tick % 12 == 0:
		mask |= Controls.DROP
	if body.ammo and body.cooldown <= 0 and tick > 32 and (style != "sample" or body.power) and delta.length() < 465:
		mask |= Controls.ATTACK
	if pinata and pinata.hanging() and not body.ammo and body.recharge <= 0 and absf(lift.x) < 110 and absf(lift.y) < 24:
		mask |= Controls.DODGE
	if style == "guard" and body.recharge <= 0:
		for pulse: Cast.Pulse in bout.pulses:
			if pulse.caster.side != body.side and bout.arena.delta(body.center(), pulse.pos).length() < 94:
				mask |= Controls.DODGE
				break
	return mask


func _tap(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		_push(event)


func _send(id: int, bit: int, down: bool) -> void:
	if mixed and id == 0 and bit == 3 and game.series:
		var mouse := InputEventMouseButton.new()
		mouse.position = cursor
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = down
		_push(mouse)
	elif mixed and id == 0:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = KEYS[bit]
		key_event.pressed = down
		_push(key_event)
	elif bit == 3 and game.series and not options.get(&"swords"):
		_axis(id, JOY_AXIS_TRIGGER_RIGHT, 1.0 if down else 0.0)
	else:
		var button := InputEventJoypadButton.new()
		button.device = id
		button.button_index = (SWORD_BUTTONS if game.series and options.get(&"swords") else BUTTONS)[bit]
		button.pressed = down
		_push(button)


func _aim(id: int, aim: Vector2) -> void:
	if mixed and id == 0:
		cursor = aim
		var motion := InputEventMouseMotion.new()
		motion.position = cursor
		_push(motion)
	else:
		_axis(id, JOY_AXIS_RIGHT_X, aim.x)
		_axis(id, JOY_AXIS_RIGHT_Y, aim.y)


func _axis(id: int, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = id
	event.axis = axis
	event.axis_value = value
	_push(event)


func _push(event: InputEvent) -> void:
	event.set_meta(&"drive", true)
	root.push_input(event, true)
