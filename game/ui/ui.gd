extends "res://game/hud.gd"
## The interface over the 3D view. The pages that stand in the canyon and the match are new. The
## others still draw the old way.

const Choose = preload("res://game/ui/pages/choose.gd")
const Fighters = preload("res://game/ui/pages/fighters.gd")
const Lobby = preload("res://game/ui/lobby.gd")
const Look = preload("res://game/view/look.gd")
const MatchHud = preload("res://game/ui/match_hud.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Results = preload("res://game/ui/pages/results.gd")
const Seats = preload("res://game/ui/seats.gd")
const Stage = preload("res://game/view/stage.gd")
const Switch = preload("res://game/ui/switch.gd")

# Something this many units wide broke through the ledge behind the menus or landed on it, at a point on the screen.
signal crumbled(at: Vector2, wide: float)
# A fighter on the controls guide does what a player has just tried: see game/ui/moves.gd.
signal acted(kind: StringName, id: int, at: Vector2, value: int)

# The pages that stand in the canyon, and what the lobby shows for each.
const VIEWS := {
	Page.TITLE: Lobby.View.TITLE, Page.MODE: Lobby.View.MODES, Page.FIGHTERS: Lobby.View.FIGHTERS,
	Page.MODIFIERS: Lobby.View.WORLDS,
}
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
		_match.enter(stage, stage.overlay, stage.camera)
var _lobby := Lobby.new()
var _match := MatchHud.new()
# Whether the last thing somebody pressed was a key or a mouse button.
var _typed := true


func _init() -> void:
	# The pause page covers the fight.
	_match.show_behind_parent = true
	add_child(_match)
	_lobby.canyon.crumbled.connect(crumbled.emit)
	_lobby.moves.acted.connect(acted.emit)
	_count_pads()
	Input.joy_connection_changed.connect(_count_pads.unbind(2))


# Which button of a page in the canyon is at a point, as the key that presses it. "least" is how many
# have to fight.
static func key_at(point: Vector2, at: Controls.Page, inputs: Controls, least: int) -> Key:
	match at:
		Page.TITLE: return Menu.find(TITLE, point)
		Page.FIGHTERS: return Menu.find(Fighters.buttons(inputs, least), point)
	return Menu.find(Choose.buttons(at), point)


# Which of a page's choices is at a point, or -1.
static func choice_at(point: Vector2, at: Controls.Page, inputs: Controls) -> int:
	match at:
		Page.TITLE: return -1
		Page.FIGHTERS: return Fighters.pick(point, inputs.pairs())
	return Choose.pick(point, at)


func _count_pads() -> void:
	Menu.pads = not Input.get_connected_joypads().is_empty()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		Menu.pads = true
		_typed = false
	elif (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		_typed = true


# Someone asked which fighter is theirs, so it jumps for joy.
func identify(id: int) -> void:
	super(id)
	if not series:
		_lobby.lineup.cheer(id)
	elif id in series.players and series.phase != Series.Phase.DONE:
		_match.marks.greet(id, controls.seats[id].source)


# The computer players that already stand there to make up the number.
func standing() -> Array[int]:
	var found: Array[int] = []
	# Nobody has come out before the first tick.
	if controls:
		for id: int in Fighters.stand_ins(controls, Fighters.needed(mode, gold_for_two)):
			if _lobby.lineup.seen(id):
				found.append(id)
	return found


func refresh(dt: float, inputs: Controls, game: Series, rules: Series.Mode, frozen: bool, message: String) -> void:
	super(dt, inputs, game, rules, frozen, message)
	Menu.keyboard = _typed or inputs.seat_of(Controls.WASD) >= 0
	_match.refresh(dt, game, frozen, options.still)
	if guide or settings:
		_match.hide_all()
	var over := game != null and game.phase == Series.Phase.DONE
	if over and stage.series:
		# The canyon takes the place of the map.
		stage.show_match(null)
		_lobby.podium.award(Results.sides(game))
	elif game and game.phase == Series.Phase.RESULT:
		_lobby.prepare()
	var showing := over or (not game and (guide or settings != null or VIEWS.has(page)))
	if _lobby.visible and not showing:
		_lobby.clear()
	_lobby.visible = showing
	# The lobby brings its own canyon.
	stage.backdrop.visible = not showing
	if showing:
		var pull := Vector2.ZERO
		if controls.pointer.is_finite():
			pull = (controls.pointer / (Stage.SCREEN * 0.5) - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
		_lobby.view = Lobby.View.RESULTS if over else Lobby.View.GUIDE if guide else Lobby.View.SETTINGS if settings else VIEWS[page]
		_lobby.settings = settings
		_lobby.moves.drill = drill
		_lobby.moves.options = options
		_lobby.chosen = modifier if page == Page.MODIFIERS else Rules.modes(options.swords).find(mode)
		_lobby.worlds = options.worlds
		if _lobby.view == Lobby.View.FIGHTERS:
			_seat()
		_lobby.refresh(dt, settings.draft.still if settings else options.still, pull, stage.camera)
		stage.sky.weather({"sun_veil": _lobby.moves.haze}, _lobby.canyon.calm)
	stage.sky.position = _lobby.podium.sky


# Tells the line-up who is in, and which computer players make up the number.
func _seat() -> void:
	var lineup := _lobby.lineup
	var least := Fighters.needed(mode, gold_for_two)
	Fighters.level = options.skill if Fighters.Bindings.swords else -1
	lineup.level = Fighters.level if Fighters.leveled(controls, least) else -1
	lineup.order = Fighters.order(controls, least)
	lineup.pairs = controls.pairs()
	lineup.cursor = Fighters.newcomer(controls)
	lineup.filled = 0
	for id: int in controls.lineup():
		lineup.filled |= 1 << id
	lineup.coming = 0
	for id: int in Fighters.stand_ins(controls, least):
		lineup.coming |= 1 << id


# Over a match there is no canyon, so nobody can act anything out.
func _staged() -> bool:
	return _lobby.visible and _lobby.view in [Lobby.View.SETTINGS, Lobby.View.GUIDE]


func _act_over() -> void:
	if _staged():
		_lobby.demo.overlay(self, Switch.press(controls.seats[settings.seat]))


# The match has its own layers for these.
func _scoreboard() -> void:
	pass


func _callouts() -> void:
	if series.phase == Series.Phase.DONE:
		Results.draw(self, _lobby.podium)


func _notice() -> void:
	if series.phase == Series.Phase.DONE:
		Menu.note(self, notice, 529)
		return
	var box := Vector2(Type.width(notice, 15) + 40, 30)
	var at := Vector2(640, 684)
	Pen.fill(self, Pen.bar(at, box), [Look.INK], 2.0)
	Pen.fill(self, Pen.bar(at, box), [Look.BUTTER])
	Type.draw(self, notice, at - Vector2(0, 7.5), 15, Look.INK, Type.MID)


func _setup() -> void:
	match page:
		Page.TITLE: _title()
		Page.FIGHTERS: Fighters.draw(self, _lobby.lineup)
		_: Choose.draw(self, _lobby.row())


func _title() -> void:
	var over := Menu.find(TITLE, controls.pointer)
	Menu.plate(self, Icon.PLAY + " PLAY", Menu.MAIN, 46, true, over == KEY_ENTER, Menu.warmth(time, options.still))
	Menu.caps(self, KEY_ENTER, "START", Vector2(Menu.MAIN.get_center().x, Menu.CAPS), Menu.MAIN_KEY)
	# A game against one computer player is on offer while no more than one person has a seat, and then it's theirs.
	var people := controls.humans()
	if controls.lineup() == people and people.size() < 2:
		var whose := controls.seats[people[0]].source if people else Controls.EMPTY
		Menu.plate(self, Icon.SOLO + " SOLO", Menu.OTHER, 28, false, over == KEY_SPACE)
		Seats.caps(self, controls, KEY_SPACE, "X", whose, Vector2(Menu.OTHER.get_center().x, Menu.CAPS))
	Menu.common(self, over)
	if notice:
		Menu.note(self, notice)
