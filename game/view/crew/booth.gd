extends SceneTree

# Photographs the fighters without the game around them. From the project folder:
#   godot --audio-driver Dummy --windowed --resolution 64x64 --position -3000,-3000 --path .
#     --script game/view/crew/booth.gd -- --shot=grid --acts=idle,run --out=C:\somewhere\grid.png
# --shot   grid: one row per act, one column per fighter. strip: one row per act and fighter, one
#          column per moment. chain: one row per fighter going through all the acts, each for as many
#          ticks as it says behind a colon (tuck:17,boots:6). lineup: everyone side by side in one
#          frame. sizes: play size, one row per backdrop (--skies, the last --dark of them at night)
#          and one block of acts per scale (--ppus).
#          aims: one row per act and fighter, one column per angle in --aims.
#          ko: a knockout in a real arena (--seed), one row per fighter and one column per moment in
#          --times (seconds after the hit). --shot-at is the direction of the shot in degrees, and
#          --style names the way each of them goes (burst, headless, halved, stomp, punch, cut). --power takes
#          one hero for each of them as well, and --bros one bro. --how is what hit them (slash, sword),
#          --side which way they face, and --high how many pixels above the ground they are. --shift=x,y
#          moves the picture: 20,55 looks at the rock under their feet.
#          head: a loose head, one row per fighter and one column per moment (see HEADS).
#          arm: the arm of somebody who's out, one row per fighter: out of the ground, waiting, humming
#          and with the beam on, then the same three out of a loose head. --aim says where the other is.
#          suits: one row per act and fighter, one column per hero in --heroes, 0 for none. --saddle=x,y,z
#          tries the device somewhere else on their backs.
#          grave: the hand out of a grave, one row per fighter and one column per angle in --aims, coming
#          down from a ceiling below 0. --since is how many seconds it has been up.
#          film: a fighter goes through STORY in front of a few rocks. Every tick is a numbered picture in the
#          folder --frames, and --out is a sheet with one of them every --every ticks.
#          press: two of them under the rules of a match, one row per scene in --scenes (see PRESSES) and bro in --bros,
#          one column per picture. The first is the one before the press that counts.
#          winds: how far they draw back for a throw, one row per bro in --bros and act, one column for each of --strains
#          (from 0 to 1), and then one for each of --after, in ticks since they let go.
# --who, --acts, --power, --aim (degrees, up is positive), --pace (x,y in units a second, y down)
# --ticks before the first picture, --every ticks and --count for strips
# --cell WxH, --ppu pixels to a unit, --sky, --ground, --night=1, --flat for solid silhouettes, --side -1
# --zoom enlarges the finished sheet that many times, pixel by pixel
# --dense=2 is the look in a window with twice as many pixels as 720 from top to bottom: ask for twice the --ppu too
# --gust from -1 to 1: the wind while the world turns, for the act "hang"
# --strain from 0 to 1: how far a throw is wound up in a canyon where swords fly in an arc, with --windup=1.
# --windup from 0 to 1: how far a punch is drawn back, over any act, and --blow which way it goes if a dash goes another
#          way. In a chain that's drawn back tick by tick before "lunge", as in a match. --throw=N throws the empty gun N ticks before the picture, the way --fire=N fires a shot.
# --air=1 catches a shot off the ground, for the act "catch". --left=SECONDS is how much longer it is held, or how long
#          ago it left below 0. In a chain it leaves at the end of the act, and "sent" is what comes after.
# --hail=1 puts an arm up for a Bro-Fu, over any act, and --hum from 0 to 1 is how near it is to going
#          off, with the other one where --aim points. With the act "lunge" the beam is out.
# --undead=1 is somebody back from the grave, over any act. Their "dash" is the pounce, and --rear from 0 to 1 is how
#          far they have reared up for it.
# --robbed=N,W a blade knocks his sword away N ticks into the pictures, and him that way: -1 is left. With --from, like --slash.
# --call=N,X,Y he calls his sword N ticks into the pictures, which is X, Y pixels from his middle, with y down. It comes as in a
#          match and lands in his hand. With --kit=TWIN he has the other one. With --from, like --slash.
# --empty=N his beam goes out N ticks into the pictures, for as long as it does in a match. With --from, like --slash.
# --lain=1 is the canyon on its back, seen from above. They run where they aim there, unless --pace says otherwise.
# --bro=N puts a bro from roster.gd into the player's place, --bros=N,M one into each of theirs, and --unarmed=1 takes his
# sword away.
# --swing=beam is the rule against hammering for --shot=press, and --every=N one picture every so many ticks. --shielded=N gives one of
#          the two a shield, and --follow=N is whom the camera goes along with.
#          --slash=N,M starts a slash N ticks into the pictures that takes M ticks, over any act. A sword is drawn back to
#          throw with --windup, and --aim says where.
#          --kit=GIANT+SPLIT gives him power-ups (see perks.gd). --shot=kits is all of them: one row per act, one column
#          for each of --kits. Behind a colon in --acts is how many ticks into a slash it is: idle:4.
# --tune=sun:0.6,0.7,0.3;rim:0.2 tries out shader settings

const Actors := preload("res://game/view/actors.gd")
const Arena := preload("res://game/arena.gd")
const Controls := preload("res://game/controls.gd")
const Fighter := preload("res://game/fighter.gd")
const Gore := preload("res://game/view/crew/gore.gd")
const Head := preload("res://game/head.gd")
const Hilts := preload("res://game/view/crew/hilts.gd")
const Model := preload("res://game/view/crew/fighter_model.gd")
const Perks := preload("res://game/perks.gd")
const Roster := preload("res://game/view/crew/roster.gd")
const Series := preload("res://game/series.gd")
const Sword := preload("res://game/sword.gd")
const STEP := 1.0 / 60.0
const PACES := {
	"idle": Vector2.ZERO, "run": Vector2(10.1, 0), "leap": Vector2(8, -16), "fall": Vector2(6, 14),
	"flip": Vector2(8, -14), "cling": Vector2(0, 1.7), "kick": Vector2(13, -20), "dash": Vector2(28, 0),
	"slide": Vector2(16, 0), "drop": Vector2(0, 14), "launch": Vector2(5, -34), "land": Vector2.ZERO,
	"hurt": Vector2(-6, -4), "hang": Vector2.ZERO, "win": Vector2.ZERO, "ko": Vector2(8, -6),
	"lunge": Vector2(19.4, 0), "tuck": Vector2.ZERO, "boots": Vector2(0, 32.8), "perch": Vector2.ZERO,
	"kneel": Vector2.ZERO, "catch": Vector2.ZERO, "sent": Vector2.ZERO, "flung": Vector2(14, -20),
	"boast": Vector2.ZERO, "sulk": Vector2.ZERO, "pull": Vector2.ZERO, "daze": Vector2.ZERO, "squash": Vector2.ZERO,
}
# What happens in a film: the act, how many ticks, units a second, and what else. "slash" is where to, in degrees.
const STORY: Array[Array] = [
	["idle", 70, 0.0, {}], ["slide", 46, 6.0, {"duck": true}], ["land", 8, 1.0, {}], ["idle", 26, 0.0, {"slash": 0.0}],
	["idle", 28, 0.0, {"slash": 50.0}], ["run", 44, 10.1, {}], ["leap", 20, 7.0, {"jump": 15.0}],
	["fall", 16, 6.0, {"slash": -40.0}], ["land", 10, 1.0, {}], ["run", 18, 10.1, {}], ["idle", 26, 0.0, {"wind": true, "wide": true}],
	["idle", 34, 0.0, {"throw": true, "wide": true}], ["run", 20, 10.1, {"wide": true}], ["pull", 56, 0.0, {"found": true}], ["win", 110, 0.0, {}],
]
# "wide" shows more of the place around him.
const SLASH := 9.0
const WIDE := 0.74
# What "press" plays: how far apart the two are, then when who presses what and for how many ticks. The last press is the one that
# counts, and the others are so many ticks before it, or everything is so long after something in the match.
const PRESSES := {
	"slash": [240, [[0, 0, Controls.ATTACK]]],
	"run+slash": [400, [[-20, 0, Controls.RIGHT, 60], [0, 0, Controls.ATTACK]]],
	"jump+slash": [240, [[0, 0, Controls.JUMP, 12], [0, 0, Controls.ATTACK]]],
	"throw": [240, [[0, 0, Controls.THROW]]],
	"aim+throw": [240, [[0, 0, Controls.THROW, 26]]],
	"clash": [52, [[0, 1, Controls.ATTACK], [0, 0, Controls.ATTACK]]],
	"answer": [52, [[-5, 0, Controls.ATTACK], [0, 1, Controls.ATTACK]]],
	"slash+throw": [240, [[-10, 0, Controls.ATTACK], [0, 0, Controls.THROW]]],
	"clash+throw": [52, [[-12, 1, Controls.ATTACK], [-12, 0, Controls.ATTACK], [0, 0, Controls.THROW]]],
	"clash+slash": [52, [[-20, 1, Controls.ATTACK], [-20, 0, Controls.ATTACK], [0, 0, Controls.ATTACK]]],
	"clash+dash": [52, [[-12, 1, Controls.ATTACK], [-12, 0, Controls.ATTACK], [0, 0, Controls.DODGE]]],
	"throw+punch": [240, [[-10, 0, Controls.THROW], [0, 0, Controls.ATTACK]]],
	"throw+dash": [240, [[-8, 0, Controls.THROW], [0, 0, Controls.DODGE]]],
	"burst": [52, [[0, 0, Controls.ATTACK]]],
	"burst+slash": [52, [[-14, 0, Controls.ATTACK], [0, 1, Controls.ATTACK]]],
	"vain": [240, [[-54, 0, Controls.ATTACK], [-40, 0, Controls.ATTACK], [-26, 0, Controls.ATTACK], [0, 0, Controls.ATTACK]]],
	"catch+slash": [240, [[-40, 0, Controls.THROW, 36], [["fetch", 3], 0, Controls.ATTACK]]],
	"catch+throw": [240, [[-40, 0, Controls.THROW, 12], [["fetch", 3], 0, Controls.THROW]]],
}
const FLIGHT := 28.0
# What a loose head goes through: coming off, sitting, winding up a leap, up and down in it, rolling
# after a kick, and the last second before it's gone.
const HEADS: Array[Dictionary] = [
	{"left": 5.9, "velocity": Vector2(120, -300), "tumbling": true, "spin": 0.5},
	{"left": 4.0, "grounded": true},
	{"left": 4.0, "grounded": true, "windup": 0.5},
	{"left": 4.0, "grounded": true, "windup": 1.0},
	{"left": 4.0, "velocity": Vector2(300, -850), "leaping": true},
	{"left": 4.0, "velocity": Vector2(330, 700), "leaping": true},
	{"left": 4.0, "velocity": Vector2(600, -200), "tumbling": true, "spin": 2.2},
	{"left": 1.05, "grounded": true, "facing": -1.0},
]

var _args := {}
var _view: SubViewport
var _camera: Camera3D
var _sky: Environment
var _floor: MeshInstance3D
var _wall: MeshInstance3D
var _ball: MeshInstance3D
var _left_wall := 0.0
var _beats := 0
var _stray: Node3D


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	for pair: String in OS.get_cmdline_user_args():
		var at := pair.find("=")
		if at > 0:
			_args[pair.substr(2, at - 2)] = pair.substr(at + 1)
		else:
			_args[pair.substr(2)] = ""
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(_view)
	var world := WorldEnvironment.new()
	_sky = Environment.new()
	_sky.background_mode = Environment.BG_COLOR
	_sky.background_color = Color(_text("sky", "2fe0dc"))
	world.environment = _sky
	_view.add_child(world)
	_camera = Camera3D.new()
	_camera.fov = 40.0
	_view.add_child(_camera)
	_floor = MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(80, 4, 3)
	_floor.mesh = slab
	_floor.position = Vector3(0, -2, 0)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(_text("ground", "ffb45c"))
	_floor.material_override = paint
	_view.add_child(_floor)
	_wall = MeshInstance3D.new()
	var block := BoxMesh.new()
	block.size = Vector3(3, 80, 3)
	_wall.mesh = block
	_wall.material_override = paint
	_view.add_child(_wall)
	_ball = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 10
	sphere.rings = 5
	_ball.mesh = sphere
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("fff7c0")
	_ball.material_override = glow
	_ball.visible = false
	_view.add_child(_ball)
	_shoot()


func _text(key: String, otherwise: String) -> String:
	return _args.get(key, otherwise)


func _numbers(key: String, otherwise: String) -> PackedFloat64Array:
	return _text(key, otherwise).split_floats(",")


func _shoot() -> void:
	await process_frame
	var sheet: Image
	match _text("shot", "grid"):
		"grid": sheet = await _grid()
		"strip": sheet = await _strip()
		"chain": sheet = await _chain()
		"lineup": sheet = await _lineup()
		"sizes": sheet = await _sizes()
		"aims": sheet = await _aims()
		"ko": sheet = await _ko()
		"head": sheet = await _heads()
		"arm": sheet = await _arms()
		"suits": sheet = await _suits()
		"grave": sheet = await _graves()
		"film": sheet = await _film()
		"hilts": sheet = await _hilts()
		"kits": sheet = await _kits()
		"press": sheet = await _presses()
		"winds": sheet = await _winds()
	var zoom := int(_text("zoom", "1"))
	if zoom > 1:
		sheet.resize(sheet.get_width() * zoom, sheet.get_height() * zoom, Image.INTERPOLATE_NEAREST)
	var path := _text("out", "user://booth.png")
	sheet.save_png(path)
	print("%s %dx%d" % [path, sheet.get_width(), sheet.get_height()])
	quit()


func _aim_at(size: Vector2i, ppu: float, middle: Vector3) -> void:
	_view.size = size
	var away := size.y / ppu * 0.5 / tan(deg_to_rad(_camera.fov * 0.5))
	_camera.position = middle + Vector3(0, 0, away)


func _snap() -> Image:
	for node: Node in _view.get_children():
		if node is Model:
			node.paint(&"screen", _view.size.y / float(_text("dense", "1")))
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var shot := _view.get_texture().get_image()
	shot.convert(Image.FORMAT_RGBA8)
	return shot


func _enter(who: int, power := 0, bro := -2) -> Node3D:
	var bros := _numbers("bros", _text("bro", "-1"))
	var place := maxi(0, _numbers("who", "0,1,2,3").find(float(who)))
	var model: Node3D = Model.build(who, power, int(bros[place % bros.size()]) if bro < -1 else bro)
	_view.add_child(model)
	model.wary = "calm" not in _args
	_beats = 0
	_dress(model, "night" in _args)
	return model


func _dress(model: Node3D, night: bool) -> void:
	model.dress(night)
	if "flat" in _args:
		model.paint(&"cutout", Vector4(0.02, 0.17, 0.85, 1.0))
	for pair: String in _text("tune", "").split(";", false):
		var value := pair.get_slice(":", 1).split_floats(",")
		var setting: Variant = value[0]
		if value.size() == 2:
			setting = Vector2(value[0], value[1])
		elif value.size() == 3:
			setting = Vector3(value[0], value[1], value[2])
		elif value.size() == 4:
			setting = Vector4(value[0], value[1], value[2], value[3])
		model.paint(StringName(pair.get_slice(":", 0)), setting)


# Runs a model through an act: a moment at rest first, so the way in shows as well.
func _play(model: Node3D, act: String, ticks: int) -> void:
	var angle := deg_to_rad(float(_text("aim", "0")))
	model.aim = Vector2(cos(angle) * float(_text("side", "1")), -sin(angle))
	var pace: Vector2 = PACES[act]
	if act in ["lunge", "dash"]:
		pace = model.aim * pace.x
	if "pace" in _args:
		var given := _numbers("pace", "0,0")
		pace = Vector2(given[0], given[1])
	if act == "flung" and model._act == Model.Act.FLUNG:
		pace.y += model.figure.since * 60.0
	if "lain" in _args:
		model.lain = 1.0
		model.rises = -pace.y if "pace" not in _args else 0.0
		model.risen = model.rises * STEP
		pace = pace if "pace" in _args else model.aim * absf(pace.x)
		model.rotation.x = Gore.Actors.LEAN
		model.scale = Vector3.ONE * Gore.Actors.TALLER
	model.pace = pace
	model.tossed = 1.0 if pace.x >= 0.0 else -1.0
	model.gust.x = float(_text("gust", "0"))
	model.veer = model.gust.x * 0.6
	model.windup = float(_text("windup", "0"))
	model.strain = float(_text("strain", "-1"))
	model._charge = maxf(0.0, model.strain)
	if _args.has("blow"):
		model.blow = Vector2.from_angle(-deg_to_rad(float(_args["blow"])))
	model.hum = float(_text("hum", "0"))
	model.beam = 1.0 if act == "lunge" and model.hum > 0.0 else 0.0
	model.arm = float(_text("hail", "0"))
	model.undead = "undead" in _args
	model.rear = float(_text("rear", "0"))
	if model.undead or "unarmed" in _args:
		model.figure.armed = 0.0
	if model.bro >= 0:
		var kit := Array(_text("kit", "").split("+", false)).map(func(perk: String) -> int: return Perks.Perk[perk])
		model.equip(kit, Perks.Perk.TWIN in kit and model.figure.armed > 0.0)
	var caught := act in ["catch", "sent"]
	if act == "squash" and model._act == Model.Act.SQUASH:
		model._rising = clampf(1.0 - (Fighter.SQUASH_TIME - model.figure.since) / Model.POPS, 0.0, 1.0)
	model.figure.footed = "air" not in _args
	model.figure.let_go = float(_text("left", "1"))
	_floor.visible = "lain" not in _args and act in ["idle", "run", "slide", "land", "win", "perch", "kneel", "boast", "sulk", "pull", "daze", "squash"] or caught and model.figure.footed or (
		"lain" not in _args and act == "lunge" and is_zero_approx(model.aim.y))
	# Half a hitbox and half a block away, on the side the fighter holds or has just left.
	_wall.visible = act in ["cling", "kick"] or "wall" in _args
	if act != "kick" or model.figure.since > 1.0 or model._act != Model.Act.KICK:
		_left_wall = 0.0
	if act in ["cling", "kick"] or "wall" in _args:
		model.wall = -signf(float(_text("side", "1")))
	if act == "land" and model._act != Model.Act.LAND:
		model.figure.thud = 1.0
	_left_wall += pace.x * STEP * ticks if act == "kick" else 0.0
	# Like the rock in the game, it starts behind the fighters.
	_wall.position = Vector3(model.wall * (0.139 + 1.5) - _left_wall, 0, -1.8)
	for i: int in ticks:
		if "wall" in _args:
			model._unhanded = 0.0 if act == "cling" else model._unhanded + STEP
		if "fire" in _args and i == ticks - int(_text("fire", "1")):
			model.fire()
		if "throw" in _args and i == ticks - int(_text("throw", "1")):
			model.throw()
		if "slash" in _args and act != _text("from", "idle"):
			var cut := _numbers("slash", "0,10")
			_slash(model, _beats - cut[0], cut[1])
			_beats += 1
		if "empty" in _args and act != _text("from", "idle"):
			_put_out(model, (_beats - float(_args["empty"])) * STEP)
			_beats += 1
		if "robbed" in _args and act != _text("from", "idle"):
			var hit := _numbers("robbed", "0,-1")
			_rob(model, (_beats - hit[0]) * STEP, hit[1])
			_beats += 1
		if "call" in _args:
			var wish := _numbers("call", "0,200,-40")
			_call_in(model, _beats - wish[0] if act != _text("from", "idle") else -1.0, Vector2(wish[1], wish[2]))
			_beats += 1 if act != _text("from", "idle") else 0
		model.perform(Model.Act.CATCH if caught else Model.Act[act.to_upper()], STEP, pace * STEP)
	# Like in the game, a caught shot is in front of the body and behind the hands.
	_ball.visible = caught and model.figure.let_go > 0.0
	if caught:
		model.paint(&"fore", 1.0)
		var near := 1.0 - 0.4 / _camera.position.z
		var spot: Vector3 = model.position + Vector3(model.aim.x, -model.aim.y, 0) * Model.Physique.CAUGHT + Vector3(0, 0.37, 0)
		_ball.scale = Vector3(1, 1, 0.1) * 0.23 * near
		_ball.position = _camera.position + (spot - _camera.position) * near


# "tick" is how long ago the slash began, and the arm comes back once it's over.
func _slash(model: Node3D, tick: float, ticks: float) -> void:
	model.swipe = tick / ticks if tick >= 0.0 and tick <= ticks else -1.0
	model._spent = maxf(0.0, 1.0 + (Sword.REST - tick * STEP) / Model.SPENT) if tick > ticks else 0.0


# "t" is how many seconds ago his beam went out.
func _put_out(model: Node3D, t: float) -> void:
	model._outs = maxf(0.0, t)
	model._left = maxf(0.0, Sword.OUT_TIME - t) if t >= 0.0 else 0.0
	model._long = 0.0 if model._left > 0.0 else 1.0


# "t" is how many seconds ago that was. The sword flies off over whoever did it, about like in a match.
func _rob(model: Node3D, t: float, push: float) -> void:
	if t >= 0.0:
		model.figure.armed = 0.0
		model._robbed = t
		model._shoved = Vector2(push, 0)
		model._gone = Vector2(-push * 280.0, 1000.0 * t - 720.0) * t + Vector2(0, -14)


# "tick" is how long he has been calling a sword that was "from" there. It shakes, comes flying, and stops where he has it.
func _call_in(model: Node3D, tick: float, from: Vector2) -> void:
	var twin := "TWIN" in _text("kit", "")
	var way := from.normalized()
	var far := from.length() - 48.0
	# It sets out at 450 px/s and gets to 1100 within 0.197 s.
	var needs := 0.15 + ((sqrt(202500.0 + 6600.0 * far) - 450.0) / 3300.0 if far < 152.7 else 0.197 + (far - 152.7) / 1100.0)
	var there := ceilf(needs / STEP)
	var got := tick >= there
	model.figure.armed = 1.0 if twin or got else 0.0
	var kit := Array(_text("kit", "").split("+", false)).map(func(perk: String) -> int: return Perks.Perk[perk])
	model.equip(kit, twin and got)
	if _stray == null or _stray.get_meta("player") != model.player:
		if _stray:
			_stray.queue_free()
		_stray = _sword(Roster.LIST[maxi(model.bro, 0)].hilt, Roster.INKS[model.player])
		_stray.set_meta("player", model.player)
	_stray.visible = not got
	var free := tick * STEP - 0.15
	var went := 0.0 if free < 0.0 else (450.0 + 1650.0 * free) * free if free < 0.197 else 152.7 + 1100.0 * (free - 0.197)
	var left := way * (far + 48.0 - went)
	var shaken := clampf(tick * STEP / 0.15, 0.0, 1.0) if free < 0.0 else 0.0
	var point := Basis(Vector3.BACK, atan2(-way.y, way.x) + 0.12 * shaken * sin(tick * 1.2))
	var rise := 28.0 * (1.0 - smoothstep(48.0, 160.0, left.length()))
	var spot := Vector3(left.x, rise - left.y, 0) / 43.2 + Vector3(0, 0.37, 0)
	if "lain" in _args:
		spot = Vector3(left.x, -left.y, 43.2) / 43.2 * Gore.Actors.TALLER + Vector3(0, 0.55, 0)
	_stray.transform = Transform3D(point, model.position + spot - point.x * 0.21)
	if got:
		model.seize((tick - there) * STEP, from)
	elif tick >= 0.0:
		model.beckon(tick * STEP, way * maxf(left.length(), 120.0) + Vector2(0, 28), shaken, maxf(free, -1.0) if free >= 0.0 else -1.0)
		model.aim = way


func _grid() -> Image:
	var acts := _text("acts", "idle,run,leap").split(",")
	var who := _numbers("who", "0,1,2,3")
	var cell := _size("cell", "360x360")
	var sheet := Image.create(cell.x * who.size(), cell.y * acts.size(), false, Image.FORMAT_RGBA8)
	_aim_at(cell, float(_text("ppu", "210")), Vector3(0, 0.62, 0))
	for column: int in who.size():
		var model := _enter(int(who[column]), int(_text("power", "0")))
		for line: int in acts.size():
			_play(model, "idle", 30)
			_play(model, acts[line], int(_text("ticks", "24")))
			sheet.blit_rect(await _snap(), Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * column, cell.y * line))
		model.free()
	return sheet


func _suits() -> Image:
	var acts := _text("acts", "idle").split(",")
	var who := _numbers("who", "0,1,2,3")
	var heroes := _numbers("heroes", "0,1,2,3,4,5,6,7,8")
	var cell := _size("cell", "240x260")
	var sheet := Image.create(cell.x * heroes.size(), cell.y * acts.size() * who.size(), false, Image.FORMAT_RGBA8)
	_aim_at(cell, float(_text("ppu", "150")), Vector3(0, 0.66, 0))
	for column: int in heroes.size():
		for actor: int in who.size():
			var model := _enter(int(who[actor]), int(heroes[column]))
			if "saddle" in _args:
				var seat := _numbers("saddle", "")
				model.figure.saddle = Vector3(seat[0], seat[1], seat[2])
			for line: int in acts.size():
				_play(model, "idle", 30)
				_play(model, acts[line], int(_text("ticks", "24")))
				sheet.blit_rect(await _snap(), Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * column, cell.y * (actor * acts.size() + line)))
			model.free()
	return sheet


func _strip() -> Image:
	var acts := _text("acts", "run").split(",")
	var who := _numbers("who", "0")
	var count := int(_text("count", "8"))
	var cell := _size("cell", "240x240")
	var sheet := Image.create(cell.x * count, cell.y * acts.size() * who.size(), false, Image.FORMAT_RGBA8)
	_aim_at(cell, float(_text("ppu", "140")), Vector3(0, 0.60, 0))
	for actor: int in who.size():
		var model := _enter(int(who[actor]), int(_text("power", "0")))
		for line: int in acts.size():
			_play(model, _text("from", "idle"), 40)
			_beats = 0
			_play(model, acts[line], int(_text("ticks", "1")))
			for moment: int in count:
				var at := Vector2i(cell.x * moment, cell.y * (actor * acts.size() + line))
				sheet.blit_rect(await _snap(), Rect2i(Vector2i.ZERO, cell), at)
				_play(model, acts[line], int(_text("every", "2")))
		model.free()
	return sheet


# How far they draw back for a throw. The columns are how much of that is behind them, from 0 to 1, and after those come the
# ticks since they let go.
func _winds() -> Image:
	var acts := _text("acts", "idle").split(",")
	var who := _numbers("who", "0,1,2,3")
	var strains := _numbers("strains", "0,0.15,0.3,0.5,0.75,1")
	var after := _numbers("after", "1,3,6,12")
	var cell := _size("cell", "190x180")
	var sheet := Image.create(cell.x * (strains.size() + after.size()), cell.y * acts.size() * who.size(), false, Image.FORMAT_RGBA8)
	# As far in front of everything as in a match, because their light goes behind them.
	_aim_at(cell, float(_text("ppu", "80")), Vector3(0, 0.75, Actors.AHEAD))
	for row: int in who.size() * acts.size():
		var model := _enter(int(who[floori(row / float(acts.size()))]))
		model.position.z = Actors.AHEAD
		model.put_back(Actors.BACK)
		var act := acts[row % acts.size()]
		_args.merge({"windup": "0", "strain": "-1"}, true)
		_play(model, act, 30)
		for column: int in strains.size() + after.size():
			var left := column - strains.size()
			if left < 0:
				_args.merge({"windup": "1", "strain": str(strains[column])}, true)
			elif left == 0:
				_args.merge({"windup": "0", "strain": "-1"}, true)
				model.throw()
				model.figure.armed = 0.0
			_play(model, act, 5 if left < 0 else int(after[left] - (after[left - 1] if left else 0.0)))
			sheet.blit_rect(await _snap(), Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * column, cell.y * row))
		model.free()
	return sheet


func _kits() -> Image:
	var acts := _text("acts", "idle,run,leap,idle:1,idle:3,idle:5,idle:8").split(",")
	var kits := _text("kits", ",DOUBLE,TWIN,GIANT,SPLIT,HOOK,BOUNCE,PIERCE,BLAST").split(",")
	var cell := _size("cell", "260x260")
	var sheet := Image.create(cell.x * kits.size(), cell.y * acts.size(), false, Image.FORMAT_RGBA8)
	_aim_at(cell, float(_text("ppu", "100")), Vector3(0, 0.80, 0))
	for column: int in kits.size():
		_args["kit"] = kits[column]
		var model := _enter(int(_text("who", "0")))
		for line: int in acts.size():
			var act := acts[line].get_slice(":", 0)
			_play(model, "idle", 30)
			_play(model, act, int(_text("ticks", "24")))
			if ":" in acts[line]:
				for tick: int in int(acts[line].get_slice(":", 1)) + 1:
					_slash(model, tick, SLASH)
					_play(model, act, 1)
			sheet.blit_rect(await _snap(), Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * column, cell.y * line))
			_slash(model, -1.0, SLASH)
		model.free()
	return sheet


func _film() -> Image:
	var frame := _size("cell", "1280x720")
	var ppu := float(_text("ppu", "300"))
	var folder := _text("frames", "")
	var every := int(_text("every", "14"))
	var who := int(_text("who", "1"))
	var model := _enter(who)
	var hilt: int = Roster.LIST[model.bro].hilt
	# The place where his hands will hold the sword once he has thrown it.
	model.aim = Vector2.RIGHT
	_play(model, "pull", 24)
	var held: Transform3D = model.hilt()
	_play(model, "idle", 60)
	var goal := 0.0
	var long := 0
	for beat: Array in STORY:
		goal += beat[2] * STEP * beat[1]
		long += beat[1]
	var stuck := Transform3D(held.basis, held.origin + Vector3(goal, 0, 0))
	_scenery(stuck.origin.x + Hilts.REACH * 0.6)
	var mine := _sword(hilt, Roster.INKS[who])
	var theirs := _sword(Hilts.PATROL, Roster.INKS[2 if who != 2 else 0])
	var small := frame / 4
	var sheet := Image.create(small.x * 8, small.y * ceili(ceilf(float(long) / every) / 8.0), false, Image.FORMAT_RGBA8)
	var looks := 0.4
	var high := 0.0
	var close := 1.0
	var number := 0
	var rise := 0.0
	var from := Transform3D.IDENTITY
	for beat: Array in STORY:
		var act: int = Model.Act[beat[0].to_upper()]
		var more: Dictionary = beat[3]
		rise = more.get("jump", rise)
		model.aim = Vector2.from_angle(-deg_to_rad(more.get("slash", 0.0)))
		if "throw" in more:
			from = Transform3D(model.hilt().basis, model.position + model.hilt().origin)
			model.throw()
			model.figure.armed = 0.0
		if "found" in more:
			model.figure.armed = 1.0
			mine.visible = false
		if beat[0] == "land":
			model.figure.thud = 1.0
		var middle: float = model.position.x + beat[2] * STEP * beat[1] * 0.5
		for tick: int in beat[1]:
			if model.position.y > 0.0 or rise > 0.0:
				rise -= 51.0 * STEP
				model.position.y = maxf(model.position.y + rise * STEP, 0.0)
			model.position.x += beat[2] * STEP
			model.pace = Vector2(beat[2], -rise if model.position.y > 0.0 else 0.0)
			model.windup = clampf(tick / 14.0, 0.0, 1.0) if "wind" in more else 0.0
			_slash(model, tick if "slash" in more else -1, SLASH)
			model.perform(act, STEP, model.pace * STEP)
			theirs.visible = "duck" in more
			theirs.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(middle + 0.3 + (beat[1] * 0.5 - tick) * FLIGHT * STEP, 1.02, 0.1))
			if "throw" in more:
				var way := stuck.origin - from.origin
				var gone := minf(tick * STEP * FLIGHT / way.length(), 1.0)
				var shiver := 0.16 * exp(-0.25 * maxf(0.0, tick - way.length() / FLIGHT * 60.0)) * sin(tick * 1.6) if gone >= 1.0 else 0.0
				var line := Basis(Vector3.BACK, atan2(way.y, way.x))
				mine.visible = true
				mine.transform = Transform3D(line.slerp(stuck.basis.orthonormalized(), gone) * Basis(Vector3.BACK, shiver), from.origin + way * gone)
			looks = lerpf(looks, model.position.x + (1.7 if "throw" in more else 0.4), 0.12)
			high = lerpf(high, model.position.y * 0.8, 0.25)
			close = lerpf(close, WIDE if "wide" in more else 1.0, 0.08)
			_aim_at(frame, ppu * close, Vector3(looks, 1.05 / close + high, 0))
			var shot := await _snap()
			shot.convert(Image.FORMAT_RGB8)
			if folder:
				shot.save_jpg(folder.path_join("%d.jpg" % number), 0.94)
			if number % every == 0:
				@warning_ignore("integer_division")
				var cell := Vector2i(number / every % 8, number / every / 8)
				shot.resize(small.x, small.y, Image.INTERPOLATE_LANCZOS)
				shot.convert(Image.FORMAT_RGBA8)
				sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, small), cell * small)
			number += 1
	return sheet


func _presses() -> Image:
	var names := _text("scenes", "slash,throw,clash").split(",")
	var bros := _numbers("bros", "2,0,1,3")
	var count := int(_text("count", "10"))
	var cell := _size("cell", "200x150")
	var sheet := Image.create(cell.x * count, cell.y * names.size() * bros.size(), false, Image.FORMAT_RGBA8)
	# From as far away as in a match.
	_camera.fov = 8.0
	for row: int in names.size() * bros.size():
		@warning_ignore("integer_division")
		var name := names[row / bros.size()]
		var scene: Array = PRESSES[name]
		var place := row % bros.size()
		var pictures := await _duel(scene[0], scene[1], [int(bros[place]), int(bros[(place + 1) % bros.size()])], count, cell, "+" in name)
		for i: int in pictures.size():
			sheet.blit_rect(pictures[i], Rect2i(Vector2i.ZERO, cell), cell * Vector2i(i, row))
	return sheet


# Two of them on a long floor, this far apart and facing each other, and one picture a tick once the last button is pressed. The camera
# goes along with the first one if he's on the move.
func _duel(apart: float, tape: Array, bros: Array[int], count: int, cell: Vector2i, moving: bool) -> Array[Image]:
	var inputs := Controls.new()
	var rules := Arena.Rules.new()
	rules.swords = true
	rules.disarms = false
	rules.worlds = 0
	rules.perks = 0
	rules.tilt = Arena.Rules.Tilt.NEVER
	rules.swing = Arena.Rules.Swing[_text("swing", "free").to_upper()]
	for id: int in 2:
		inputs.seats[id].assign(id)
	var game := Series.new(inputs, 57, Series.Mode.LAST, rules)
	var stage: GDScript = load("res://tests/stage.gd")
	stage.room(game.arena)
	stage.rock(game.arena, Vector2(240, stage.FLOOR), Vector2(1040, stage.FLOOR + 24))
	for tick: int in 68:
		game.step(STEP)
		inputs.end_tick()
	game.swords.clear()
	var kit := Array(_text("kit", "").split("+", false)).map(func(perk: String) -> int: return Perks.Perk[perk])
	var models: Array[Node3D] = []
	var loose: Array[Node3D] = []
	for id: int in 2:
		var body := Fighter.new(id, game.side_of(id), stage.MIDDLE + Vector2((id - 0.5) * apart, 0), game.arena)
		body.entry = 0.0
		if kit:
			body.kit = kit
			var perks := Perks.new()
			perks._fit(body.sword, kit)
			if Perks.Perk.TWIN in kit:
				body.other = Sword.new(id, game.arena)
				perks._fit(body.other, kit)
		game.fighters[id] = body
		game.swords.append(body.sword)
		models.append(_enter(id, 0, bros[id]))
		loose.append(_sword(Roster.LIST[bros[id]].hilt, Roster.INKS[id]))
		inputs.seats[id].aim = Vector2(1 - 2 * id, 0)
		body.shielded = id == int(_text("shielded", "-1"))
	if apart > 100.0:
		inputs.seats[0].aim = Vector2.from_angle(-deg_to_rad(float(_text("aim", "0"))))
	if tape.any(func(press: Array) -> bool: return press[0] is Array):
		# He has thrown it already.
		var sword := game.fighters[0].sword
		sword.state = Sword.State.STUCK
		sword.thrown = true
		sword.pos = game.fighters[0].center() + Vector2(170, -30)
		sword.way = Vector2.RIGHT
	var follow := int(_text("follow", "-1"))
	var both := apart < 100.0 and not moving
	var middle := Vector3((0.0 if both else -apart * 0.5) / Model.UNIT, 0.8, 0) + Vector3(float(_text("over", "0")), 0, 0)
	_aim_at(cell, float(_text("ppu", "72")), middle)
	_floor.visible = true
	_wall.visible = false
	var heard := {}
	var now := [-60]
	game.event.connect(func(kind: StringName, who: int, whom: int, _at: Vector2, _value: int) -> void:
		heard.get_or_add(kind, now[0])
		if kind == &"burst":
			models[whom].spare()
			models[who].deny())
	var left := tape.duplicate()
	var held := []
	var pictures: Array[Image] = []
	var last: Image
	var since := 0
	while pictures.size() < count and now[0] < 400:
		for press: Array in left.duplicate():
			var due: int = press[0] if press[0] is int else heard.get(StringName(press[0][0]), 999) + press[0][1]
			if now[0] >= due:
				left.erase(press)
				inputs.seats[press[1]].button(press[2], true)
				held.append([now[0] + (press[3] if press.size() > 3 else 0), press[1], press[2]])
				if not left:
					pictures.append(last)
		for press: Array in held.duplicate():
			if now[0] >= press[0]:
				held.erase(press)
				inputs.seats[press[1]].button(press[2], false)
		# Like in a match, nothing on the screen moves while the game stands still.
		var frozen := game.freeze > 0.0001
		game.step(STEP)
		inputs.end_tick()
		for id: int in 0 if frozen else 2:
			_stand(models[id], loose[id], game.fighters[id], stage.MIDDLE)
		if follow >= 0:
			var there: Vector2 = game.fighters[follow].pos - stage.MIDDLE
			_aim_at(cell, float(_text("ppu", "72")), Vector3(there.x / Model.UNIT, 0.8 - there.y / Model.UNIT, 0))
		elif left or moving:
			var from: Vector2 = stage.MIDDLE - Vector2(apart * 0.5, 0)
			var gone := game.fighters[0].pos - from
			if both:
				gone = (game.fighters[0].pos + game.fighters[1].pos) * 0.5 - from - Vector2(apart * 0.5, 0)
			_aim_at(cell, float(_text("ppu", "72")), middle + Vector3(gone.x, -gone.y, 0) / Model.UNIT)
		last = await _snap()
		if not left and pictures.size() < count:
			if since % int(_text("every", "1")) == 0:
				pictures.append(last)
			since += 1
		now[0] += 1
	for id: int in 2:
		models[id].free()
		loose[id].free()
	return pictures


# Where they are in a match, the second one behind the first, and their sword once it's out of their hand.
func _stand(model: Node3D, loose: Node3D, body: Fighter, from: Vector2) -> void:
	var size: float = Gore.Actors.SIZE
	var at := body.pos - from
	model.scale = Vector3.ONE * size
	model.position = Vector3(at.x, body.settle * (size - 1.0) - at.y, 0) / Model.UNIT
	if &"pixel" in model:
		model.pixel = Basis.IDENTITY / (Model.UNIT * size)
	model.pose(body, STEP)
	var eye := _camera.position
	var share := 1.0 - (Gore.Actors.AHEAD + (1 - body.id) * Gore.Actors.APART) / eye.z
	model.position = eye.lerp(model.position, share)
	model.scale *= share
	loose.visible = not body.sword.in_hand()
	var hilt := body.sword.pos - body.sword.way * (Hilts.REACH * Model.UNIT * size * 0.5) - from
	loose.transform = Transform3D(Basis(Vector3.BACK, -body.sword.way.angle()) * size, Vector3(hilt.x, -hilt.y, 0) / Model.UNIT)


# A sword without anybody: the transform is where the light starts.
func _sword(hilt: int, ink: Color) -> Node3D:
	var sword := Node3D.new()
	var handle := Hilts.build(hilt)
	handle.transform = Hilts.mouth(hilt).inverse()
	sword.add_child(handle)
	sword.add_child(Hilts.beam(ink))
	sword.visible = false
	_view.add_child(sword)
	return sword


# All hilts side by side, with a bit of the light that comes out of them.
func _hilts() -> Image:
	var size := _size("cell", "1200x700")
	_aim_at(size, float(_text("ppu", "1400")), Vector3(0, -0.02, 0))
	for kind: int in 4:
		var sword := _sword(kind, Roster.INKS[kind])
		sword.visible = true
		sword.transform = Transform3D(Basis(Vector3.BACK, PI / 2), Vector3((kind - 1.5) * 0.2, 0.06, 0))
	return await _snap()


# The rock he throws it into, and others far behind that show how fast he runs.
func _scenery(wall: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var rocks := [[Vector3(wall + 0.9, 0.55, -1.2), Vector3(1.8, 1.1, 3.0), Color("f08a4e")], [Vector3(wall + 1.0, 1.12, -1.2), Vector3(1.9, 0.08, 3.1), Color("ffb469")]]
	for i: int in 22:
		var far := -7.0 if i % 2 else -18.0
		var tall := dice.randf_range(1.0, 3.4) * (1.0 if i % 2 else 1.9)
		rocks.append([Vector3(i * 2.6 - 14.0, tall * 0.5 - 0.6, far), Vector3(dice.randf_range(1.6, 3.4), tall, 2.0), Color("f4b98d") if i % 2 else Color("e9cdb8")])
	for i: int in 26:
		rocks.append([Vector3(i * 1.3 - 8.0 + dice.randf(), -0.12 - dice.randf() * 0.7, 1.5), Vector3(dice.randf_range(0.2, 0.9), dice.randf_range(0.05, 0.12), 0.04), Color("e58a3f")])
	for rock: Array in rocks:
		var block := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = rock[1]
		block.mesh = box
		block.position = rock[0]
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = rock[2]
		block.material_override = paint
		_view.add_child(block)


func _chain() -> Image:
	var ticks := PackedStringArray()
	for link: String in _text("acts", "tuck:17,boots:6,perch:5,launch:8").split(","):
		for tick: int in int(link.get_slice(":", 1)):
			ticks.append(link.get_slice(":", 0))
	var who := _numbers("who", "0,1,2,3")
	var every := int(_text("every", "3"))
	var cell := _size("cell", "150x190")
	var sheet := Image.create(cell.x * ceili(float(ticks.size()) / every), cell.y * who.size(), false, Image.FORMAT_RGBA8)
	_aim_at(cell, float(_text("ppu", "74")), Vector3(0, 0.62, 0))
	var punch := -1 if "hum" in _args else ticks.find("lunge")
	var wait := roundi(Fighter.WINDUP_TIME / STEP)
	for actor: int in who.size():
		var model := _enter(int(who[actor]), int(_text("power", "0")))
		_play(model, _text("from", "idle"), 40)
		for tick: int in ticks.size():
			if ticks[tick] == "catch":
				_args["left"] = str((ticks.count("catch") + ticks.find("catch") - tick) * STEP)
			elif ticks[tick] == "sent":
				_args["left"] = str((ticks.find("sent") - tick) * STEP - 0.0001)
			if punch >= 0:
				_args["windup"] = str(clampf(1.0 - float(punch - tick - 1) / wait, 0.0, 1.0) if tick < punch else 0.0)
			_play(model, ticks[tick], 1)
			if tick % every == 0:
				sheet.blit_rect(await _snap(), Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * (tick / every), cell.y * actor))
		model.free()
	return sheet


func _lineup() -> Image:
	var acts := _text("acts", "run,leap,idle,dash").split(",")
	var who := _numbers("who", "0,1,2,3")
	var size := _size("cell", "1600x560")
	var gap := float(_text("gap", "1.75"))
	_aim_at(size, float(_text("ppu", "220")), Vector3(0, 0.72, 0))
	for i: int in who.size():
		var model := _enter(int(who[i]), int(_text("power", "0")))
		model.position.x = (i - (who.size() - 1) * 0.5) * gap
		_play(model, "idle", 30)
		_play(model, acts[i % acts.size()], int(_text("ticks", "24")))
	_floor.visible = true
	return await _snap()


func _aims() -> Image:
	var acts := _text("acts", "idle,run").split(",")
	var who := _numbers("who", "0")
	var angles := _numbers("aims", "85,45,0,-45,-85")
	var cell := _size("cell", "300x260")
	var sheet := Image.create(cell.x * angles.size(), cell.y * acts.size() * who.size(), false, Image.FORMAT_RGBA8)
	_aim_at(cell, float(_text("ppu", "150")), Vector3(0, 0.62, 0))
	for actor: int in who.size():
		var model := _enter(int(who[actor]), int(_text("power", "0")))
		for line: int in acts.size():
			for column: int in angles.size():
				_args["aim"] = str(angles[column])
				_play(model, "idle", 30)
				_beats = 0
				_play(model, acts[line], int(_text("ticks", "24")))
				var at := Vector2i(cell.x * column, cell.y * (actor * acts.size() + line))
				sheet.blit_rect(await _snap(), Rect2i(Vector2i.ZERO, cell), at)
		model.free()
	return sheet


func _graves() -> Image:
	var who := _numbers("who", "0,1,2,3")
	var angles := _numbers("aims", "90,50,20,130,160,-50")
	var cell := _size("cell", "200x200")
	var sheet := Image.create(cell.x * angles.size(), cell.y * who.size(), false, Image.FORMAT_RGBA8)
	_wall.visible = false
	for actor: int in who.size():
		var model := _enter(int(who[actor]))
		for column: int in angles.size():
			var angle := deg_to_rad(angles[column])
			var down := -1.0 if angle < 0.0 else 1.0
			_floor.visible = down > 0.0
			_aim_at(cell, float(_text("ppu", "150")), Vector3(0, 0.45 * down, 0))
			for tick: int in 30:
				var since := maxf(0.01, float(_text("since", "0.5")) + (tick - 29) * STEP)
				model.point(Vector2(cos(angle), -sin(angle)), since, down, STEP)
			sheet.blit_rect(await _snap(), Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * column, cell.y * actor))
		model.free()
	return sheet


# Real play size, where a fighter is 45 to 80 pixels tall, against everything they have to stand
# out from.
func _sizes() -> Image:
	var acts := _text("acts", "idle,run,leap").split(",")
	var who := _numbers("who", "0,1,2,3")
	var skies := _text("skies", "45e0e7,ef869f,fbdb9d,a822a9,4b0daf").split(",")
	var days := skies.size() - int(_text("dark", "2"))
	var scales := _numbers("ppus", "38,52,66")
	var cell := _size("cell", "120x110")
	var across := acts.size() * scales.size()
	var sheet := Image.create(cell.x * across, cell.y * skies.size() * who.size(), false, Image.FORMAT_RGBA8)
	for actor: int in who.size():
		var model := _enter(int(who[actor]), int(_text("power", "0")))
		for block: int in scales.size():
			_aim_at(cell, scales[block], Vector3(0, 0.62, 0))
			for line: int in acts.size():
				_play(model, "idle", 30)
				_play(model, acts[line], int(_text("ticks", "24")))
				_floor.visible = false
				for row: int in skies.size():
					_sky.background_color = Color(skies[row])
					_dress(model, row >= days)
					if model.undead:
						model._unearth(true)
					var at := Vector2i(cell.x * (block * acts.size() + line), cell.y * (actor * skies.size() + row))
					sheet.blit_rect(await _snap(), Rect2i(Vector2i.ZERO, cell), at)
		model.free()
	return sheet


func _ko() -> Image:
	var who := _numbers("who", "0,1,2,3")
	var times := _numbers("times", "0.05,0.12,0.25,0.45,0.8,1.4")
	var cell := _size("cell", "300x300")
	var ppu := float(_text("ppu", "43"))
	var night := "night" in _args
	var styles := _text("style", "").to_upper().split(",", false)
	var heroes := _numbers("power", "0")
	var bros := _numbers("bros", _text("bro", "-1"))
	var high := float(_text("high", "0"))
	var sheet := Image.create(cell.x * times.size(), cell.y * who.size(), false, Image.FORMAT_RGBA8)
	_floor.visible = false
	_wall.visible = false
	for actor: int in who.size():
		var arena := Arena.new(int(_text("seed", "108")) + actor, 4)
		var stand := arena.spawns[0]
		for spawn: Vector2 in arena.spawns:
			if (spawn - Vector2(640, 420)).length() < (stand - Vector2(640, 420)).length():
				stand = spawn
		var scenery := Node3D.new()
		_view.add_child(scenery)
		for panel: Arena.Platform in arena.platforms:
			_block(scenery, Rect2(panel.left(), panel.pos.y, panel.width, maxf(4.0, panel.depth)))
		_rock(scenery, arena, Rect2(stand, Vector2.ZERO).grow_individual(cell.x, cell.y, cell.x, cell.y))
		var body := Fighter.new(int(who[actor]), 0, stand - Vector2(0, high), arena)
		body.entry = 0.0
		body.protection = 0.0
		body.power = int(heroes[actor % heroes.size()])
		body.facing = float(_text("side", "1"))
		body.aim = Vector2(body.facing, 0)
		body.ground = null if high > 0.0 else body._perch
		var zoom := ppu / 32.0
		var aside := _numbers("shift", "40,-30")
		var middle := body.center() + Vector2(aside[0], aside[1] if aside.size() > 1 else -30.0)
		arena.view = Transform2D(0, Vector2(zoom, zoom), 0, Vector2(640, 392) - middle * zoom)
		_aim_at(cell, ppu, Vector3(middle.x, -middle.y, 0) / 32.0)
		# The stage hangs its platforms two units behind the fight, sized to match.
		scenery.scale = Vector3.ONE * (1.0 + 2.0 / _camera.position.z)
		scenery.position = _camera.position * (1.0 - scenery.scale.x)
		var model := _enter(int(who[actor]), body.power, int(bros[actor % bros.size()]))
		model.paint(&"screen", float(cell.y))
		var gore := Gore.new()
		_view.add_child(gore)
		gore.reset(arena)
		gore.dress(night)
		if styles:
			gore.forced = Gore.Wreck.Style.keys().find(styles[actor % styles.size()])
		var angle := deg_to_rad(float(_text("shot-at", "0")))
		body.velocity = Vector2(float(_text("speed", "0")), 0)
		var ticks := -30
		for column: int in times.size():
			while ticks < roundi(times[column] * 60.0):
				if ticks == 0:
					body.hp = 0
					body.ko_how = StringName(_text("how", ""))
					body.impact = Vector2.DOWN if gore.forced in [Gore.Wreck.Style.STOMP, Gore.Wreck.Style.PANCAKE] else Vector2(cos(angle), -sin(angle))
				model.scale = Vector3.ONE * Gore.Actors.SIZE
				model.position = Vector3(body.pos.x, -body.pos.y, 0) / 32.0
				model.pose(body, STEP)
				gore.tick(STEP)
				gore.line_up(_camera.position)
				ticks += 1
			sheet.blit_rect(await _snap(), Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * column, cell.y * actor))
		model.free()
		gore.free()
		scenery.free()
	return sheet


func _heads() -> Image:
	var who := _numbers("who", "0,1,2,3")
	var cell := _size("cell", "240x240")
	var sheet := Image.create(cell.x * HEADS.size(), cell.y * who.size(), false, Image.FORMAT_RGBA8)
	_aim_at(cell, float(_text("ppu", "150")), Vector3(0, 0.12, 0))
	_wall.visible = false
	# The floor, under a ball instead of a pair of feet.
	_floor.position.y = -2.0 - Head.RADIUS / 32.0
	var arena := Arena.new(108, 4)
	for actor: int in who.size():
		for column: int in HEADS.size():
			var body := Fighter.new(int(who[actor]), 0, arena.spawns[0], arena)
			body.entry = 0.0
			var model := _enter(int(who[actor]), int(_text("power", "0")))
			model.scale = Vector3.ONE * Gore.Actors.SIZE
			for tick: int in 20:
				model.pose(body, STEP)
			body.hp = 0
			body.head = Head.new(body.center(), Vector2.RIGHT, 1.0, arena)
			body.head.tumbling = false
			for key: String in HEADS[column]:
				body.head.set(key, HEADS[column][key])
			if body.head.grounded:
				body.head.velocity = Vector2.ZERO
			for tick: int in 24:
				body.head.pos += body.head.velocity * STEP
				model.pose(body, STEP)
			_floor.visible = body.head.grounded
			sheet.blit_rect(await _snap(), Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * column, cell.y * actor))
			model.free()
	return sheet


func _arms() -> Image:
	var who := _numbers("who", "0,1,2,3")
	var cell := _size("cell", "200x200")
	var sheet := Image.create(cell.x * 6, cell.y * who.size(), false, Image.FORMAT_RGBA8)
	_aim_at(cell, float(_text("ppu", "100")), Vector3(0, 0.62, 0))
	_wall.visible = false
	var angle := deg_to_rad(float(_text("aim", "25")))
	var arena := Arena.new(108, 4)
	for actor: int in who.size():
		for column: int in 6:
			var body := Fighter.new(int(who[actor]), 0, arena.spawns[0], arena)
			body.entry = 0.0
			var model := _enter(int(who[actor]), int(_text("power", "0")))
			model.scale = Vector3.ONE * Gore.Actors.SIZE
			model.pose(body, STEP)
			body.hp = 0
			if column >= 3:
				body.head = Head.new(body.center(), Vector2.RIGHT, 1.0, arena)
				body.head.left = 4.0
				body.head.velocity = Vector2.ZERO
				body.head.grounded = true
				body.head.tumbling = false
			model.pose(body, STEP)
			for tick: int in 24:
				model.arm = 1.0
				model.hum = float(column % 3 > 0)
				model.beam = float(column % 3 > 1)
				model.mate = Vector2(cos(angle), -sin(angle))
				if body.head:
					model._carry_on(body.head, STEP)
				else:
					model._raise_dead(body, STEP)
				model._inner.visible = true
			_floor.position.y = -2.0 - (Head.RADIUS / 32.0 if body.head else 0.0)
			_floor.visible = true
			sheet.blit_rect(await _snap(), Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * column, cell.y * actor))
			model.free()
	return sheet


# The ground around there, a box for each unbroken stretch of a row.
func _rock(into: Node3D, arena: Arena, area: Rect2) -> void:
	var ground := arena.ground
	if not ground:
		return
	var low := Vector2i(((area.position - ground.origin) / ground.CELL).floor())
	var high := Vector2i(((area.end - ground.origin) / ground.CELL).ceil())
	for row: int in range(low.y, high.y):
		var from := low.x
		for column: int in range(low.x, high.x + 1):
			if column < high.x and ground.value(column, row):
				continue
			if column > from:
				_block(into, Rect2(ground.origin + Vector2(from, row) * ground.CELL, Vector2(column - from, 1) * ground.CELL))
			from = column + 1


func _block(into: Node3D, box: Rect2) -> void:
	var block := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(box.size.x, box.size.y, 60) / 32.0
	block.mesh = shape
	block.material_override = _floor.material_override
	block.position = Vector3(box.get_center().x, -box.get_center().y, -30) / 32.0
	into.add_child(block)


func _size(key: String, otherwise: String) -> Vector2i:
	var given := _text(key, otherwise).split("x")
	return Vector2i(int(given[0]), int(given[1]))
