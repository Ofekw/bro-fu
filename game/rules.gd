extends Resource

const Powers = preload("res://game/powers.gd")
const Bindings = preload("res://game/bindings.gd")

enum World { NORMAL, FLOAT, HEAVY, FLIP, RUSH, SLOW }
enum First { MIX, SUIT, WORLD }
enum Mode { LAST, SLAYER, DESK, RUN, PAY }
const WORLD_NAMES := ["NORMAL", "LOW GRAVITY", "HIGH GRAVITY", "FLIP WORLD", "RUSH HOUR", "SLOW MAIL"]
const WORLD_HINTS := [
	"STANDARD ROOFTOP RULES.",
	"LONGER HANG TIME. LEAD YOUR LANDINGS.",
	"FALL FAST. DOUBLE JUMP FOR HIGH ROOFS.",
	"FALL UP. JUMP DOWN. AIM AS USUAL.",
	"EVERYONE RUNS 30 PERCENT FASTER.",
	"ALL SHOTS MOVE AT HALF SPEED.",
]
const RANDOM_FORM := Powers.FAMILIES + 1
const ALL_FORMS := (1 << Powers.FAMILIES) - 1
const ALL_WORLDS := (1 << World.SLOW) - 1
const TOGGLE := [false, true]
const OPTIONS := {
	&"ammo": [1, 2, 3, 4, 5, 6, 7, 8, 9],
	&"start_form": [0, 1, 2, 3, 4, 5, 6, 7, 8, RANDOM_FORM],
	&"start_shield": TOGGLE,
	&"respawn": [0, 1, 2, 3, 4, 5, 8],
	&"seconds": [15, 20, 30, 45, 60],
	&"wide": TOGGLE,
	&"flow": TOGGLE,
	&"climb": TOGGLE,
	&"cache_amount": [1, 2, 3, 4, 5],
	&"cache_delay": [1, 2, 3, 4, 5, 6, 8, 10],
	&"special_delay": [1, 2, 3, 4, 5, 6, 8, 10],
	&"first": [First.MIX, First.SUIT, First.WORLD],
	&"shield": TOGGLE,
	&"duration": [4, 6, 8, 10, 12, 15],
	&"lifts": TOGGLE,
	&"glass": TOGGLE,
	&"pods": TOGGLE,
	&"doors": TOGGLE,
	&"spikes": TOGGLE,
	&"still": TOGGLE,
}

@export var mode := Mode.LAST
@export var ammo := 5
@export var start_form := 0
@export var start_shield := false
@export var respawn := 0
@export var seconds := 30
@export var wide := true
@export var flow := true
@export var climb := true
@export var cache_amount := 2
@export var cache_delay := 4
@export var special_delay := 4
@export var first := First.MIX
@export var shield := true
@export var duration := 8
@export var lifts := true
@export var glass := true
@export var pods := true
@export var doors := true
@export var spikes := true
@export var still := false
@export var forms := ALL_FORMS
@export var worlds := ALL_WORLDS
# Saved with the house rules so a mode change never drops them. Not exported:
# copies made with duplicate() must take a copy() of these explicitly.
var bindings := Bindings.new()


func starting_power(seed_key: int) -> int:
	if not start_form:
		return 0
	var roll := posmod(seed_key + 79, Powers.COUNT)
	if start_form == RANDOM_FORM:
		return roll + 1
	return roll - roll % Powers.FAMILIES + start_form


func return_delay(scoring: Mode) -> int:
	if scoring == Mode.LAST:
		return 0
	return 2 if not respawn and scoring != Mode.SLAYER else respawn


func save_to(path: String) -> Error:
	var file := ConfigFile.new()
	file.set_value("lobby", "mode", mode)
	for key: StringName in OPTIONS.keys() + [&"forms", &"worlds"]:
		file.set_value("rules", key, get(key))
	bindings.write(file)
	return file.save(path)


func accepts(key: StringName, value: Variant) -> bool:
	if key == &"forms" or key == &"worlds":
		var limit := ALL_FORMS if key == &"forms" else ALL_WORLDS
		return value is int and value >= 0 and value <= limit
	return OPTIONS.has(key) and typeof(value) == typeof(get(key)) and value in OPTIONS[key]


func read_from(path: String) -> Error:
	var file := ConfigFile.new()
	var result := file.load(path)
	if result != OK:
		return result
	# Validate the entire ticket before applying any of it.
	var selected: Variant = file.get_value("lobby", "mode", Mode.LAST)
	if not selected is int or selected not in Mode.values():
		return ERR_INVALID_DATA
	for key: StringName in OPTIONS.keys() + [&"forms", &"worlds"]:
		if not accepts(key, file.get_value("rules", key, get(key))):
			return ERR_INVALID_DATA
	var controls := bindings.copy() as Bindings
	if controls.read(file) != OK:
		return ERR_INVALID_DATA
	bindings = controls
	mode = selected
	for key: StringName in OPTIONS.keys() + [&"forms", &"worlds"]:
		set(key, file.get_value("rules", key, get(key)))
	return OK
