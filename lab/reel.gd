extends "res://lab/newest.gd"
# One part of a reel: newest.gd's match with a number and a name on top. Nothing is drawn until it begins, so the wait is short.
#   --from=12.5 --till=21 --number=3 --name=THE_GIANT_STONE_HEAD     in seconds since the match began

# Dust and light need this long to settle before the cut.
const WARM := 1.5
var began := -1


class Heading extends Node2D:
	var number := ""
	var words := ""

	# Letters that nobody has asked for in a while are thrown away, so it has to ask every time.
	func _process(_dt: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var wide: float = Type.draw(self, number, Vector2(30, 26), 40, Color("ffd36a"), HORIZONTAL_ALIGNMENT_LEFT, 6.0, Color("241433"))
		Type.draw(self, words, Vector2(30 + wide + 14, 38), 22, Color("fff6df"), HORIZONTAL_ALIGNMENT_LEFT, 5.0, Color("241433"))


func _initialize() -> void:
	flags.merge({"from":"0", "till":"60", "number":"1", "name":""})
	super()
	for arg: String in OS.get_cmdline_user_args():
		var name := arg.get_slice("=", 0).trim_prefix("--")
		flags[name] = arg.substr(name.length() + 3)
	var from: float = flags.from.to_float() - WARM
	flags.seconds = str(flags.till.to_float() + 0.2)
	var heading := Heading.new()
	heading.number = flags.number
	heading.words = flags.name.replace("_", " ")
	var layer := CanvasLayer.new()
	layer.layer = 62
	layer.add_child(heading)
	root.add_child.call_deferred(layer)
	process_frame.connect(_curtain.bind(from))


func _curtain(from: float) -> void:
	var frame := Engine.get_process_frames()
	if began < 0 and is_instance_valid(game) and game.get(&"series"):
		began = frame
	for child: Node in root.get_children():
		var layer := child as CanvasLayer
		if not layer:
			continue
		if layer.layer == 60: # The name of the song. There's enough to read here.
			layer.visible = false
		elif layer.layer == 61 and began >= 0 and frame == began + roundi((from + WARM) * 60) - 2: # Nobody has read what was said before the cut.
			var words := layer.get_child(0) as Subtitles
			words.said.clear()
			words.lines.clear()
	var due := frame < 6 or began >= 0 and frame >= began + roundi(from * 60)
	RenderingServer.render_loop_enabled = due and frame % 2 == 0
