extends "res://game/hud.gd"
## The interface over the 3D view. The title and the match are new. The other pages still draw the old way.

const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const MatchHud = preload("res://game/ui/match_hud.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Stage = preload("res://game/view/stage.gd")
const Title = preload("res://game/ui/title.gd")
const Type = preload("res://game/ui/type.gd")

# The title's buttons, by the key that presses each.
const TITLE := {
	KEY_ENTER: Rect2(475, 562, 330, 86), KEY_SPACE: Rect2(832, 576, 178, 58),
	KEY_O: Rect2(292, 574, 70, 112), KEY_H: Rect2(374, 574, 76, 112),
	KEY_M: Rect2(1174, 12, 48, 80), KEY_F11: Rect2(1222, 12, 52, 80),
}
# Where the key caps under the title's buttons start.
const CAPS := 660.0

var stage: Stage
var _title_scene: Title
var _match := MatchHud.new()
var _on_pad := false


func _init() -> void:
	# The pause page covers the score.
	_match.show_behind_parent = true
	add_child(_match)


# Which of the title's buttons is at a point, as the key that presses it.
static func key_at(point: Vector2) -> Key:
	for key: Key in TITLE:
		if TITLE[key].has_point(point):
			return key
	return KEY_NONE


# Prompts follow whatever was pressed last.
func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		_on_pad = true
	elif (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		_on_pad = false


func refresh(dt: float, inputs: Controls, game: Series, rules: Series.Mode, frozen: bool, message: String) -> void:
	super(dt, inputs, game, rules, frozen, message)
	_match.refresh(dt, game, frozen, options.still)
	if guide or settings:
		_match.visible = false
	var showing := page == Page.TITLE and not game
	if showing and not _title_scene:
		_title_scene = Title.new()
		stage.foyer.add_child(_title_scene)
	if _title_scene:
		_title_scene.visible = showing
	# The title brings its own canyon.
	stage.backdrop.visible = not showing
	if showing:
		var pull := Vector2.ZERO
		if controls.pointer.is_finite():
			pull = (controls.pointer / (Stage.SCREEN * 0.5) - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
		_title_scene.tick(dt, settings.draft.still if settings else options.still, pull)
		_title_scene.frame(stage.camera)


# The match has its own layers for these.
func _scoreboard() -> void:
	pass


func _callouts() -> void:
	if series.phase == Series.Phase.DONE:
		_shift_over()


func _notice() -> void:
	var box := Vector2(Type.width(notice, 15) + 40, 30)
	var at := Vector2(640, 684)
	Pen.fill(self, Pen.bar(at, box), [Look.INK], 2.0)
	Pen.fill(self, Pen.bar(at, box), [Look.BUTTER])
	Type.draw(self, notice, at - Vector2(0, 7.5), 15, Look.INK, Type.MID)


func _setup() -> void:
	if page != Page.TITLE:
		super()
		return
	var over := key_at(controls.pointer)
	var play: Rect2 = TITLE[KEY_ENTER]
	Menu.plate(self, Icon.PLAY + " PLAY", play, 46, true, over == KEY_ENTER, 1.0 if options.still else 0.9 + 0.25 * sin(time * 3.2))
	Menu.cap(self, _prompt("START", KEY_ENTER), Vector2(play.get_center().x, CAPS))
	# Once someone holds a seat, a game against one computer player is no longer on offer.
	if controls.lineup().is_empty():
		var solo: Rect2 = TITLE[KEY_SPACE]
		Menu.plate(self, Icon.SOLO + " SOLO", solo, 28, false, over == KEY_SPACE)
		Menu.cap(self, _prompt("X", KEY_SPACE), Vector2(solo.get_center().x, CAPS))
	_icon_button(Icon.GEAR, KEY_O, "LB", over, 605, 40)
	_icon_button(Icon.PAD, KEY_H, Icon.DOWN, over, 605, 40)
	_icon_button(Icon.MUTE if AudioServer.is_bus_mute(0) else Icon.SOUND, KEY_M, "", over, 34, 22)
	_icon_button(Icon.EXPAND, KEY_F11, "", over, 34, 22)
	if notice:
		var lines := notice.split(" / ", false, 1)
		for i: int in lines.size():
			Type.draw(self, lines[i], Vector2(640, 512 + 21 * i - 10 * (lines.size() - 1)), 15, Look.PAPER, Type.MID, 3.0, Look.INK)


func _icon_button(icon: String, key: Key, button: String, over: Key, middle: float, size: float) -> void:
	var x: float = TITLE[key].get_center().x
	Menu.badge(self, icon, Vector2(x, middle), size, over == key)
	Menu.cap(self, _prompt(button, key), Vector2(x, CAPS if middle > 360 else middle + 31))


# What presses a button: the gamepad's own name for it while someone holds a gamepad, if it has one.
func _prompt(button: String, key: Key) -> String:
	return button if _on_pad and button else _k(key)
