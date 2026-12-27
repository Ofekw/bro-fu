extends "drive.gd"
## Plays a match like drive.gd and draws the ticks it's told to several times over, each time with something left
## out. tools\clutter.py runs it and compares the pictures: whatever goes when something is left out was its doing.
##
## --watch=6 prints where everyone and everything is, every so many ticks. That works without a screen too.
## --bros=0,0,0,0 says which bro from roster.gd each player is, and --band=always, unarmed or never when they have a line
## round them in their player's color.
## --plan=FILE says what to draw. Besides what tools\capture.py puts in one it has "draws", a list of
## {"tick":900, "without":["spray", "tags"], "raw":FILE, "still":FILE}. "raw" gets the picture at half size as plain
## RGB bytes and "still" gets all of it as a PNG.

const SCREEN := Vector2(1280, 720)
# Everything that can be left out by itself, and what draws it: a node, a list of them or the MultiMesh they show,
# as a path of properties that starts at Main. Anything that isn't in here goes by its path, so whatever is new can
# be left out at once: "stage.blows._puffs".
const THINGS := {
	"fighters": ["stage.actors"],
	"shots": ["stage.shots"],
	"swords": ["_blades", "stage.blades", "stage.swords", "stage.beacons"],
	"verdict": ["stage.verdict"],
	"prize": ["stage.traces._prize"],
	"gold": ["stage.traces._gold"],
	# What's left of the fallen.
	"spray": ["stage.gore._ropes.swarm", "stage.gore._drops.swarm"],
	"stains": ["stage.gore._mess"],
	"bodies": ["stage.gore.wrecks"],
	"keepsakes": ["stage.gore._scraps._swarm"],
	# What blows, shots and feet leave in the air.
	"dust": ["stage.blows._puffs"],
	"sparks": ["stage.blows._chips", "stage.traces._splinters"],
	"bursts": ["stage.blows._rays", "stage.blows._smacks", "stage.blows._stars"],
	"guards": ["stage.blows._plates", "stage.blows._blades"],
	"wakes": ["stage.blows._wakes", "stage.blows._ribbon"],
	"splinters": ["stage.blows._shards", "stage.blows._clods", "stage.blows._slabs", "stage.blows._ridges", "stage.blows._mounds"],
	"confetti": ["stage.blows._scraps", "stage.blows._hearts", "stage.blows._halves", "stage.blows._ghosts"],
	"blasts": ["stage.blasts"],
	"trails": ["stage.shots._trails", "stage.shots._tails"],
	"flashes": ["stage.shots._stars", "stage.shots._sparks", "stage.shots._bangs"],
	"glow": ["stage.shots._glows", "stage.shots._fills", "stage.blows._shine", "stage.traces._prize._glows"],
	# What says where something is about to go, or came from.
	"targets": ["stage.shots._marks", "stage.shots._brackets"],
	"ways": ["stage.traces._parts"],
	"calls": ["stage.traces._rescue", "stage.traces._rally"],
	"beams": ["stage.traces._beam"],
	"arrows": ["stage._pane"],
	# The rock and what's on it.
	"rock": ["stage.world._near", "stage.world._far", "stage.world._block"],
	"loose": ["stage.world._boulders"],
	"stones": ["stage.rollers"],
	"props": ["stage.world._props"],
	"calm": ["stage.calm"],
	# The canyon behind it.
	"weather": ["stage.weather"],
	"clouds": ["stage.backdrop._rows.cloud_a", "stage.backdrop._rows.cloud_b", "stage.backdrop._rows.cloud_c", "stage.backdrop._rows.cloud_d"],
	"balloons": ["stage.backdrop._fliers._balloons"],
	"train": ["stage.backdrop._rows.train"],
	"viaduct": ["stage.backdrop._rows.span", "stage.backdrop._rows.tubes"],
	"valley": ["stage.backdrop._rows.near", "stage.backdrop._rows.far"],
	"sun": ["stage.sky._sun"],
	"stars": ["stage.sky._stars", "stage.sky._falling"],
	"canyon": ["stage.backdrop"],
	"score": ["hud._match.board", "hud._match.choice"],
	# What somebody has picked up, and how the map is about to change.
	"words": ["hud._match.herald"],
	"hud": ["hud"],
}

# What to draw at each tick.
var _draws := {}


func _takes(arg: String) -> bool:
	var value := arg.get_slice("=", 1)
	# Versions without bros have no such variables, so nothing here may count on them.
	var model: Script = load("res://game/view/crew/fighter_model.gd")
	match arg.get_slice("=", 0):
		"--watch" when value.to_int() > 0:
			for tick: int in range(value.to_int(), 900 * 60 + 1, value.to_int()):
				where[tick] = true
		"--bros":
			var cast: Array[int] = []
			cast.assign(Array(value.split(",")).map(func(who: String) -> int: return who.to_int()))
			model.set(&"cast", cast)
		"--band" when value in ["always", "unarmed", "never"]:
			model.set(&"band", ["always", "unarmed", "never"].find(value))
		_:
			return false
	return true


func _parse() -> bool:
	if not super():
		return false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--plan="):
			var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(arg.trim_prefix("--plan=")))
			for draw: Dictionary in plan.get("draws", []):
				_draws.get_or_add(int(draw.tick), []).append(draw)
	return true


# Draws a tick once for each picture that's wanted of it.
func _expose(_bout: Series) -> bool:
	RenderingServer.render_loop_enabled = film.draws(frame)
	if not RenderingServer.render_loop_enabled:
		if frame % 60 == 0:
			await process_frame
		return true
	await RenderingServer.frame_post_draw
	var fresh := true
	for draw: Dictionary in _draws.get(frame, []):
		var back: Array[Callable] = []
		for what: String in draw.without:
			back.append(_leave_out(what))
		if back or not fresh:
			await RenderingServer.frame_post_draw
		fresh = false
		if not _save(root.get_texture().get_image(), draw):
			return false
		for bring: Callable in back:
			bring.call()
	if frame == film.last and not await _well_lit():
		print(JSON.stringify({"event":"unlit"}))
	return true


# Once in a few dozen runs the graphics card reads the map's rock where the light should be that all the 3D shaders share.
# Then the whole run has false colours. So this fills one more picture with white if the way to the light is still one long.
func _well_lit() -> bool:
	if not ProjectSettings.has_setting("shader_globals/look_key"):
		return true
	var ink := ShaderMaterial.new()
	ink.shader = Shader.new()
	ink.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
global uniform vec3 look_key;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0); }
void fragment() { ALBEDO = vec3(step(abs(length(look_key) - 1.0), 0.02)); ALPHA = 1.0; }
"""
	# The first of everything see-through. Whatever is drawn before it can take the light away from it, and in some moments does.
	ink.render_priority = -128
	var probe := MeshInstance3D.new()
	probe.mesh = QuadMesh.new()
	probe.material_override = ink
	probe.extra_cull_margin = 1000.0
	game.stage.camera.add_child(probe)
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	probe.free()
	shot.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
	return shot.get_pixel(0, 0).get_luminance() > 0.5


func _save(shot: Image, draw: Dictionary) -> bool:
	if draw.has("still") and shot.save_png(draw.still) != OK:
		push_error("Could not save " + draw.still)
		return false
	if draw.has("raw"):
		shot.convert(Image.FORMAT_RGB8)
		shot.shrink_x2()
		var file := FileAccess.open(draw.raw, FileAccess.WRITE)
		if not file:
			push_error("Could not save " + draw.raw)
			return false
		file.store_buffer(shot.get_data())
	return true


# Leaves something out of the next picture. Call what this returns to bring it back.
func _leave_out(what: String) -> Callable:
	match what:
		"tags", "darts", "signs": return _change(_marks_of(what))
		"rubble": return _sweep()
		"lamps": return _put_out()
		"shake": return _change([[game.stage.camera, "h_offset", 0.0], [game.stage.camera, "v_offset", 0.0]])
	var changes := []
	for path: String in THINGS.get(what, [what]):
		for node: Node in _find(path):
			changes.append([node, "visible", false])
	return _change(changes)


# The nodes at the end of a path of properties. A version of the game without them has none.
func _find(path: String) -> Array[Node]:
	var at: Variant = game
	for part: String in path.split("."):
		at = at.get(StringName(part)) if at is Dictionary or at is Object else null
	var nodes: Array[Node] = []
	for one: Variant in at if at is Array else [at]:
		if one is MultiMesh:
			for node: Node in game.stage.find_children("*", "MultiMeshInstance3D", true, false):
				if node.get(&"multimesh") == one:
					nodes.append(node)
		elif one is Node:
			nodes.append(one)
	return nodes


# Each change is an object, one of its properties and what that is for one picture.
func _change(changes: Array) -> Callable:
	var before := changes.map(func(change: Array) -> Variant: return change[0].get(change[1]))
	for change: Array in changes:
		change[0].set(change[1], change[2])
	_redraw()
	return func() -> void:
		for i: int in changes.size():
			changes[i][0].set(changes[i][1], before[i])
		_redraw()


func _redraw() -> void:
	game.field.queue_redraw()
	var marks := _find("hud._match.marks")
	if marks:
		(marks[0] as CanvasItem).queue_redraw()


# The HUD draws everything it pins to the fight in one go, so what's left out there turns clear instead.
func _marks_of(what: String) -> Array:
	var found := _find("hud._match.marks")
	if not found:
		return []
	var marks: Object = found[0]
	var changes := []
	match what:
		"tags":
			for mark: Object in marks.get(&"_marks"):
				changes.append_array([[mark, "whole", 0.0], [mark, "news", 0.0]])
		"darts":
			for mark: Object in marks.get(&"_marks"):
				changes.append([mark, "dart_seen", 0.0])
		"signs":
			changes = [[marks.get(&"_prize_sign"), "seen", 0.0], [marks.get(&"_goal_sign"), "seen", 0.0], [marks, "still", true]]
			for puff: Object in marks.get(&"_puffs"):
				changes.append([puff, "age", puff.get(&"life")])
	return changes


# The rubble that still flies about in the flat picture.
func _sweep() -> Callable:
	var bits := game.field.debris.bits
	var kept := bits.duplicate()
	bits.clear()
	_redraw()
	return func() -> void:
		bits.assign(kept)
		_redraw()


# The light that shots and blows throw on the rock.
func _put_out() -> Callable:
	var paints := game.stage.world.paints()
	var lit := paints.map(func(paint: ShaderMaterial) -> Variant: return paint.get_shader_parameter(&"lamps"))
	for paint: ShaderMaterial in paints:
		paint.set_shader_parameter(&"lamps", 0)
	return func() -> void:
		for i: int in paints.size():
			paints[i].set_shader_parameter(&"lamps", lit[i] if lit[i] != null else 0)


# Everything somebody could be asked about: who is where, who can still fight, what's in the air or lies about and what's
# up with the map. Places are in pixels on the screen. Near an edge of the map something has more than one.
func _locate(bout: Series) -> void:
	var arena := bout.arena
	var report := {"event":"state", "frame":frame, "map":bout.map, "live":bout.phase == Series.Phase.PLAY,
		"night":arena.night, "turning":arena.turn != null, "world":arena.world, "zoom":arena.view.get_scale().y,
		"fighters":[], "shots":[]}
	var marks := _find("hud._match.marks")
	var tags: Array = marks[0].get(&"_marks") if marks and marks[0].get(&"_marks") else []
	for body: Fighter in bout.fighters:
		var one := {"player":body.id + 1, "up":body.hp > 0, "at":_places(arena, body.center() + _lift(arena, body, 16.0)), "ammo":body.ammo,
			"undead":body.undead, "shield":body.shielded}
		if body.hp > 0 and body.id < tags.size():
			# The number over their head: left, top, width and height. On its left somebody else's can point at it.
			var tag: Object = tags[body.id]
			var box: Rect2 = tag.box()
			var left := maxf(box.position.x, tag.stone().x - tag.STONE * 1.6 * tag.grow * tag.zoom)
			one.tag = [roundi(left), roundi(box.position.y), roundi(box.end.x - left), roundi(box.size.y)]
		if body.hp <= 0 and body.head:
			one.head = _places(arena, body.head.pos)
		elif body.hp <= 0 and body.grave and body.grave.seen():
			one.head = _places(arena, body.grave.pos)
		# Older versions have no swords.
		var blade: Variant = body.get(&"sword")
		if blade:
			one.armed = blade.in_hand()
			one.dazed = body.get(&"daze") > 0.0
		report.fighters.append(one)
	for shot: Cast.Pulse in bout.pulses:
		if shot.age >= 0.0 and not shot.hidden and not shot.dead and not shot.demo:
			report.shots.append({"player":shot.caster.id + 1, "at":_places(arena, shot.pos), "gun":shot.empty_gun})
	if bout.rules.get(&"swords"):
		report.swords = []
		for sword: Variant in bout.get(&"swords"):
			if not sword.in_hand():
				report.swords.append({"player":sword.owner + 1, "at":_places(arena, sword.pos + _lift(arena, sword)), "hot":sword.hot,
					"spare":sword.get(&"spare")})
	if bout.pinata:
		report.prize = _places(arena, bout.pinata.pos)
		report.burst = bout.pinata.loose
	print(JSON.stringify(report))


# How far from its place on the map something shows while the canyon lies on its back. Older versions never do that.
func _lift(arena: Arena, what: Object, half := 0.0) -> Vector2:
	var tilt: Variant = arena.get(&"tilt")
	return Vector2(0, -half - 0.75 * what.get(&"height")) * smoothstep(0.1, 0.75, tilt) if tilt else Vector2.ZERO


# Everywhere a point of the map shows on the screen, first where it's nearest the middle.
func _places(arena: Arena, point: Vector2) -> Array:
	var places := []
	for x: int in [0, -1, 1]:
		for y: int in [0, -1, 1]:
			var at := arena.view * (arena.nearest(point) + Vector2(x * arena.width, y * arena.height))
			if Rect2(Vector2.ZERO, SCREEN).has_point(at):
				places.append([roundi(at.x), roundi(at.y)])
	return places
