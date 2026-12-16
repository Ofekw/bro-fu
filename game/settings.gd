extends RefCounted

const Rules = preload("res://game/rules.gd")
const Powers = preload("res://game/powers.gd")

enum Action { NONE, EDIT, APPLY, CANCEL }
enum Page { MATCH, SUPPLY, FORMS, WORLDS, ROOFS }
const TABS := ["MATCH", "PICKUPS", "SUITS", "WORLD", "ROOFS"]
const ROWS := {
	Page.MATCH: [&"ammo", &"start_form", &"start_shield", &"wide", &"flow", &"climb", &"respawn", &"seconds"],
	Page.SUPPLY: [&"cache_amount", &"cache_delay", &"special_delay", &"shield", &"first", &"duration"],
	Page.ROOFS: [&"lifts", &"glass", &"pods", &"doors", &"spikes"],
}
const LABELS := {
	&"ammo": ["STARTING SHOTS", "Your starting ammo is also your cap. One hit still knocks you out."],
	&"start_form": ["STARTING SUIT", "All players get the same suit. Random draws a new one each map."],
	&"start_shield": ["START WITH SHIELD", "Everyone can survive one clean hit. Shields never stack."],
	&"wide": ["ARENA SIZE", "Wide adds airspace and rooftop routes. Compact keeps fights close."],
	&"flow": ["DASH FEEL", "Glide carries a little speed. Reverse to brake. Same guard time."],
	&"climb": ["WALL GRIP", "Hold into stripes midair or press in at the foot. Climb, hang, slide."],
	&"respawn": ["SLAYER RESPAWN", "Off ends maps on elimination. Set a delay for timed Slayer."],
	&"seconds": ["TIMED SLAYER MAP", "Only applies with Slayer respawns. Most KOs across seven maps wins."],
	&"cache_amount": ["SHOTS PER CACHE", "Two ammo crates. Each adds up to this many shots, never above cap."],
	&"cache_delay": ["CACHE REFILL", "Each crate recharges separately. Full players leave it for others."],
	&"special_delay": ["SPECIAL REFILL", "Just one roaming prize. The clock stops during a world effect."],
	&"shield": ["PRIZE SHIELD", "One shield per map, on the first suit or on its own."],
	&"first": ["FIRST SPECIAL", "Mix leads with a suit or a world. Only enabled items appear."],
	&"duration": ["WORLD DURATION", "One rule changes for everyone. The HUD counts down its duration."],
	&"lifts": ["LIFTS AND EXPRESS", "Ride the center lift or hitch a ride across the skyline."],
	&"glass": ["CRACKING GLASS", "These temporary shortcuts crack underfoot, then grow back."],
	&"pods": ["LAUNCH PADS", "Jump on the yellow plate for a high launch. Keep your air jump."],
	&"doors": ["EXPRESS DOORS", "Press Down on a purple door to cross. Walk clear before reusing."],
	&"spikes": ["TIMED SPIKES", "Gold warns of rising spikes. Jump or dash past while they are up."],
}
const SUIT_HINTS := [
	"Pick which suits can appear at the special. Starting suits are separate.",
	"Return a disc to cut your cooldown. The return can hit too.",
	"An expanding pulse covers more space as it travels.",
	"A looping comet erupts in a wide burst.",
	"Blink forward in steps. Gaps between blinks are safe.",
	"Send a zigzag pulse along your line of aim.",
	"Skip a shot off rooftops to reach a rival from below.",
	"Circle your fighter once, then fly out along your aim.",
	"Mark the spot. The pulse goes off after a short delay.",
]
const PAD_KEYS := {
	JOY_BUTTON_DPAD_LEFT: KEY_LEFT, JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT,
	JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN,
	JOY_BUTTON_LEFT_SHOULDER: KEY_Q, JOY_BUTTON_RIGHT_SHOULDER: KEY_TAB,
	JOY_BUTTON_A: KEY_ENTER, JOY_BUTTON_START: KEY_ENTER, JOY_BUTTON_X: KEY_R,
	JOY_BUTTON_B: KEY_ESCAPE, JOY_BUTTON_BACK: KEY_ESCAPE,
}

var draft: Rules
var page := Page.MATCH
var index := 0


func _init(current: Rules) -> void:
	draft = current.duplicate()


func count() -> int:
	if page == Page.FORMS:
		return Powers.HEROES.size()
	if page == Page.WORLDS:
		return Rules.WORLD_NAMES.size()
	return ROWS[page].size()


func label(row: int) -> String:
	if page == Page.FORMS:
		return Powers.HEROES[row] if row else "SUIT POOL"
	if page == Page.WORLDS:
		return Rules.WORLD_NAMES[row] if row else "WORLD POOL"
	return LABELS[ROWS[page][row]][0]


func hint() -> String:
	if page == Page.FORMS:
		return SUIT_HINTS[index]
	if page == Page.WORLDS:
		return Rules.WORLD_HINTS[index] if index else "Choose which world effects can appear in the single special slot."
	return LABELS[ROWS[page][index]][1]


func value(row: int) -> String:
	if page in [Page.FORMS, Page.WORLDS]:
		var mask := draft.forms if page == Page.FORMS else draft.worlds
		if row:
			return "ON" if mask & (1 << (row - 1)) else "OFF"
		if not mask:
			return "OFF"
		return "ALL" if mask == (1 << (count() - 1)) - 1 else "CUSTOM"
	var key: StringName = ROWS[page][row]
	var v: Variant = draft.get(key)
	match key:
		&"start_form": return "RANDOM" if v == Rules.RANDOM_FORM else Powers.HEROES[v]
		&"wide": return "WIDE" if v else "COMPACT"
		&"flow": return "GLIDE" if v else "CLASSIC"
		&"first": return ["MIX", "SUIT", "WORLD"][v]
		&"ammo", &"cache_amount": return str(v)
	if v is bool:
		return "ON" if v else "OFF"
	return "%d SEC" % v if v else "OFF"


func feed(event: InputEvent) -> Action:
	var key := KEY_NONE
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.physical_keycode if event.physical_keycode else event.keycode
	elif event is InputEventJoypadButton and event.pressed:
		key = PAD_KEYS.get(event.button_index, KEY_NONE)
	match key:
		KEY_ENTER, KEY_KP_ENTER: return Action.APPLY
		KEY_ESCAPE: return Action.CANCEL
		KEY_R: draft = Rules.new()
		KEY_TAB, KEY_E, KEY_Q:
			page = posmod(page + (-1 if key == KEY_Q else 1), TABS.size()) as Page
			index = 0
		KEY_DOWN, KEY_S, KEY_UP, KEY_W:
			index = posmod(index + (1 if key in [KEY_DOWN, KEY_S] else -1), count())
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			_adjust(1 if key in [KEY_RIGHT, KEY_D] else -1)
		_: return Action.NONE
	return Action.EDIT


func _adjust(direction: int) -> void:
	if page in [Page.FORMS, Page.WORLDS]:
		var mask := draft.forms if page == Page.FORMS else draft.worlds
		var all := (1 << (count() - 1)) - 1
		if index:
			mask ^= 1 << (index - 1)
		else:
			mask = 0 if mask == all else all
		if page == Page.FORMS:
			draft.forms = mask
		else:
			draft.worlds = mask
		return
	var key: StringName = ROWS[page][index]
	var choices: Array = Rules.OPTIONS[key]
	var current := choices.find(draft.get(key))
	draft.set(key, choices[posmod(current + direction, choices.size())])
