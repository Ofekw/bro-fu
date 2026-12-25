extends "res://game/hud.gd"
## The interface over the 3D view. The pages that stand in the canyon and the match are new. The
## others still draw the old way.

const Choose = preload("res://game/ui/pages/choose.gd")
const Lobby = preload("res://game/ui/lobby.gd")
const Look = preload("res://game/view/look.gd")
const MatchHud = preload("res://game/ui/match_hud.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Stage = preload("res://game/view/stage.gd")

# The pages that stand in the canyon, and what the lobby shows for each.
const VIEWS := {Page.TITLE: Lobby.View.TITLE, Page.MODE: Lobby.View.MODES, Page.MODIFIERS: Lobby.View.WORLDS}
# The title's buttons, by the key that presses each.
const TITLE := {
	KEY_ENTER: Menu.MAIN, KEY_SPACE: Menu.OTHER, KEY_O: Menu.GEAR, KEY_H: Menu.HELP, KEY_M: Menu.SOUND,
	KEY_F11: Menu.FULL,
}

# Set this before the stage enters the tree. The stage then draws the menus' materials once
# behind the scenes, and no page has to stop for them later.
var stage: Stage:
	set(value):
		stage = value
		stage.foyer.add_child(_lobby)
var _lobby := Lobby.new()
var _match := MatchHud.new()


func _init() -> void:
	# The pause page covers the score.
	_match.show_behind_parent = true
	add_child(_match)
	_count_pads()
	Input.joy_connection_changed.connect(_count_pads.unbind(2))


# Which button of a page in the canyon is at a point, as the key that presses it.
static func key_at(point: Vector2, at: Controls.Page) -> Key:
	return Menu.find(TITLE if at == Page.TITLE else Choose.buttons(at), point)


# Which of a page's choices is at a point, or -1.
static func choice_at(point: Vector2, at: Controls.Page) -> int:
	return -1 if at == Page.TITLE else Choose.pick(point, at)


func _count_pads() -> void:
	Menu.pads = not Input.get_connected_joypads().is_empty()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		Menu.pads = true


func refresh(dt: float, inputs: Controls, game: Series, rules: Series.Mode, frozen: bool, message: String) -> void:
	super(dt, inputs, game, rules, frozen, message)
	_match.refresh(dt, game, frozen, options.still)
	if guide or settings:
		_match.visible = false
	var showing := VIEWS.has(page) and not game
	_lobby.visible = showing
	# The lobby brings its own canyon.
	stage.backdrop.visible = not showing
	if showing:
		var pull := Vector2.ZERO
		if controls.pointer.is_finite():
			pull = (controls.pointer / (Stage.SCREEN * 0.5) - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
		_lobby.view = VIEWS[page]
		_lobby.chosen = modifier if page == Page.MODIFIERS else int(mode)
		_lobby.worlds = options.worlds
		_lobby.refresh(dt, settings.draft.still if settings else options.still, pull, stage.camera)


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
	match page:
		Page.TITLE: _title()
		Page.MODE, Page.MODIFIERS: Choose.draw(self, _lobby.row())
		_: super()


func _title() -> void:
	var over := key_at(controls.pointer, page)
	Menu.plate(self, Icon.PLAY + " PLAY", Menu.MAIN, 46, true, over == KEY_ENTER, Menu.warmth(time, options.still))
	Menu.caps(self, KEY_ENTER, "START", Vector2(Menu.MAIN.get_center().x, Menu.CAPS))
	# Once someone holds a seat, a game against one computer player is no longer on offer.
	if controls.lineup().is_empty():
		Menu.plate(self, Icon.SOLO + " SOLO", Menu.OTHER, 28, false, over == KEY_SPACE)
		Menu.caps(self, KEY_SPACE, "X", Vector2(Menu.OTHER.get_center().x, Menu.CAPS))
	Menu.common(self, over)
	if notice:
		Menu.note(self, notice)
