extends Node
# Everything players hear. tools/audio makes the clips in game/audio, and this picks them, places
# them across the screen and mixes them. It reads the game and never changes it, so its random
# numbers are its own.

const Consolation = preload("res://game/ui/consolation.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Model = preload("res://game/view/crew/fighter_model.gd")
const Music = preload("res://game/audio/music.gd")
const Perks = preload("res://game/perks.gd")
const Podium = preload("res://game/ui/podium.gd")
const Roster = preload("res://game/view/crew/roster.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Sword = preload("res://game/sword.gd")
const CENTRE := Vector2(640, 360)
# How each cue is mixed: its group, its level in decibels and how far its pitch may stray. A cue with no
# line of its own uses the one for its first word. The files in game/audio say which cues there are and
# how many takes each one has.
const MIX := {
	&"ko_blow": [&"kill", -5.0, 0.03],
	&"ko_burst": [&"kill", -2.0, 0.05],
	# Pieces of them coming down: a fast one, a slow one and a head.
	&"ko_chunk": [&"chunk", -9.0, 0.12],
	&"ko_scrap": [&"chunk", -9.0, 0.12],
	&"ko_head": [&"chunk", -5.0, 0.06],
	# How they died, named after Series.how, when there's something to say about it.
	&"how": [&"how", -9.0, 0.0],
	&"how_blast": [&"how", -7.0, 0.0],
	# The world about to change, changing, and winding back as it ends, all named after Rules.World. A
	# canyon that turns has to lock into place too, and one that has fallen over gets up with sounds of its own.
	&"omen": [&"world", -6.0, 0.0],
	&"world": [&"world", -4.0, 0.0],
	&"turned": [&"world", -4.0, 0.0],
	&"turned_tilt": [&"world", -1.0, 0.0],
	&"stand": [&"world", -6.0, 0.0],
	&"stood": [&"world", -4.0, 0.0],
	&"end": [&"world", -9.0, 0.0],
	&"guard": [&"guard", -3.0, 0.04],
	&"perfect": [&"guard", -2.0, 0.0],
	&"dodge": [&"guard", -5.5, 0.08],
	&"dig": [&"rock", -7.5, 0.06],
	&"dig_big": [&"rock", -6.5, 0.06],
	&"punch": [&"fist", -7.0, 0.03],
	&"clash": [&"fist", -5.0, 0.03],
	# Every sword has a voice of its own, named after BLADES, so people can hear whose it is, where it's
	# flying and where it has ended up. Having it back is worth a little fanfare.
	&"slash": [&"sword", -10.0, 0.008],
	# If three make a row, the last one opens wide. Then their beam is blown out, and until it lights up again every press only
	# strikes a flint.
	&"third": [&"sword", -9.0, 0.03],
	&"snuff": [&"sword", -9.0, 0.0],
	&"flint": [&"sword", -16.0, 0.05],
	&"relight": [&"sword", -10.0, 0.0],
	&"draw": [&"sword", -18.0, 0.04],
	&"sling": [&"sword", -14.0, 0.04],
	# Winding up for one clicks from step to step, and rings when it won't go any further. The more of that there was, the more
	# air it takes along.
	&"wind": [&"wind", -10.0, 0.0],
	&"full": [&"wind", -8.0, 0.0],
	&"whoosh": [&"sword", -9.0, 0.03],
	&"stick": [&"sword", -9.0, 0.005],
	&"fetch": [&"sword", -6.0, 0.0],
	&"here": [&"sword", -11.0, 0.0],
	&"ping": [&"sword", -13.0, 0.0],
	&"fly": [&"flight", -16.0, 0.0],
	# A blade that goes through somebody, one that only gets their sword, which whirls away, two that meet, and one that's
	# sent back.
	&"cut": [&"duel", -6.0, 0.03],
	&"disarm": [&"duel", -4.0, 0.03],
	&"lost": [&"duel", -8.5, 0.0],
	&"clash_bang": [&"duel", -2.5, 0.02],
	&"parry": [&"duel", -7.0, 0.0],
	# Boots on a head are the end too. It splutters out from under them, and once they're gone the face pops back up.
	&"stomp": [&"duel", -4.0, 0.03],
	&"stomp_pop": [&"duel", -7.0, 0.04],
	# Nobody dies of a fist or a falling rock, so these are a hollow head and a horn with a bulb. They do cost somebody
	# their sword, so everything makes room for them the way it does for a blade. Then somebody lands on their backside and
	# gets up again, or the horn gets its shape back.
	&"sock": [&"duel", -3.0, 0.03],
	&"boop": [&"duel", -5.0, 0.03],
	&"boop_up": [&"duel", -12.0, 0.02],
	&"flop": [&"silly", -14.0, 0.04],
	&"up": [&"silly", -12.0, 0.03],
	# A power-up tells everybody what that sword can do now, and when it does it, it has the same voice. One that comes up
	# only calls, and the one that's one too many rolls away.
	&"perk": [&"prize", -4.0, 0.0],
	# Wherever the golden sword goes is news: somebody has it, it lands, or it stands somewhere else.
	&"take": [&"prize", -4.0, 0.0],
	&"stick_gold": [&"prize", -8.0, 0.0],
	&"here_gold": [&"prize", -9.0, 0.0],
	&"gleam": [&"prize", -11.0, 0.0],
	&"shed": [&"prize", -12.0, 0.03],
	&"whirl": [&"sword", -14.0, 0.03],
	&"heft": [&"sword", -9.5, 0.03],
	&"fan": [&"sword", -12.0, 0.0],
	&"ricochet": [&"sword", -9.0, 0.0],
	# When sudden death starts, every sword that's lying about flies home at once.
	&"home": [&"flight", -8.0, 0.01],
	# Its owner can call it back too. They strain at it until it tears loose, it rolls home, and it smacks into their palm.
	&"pull": [&"flight", -15.0, 0.02],
	&"tug": [&"sword", -7.0, 0.02],
	&"come": [&"flight", -15.0, 0.0],
	&"palm": [&"sword", -4.0, 0.02],
	# If it's a hook, they fly to it instead: the line goes tight, and it takes them along until they're there, or it snaps.
	# Whoever is in their way goes down like a set of pins.
	&"hook": [&"duel", -9.0, 0.02],
	&"reel": [&"flight", -9.0, 0.0],
	&"hook_home": [&"duel", -7.5, 0.03],
	&"hook_lost": [&"duel", -11.0, 0.03],
	&"strike": [&"duel", -4.0, 0.03],
	&"bore": [&"rock", -10.0, 0.04],
	&"hum": [&"fuse", -10.0, 0.0],
	&"boom": [&"blast", -4.0, 0.03],
	&"bulb": [&"blast", -8.0, 0.03],
	# And their boots. The whistle warns whoever is underneath.
	&"dive": [&"whistle", -7.0, 0.02],
	&"thud": [&"fist", -7.0, 0.04],
	&"plop": [&"fist", -8.0, 0.04],
	# A pit in a canyon that's lying down is one huge clay pot. It answers whoever comes down in it, and a new one is only
	# just finished.
	&"tumble": [&"duel", -5.0, 0.03],
	&"kip": [&"duel", -7.0, 0.03],
	&"pit": [&"blast", -10.0, 0.03],
	# Four people do these all the time, so they stay under everything that matters more.
	&"jump": [&"move", -18.0, 0.04],
	&"flip": [&"move", -18.0, 0.04],
	&"kick": [&"move", -14.0, 0.04],
	&"cling": [&"move", -15.0, 0.05],
	&"scrape": [&"wall", -20.0, 0.08],
	&"land": [&"move", -21.0, 0.06],
	&"dash": [&"move", -14.0, 0.04],
	&"rush": [&"move", -10.0, 0.04],
	&"rush_level": [&"move", -12.0, 0.04],
	&"launch": [&"pad", -9.0, 0.02],
	&"warp": [&"pad", -7.0, 0.03],
	&"return": [&"pad", -7.0, 0.04],
	# In teams whoever has been cut gets up again, once all of them is back together. The picture takes just as long for that.
	&"mend": [&"pad", -11.0, 0.0],
	# What can hurt them. A roof of rock cracks with the first hit. Whatever comes loose shakes until it drops, and breaks
	# up where it lands.
	&"split": [&"hazard", -4.0, 0.02],
	&"loose": [&"hazard", -4.0, 0.0],
	&"crash": [&"hazard", -6.0, 0.04],
	&"crack": [&"hazard", -6.0, 0.03],
	&"glass": [&"hazard", -6.0, 0.03],
	&"teeth": [&"hazard", -5.0, 0.0],
	&"spikes": [&"hazard", -5.0, 0.02],
	# What the bros have to say. When nobody has won, a balloon takes the word from them, so it shares their voice.
	&"says": [&"says", -6.0, 0.02],
	&"win": [&"says", -7.0, 0.0],
	# How a map starts and ends.
	&"count": [&"round", -9.0, 0.0],
	&"clack": [&"round", -9.0, 0.02],
	# The clock on the town hall counts down to sudden death, and then its bell strikes.
	&"tock": [&"round", -8.0, 0.0],
	&"toll": [&"round", -7.0, 0.0],
	&"go": [&"round", -3.0, 0.0],
	&"five": [&"round", -6.0, 0.03],
	&"columns": [&"round", -7.5, 0.0],
	# Whoever has lost gets something for the next round. It's a small comfort, so it stays below what the winner has to say.
	&"gift": [&"round", -18.0, 0.0],
	# The ropes around the last ring throw people back.
	&"rope": [&"rope", -6.0, 0.02],
	# People hear these while they're reading. A page is a dozen stones, one after the other.
	&"menu": [&"menu", -11.0, 0.02],
	&"menu_tap": [&"menu", -10.0, 0.04],
	&"stone": [&"stone", -17.0, 0.06],
}
# Every group has voices of its own, so a busy fight can't cut a kill short.
const VOICES := {
	&"kill": 8, &"chunk": 4, &"how": 3, &"prize": 4, &"world": 3, &"guard": 4, &"rock": 4, &"move": 6, &"pad": 3, &"hazard": 4,
	&"whistle": 4, &"fist": 5, &"blast": 4, &"fuse": 7, &"rope": 4, &"round": 6, &"menu": 3, &"stone": 5, &"sword": 8, &"flight": 8,
	&"duel": 7, &"silly": 4, &"says": 1, &"wind": 6, &"wall": 8,
}
# What everyone's sword is made of, in the order they sit.
const BLADES := ["deep", "glass", "steel", "hot"]
# What a press in a menu sounds like. The rest are a tap.
const PRESSES := {
	Controls.Cue.START: &"menu_press", Controls.Cue.SOLO: &"menu_press", Controls.Cue.GUIDE: &"menu_press", Controls.Cue.SETTINGS: &"menu_press",
	Controls.Cue.BACK: &"menu_back", Controls.Cue.LEAVE: &"menu_back", Controls.Cue.JOIN: &"menu_join",
	Controls.Cue.NEED_DEVICE: &"menu_no", Controls.Cue.OCCUPIED: &"menu_no",
}
# Different sounds of a group that fall on the same tick are each this much quieter for every doubling of them. A punch and a dive
# that land together would clip.
const MAKE_ROOM := {&"fist": 3.0}
# A placed voice is half as loud on each side as one in the middle of the mix. This makes up for some of that: the
# rest, and Music.LEVEL, keep the busiest fights from clipping.
const PLACED_DB := 2.2
# The rewind takes this long, and stops as the world goes back.
const REWIND := 0.5
# The canyon turning back is the same turn a little lower.
const TURN_BACK := 0.94
# What people do all the time, which makes room for whatever matters more.
const EVERYDAY: Array[StringName] = [&"guard", &"rock", &"pad", &"move", &"rope", &"sword", &"silly", &"wind", &"wall"]
# A bang that's still ringing steps back this far for a kill.
const STEP_BACK_DB := -6.0
# How loud something is says how much it matters. Whatever starts leaves everything before it this much
# quieter than itself, so the busier it gets, the shorter things ring. What began up to this long ago belongs with it, and
# what's quieter than this pushes nothing.
const NEWER := 9.0
const SAME := 0.09
const SPEAKS := -8.5
# After a kill, or whatever else blades do to each other, what people do all the time is hardly heard for this long. Their
# feet never are.
const AWE := 0.5
const AWE_DB := -7.0
const FEET_DB := -5.0
# These push nothing either. Nobody misses them, or the ones after them, while something is ringing that's this much louder.
# It fades by so many dB a second.
const LITTLE: Array[StringName] = [&"move", &"rock", &"chunk", &"wall"]
const SMALL: Array[StringName] = [&"sword", &"silly", &"fist", &"wind"]
const DROWNS := 8.0
const FADES := 40.0
# What computers do is this much softer there for as long as somebody who's playing is alive, unless it happens this close
# to them, and some of it isn't heard at all.
const AMONG_DB := -8.0
const BESIDE := 260.0
const UNSEEN: Array[StringName] = [&"draw", &"jump", &"flip", &"kick", &"land", &"dash", &"thud", &"dig"]
# Whoever dies this soon after someone else shares the blow. Two of them would peak far higher than one.
const BLOW_TIME := 0.09
# While somebody has been cut or jumped on and hasn't burst yet, only these can be heard.
const LOCKED: Array[StringName] = [&"duel", &"kill", &"menu"]
# A slash that only gets dirt, a fist that only gets air, a sword that only fell down, two that meet in the air, somebody
# who dives, how they come down, and a canyon that turns without falling over.
const DIRT_DB := -4.0
const AIR_DB := -2.0
const FELL_DB := -8.0
const MIDAIR_DB := -3.0
const DIVE_DB := -4.0
const THUD_DB := -3.0
const TURN_DB := -6.0
# One, two, big: the second slash of a row is a third higher, and the last one a fifth lower than the first. If slashes use the beam
# up instead, they get higher the less of it is left. Either way every sword stays in the key of the music.
const ROW: Array[float] = [1.0, 1.189, 0.667]
const SHORT: Array[float] = [1.0, 1.189, 1.335]
# The steps a wind-up climbs, in semitones, and how much louder each one is. It ends two octaves up.
const WINDS := [0, 5, 10, 12, 17, 22]
const WIND_DB := 1.6
# From this far wound up on, a throw takes air along.
const HARD := 0.2
# How fast they have to come down a wall for their hand to smack onto it as hard as it gets, how long that has to itself, and
# how long it takes from one handful of rock to the next.
const SKID := 500.0
const SMACK := 0.1
const RUBS := 0.22
# Whatever goes on and on gets on people's nerves. Once a slide has lasted this long it sinks back to a trickle: this much
# quieter, and half as often.
const WEARS := Vector2(0.5, 1.5)
const WORN_DB := -6.0
# A dive is a warning, so only those hear it who have somebody coming down on them, or this close beside them.
const UNDER := 80.0
# Somebody who's down shakes their head this long before they're up, and somebody who's flat pops up in this little time. A
# sword that's called doesn't answer more often than this.
const WAKE := 0.3
const SPRINGS_BACK := 0.08
const ANSWER_GAP := 0.8
# Who has got which power-up matters more than the fight around it, for this long. The one it pushes out drops after that.
const NEWS := 0.7
const SHED_WAIT := 0.6
# The bell for sudden death rings alone for as long as the clock takes from one tick to the next.
const NOON := 1.0
# Everybody goes by the clock and its bell. A kill and what somebody has to say about it, news and swords on their way home
# may come close to them. Everything else steps back, even if it has only just begun, and what starts up to this long after
# them is softer. If the band plays on behind them, the first two ticks are only taps that nobody has to step back for, and
# the last one and the bell are louder.
const CLOCK: Array[StringName] = [&"clack", &"tock_low", &"tock_high", &"toll"]
const BIG: Array[StringName] = [&"kill", &"says", &"prize", &"world", &"flight"]
# What goes on when a round is over.
const LASTING: Array[StringName] = [&"fuse", &"flight"]
const CLEAR := 0.2
const CLEAR_DB := -6.0
const LONE_DB := 3.0
const TAP_DB := -3.0
# How long it takes to pull the golden sword out of the rock.
const POPS := 0.15
# A sword on its way through rock growls this often, and somebody on their way to their hook crashes this often and as if
# they left a hole this wide. If one starts to hum this soon after another, nobody needs to hear both. An extra one that
# sticks or bounces is hardly worth a sound.
const BORE_GAP := 0.16
const CRASHES := 40
const SAME_HUM := 0.1
const SPARE_DB := -8.0
# Once the canyon has fallen, everyone drops after it at the same time, within this long. They're heard one after the other,
# each at a pitch of their own.
const DROP_TIME := 0.5
const PLOP_GAP := 0.035
const PLOPS := [1.0, 1.12, 0.89, 1.26]
# All a bro ever says is "bro", each of them in his own way. Whoever wins a round always does, and makes more of the second
# and the third one. While a round goes on it takes this many knocked out in a row, and he lets the splatter die away first.
# It would stop being funny if they said more, so before that they've all been quiet for this long.
const SAYS_WAIT := 0.45
const WINS: Dictionary[int, String] = {2: "two", 3: "three"}
const STREAK := 2
const BRAGS := 8.0
# But nobody goes through a whole match without a word. Whoever still hasn't had one after this long takes their next chance.
const PATIENCE := 12.0
# Whoever loses their sword lets it whirl away before they complain, if it has been quiet for this long. Then nobody does again
# for a good while.
const ROBBED_WAIT := 0.5
const QUIET_FOR := 2.5
const SULKS := 30.0
# Whoever wins the match lets the fanfare finish. This long after him whoever went down last answers, if they were only one
# round behind.
const PROUD_WAIT := 0.7
const ANSWER_WAIT := 2.4
# Two people can be the same bro, and then the second one sounds this much higher.
const SECOND_BRO := 1.12
# How close to a sword something has to happen to be its doing, in pixels.
const ITS_DOING := 48.0
# A sword somebody calls jumps into their hand when it's this close to the middle of them. On its way across the whole map it
# climbs this many steps, and each one is this much louder. The last ones are the shortest: one starts this far from there, the
# one before it four times as far, the one before that nine times.
const CAUGHT := 50.0
const COMES := 8
const COMES_DB := 1.4
const COMES_LAST := 8.0
# How long after the blow the first piece may be heard landing, how long after one the next may, and how fast it has to
# be, in pixels a second, to splat. A head is always heard.
const PIECE_WAIT := 0.11
const PIECE_GAP := 0.08
const PIECE_SPLAT := 480.0
# This many are enough.
const PIECES := 3
# It steps back a little, and so does the music, while something is about to happen to the whole arena: until the
# spikes are out, or the world has changed.
const HUSH := 1.3
# How long after the blow the boots are gone and a face can pop back up (see HELD in pancake.gd), and whatever did it gets the
# last word.
const POP_WAIT := Fighter.PERCH_TIME + TICK
const LAST_WORD := 0.14
# Something that has blown up has to stop ringing first, before anyone can cough.
const COUGHS := 0.8
# It has shaken the room by the time it gets someone.
const BANG_KO_DB := -2.0
# Whatever cracks a roof goes first. A loose rock shakes for this long at the pitch it was made at.
const SPLIT_WAIT := 0.05
const SHAKE := 0.5
# A dash at least this steep sounds like one that goes straight up or down.
const LEAN := 0.3
# What a sound that's cut short loses each tick, until there's nothing left of it.
const FADE_DB := 10.0
const SILENT_DB := -50.0
# Big rocks that break up this close together have to share the room, and so do swords that blow up.
const CRASH_TIME := 0.3
const CRASH_DB := -3.0
# The rock slides into a new pit once the bang that has torn it open is almost over.
const SLIDE := 0.35
# Two rivals down within this long were one good move, and the clap comes this long after it.
const TOGETHER := 0.5
const CLAP_WAIT := 0.34
# The blocks start this long before the queue opens, and close on "go".
const COUNT_IN := 0.5
# Whoever has won speaks up as the point lands on the board: see LAND in game/ui/board.gd.
const WIN_WAIT := Series.RESULT_GUARD + 0.26
# The gifts for everybody else go up in steps that fit every chord of the song.
const GIFTS := [1.0, 1.122, 1.498, 2.0]
# The fanfare lands on its third beat, and that's when the word on the results page drops into place: see STANDS and DROPS in
# game/ui/podium.gd.
const LANDING := (Music.PAUSE + 2) * 60.0 / Music.TEMPO
# Whatever somebody tries on the page with the controls is a little quieter, because there's no fight to be heard over.
const GUIDE_DB := -2.0
# Moving a sword up or down by a fourth keeps it in key with the music, and so do these steps.
const FOURTH := 1.335
const SCALE := [1.0, 1.122, 1.26, 1.498, 1.682]
const TICK := 1.0 / 60

# A fist sends somebody flying until they sit on their backside, and a falling rock leaves them flat.
enum Down { FLIES, SITS, FLAT }


## A cue waiting for its moment, at a point on the screen.
class Cue:
	var name: StringName
	var at: Vector2
	var lift: float
	var pitch: float
	var wait: float

	func _init(what: StringName, where: Vector2, louder: float, higher: float, seconds: float) -> void:
		name = what
		at = where
		lift = louder
		pitch = higher
		wait = seconds


var _rng := RandomNumberGenerator.new()
var _groups: Dictionary[StringName, Array] = {}
var _clips: Dictionary[StringName, AudioStream] = {}
var _takes: Dictionary[StringName, int] = {}
var _cold: Array[StringName] = []
var _packs: Dictionary[StringName, Array] = {}
var _kills: Array[Vector2] = []
var _blow := 0.0
# How much longer what people do all the time stays back, and whether somebody has been cut and everybody waits for the blow.
var _awe := 0.0
var _quiet := false
# What the slashes that have just got to somebody sounded like. What comes of them shows a little later, and then it's silent.
var _touched: Array[StringName] = []
# How much longer the clock has the word.
var _clear := 0.0
# How loud the loudest of what has just been played still is, and how much softer whatever is happening right now is.
var _top := SILENT_DB
var _soft := 0.0
# How long this has been going on, and until when nothing pushes a voice back.
var _now := 0.0
var _safe: Dictionary[AudioStreamPlayer2D, float] = {}
# What goes on once they breathe again, and how loud it was.
var _frozen: Dictionary[AudioStreamPlayer2D, float] = {}
# Who's down, and how. When everyone's sword last answered.
var _down: Dictionary[int, Down] = {}
var _answered: Dictionary[int, float] = {}
# How much longer the next big rock shares the room with the last one, and the next sword that blows up.
var _crash := 0.0
var _boom := 0.0
# Where one of the small bangs beside a sword was last.
var _bulb := Vector2.INF
# Whether everyone's last slash was with their second sword, and when they last growled through rock.
var _second: Dictionary[int, bool] = {}
var _bored: Dictionary[int, float] = {}
# Who has just dashed, and may still change their mind about the way.
var _dashes: Array[int] = []
# How often everyone's wind-up has clicked so far.
var _clicks: Dictionary[int, int] = {}
# How long until it scrapes again under everyone who has hold of a wall.
var _grips: Dictionary[int, float] = {}
# Whoever is about to get up again.
var _mending: Array[int] = []
var _landed := 0.0
# How many more pieces of whoever died last anyone gets to hear.
var _pieces := 0
var _settled := 0.0
var _queue: Array[Cue] = []
# The sounds that last only as long as somebody keeps doing something, and how to tell whether they still are.
var _held: Dictionary[AudioStreamPlayer2D, Callable] = {}
# What some of these come from, which gets about while they last.
var _follows: Dictionary[AudioStreamPlayer2D, Callable] = {}
# What everyone who's trying moves on the page with the controls has done last.
var _tries: Dictionary[int, StringName] = {}
# When each side last knocked someone out.
var _struck: Dictionary[int, float] = {}
var _pressed := &""
# Who says hello, and at what pitch.
var _hellos: Dictionary[StringName, float] = {}
# Who said something last or is about to, how long ago that was, and how long until somebody may complain again.
var _speaker := -1
var _said := INF
var _sulk := 0.0
# How many times everybody has had a word in this match, and how long it has been going on.
var _heard: Dictionary[int, int] = {}
var _played := 0.0
# Who knocked somebody out last, how many everybody has since they were knocked out themselves, who went down last, and how many
# rounds each side has won.
var _champion := -1
var _streaks: Dictionary[int, int] = {}
var _beaten := -1
var _wins: Dictionary[int, int] = {}
var _paused := false
var _series: Series
# How far into its phase and its map the match was a tick ago.
var _clock := 0.0
var _elapsed := 0.0
# The last world there was, and how long it had left a tick ago.
var _world := Rules.World.NORMAL
# How much longer whoever lands is coming down after the canyon.
var _aloft := 0.0
var _world_left := 0.0
var _music := Music.new()
# How much longer a warning needs room.
var _hush := 0.0


func _ready() -> void:
	for bus: String in ["Music", "Effects"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	add_child(_music)
	for group: StringName in VOICES:
		_groups[group] = []
		for i: int in VOICES[group]:
			_groups[group].append(_placed_voice())
	for file: String in ResourceLoader.list_directory("res://game/audio"):
		if file.ends_with(".res"):
			var take := file.get_basename()
			var cue := StringName(take.left(take.rfind("_")))
			_takes[cue] = _takes.get(cue, 0) + 1
			_cold.append(StringName(take))


func _exit_tree() -> void:
	for group: Array in _groups.values():
		for voice: AudioStreamPlayer2D in group:
			voice.stop()
			voice.stream = null


func _placed_voice() -> AudioStreamPlayer2D:
	var voice := AudioStreamPlayer2D.new()
	voice.bus = &"Effects"
	voice.attenuation = 0.0
	voice.panning_strength = 3.0 # At the edge of the screen it's nearly all in one speaker.
	add_child(voice)
	# A voice starts in its internal tick. An idle one would miss this tick's, and a browser would
	# play it silent until the next.
	voice.set_physics_process_internal(true)
	voice.finished.connect(voice.set_physics_process_internal.bind(true))
	return voice


# Browsers unpack a whole clip the first time it plays. Do that ahead of time, one clip a tick.
func _warm_up() -> void:
	if _cold:
		_clip(_cold.pop_front())


func _clip(id: StringName) -> AudioStream:
	if not _clips.has(id):
		_clips[id] = load("res://game/audio/%s.res" % id)
		if OS.has_feature("web"):
			AudioServer.register_stream_as_sample(_clips[id])
	return _clips[id]


# Takes are dealt like cards, so none repeats until the rest have had a turn.
func _deal(cue: StringName) -> AudioStream:
	var takes: int = _takes[cue]
	var pack: Array = _packs.get_or_add(cue, [])
	if pack.size() <= 1 and takes > 1:
		# Whatever is left goes on top, so a new pack can't open with the last one's final card.
		var fresh := range(1, takes + 1).filter(func(take: int) -> bool: return take not in pack)
		for i: int in range(fresh.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var swap: int = fresh[i]
			fresh[i] = fresh[j]
			fresh[j] = swap
		pack = fresh + pack
		_packs[cue] = pack
	var take: int = pack.pop_back() if takes > 1 else 1
	return _clip(StringName("%s_%d" % [cue, take]))


## Plays a cue at a point on the 1280 x 720 screen, and says which voice has it.
func play(cue: StringName, at := CENTRE, lift := 0.0, pitch := 1.0) -> AudioStreamPlayer2D:
	if not cue or AudioServer.is_bus_mute(0):
		return null
	var plan := _plan(cue)
	var loud := _level(plan, lift)
	if _series:
		var strikes := cue in CLOCK and lift >= 0.0
		if _clear > 0.0 and not strikes and plan[0] not in BIG and cue not in [&"cut", &"stomp", &"strike"]:
			loud = minf(loud, plan[1] + lift + PLACED_DB + CLEAR_DB)
		if (plan[0] in LITTLE or plan[0] in SMALL) and loud < _top - DROWNS:
			return null
		_top = maxf(_top, loud)
		if plan[0] not in LITTLE and loud >= SPEAKS:
			_push(loud - NEWER, strikes)
		if strikes:
			_clear = CLEAR
	var group: Array = _groups[plan[0]]
	# Voices queue up in the order they were last used. The first idle one gets it, or the oldest if they're all busy.
	var idle := group.filter(func(one: AudioStreamPlayer2D) -> bool: return not one.playing)
	var voice: AudioStreamPlayer2D = (idle + group)[0]
	group.erase(voice)
	group.append(voice)
	# Whatever it was holding before is over.
	_held.erase(voice)
	_follows.erase(voice)
	_frozen.erase(voice)
	_safe[voice] = INF if plan[0] == &"says" else _now + SAME
	voice.stream = _deal(cue)
	voice.position = at
	voice.volume_db = loud
	if _quiet and plan[0] not in LOCKED:
		_freeze(voice)
	voice.pitch_scale = pitch * _rng.randf_range(1.0 - plan[2], 1.0 + plan[2])
	voice.play()
	return voice


# A cue's line in MIX.
func _plan(cue: StringName) -> Array:
	return MIX[cue] if MIX.has(cue) else MIX[StringName(cue.get_slice("_", 0))]


# How loud a cue with this line is right now.
func _level(plan: Array, lift: float) -> float:
	var loud: float = plan[1] + lift + PLACED_DB
	if _hush > 0.0 and plan[0] in EVERYDAY:
		loud += Music.HUSH_DB
	if _awe > 0.0 and plan[0] in EVERYDAY:
		loud += AWE_DB
	if plan[0] == &"move" and _series:
		loud += FEET_DB
	return loud


## Someone pressed something in a menu. Several in one frame make one sound, and the last of them picks it.
func menu(cue: Controls.Cue) -> void:
	if cue:
		_pressed = PRESSES.get(cue, &"menu_tap")


## Someone sat down, and their bro says hello.
func greet(id: int) -> void:
	_hellos[_line(id, "ko")] = _tone(id)


## Part of the wall behind the menus moves or locks, or somebody lands on it, at a point on the screen. The wider
## it is, the lower.
func stone(at: Vector2, wide: float) -> void:
	if _settled <= 0.0:
		_settled = 2 * TICK
		play(&"stone", at, 0.0, clampf(pow(2.2 / wide, 0.3), 0.75, 1.3))


## Somebody tries a move on the page with the controls, at a point on the screen, and it sounds as it does in a match. The
## value of a dash is where it goes: -1 is up, 1 down.
func act(kind: StringName, id: int, at: Vector2, value: int) -> void:
	_tries[id] = kind
	match kind:
		# These last until that player does the next thing. Feet are louder here than in a match, and the hand on a wall keeps up.
		&"dive": _hold(kind, at, func() -> bool: return _tries[id] == kind, GUIDE_DB)
		&"scrape": _hold(kind, at, func() -> bool: return _tries[id] == kind, GUIDE_DB - FEET_DB)
		&"dash":
			_soon(kind, at, GUIDE_DB)
			_soon([&"rush_up", &"rush_level", &"rush_down"][value + 1], at, GUIDE_DB, 1.0, Fighter.LATE_WAY)
		&"stomp":
			_soon(kind, at, GUIDE_DB)
			_soon(&"stomp_pop", at, GUIDE_DB, 1.0, Series.CUT_FREEZE + POP_WAIT)
		&"clash": _soon(&"clash_bang", at, GUIDE_DB)
		&"recall": _soon(&"tug", at, GUIDE_DB)
		&"slash", &"stick", &"fetch", &"lost": _soon(StringName("%s_%s" % [kind, BLADES[id % BLADES.size()]]), at, GUIDE_DB)
		&"jump", &"flip", &"kick", &"cling", &"land", &"thud", &"punch", &"dodge", &"sling", &"disarm", &"cut", &"sock", &"boop":
			_soon(kind, at, GUIDE_DB)


## Which soundtrack plays, by its name in the page's address. It has to be settled before this enters the tree.
func soundtrack(version: StringName) -> void:
	_music.song = Music.SONGS[version]


## How loud the music and the effects are, each from 0 to 1. They're squared because half the signal hardly
## sounds quieter, and a quarter of it sounds about half as loud.
func set_volumes(music: float, effects: float) -> void:
	_music.volume = music * music
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"Effects"), effects * effects)


func event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	# Whoever could be heard being knocked down can be heard landing, and after a canyon that falls over everybody can.
	var kills := kind in [&"ko", &"stomp"] or kind == &"touch" and value
	var soft := not kills and _aloft <= 0.0 and not _down.has(actor) and _among_computers(actor, target, at)
	_soft = AMONG_DB if soft else 0.0
	if not soft or kind not in UNSEEN:
		_tell(kind, actor, target, at, value)
	_soft = 0.0


# Whether this is only between computers, while somebody who's playing is busy elsewhere.
func _among_computers(actor: int, target: int, at: Vector2) -> bool:
	if not _series or actor < 0:
		return false
	var people := _series.controls.humans()
	if actor in people or target in people:
		return false
	var alive := _series.fighters.filter(func(body: Fighter) -> bool: return body.hp > 0 and body.id in people)
	return alive and not alive.any(func(body: Fighter) -> bool: return _series.arena.delta(body.center(), at).length() < BESIDE)


func _tell(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	if _series and _duel(kind, actor, target, at, value):
		return
	match kind:
		&"land" when _aloft > 0.0: _soon(&"plop", at, 0.0, PLOPS[actor % PLOPS.size()], actor * PLOP_GAP)
		&"jump", &"flip", &"kick", &"land", &"launch", &"warp", &"return", &"crack", &"glass", &"clash": _soon(kind, at)
		&"dash":
			_soon(kind, at)
			_dashes.append(actor)
		# These happen all over the arena, so they play in the middle.
		&"teeth": _warn(kind)
		&"spikes": play(kind)
		# The more there is of a roof, the lower it cracks. A piece that comes loose from it is in more of a hurry.
		&"split" when not _newest("loose") and _boom <= 0.0: _soon(kind, at, 0.0, clampf(pow(150.0 / value, 0.2), 0.7, 1.2), SPLIT_WAIT)
		&"loose":
			# It stops as the rock lets go. A big one holds on for longer, so it's lower too.
			var holds := _series.boulder.warning
			_soon(kind, at, holds, SHAKE / holds)
		# A small rock is one crunch. The more there is of a bigger one, the louder and lower it comes down.
		&"crash" when value < 40: _soon(&"crash_small", at, 1.0, minf(pow(40.0 / value, 0.25), 1.2))
		&"crash":
			_soon(kind, at, minf(1.5 * log(value / 40.0) / log(2), 3.0) + (CRASH_DB if _crash > 0 else 0.0), maxf(pow(40.0 / value, 0.25), 0.6))
			_crash = CRASH_TIME
		&"omen":
			# One that's ending winds itself back, unless the canyon has to turn again for it.
			if value or _turns(_world):
				_warn(_of_world("omen", value if value else _world))
		&"world":
			if value:
				_world = value as Rules.World
				play(_of_world("world", value), CENTRE, _turn_db())
			elif _world == Rules.World.TILT:
				play(_named("stand", Rules.World, _world))
			elif _turns(_world):
				play(_of_world("world", _world), CENTRE, _turn_db(), TURN_BACK)
		&"bang":
			# The song ran down while the canyon fell. Its next first beat is when the rock hits the ground, and so is
			# when it locks upright again.
			_music.go(value != 0)
			play(&"turned_tilt" if value else &"stood_tilt")
		&"turned" when _world == Rules.World.TILT:
			# The bang has been, but it left everyone hanging in the air.
			_aloft = DROP_TIME if value else 0.0
		# When it has only swung, nobody has to hear that it's back the way it was.
		&"turned" when value or not _turn_db(): play(_named("turned", Rules.World, _world), CENTRE, _turn_db())
		&"absorb": _soon(&"guard", at)
		&"perfect":
			_drop("guard")
			_soon(&"perfect", at)
		&"dig": _dig(at, value)
		&"ko":
			_kills.append(at)
			_cut_short(target)
			if not _gloat(actor, target, at):
				var word := _last_word()
				_soon(word, at, 0.0, 1.0, COUGHS if word == &"how_blast" else LAST_WORD)
			_clap(actor, target)
		&"map": _forget()
		&"go":
			play(&"go")
			_music.go()
		&"result":
			if _series and _series.timed: # Time's up.
				play(&"clack")
				_later(&"clack", 0.16)
			if actor < 0:
				_later(&"win_none", WIN_WAIT)
				return
			# Whatever anybody was about to say, this is what counts now. What he has to say to the match can wait until the
			# results are up.
			_hold_back()
			_wins[actor] = _wins.get(actor, 0) + 1
			var over: bool = _series.scores.max() >= _series.to_win if _series.to_win else _series.map >= _series.map_limit
			if not over:
				_quip(_hero(actor), WINS.get(_wins[actor], "ko"), WIN_WAIT)
		&"done":
			_forget()
			if not (_series and _series.rules.still): # Then they're up at once.
				_later(&"columns", Podium.WAIT)
			if actor < 0:
				# Each side says it won until the next one does, and then the air goes out of it.
				for i: int in _series.sides.size():
					_quip(_hero(_series.sides[i]), "win", LANDING * i / _series.sides.size())
				_later(&"win_none", LANDING)
				return
			_music.win()
			if _quip(_hero(actor), "win", LANDING + PROUD_WAIT):
				var rival := _series.side_of(_beaten) if _beaten >= 0 else actor
				if rival != actor and _wins.get(rival, 0) + 1 >= _wins.get(actor, 0):
					_quip(_beaten, "robbed", LANDING + PROUD_WAIT + ANSWER_WAIT)


# What swords, fists and boots do, and everything about the prizes. Says whether that's all there is to hear of it.
func _duel(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> bool:
	match kind:
		&"slash":
			# With one in each hand they take turns, and the second is a little higher.
			_second[actor] = _both(actor) and not _second.get(actor, true)
			var sword := _fighter(actor).sword
			var turn := ROW[value] * SHORT[roundi(maxf(0.0, 1.0 - sword.beam) / Sword.COST)]
			_soon(_blade(kind, sword), at, 0.0, turn * _size(actor) * (FOURTH if _second[actor] else 1.0))
			if not _soft and value == ROW.size() - 1:
				_soon(&"third", at, 0.0, _size(actor))
			if not _soft and _has(actor, Perks.Perk.DOUBLE):
				_soon(&"whirl", at)
			if not _soft and _has(actor, Perks.Perk.GIANT):
				_soon(&"heft", at)
		# Their last slash stops ringing.
		&"snuff":
			var sword := _fighter(actor).sword
			_break_off(_blade("slash", sword), &"sword")
			_soon(_blade(kind, sword), at, 0.0, _size(actor))
		# If they slash that very moment, or have just lost it, that says it all.
		&"relight":
			var sword := _fighter(actor).sword
			if sword.state == Sword.State.HAND:
				_soon(_blade(kind, sword), at, 0.0, _size(actor))
		&"draw": _soon(kind, at)
		&"throw":
			var sword := _fighter(actor).sword
			var hard := sword.wound
			_soon(&"sling", at, lerpf(-1.5, 1.5, hard), lerpf(1.12, 0.94, hard) * _size(actor))
			if not _soft and hard > HARD:
				_soon(&"whoosh", at, lerpf(-10.0, 0.0, hard), lerpf(1.1, 0.92, hard) * _size(actor))
			_fly(sword)
			if not _soft and _has(actor, Perks.Perk.DOUBLE):
				_soon(&"whirl", at)
			if not _soft and _has(actor, Perks.Perk.SPLIT):
				_soon(&"fan", at)
		# Everybody wants to know who has the golden sword, when nobody has it any more and where it is then. What it earns twice a
		# second is nothing to be heard.
		&"fetch" when value == 1:
			_warn(&"take_gold", NEWS, _spot(at))
			_music.dip(POPS) # Then the band is out, on a beat.
		&"drop":
			if not _series.job.sword.hot: # Or it has been thrown, and everybody can hear it fly.
				_soon(&"lost_gold", at, -_soft, 1.0, TICK)
		&"move": _soon(&"here_gold", at)
		# Of two, it's the second one that makes it complete.
		&"fetch":
			var cue := _blade("palm", _fighter(actor).sword) if value == 2 else _blade(kind, _fighter(actor).own)
			_soon(cue, at, 0.0, _size(actor) * (FOURTH if _both(actor) else 1.0))
		# The higher, the more often it has been sent back.
		&"parry":
			_make_way()
			_soon(kind, at, 0.0, _step(value - 1))
			_fly(_sword_at(at))
		&"stick":
			var sword := _sword_at(at)
			if sword and sword.golden:
				_soon(_blade(kind, sword), at, -_soft)
			else:
				var hits := SPARE_DB if sword and sword.spare else FELL_DB if value > 1 or not sword else lerpf(-3.0, 1.5, sword.wound)
				_soon(_blade(kind, _fighter(actor).own), at, hits, _size(actor))
		# One they threw themselves comes if they keep calling, and it only answers if they don't. They strain at it until it
		# sets out.
		&"whistle":
			var body := _fighter(actor)
			if value:
				var strains := func() -> bool:
					return body.calling > 0.0 and not body.tow and not body.sword.called and not (body.other and body.other.called)
				_hold(&"pull", body.center(), strains, _soft, _size(actor), body.center)
			if _series.elapsed - _answered.get(actor, -INF) > ANSWER_GAP:
				_answered[actor] = _series.elapsed
				_soon(_blade("here", body.own), at, 0.0, _size(actor), Fighter.CALL_TIME + TICK if value else 0.0)
		&"ping": _soon(_blade(kind, _fighter(target).own), at, 0.0, _size(target)) # Whoever is out can only whisper.
		&"prize": _soon(&"gleam", at)
		# In the countdown there's nothing yet that has to make room for it, and there are several, one after the other.
		&"perk" when _series.phase == Series.Phase.READY: _soon(_named(kind, Perks.Perk, value), at)
		&"perk": _warn(_named(kind, Perks.Perk, value), NEWS, _spot(at))
		&"unperk": _soon(&"shed", at, 0.0, 1.0, SHED_WAIT)
		&"ricochet":
			var sword := _sword_at(at)
			_soon(kind, at, SPARE_DB if sword and sword.spare else 0.0, _step(value - 1) * _size(actor))
		&"recall" when value:
			_drop(_blade("here", _fighter(actor).own))
			_soon(&"tug", at, 0.0, _size(actor))
			_come(_sword_at(at))
		&"recall": _soon(&"home", at) # However many sudden death calls, that's one sound.
		&"hook":
			var body := _fighter(actor)
			_drop(_blade("here", body.own))
			_soon(kind, at)
			_hold(&"reel", at, func() -> bool: return body.tow != null, _soft, 1.0, body.center)
		&"unhook" when value:
			# It hasn't come to them, they've come to it. So they pick it up, and nothing bangs into their palm.
			var caught := _newest("palm")
			if caught:
				caught.name = _blade("fetch", _fighter(actor).own)
			_soon(&"hook_home", at)
		&"unhook": _soon(&"hook_lost", at)
		# The clock has been saying so for three seconds: see _count.
		&"sudden":
			_warn(&"toll", NEWS, CENTRE, 0.0 if _music.waits() else LONE_DB)
			_awe = AWE
			_music.toll(NOON)
		&"boing" when value == 1: _soon(&"rope", at)
		&"hum":
			var fuses := _series.perks.fuses
			var fuse: Perks.Fuse = fuses[-1]
			if fuses.size() < 2 or fuses[-2].whole - fuses[-2].left > SAME_HUM:
				# It has to be all the way up by the time it blows up, however long that takes.
				var cue := &"hum_lost" if fuse.whole > Perks.FUSE else kind
				_hold(cue, at, func() -> bool: return fuse in fuses, 0.0, 1.0, func() -> Vector2: return fuse.at)
		# The beams beside a sword only pop, or there would be three big bangs in a row.
		&"boom" when value < Perks.BLAST:
			_bulb = at
			_soon(&"bulb", at)
		&"boom":
			_make_way()
			_drop(_blade("here", _fighter(actor).own)) # If they've asked for it, that's the answer.
			_soon(kind, at, CRASH_DB if _boom > 0 else 0.0, minf(Perks.BLAST / value, 1.0))
			_boom = CRASH_TIME
		&"touch":
			_touched.append(&"cut" if value else &"disarm")
			_soon(_touched[-1], at)
			if not value:
				_make_way()
		# If they slash back at the last moment, that breaks off what it sounded like until then.
		&"clash" when value:
			if value == 1:
				for cue: StringName in _touched:
					_break_off(cue)
			_make_way()
			_soon(&"clash_bang", at, MIDAIR_DB if value == 2 else 0.0)
		&"disarm":
			if kind not in _touched:
				_make_way()
				_soon(kind, at)
			_lose(target, at)
			var complains := (_sulk <= 0.0 or _itches(target)) and _silent_for(QUIET_FOR)
			if complains and target in _series.controls.humans() and _quip(target, "robbed", ROBBED_WAIT, _spot(at)):
				_sulk = SULKS
		&"punch": _soon(kind, at, AIR_DB)
		&"dive":
			if _looms(_fighter(actor)):
				_hold(kind, at, func() -> bool: return _fighter(actor).diving, DIVE_DB)
		&"thud": _soon(kind, at, THUD_DB)
		&"knock":
			_make_way()
			_soon(&"sock", at)
			if not _soft:
				_down[target] = Down.FLIES
		&"boop":
			_make_way()
			_soon(kind, at)
			if not _soft:
				_down[target] = Down.FLAT
		# The boots are heard as they come down, and the face as it comes back up from under them.
		&"stomp":
			_soon(kind, at)
			_soon(&"stomp_pop", at, 0.0, 1.0, POP_WAIT)
		&"land" when _down.get(actor) == Down.FLIES:
			_down[actor] = Down.SITS
			_soon(&"flop", at)
		# Whoever comes down in a pit, everybody should look there.
		&"tumble":
			_drop("flop")
			_soon(kind, at, -_soft)
		# It spits them right out again, so its answer breaks off, and nobody has to get up any more.
		&"kip":
			_down.erase(actor)
			_break_off(&"tumble")
			_soon(kind, at)
		&"pit": _soon(kind, at, 0.0, 1.0, SLIDE)
		# The bang has its hole in it.
		&"dig" when _boom > 0 or at == _bulb: pass
		&"dig" when (value == Sword.BITE or value == Sword.BIG_BITE) and _fighter(actor).slashing(): _dig(at, value, DIRT_DB)
		# A thrown one says so itself when it sticks. One that goes on through the rock growls all the way, and whoever flies
		# to their hook crashes through it.
		&"dig":
			var sword := _sword_at(at)
			var hot := sword and sword.hot
			var flies := not hot and actor >= 0 and _fighter(actor).tow
			if not hot and not flies:
				return false
			if (flies or _has(sword.owner, Perks.Perk.PIERCE)) and _series.elapsed - _bored.get(actor, -INF) > BORE_GAP:
				_bored[actor] = _series.elapsed
				if flies:
					_dig(at, CRASHES)
				else:
					_soon(&"bore", at, 0.0, _size(sword.owner))
		&"ko" when _series.how in [&"slash", &"sword"]:
			if &"cut" not in _touched:
				_soon(&"cut", at)
			return false
		&"ko" when _series.how == &"ram":
			_soon(&"strike", at)
			return false
		_: return false
	return true


# Lets go of what a sword or a pit is just sounding like, because something else has come of it.
func _break_off(cue: StringName, group := &"duel") -> void:
	for voice: AudioStreamPlayer2D in _groups[group]:
		if voice.playing and voice.stream.resource_path.get_file().begins_with(cue):
			_held[voice] = func() -> bool: return false


func _blade(kind: String, sword: Sword) -> StringName:
	return StringName("%s_%s" % [kind, "gold" if sword.golden else BLADES[sword.owner % BLADES.size()]])


# Their sword whirls away, as soon as the picture moves on. Only a blade does that to it, so everybody knows what has just
# happened to them: after a fist or a falling rock theirs only drops. The golden one says so itself.
func _lose(id: int, at: Vector2) -> void:
	var sword := _fighter(id).sword
	if not _soft and not sword.golden:
		_soon(_blade("lost", sword), at, 0.0, _size(id), TICK)


# Whether a rival is right under them. In a canyon that's lying down, that's right beside them. Among computers only somebody
# who's playing counts.
func _looms(body: Fighter) -> bool:
	for rival: Fighter in _series.fighters:
		if rival.hp <= 0 or rival.side == body.side or _soft and rival.id not in _series.controls.humans():
			continue
		var way := _series.arena.delta(body.center(), rival.center())
		if way.length() < UNDER if _series.arena.lies else absf(way.x) < UNDER and way.y * body.down > 0.0:
			return true
	return false


# It can be heard flying until it gets somewhere or somebody sends it back, and then it goes on a little higher.
func _fly(sword: Sword) -> void:
	var nth := sword.returns
	var flies := func() -> bool:
		return _series.phase == Series.Phase.PLAY and sword.hot and not sword.called and sword.returns == nth
	_hold(_blade("fly", sword), sword.pos, flies, 0.0, _step(nth) * _size(sword.owner), func() -> Vector2: return sword.pos)


# The nearer it gets to whoever has called it, the higher and the louder it rolls, so people can duck without looking.
func _come(sword: Sword) -> void:
	if not sword or not _rolls(sword):
		return
	var near := _nearness(sword)
	var voice := _hold(_blade("come", sword), sword.pos, _rolls.bind(sword), COMES_DB * near,
		_step(near - 3) * _size(sword.owner))
	if voice:
		_follows[voice] = func() -> Vector2:
			var climbs := _step(_nearness(sword) - 3) * _size(sword.owner) / voice.pitch_scale
			if climbs > 1.01 and not _frozen.has(voice):
				voice.pitch_scale *= climbs
				voice.volume_db += COMES_DB * SCALE.size() * log(climbs) / log(2.0)
			return sword.pos


# Whether it's on its way to whoever has called it.
func _rolls(sword: Sword) -> bool:
	return sword.called and sword.hot


func _nearness(sword: Sword) -> int:
	var left := sword.stage.delta(sword.pos, _fighter(sword.owner).center()).length() - CAUGHT
	return maxi(COMES - int(sqrt(maxf(left, 0.0) / COMES_LAST)), 0)


# The sword nobody is holding that something has just happened to here.
func _sword_at(at: Vector2) -> Sword:
	var best: Sword
	var gap := ITS_DOING
	for sword: Sword in _series.swords:
		var off := minf(sword.stage.delta(sword.pos, at).length(), sword.stage.delta(sword.point(), at).length())
		if not sword.in_hand() and off < gap:
			best = sword
			gap = off
	return best


func _has(id: int, perk: Perks.Perk) -> bool:
	return id >= 0 and _fighter(id).has(perk)


# Whether they have a sword in each hand right now.
func _both(id: int) -> bool:
	var body := _fighter(id)
	return body.other != null and body.other.in_hand() and body.sword.in_hand()


# A giant sword is a fourth lower, whatever it does.
func _size(id: int) -> float:
	return 1.0 / FOURTH if _has(id, Perks.Perk.GIANT) else 1.0


# What people do all the time is hardly heard for a moment, and the music dips.
func _make_way() -> void:
	if not _soft:
		_awe = AWE
		_music.dip()


# Of all the effects there's nothing to hear but blades until _thaw.
func _silence() -> void:
	for group: StringName in _groups:
		if group not in LOCKED:
			for voice: AudioStreamPlayer2D in _groups[group]:
				_freeze(voice)


func _freeze(voice: AudioStreamPlayer2D) -> void:
	if not _frozen.has(voice):
		_frozen[voice] = voice.volume_db
	voice.volume_db = SILENT_DB


func _thaw() -> void:
	for voice: AudioStreamPlayer2D in _frozen:
		voice.volume_db = _frozen[voice]
	_frozen.clear()


# Everybody should hear that whoever was down gets up again.
func _get_up() -> void:
	for id: int in _down.keys():
		var body := _fighter(id)
		var flat := _down[id] == Down.FLAT
		if body.hp > 0 and body.daze > (SPRINGS_BACK if flat else WAKE):
			continue
		_down.erase(id)
		if body.hp > 0 and _series.phase == Series.Phase.PLAY:
			play(&"boop_up" if flat else &"up", _spot(body.center()))


# What somebody's bro says to something, or nothing if they're no bro or he hasn't found his voice.
func _line(id: int, about: String) -> StringName:
	var bro := Model.bro_of(id) if id >= 0 else -1
	var voice: String = Roster.LIST[bro].get("voice", "") if bro >= 0 else ""
	return StringName("says_%s_%s" % [voice, about]) if voice else &""


func _tone(id: int) -> float:
	var twins := range(id).filter(func(other: int) -> bool: return Model.bro_of(other) == Model.bro_of(id))
	return pow(SECOND_BRO, twins.size())


# Lets somebody's bro say something. Says whether he has anything to say.
func _quip(id: int, about: String, wait: float, at := CENTRE) -> bool:
	var line := _line(id, about)
	if not line:
		return false
	_queue.append(Cue.new(line, at, 0.0, _tone(id), wait))
	_speaker = id
	_said = -wait
	_heard[id] = _heard.get(id, 0) + 1
	return true


# Whoever knocks somebody out could say something about it, if they're still there and there's anybody to hear it, but
# usually they keep it to themselves. Says whether they could.
func _gloat(actor: int, target: int, at: Vector2) -> bool:
	_beaten = target
	_streaks.erase(target)
	if not _series or actor < 0 or _fighter(actor).hp <= 0:
		return false
	_champion = actor
	_streaks[actor] = _streaks.get(actor, 0) + 1
	if _among_computers(actor, target, at) or not _line(actor, "ko"):
		return false
	if _streaks[actor] >= STREAK and _silent_for(BRAGS) or _itches(actor) and _silent_for(QUIET_FOR):
		_quip(actor, "ko", SAYS_WAIT, _spot(_fighter(actor).center()))
	return true


# Whether somebody who's playing hasn't said a word for so long that the next chance is theirs.
func _itches(id: int) -> bool:
	return not _heard.get(id, 0) and _played >= PATIENCE and id in _series.controls.humans()


# Whether everybody has been quiet for this long. A word takes a second, and it would fall into the three the clock counts.
func _silent_for(seconds: float) -> bool:
	return _said >= seconds and _seconds_left(_series.elapsed) not in [1, 2, 3, 4]


# Whoever is about to say something doesn't after all, so that one doesn't count.
func _hold_back() -> void:
	var line := _newest("says")
	if line:
		_queue.erase(line)
		_heard[_speaker] -= 1


# Whoever is knocked out never gets to finish what they were saying.
func _cut_short(id: int) -> void:
	if id == _speaker:
		_hold_back()
		_step_back(SILENT_DB, [&"says"])


# Who speaks for a side: whoever knocked somebody out last, or somebody else who's still standing.
func _hero(side: int) -> int:
	if not _series:
		return -1
	var team := _series.players.filter(func(id: int) -> bool: return _series.side_of(id) == side)
	var standing := team.filter(func(id: int) -> bool: return _fighter(id).hp > 0)
	return _champion if _champion in standing else (standing + team)[0]


# The clip for one of an enum's names, or nothing if it hasn't got one.
func _named(kind: String, names: Dictionary, id: int) -> StringName:
	var cue := StringName("%s_%s" % [kind, str(names.find_key(id)).to_lower()])
	return cue if _takes.has(cue) else &""


# A world that hasn't got a sound yet borrows the one that turns everything over.
func _of_world(kind: String, world: int) -> StringName:
	var cue := _named(kind, Rules.World, world)
	return cue if cue else StringName(kind + "_flip")


# Whether a world turns the canyon round. Only those need a sound for locking into place.
func _turns(world: int) -> bool:
	return _named("turned", Rules.World, world) != &""


# It swings or rolls by itself in every round, so that's nothing to shout about.
func _turn_db() -> float:
	return TURN_DB if _series and _world != Rules.World.TILT else 0.0


# The pitch this many steps up the scale, which goes on in the next octave.
func _step(steps: int) -> float:
	return SCALE[posmod(steps, SCALE.size())] * pow(2, floorf(steps / float(SCALE.size())))


func _fighter(id: int) -> Fighter:
	return _series.fighters[_series.players.find(id)] if _series else null


# Where a point in the world is on screen.
func _spot(at: Vector2) -> Vector2:
	return _series.arena.on_screen(at) if _series else at


# Queues a cue at a point in the world. It keeps the place on screen it has now.
func _soon(cue: StringName, at: Vector2, lift := 0.0, pitch := 1.0, wait := 0.0) -> void:
	if cue:
		_queue.append(Cue.new(cue, _spot(at), lift + _soft, pitch, wait))


# Queues a cue for the middle of the screen.
func _later(cue: StringName, wait: float, pitch := 1.0, lift := 0.0) -> void:
	_queue.append(Cue.new(cue, CENTRE, lift, pitch, wait))


# Nothing the last map set going may sound in the next one.
func _forget() -> void:
	_queue.clear()
	_struck.clear()
	_dashes.clear()
	_clicks.clear()
	_grips.clear()
	_mending.clear()
	_tries.clear()
	_awe = 0.0
	_quiet = false
	_touched.clear()
	_top = SILENT_DB
	_pieces = 0
	_boom = 0.0
	_thaw()
	_down.clear()
	_answered.clear()
	_second.clear()
	_bored.clear()
	_streaks.clear()
	_aloft = 0.0
	for voice: AudioStreamPlayer2D in _held:
		voice.stop()
	_held.clear()
	_follows.clear()


# The newest cue of a kind that hasn't sounded yet, if there is one.
func _newest(kind: String) -> Cue:
	for i: int in range(_queue.size() - 1, -1, -1):
		if _queue[i].name.begins_with(kind):
			return _queue[i]
	return null


# Takes back the newest cue of a kind before it sounds, because something else says it better.
func _drop(kind: String) -> void:
	_queue.erase(_newest(kind))


# A hole in soft rock. The wider it is, the louder, and the more comes down after it.
func _dig(at: Vector2, wide: int, lift := 0.0) -> void:
	var cue := &"dig_small" if wide < 31 else &"dig_big" if wide > 45 else &"dig_usual"
	_soon(cue, at, lift + log(wide / 28.0) / log(2), minf(58.0 / wide, 1.0))


# The last word on whoever just died. There may be a new way to do that before it has a sound.
func _last_word() -> StringName:
	var word := StringName("how_%s" % _series.how) if _series else &""
	return word if _takes.has(word) else &""


# Plays something that lasts only as long as `still` says it does, and that moves if `from` says where it is by now.
func _hold(cue: StringName, at: Vector2, still: Callable, lift := 0.0, pitch := 1.0, from := Callable()) -> AudioStreamPlayer2D:
	var voice := play(cue, _spot(at), lift, pitch)
	if voice:
		_safe[voice] = INF
		_held[voice] = still
		if from:
			_follows[voice] = from
	return voice


# The air somebody dashes through rises and falls with them. It starts when it's too late to change the way.
func _rush(dt: float) -> void:
	for id: int in _dashes.duplicate():
		var body := _fighter(id)
		if body.dash - dt > Fighter.DASH_WINDOW - Fighter.LATE_WAY:
			continue
		_dashes.erase(id)
		if body.dash > 0:
			var climb := -body.dash_way.y * body.down
			play(&"rush_up" if climb > LEAN else &"rush_down" if climb < -LEAN else &"rush_level", _spot(body.center()))


# Winding up for a throw clicks from step to step, until it won't go any further. Most are thrown long before that. However many of
# them do that at once, all of it together is as loud as one.
func _wind() -> void:
	var shared := _shared(_series.fighters.filter(func(body: Fighter) -> bool:
		return body.clicks() > 0 and not _among_computers(body.id, -1, body.center())).size())
	for body: Fighter in _series.fighters:
		var clicks := body.clicks()
		if clicks > _clicks.get(body.id, 0) and not _among_computers(body.id, -1, body.center()):
			if clicks == Fighter.CLICKS:
				play(_blade("full", body.sword), _spot(body.center()), shared, _size(body.id))
			else:
				var climbs := pow(2.0, WINDS[clicks - 1] / 12.0)
				play(_blade("wind", body.sword), _spot(body.center()), WIND_DB * (clicks - WINDS.size()) + shared, climbs * _size(body.id))
		_clicks[body.id] = clicks


# What this many of a kind have to be turned down by to be as loud as one of them.
func _shared(many: int) -> float:
	return linear_to_db(pow(maxi(many, 1), -0.5))


# Whoever has no beam to slash with hears that they've pressed all the same.
func _strike() -> void:
	for body: Fighter in _series.fighters:
		var tries := body.dry and body.hp > 0 and body.sword and body.sword.out > 0.0
		if tries and not _among_computers(body.id, -1, body.center()):
			play(&"flint", _spot(body.center()), 0.0, _size(body.id))


# Whoever grabs a wall smacks a hand onto it, the harder the faster they were coming down, and it scrapes for as long as they
# slide. However many of them do that at once, all of it together is as loud as one.
func _walls(dt: float) -> void:
	var slides := func(body: Fighter) -> bool: return body.gripping and body.hp > 0
	var heard := _series.fighters.filter(func(body: Fighter) -> bool:
		return _series.phase == Series.Phase.PLAY and slides.call(body) and not _among_computers(body.id, -1, body.center()))
	for body: Fighter in _series.fighters:
		if body not in heard:
			# A notch in the rock isn't a new wall.
			if not body.hold():
				_grips.erase(body.id)
		elif not _grips.has(body.id):
			play(&"cling", _spot(body.center()), lerpf(-2.0, 3.0, minf(body.velocity.y * body.down / SKID, 1.0)))
			_grips[body.id] = SMACK
		else:
			_grips[body.id] -= dt
			if _grips[body.id] <= 0.0:
				var worn := smoothstep(WEARS.x, WEARS.y, body.grip_time)
				_hold(&"scrape", body.center(), slides.bind(body), WORN_DB * worn + _shared(heard.size()), 1.0, body.center)
				_grips[body.id] = RUBS * (1.0 + worn) * _rng.randf_range(0.8, 1.2)


# All that's left of whoever gets up again goes back to where it was on them, and falls apart again if their partner goes down, too.
func _mend() -> void:
	for body: Fighter in _series.fighters:
		if _series.timed or body.hp > 0 or body.return_in <= 0.0 or body.return_in > Series.GATHERS:
			_mending.erase(body.id)
		elif body.id not in _mending:
			_mending.append(body.id)
			var lift := AMONG_DB if _among_computers(body.id, -1, body.center()) else 0.0
			_hold(&"mend", body.center(), func() -> bool: return body.return_in > 0.0, lift)


# Whatever has been let go dies away in a few ticks. Stopping it dead would click. Nobody holds on to anything once a
# round is over, but a sword that hums still blows up, and the winner can still call theirs.
func _let_go() -> void:
	for voice: AudioStreamPlayer2D in _held.keys():
		var lasts := LASTING.any(func(group: StringName) -> bool: return voice in _groups[group])
		if (lasts or not _series or _series.phase == Series.Phase.PLAY) and _held[voice].call():
			if voice in _follows:
				voice.position = _spot(_follows[voice].call())
			continue
		voice.volume_db -= FADE_DB
		if voice.volume_db < SILENT_DB:
			voice.stop()
			_held.erase(voice)
			_follows.erase(voice)


# A side that knocks out two rivals at once has earned a high five.
func _clap(actor: int, target: int) -> void:
	if not _series or actor < 0 or _series.side_of(actor) == _series.side_of(target):
		return
	var side := _series.side_of(actor)
	if _series.elapsed - _struck.get(side, -INF) <= TOGETHER:
		_later(&"five", CLAP_WAIT)
	_struck[side] = _series.elapsed


# Everyone has to hear this, so everything else makes room for it. The place is one on screen.
func _warn(cue: StringName, seconds := HUSH, at := CENTRE, lift := 0.0) -> AudioStreamPlayer2D:
	if _hush <= 0.0:
		_step_back(Music.HUSH_DB)
	_hush = maxf(_hush, seconds)
	_music.hush(_hush)
	var voice := play(cue, at, lift)
	if voice:
		_safe[voice] = INF
	return voice


# `play` sets a voice's level afresh, so what steps back here stays back only until its voice is used again.
func _step_back(by: float, groups: Array[StringName] = EVERYDAY) -> void:
	for group: StringName in groups:
		for voice: AudioStreamPlayer2D in _groups[group]:
			voice.volume_db += by


# Whatever is still ringing steps back until it's no louder than this, unless it has only just begun or has to be heard to
# its end. For the clock even that does, unless it matters more.
func _push(most: float, strikes := false) -> void:
	for group: StringName in _groups:
		for voice: AudioStreamPlayer2D in _groups[group]:
			if voice.playing and (group not in BIG if strikes else _safe.get(voice, 0.0) < _now):
				voice.volume_db = minf(voice.volume_db, most)


# Everyone who dies on the same tick shares one blow, and each bursts where they stood.
func _kill() -> void:
	_awe = AWE
	var struck := _blow > 0
	var crowd := log(_kills.size() + int(struck)) / log(2)
	var room := BANG_KO_DB if _boom > 0.0 else 0.0
	if _boom <= 0.0:
		# One that blew up a while ago may still be ringing.
		_step_back(STEP_BACK_DB, [&"blast"])
	if not struck:
		play(&"ko_blow", CENTRE, room + crowd)
		_blow = BLOW_TIME
	for at: Vector2 in _kills:
		play(&"ko_burst", _spot(at), room - 2.0 * crowd)
	_music.stutter(0.0)
	_music.dip()
	_kills.clear()
	_landed = PIECE_WAIT
	_pieces = PIECES


# A torn-off piece slaps down where the view shows it land. How hard is how fast it came down, in pixels a second.
func slap(at: Vector2, hard: float, head: bool) -> void:
	if _kills or not head and (_landed > 0 or _pieces <= 0):
		return
	_landed = PIECE_GAP
	if not head:
		_pieces -= 1
	var soft := hard < PIECE_SPLAT and not head
	var weight := hard / (PIECE_SPLAT if soft else 850.0)
	play(&"ko_head" if head else &"ko_scrap" if soft else &"ko_chunk", _spot(at), linear_to_db(clampf(weight, 0.5, 1.0)))


func tick(dt: float, series: Series, paused := false) -> void:
	_warm_up()
	_settled -= dt
	if paused != _paused:
		_paused = paused
		if series:
			_pressed = &"menu_pause" if paused else &"menu_play"
	play(_pressed)
	_pressed = &""
	for hello: StringName in _hellos:
		play(hello, CENTRE, 0.0, _hellos[hello])
	_hellos.clear()
	if not paused:
		# What's still to come waits for as long as the picture stands still.
		var moved := 0.0 if series and series.freeze > 0.0001 else dt
		_quiet = _quiet and not moved
		if moved:
			_touched.clear()
		_hush = maxf(0.0, _hush - dt)
		if not _quiet:
			_thaw()
		if series != _series:
			_series = series
			_forget()
			_wins.clear()
			_beaten = -1
			_heard.clear()
			_played = 0.0
		_play_due(moved)
		if series:
			if series.elapsed > _elapsed:
				_strike()
			_count()
			_wind_back()
			_rush(dt)
			_wind()
			_walls(moved)
			_mend()
			_get_up()
		if series or _tries:
			_let_go()
		_landed -= dt
		_blow -= dt
		_crash -= dt
		_boom -= dt
		_aloft -= moved
		_awe -= dt
		_clear -= dt
		_said += moved
		_sulk -= moved
		_played += moved
		_top -= FADES * dt
		_now += dt
		# They've had it, but they only burst once the picture moves on. A bang goes on for all that.
		if _kills and moved:
			_kill()
		elif _kills or &"cut" in _touched:
			_music.stutter(series.freeze, _boom > 0.0) # It stands still a little longer once they're dead.
			if _boom <= 0.0 and not _quiet:
				_quiet = true
				_silence()
	_music.tick(dt, series, paused)


# Cues of one kind that fall on the same tick share a voice in the middle of them all, a little louder unless
# it's only feet.
func _play_due(dt: float) -> void:
	var due: Dictionary[StringName, Array] = {}
	for next: Cue in _queue.duplicate():
		if next.wait > 0.001:
			next.wait -= dt
		else:
			_queue.erase(next)
			due.get_or_add(next.name, []).append(next)
	var groups := due.keys().map(func(cue: StringName) -> StringName: return _plan(cue)[0])
	for cue: StringName in due:
		var crowd: Array = due[cue]
		var middle := Vector2.ZERO
		var loudest: Cue = crowd[0]
		for one: Cue in crowd:
			middle += one.at / crowd.size()
			if one.lift > loudest.lift:
				loudest = one
		var group: StringName = _plan(cue)[0]
		var more: float = 0.0 if group == &"move" else log(crowd.size()) - MAKE_ROOM.get(group, 0.0) * log(groups.count(group))
		play(cue, middle, loudest.lift + more / log(2), loudest.pitch)


# Wooden blocks count a map in, and the last seconds of a timed one out. Without that, a clock ticks away the last seconds
# before sudden death. If the band doesn't stop for it, it only taps along until the very last one. Once a round is over, a tab folds
# out on the board for everybody who gets something for the next one.
func _count() -> void:
	match _series.phase:
		Series.Phase.READY:
			var start := _series.queue_opens_at() - COUNT_IN
			if _clock < start and _series.clock >= start:
				var blocks := play(&"count_last" if Music.deciding(_series) else &"count")
				if blocks:
					_safe[blocks] = INF # Everyone goes by them, whatever people are given meanwhile.
		Series.Phase.PLAY:
			var left := _seconds_left(_series.elapsed)
			var waits := _series.timed or _music.waits()
			if left < _seconds_left(_elapsed) and left in [1, 2, 3]:
				var lift := 0.0 if waits else LONE_DB if left == 1 else TAP_DB
				var second := play(&"clack" if _series.timed else &"tock_low" if left == 2 else &"tock_high", CENTRE, lift)
				if second:
					_safe[second] = INF
				if not waits and left == 1:
					_music.dip(1.0 + NOON)
		Series.Phase.RESULT:
			if _series.perks:
				var folds := Series.RESULT_GUARD if _series.rules.still else WIN_WAIT + Consolation.WAITS
				var presents := _series.perks.presents
				for i: int in presents.size():
					if _clock < folds + Consolation.NEXT * i and _series.clock >= folds + Consolation.NEXT * i:
						play(&"gift", _plate(presents[i].x), 0.0, GIFTS[i])
	_clock = _series.clock
	_elapsed = _series.elapsed


# Where somebody's plate is while the score stands in the middle of the screen: see CENTER and BROAD in game/ui/board.gd.
func _plate(id: int) -> Vector2:
	var sides := _series.sides
	return Vector2(640 + 1160 * ((sides.find(_series.side_of(id)) + 0.5) / sides.size() - 0.5), 268)


# As the board shows it: until the map is over, or until sudden death.
func _seconds_left(elapsed: float) -> int:
	return ceili((float(_series.rules.seconds) if _series.timed else _series.sudden) - elapsed - 0.00001)


# The world's own sound runs backwards as its time runs out. A new map just drops the world, without a sound.
func _wind_back() -> void:
	var arena := _series.arena
	if arena.world and not _turns(arena.world) and arena.world_left <= REWIND and _world_left > REWIND:
		play(_of_world("end", arena.world))
	_world_left = arena.world_left
