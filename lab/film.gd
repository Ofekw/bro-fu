extends "res://tests/record.gd"
# Films the match a recording would play, with a strip along the bottom that shows which song is on and how
# much of it. It takes record.gd's flags.

const Type = preload("res://game/ui/type.gd")


class Strip extends Node2D:
	const SONGS := {
		&"first_light": ["FIRST LIGHT", "DAY MAPS", Color("ffd36a")],
		&"neon_strata": ["NEON STRATA", "NIGHT MAPS", Color("7ee8ff")],
		&"canyon_run": ["CANYON RUN", "MATCH POINT", Color("ff9a5c")],
	}
	const PARTS := ["CALM", "FIGHT", "DUEL"]
	var film: SceneTree
	var music: Node

	func _process(_dt: float) -> void:
		var game: Variant = film.get(&"game") # Freed before this strip is, as the film ends.
		if not music and is_instance_valid(game) and game.get(&"_sound"):
			music = game.get(&"_sound").get(&"_music")
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(music) or not SONGS.has(music.get(&"_song")):
			return
		var song: Array = SONGS[music.get(&"_song")]
		var series: Object = music.get(&"_series")
		var voices: Array = music.get(&"_sets")[music.get(&"_live")]
		draw_rect(Rect2(318, 672, 644, 40), Color("241433", 0.78))
		var wide: float = Type.draw(self, song[0], Vector2(336, 684), 18, song[2])
		Type.draw(self, song[1] if series else "MENUS", Vector2(336 + wide + 14, 687), 13, Color("fff6df", 0.75))
		for i: int in PARTS.size():
			var on := clampf((voices[i] as AudioStreamPlayer).volume_linear, 0.0, 1.0) if (voices[i] as AudioStreamPlayer).playing else 0.0
			var x := 676.0 + i * 94
			Type.draw(self, PARTS[i], Vector2(x, 682), 14, Color("fff6df", 0.28 + 0.72 * on))
			draw_rect(Rect2(x, 702, 80, 4), Color("fff6df", 0.15))
			draw_rect(Rect2(x, 702, 80 * on, 4), song[2])


func _initialize() -> void:
	super()
	var strip := Strip.new()
	strip.film = self
	var layer := CanvasLayer.new()
	layer.layer = 60
	layer.add_child(strip)
	root.add_child.call_deferred(layer)
	# The film keeps every other picture, so only those get drawn.
	process_frame.connect(func() -> void: RenderingServer.render_loop_enabled = Engine.get_process_frames() % 2 == 0)
