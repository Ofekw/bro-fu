extends "res://lab/stems.gd"
# A sword match with its sound, and a subtitle whenever a bro says something. It takes stems.gd's flags.

const Type = preload("res://game/ui/type.gd")
const Ink = preload("res://game/ink.gd")
const DARK := Color("241433")


class Subtitles extends Node2D:
	const NAMES := {"chosen":"THE CHOSEN BRO", "brotocol":"OFFICER BROTOCOL", "broblem":"MAJOR BROBLEM", "bro800":"THE BRO-800"}
	# How he says it, and in brackets what else there is to hear. The game's letters have no quotation marks.
	const SAID := {
		"broblem_ko":"BROOOOO!", "broblem_robbed":"BRO! HO-HO-HOOO!", "broblem_win":"BRO-O-O-O-O-OH!  [BEATS HIS CHEST]",
		"chosen_ko":"BRO.", "chosen_robbed":"BROOO.", "chosen_win":"BROOOOO...  BRO.",
		"brotocol_ko":"[WHIRR, CLICK]  BRO.", "brotocol_robbed":"[WHIRR]  BRO?", "brotocol_win":"[PUTS HIS SWORD AWAY]  BRO.",
		"bro800_ko":"BRO.  [HISS, CLUNK]", "bro800_robbed":"BRO.", "bro800_win":"BRO.  [HISS, CLUNK]"}
	var film: SceneTree
	var words := ""
	var tint := Color.WHITE
	var age := 9.0
	var stay := 0.0
	var _spoke := false
	var _last: AudioStream

	func _process(dt: float) -> void:
		age += dt
		var game: Variant = film.get(&"game")
		if not is_instance_valid(game) or not game.get(&"series"):
			return
		var sound: Object = game.get(&"_sound")
		var groups: Dictionary = sound.get(&"_groups")
		var voice: AudioStreamPlayer2D = groups[&"says"][0]
		# A clash or a kill silences a line for a moment, but it's still the same one.
		if voice.playing and voice.volume_db > -40.0 and (not _spoke or voice.stream != _last):
			_last = voice.stream
			var clip: PackedStringArray = voice.stream.resource_path.get_file().get_basename().split("_")
			var who: int = sound.get(&"_speaker")
			words = "%s%s:  %s" % [NAMES.get(clip[1], clip[1]), " WINS" if clip[2] == "win" else "", SAID.get("_".join(clip.slice(1, 3)), "BRO")]
			stay = maxf(1.5, voice.stream.get_length() + 0.5)
			tint = Ink.PAINT[posmod(who, 4)]
			age = 0.0
			print(JSON.stringify({"kind":"says", "frame":Engine.get_process_frames(), "clip":"_".join(clip), "who":who}))
		_spoke = voice.playing
		queue_redraw()

	func _draw() -> void:
		var seen := clampf(age / 0.05, 0, 1) * clampf((stay - age) / 0.35, 0, 1)
		if words and seen > 0:
			Type.draw(self, words, Vector2(640, 676), 26, Color(tint, seen), HORIZONTAL_ALIGNMENT_CENTER, 7.0, Color(DARK, seen))


func _initialize() -> void:
	super()
	var layer := CanvasLayer.new()
	layer.layer = 61
	var subtitles := Subtitles.new()
	subtitles.film = self
	layer.add_child(subtitles)
	root.add_child.call_deferred(layer)
	# The film keeps every other picture, so only those get drawn.
	process_frame.connect(func() -> void: RenderingServer.render_loop_enabled = Engine.get_process_frames() % 2 == 0)


func _split() -> void:
	pass # Nobody needs the groups on their own here.


func _finalize() -> void:
	pass