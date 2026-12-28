extends Resource

const Powers = preload("res://game/powers.gd")

# Only the sword game has TILT, so it isn't in the lists of effects below.
enum World { NORMAL, FLOAT, HEAVY, FLIP, RUSH, SLOW, SWING, ROLL, TILT }
enum First { MIX, SUIT, WORLD }
## When a sword fight has the canyon lie on its back: never, always, or now and then. With FALLS it falls over in the middle
## of every round.
enum Tilt { NEVER, ALWAYS, SOMETIMES, FALLS }
## How well computer players fight with a sword.
enum Skill { CHILLER, TRY_HARD, CRACKED }
## What becomes of whoever hammers on Slash: nothing, or their beam goes out. With COMBO three presses belong together, the third is a
## big one, and after that it's out as well. With BEAM each slash into nothing makes it shorter, until it goes out.
enum Swing { FREE, COMBO, BEAM, STEADY }
## What the canyon does in every round while both ways of a flip are being tried out: nothing of the kind, everybody falls up, or
## it turns onto its head with everybody still the right way up.
enum Flip { OFF, UP, OVER }
enum Light { MIX, DAY, NIGHT }
enum Mode { LAST, SLAYER, DESK, RUN, PAY }
const SKILL_NAMES := ["CHILLER", "TRY-HARD", "CRACKED"]
const MODE_NAMES := ["LAST MAN STANDING", "DEATHMATCH", "HOT ROCK", "GATE RUN", "GOLDEN SWORD"]
const WORLD_NAMES := ["NORMAL", "LOW GRAVITY", "HIGH GRAVITY", "FLIP WORLD", "TAILWIND", "HEAT HAZE", "SWING WORLD", "ROLL WORLD"]
const WORLD_HINTS := [
	"NO WORLD EFFECT.",
	"LONGER HANG TIME. LEAD YOUR LANDINGS.",
	"FALL FAST. DOUBLE JUMP FOR HIGH ROOFS.",
	"FALL UP. JUMP DOWN. AIM AS USUAL.",
	"EVERYONE RUNS 30 PERCENT FASTER.",
	"ALL SHOTS MOVE AT HALF SPEED.",
	"THE CANYON TURNS TO ITS OTHER SIDE.",
	"THE CANYON TIPS ONTO ITS SIDE.",
]
const RANDOM_FORM := Powers.FAMILIES + 1
const ALL_FORMS := (1 << Powers.FAMILIES) - 1
const ALL_WORLDS := (1 << World.ROLL) - 1
## Every power-up for a sword, one bit each in the order of Perks.Perk. Above those is one for each way that a prize can turn the
## canyon, in the order of Perks.TURNS.
const SWORD_PERKS := (1 << 8) - 1
const CARDS := {World.TILT: 1 << 8, World.ROLL: 1 << 9, World.SWING: 1 << 10}
const ALL_PERKS := (1 << 11) - 1

# Files saved before the pool was marked could only hold these five.
const FIRST_WORLDS := 31
const TOGGLE := [false, true]
const LEVELS := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const OPTIONS := {
	&"ammo": [1, 2, 3, 4, 5, 6, 7, 8, 9],
	&"start_form": [0, 1, 2, 3, 4, 5, 6, 7, 8, RANDOM_FORM],
	&"start_shield": TOGGLE,
	&"warm_up": TOGGLE,
	&"respawn": [0, 1, 2, 3, 4, 5, 8],
	&"seconds": [15, 20, 30, 45, 60],
	&"wide": TOGGLE,
	&"dynamic_camera": TOGGLE,
	&"flow": TOGGLE,
	&"dash_ways": TOGGLE,
	&"climb": TOGGLE,
	&"fists": TOGGLE,
	&"boots": TOGGLE,
	&"hop_home": TOGGLE,
	&"bro_fu": TOGGLE,
	&"rally": TOGGLE,
	&"zombies": TOGGLE,
	&"poison": TOGGLE,
	&"throw_gold": TOGGLE,
	&"photo_finish": TOGGLE,
	&"solo": TOGGLE,
	&"bets": TOGGLE,
	&"cache_amount": [1, 2, 3, 4, 5],
	&"cache_delay": [1, 2, 3, 4, 5, 6, 8, 10],
	&"special_delay": [1, 2, 3, 4, 5, 6, 8, 10],
	&"heads_up": TOGGLE,
	&"pinata": TOGGLE,
	&"first": [First.MIX, First.SUIT, First.WORLD],
	&"shield": TOGGLE,
	&"duration": [4, 6, 8, 10, 12, 15],
	&"restless": TOGGLE,
	&"lifts": TOGGLE,
	&"glass": TOGGLE,
	&"pods": TOGGLE,
	&"doors": TOGGLE,
	&"spikes": TOGGLE,
	&"rockfall": TOGGLE,
	&"charges": TOGGLE,
	&"stones": TOGGLE,
	&"still": TOGGLE,
	&"to_win": [4, 7, 10],
	&"tilt": [Tilt.NEVER, Tilt.SOMETIMES, Tilt.FALLS, Tilt.ALWAYS],
	&"disarms": TOGGLE,
	&"skill": [Skill.CHILLER, Skill.TRY_HARD, Skill.CRACKED],
	&"light": [Light.MIX, Light.DAY, Light.NIGHT],
	&"music_volume": LEVELS,
	&"effects_volume": LEVELS,
	&"rumble": LEVELS,
}
# What can come up in a match, one bit for each.
const POOLS := {&"forms": ALL_FORMS, &"worlds": ALL_WORLDS, &"perks": ALL_PERKS}
# What a sword fight does without, whatever the settings say.
const BARE := {&"ammo": 0, &"start_form": 0, &"start_shield": false, &"forms": 0, &"shield": false, &"hop_home": false,
	&"bro_fu": false, &"rally": false, &"zombies": false, &"poison": false, &"throw_gold": false, &"photo_finish": false,
	&"bets": false, &"pinata": false, &"spikes": false, &"charges": false, &"stones": false, &"fists": true,
	&"boots": true, &"climb": true}

@export var mode := Mode.LAST
@export var ammo := 5
@export var start_form := RANDOM_FORM
@export var start_shield := false
@export var warm_up := true
@export var respawn := 0
@export var seconds := 30
@export var wide := true
@export var dynamic_camera := true
@export var flow := true
@export var dash_ways := true
@export var climb := true
@export var fists := true
@export var boots := true
@export var hop_home := true
@export var bro_fu := true
@export var rally := true
@export var zombies := true
@export var poison := true
@export var throw_gold := true
@export var photo_finish := true
## Four players fight everyone for themselves instead of two against two.
@export var solo := false
@export var bets := true
@export var cache_amount := 2
@export var cache_delay := 4
@export var special_delay := 4
@export var heads_up := true
@export var pinata := true
@export var first := First.MIX
@export var shield := false
@export var duration := 8
## The canyon also turns by itself, about once a round.
@export var restless := true
@export var lifts := true
@export var glass := true
@export var pods := true
@export var doors := true
@export var spikes := true
@export var rockfall := true
@export var charges := true
@export var stones := true
@export var still := false
## It used to be a choice between swords and guns. This stays true until nobody asks any more.
var swords: bool:
	get: return true
	set(_no): pass
## How many rounds win a match of Last Man Standing.
@export var to_win := 7
## Of every four maps the canyon falls onto its back in the middle of one, and lies on it from the start of another.
@export var tilt := Tilt.SOMETIMES
## Only the page's address asks for one of the two flips, and it's never saved.
@export var flip := Flip.OFF
## Every prize turns the canyon. Only the page's address asks for that, and it's never saved.
@export var all_turns := false
## A sword flies in an arc, and the longer they wind up the further it goes. Without it, it flies straight ahead and then drops.
## Only the page's address asks for that, and it's never saved.
@export var arc := true
## What becomes of somebody who slashes again and again. Only the page's address asks for that as well.
@export var swing := Swing.FREE
## Trial: ticks to slash back after a touch, ticks the blade guards on after a fresh slash, how many ticks since the last one make it
## fresh, and ticks to stand by a partner until they're back.
@export var late_block := 3
@export var guard := 0
@export var fresh := 30
@export var revive := 0
## Trial: how often a round somebody comes back when their partner cuts a rival.
@export var avenge := 0
## Trial: whoever is out gets up again after this many ticks if their partner still stands, this often a round.
@export var gets_up := 0
@export var again := 1
## Trial: 1 for computers to run away for that long.
@export var hold := 0
## Trial: for how many ticks the beam is out after a slash that has killed somebody. One that was thrown drops there.
@export var spent := 0
## Trial: 1 to come back where they fell instead of where it's safest. And whoever's left gets their partner's sword: 1 as a second
## one, 2 to hit all round with both.
@export var here := 0
@export var heir := 0
## Whoever is cut with their sword in hand only loses hold of it. Without this, one cut is the end, sword or no sword.
@export var disarms := false
## How well the computer players fight, in a sword fight only.
@export var skill := Skill.TRY_HARD
@export var light := Light.MIX
@export var music_volume := 10
@export var effects_volume := 10
@export var rumble := 7
@export var forms := ALL_FORMS
@export var worlds := ALL_WORLDS
@export var perks := ALL_PERKS

## Whether a flip turns the whole canyon onto its head. If not, the rock stays where it is and everybody on it falls up. Main says
## so when it starts, and that's how it is from then on.
static var upends := false


## Whether a prize may turn the canyon this way and back again. TILT WORLD only says what it does by itself.
func brings(turn: World) -> bool:
	if flip:
		return false
	var cards := perks & ~SWORD_PERKS
	if all_turns and not cards:
		cards = ALL_PERKS
	return cards & int(CARDS.get(turn, 0)) != 0


## Whether every prize turns it: because the page's address asks for that, or because there are no others left.
func only_turns() -> bool:
	return all_turns or (perks != 0 and not perks & SWORD_PERKS)


## The same rules without everything that a sword fight does without.
func bared() -> Resource:
	var bare: Resource = duplicate()
	for key: StringName in BARE:
		bare.set(key, BARE[key])
	return bare


# What everyone holds at the start of a map. Early in a match, Warm Up keeps the suit and
# its effect but fires one big shot per press. "other" is the second gun that whoever was out first can choose.
func starting_power(seed_key: int, early := false, other := false) -> int:
	if not start_form:
		return 0
	var roll := posmod(seed_key + 79, Powers.COUNT)
	if start_form != RANDOM_FORM:
		roll += start_form - 1 - roll % Powers.FAMILIES
	elif other:
		roll = Powers.unlike(roll + 1, seed_key) - 1
	if early and warm_up:
		roll += Powers.FAMILIES * (Powers.Pattern.HEAVY - Powers.pattern(roll + 1))
	return roll + 1


## Whether an effect turns the whole map. The fight waits while it does, and there's always a warning.
static func turns(effect: int) -> bool:
	return effect >= World.SWING or (upends and effect == World.FLIP)


## What an effect is called on screen.
static func world_name(effect: int) -> String:
	return "TILT WORLD" if effect == World.TILT else WORLD_NAMES[effect]


## What a way to play is called on screen.
func mode_name(kind: Mode) -> String:
	return MODE_NAMES[kind]


## What can be played, in the order of the menu.
static func modes(_swords := true) -> Array[Mode]:
	return [Mode.SLAYER, Mode.LAST, Mode.PAY]


## How many seconds someone is out for, or 0 for until the next map. Left on automatic it's shorter one against one,
## where there's nobody else to fight meanwhile.
func return_delay(scoring: Mode, crowd := 4) -> int:
	if scoring == Mode.LAST:
		return 0
	if respawn:
		return respawn
	return 1 if crowd == 2 else 2


# Writes only what differs from the defaults, so a default that changes later still reaches everyone who left it alone.
func save_to(path: String) -> Error:
	var file := ConfigFile.new()
	var defaults: Resource = get_script().new()
	file.set_value("lobby", "mode", mode)
	file.set_value("lobby", "changes_only", true)
	for key: StringName in OPTIONS.keys() + POOLS.keys():
		if get(key) != defaults.get(key):
			file.set_value("rules", key, get(key))
	file.set_value("rules", "known_worlds", ALL_WORLDS)
	file.set_value("rules", "known_perks", ALL_PERKS)
	return file.save(path)


func accepts(key: StringName, value: Variant) -> bool:
	if POOLS.has(key):
		return value is int and value >= 0 and value <= POOLS[key]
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
	for key: StringName in OPTIONS.keys() + POOLS.keys():
		if not accepts(key, file.get_value("rules", key, get(key))):
			return ERR_INVALID_DATA
	mode = selected
	for key: StringName in OPTIONS.keys() + POOLS.keys():
		set(key, file.get_value("rules", key, get(key)))
	# Older files spell out every rule. If the loadout in one is the old default, move it to the new one.
	if not file.has_section_key("lobby", "changes_only") and shield and not start_form and not start_shield:
		start_form = RANDOM_FORM
		shield = false
	# A full pool stays full when a later version adds effects. A trimmed one stays trimmed.
	var known: Variant = file.get_value("rules", "known_worlds", FIRST_WORLDS)
	if known is int and worlds == known:
		worlds = ALL_WORLDS
	# Older files don't know that a prize can turn the canyon. They get those as well, unless they have no power-ups at all or
	# never want to see it on its back.
	known = file.get_value("rules", "known_perks", SWORD_PERKS)
	if known is int and perks:
		var news := ALL_PERKS & ~(known as int)
		if tilt == Tilt.NEVER:
			news &= ~int(CARDS[World.TILT])
		perks = perks & known | news
	return OK
