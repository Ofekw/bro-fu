extends Node
# Everything players hear. tools/audio makes the clips in game/audio, and this picks them, places
# them across the screen and mixes them. It reads the game and never changes it, so its random
# numbers are its own.

const Choice = preload("res://game/ui/choice.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Marks = preload("res://game/ui/marks.gd")
const Model = preload("res://game/view/crew/fighter_model.gd")
const Moves = preload("res://game/ui/moves.gd")
const Music = preload("res://game/audio/music.gd")
const Perks = preload("res://game/perks.gd")
const Podium = preload("res://game/ui/podium.gd")
const Powers = preload("res://game/powers.gd")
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
	# How they died, named after Powers.Family, or after Series.how when it wasn't a shot.
	&"how": [&"how", -9.0, 0.0],
	&"how_rock": [&"how", -7.0, 0.0],
	&"how_blast": [&"how", -7.0, 0.0],
	&"how_gold": [&"how", -6.0, 0.0],
	&"how_bite": [&"how", -7.0, 0.0],
	&"how_undead": [&"how", -7.0, 0.0],
	&"how_beam": [&"how", -6.0, 0.0],
	&"how_match": [&"how", -6.0, 0.0],
	# What a prize was, named after Powers.Family. The gong swells while it charges and rings when it's ready.
	&"suit": [&"prize", -3.0, 0.0],
	&"suit_cash": [&"prize", 0.0, 0.0],
	&"shield": [&"prize", -3.0, 0.0],
	&"swell": [&"prize", -8.0, 0.0],
	&"gong": [&"prize", -2.0, 0.0],
	# In a piñata it has to be knocked out of there first, and then its parachute has to open.
	&"whack": [&"prize", -4.0, 0.02],
	&"whack_burst": [&"prize", -2.5, 0.0],
	&"whack_chute": [&"prize", -5.0, 0.0],
	# The world about to change, changing, and winding back as it ends, all named after Rules.World. A
	# canyon that turns has to lock into place too, and one that has fallen over gets up with sounds of its own.
	&"omen": [&"world", -6.0, 0.0],
	&"world": [&"world", -4.0, 0.0],
	&"turned": [&"world", -4.0, 0.0],
	&"turned_tilt": [&"world", -1.0, 0.0],
	&"stand": [&"world", -6.0, 0.0],
	&"stood": [&"world", -4.0, 0.0],
	&"end": [&"world", -9.0, 0.0],
	&"ammo": [&"ammo", -11.0, 0.0],
	&"ammo_shell": [&"ammo", -5.0, 0.0],
	&"ammo_full": [&"ammo", -5.5, 0.0],
	# A gun, named after Powers.Family, the same backwards for one that fires behind itself too, and what it does to people,
	# named after Powers.Effect.
	&"shot": [&"shot", -10.0, 0.012],
	&"back": [&"shot", -12.0, 0.012],
	&"shot_temp": [&"shot", -8.5, 0.012],
	&"shot_heavy": [&"tag", -11.0, 0.03],
	&"shot_last": [&"tag", -11.0, 0.0],
	&"shot_empty": [&"tag", -7.0, 0.04],
	&"tag": [&"tag", -10.0, 0.03],
	# What its shots do on their way.
	&"comeback": [&"burst", -9.0, 0.0],
	&"burst": [&"burst", -7.0, 0.03],
	&"bounce": [&"burst", -13.0, 0.05],
	&"catch": [&"burst", -6.0, 0.04],
	# And what they meet.
	&"guard": [&"guard", -3.0, 0.04],
	&"perfect": [&"guard", -2.0, 0.0],
	&"break": [&"guard", -3.0, 0.03],
	&"dodge": [&"guard", -5.5, 0.08],
	&"knock": [&"rock", -8.5, 0.08],
	&"dig": [&"rock", -7.5, 0.06],
	&"dig_big": [&"rock", -6.5, 0.06],
	# An empty gun leaves people with their fists. An arm that's drawn back is the only warning there is, and
	# a gun that's thrown lands on a head or in the dirt.
	&"windup": [&"arm", -2.5, 0.02],
	&"strain": [&"arm", -6.0, 0.01],
	&"heave": [&"arm", -4.0, 0.02],
	&"boil": [&"arm", -7.0, 0.005],
	&"punch": [&"fist", -7.0, 0.03],
	&"clash": [&"fist", -5.0, 0.03],
	&"throw": [&"fist", -4.0, 0.04],
	&"clonk": [&"fist", -1.0, 0.04],
	&"clatter": [&"rock", -4.0, 0.05],
	&"loot": [&"ammo", -11.0, 0.0],
	# A sword fight. Every sword has a voice of its own, named after BLADES, so people can hear whose it is, where it's
	# flying and where it has ended up. Having it back is worth a little fanfare.
	&"slash": [&"sword", -10.0, 0.008],
	&"draw": [&"sword", -18.0, 0.04],
	&"sling": [&"sword", -14.0, 0.04],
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
	&"clash_touch": [&"duel", -8.0, 0.02],
	&"clash_bang": [&"duel", -2.5, 0.02],
	&"parry": [&"duel", -7.0, 0.0],
	# Nobody dies of a fist or a pair of boots, so these are a hollow head and a horn with a bulb. They do cost somebody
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
	&"heft": [&"sword", -8.0, 0.03],
	&"fan": [&"sword", -12.0, 0.0],
	&"ricochet": [&"sword", -9.0, 0.0],
	# When sudden death starts, every sword that's lying about flies home at once.
	&"home": [&"flight", -8.0, 0.01],
	# Its owner can call it back too. They strain at it until it tears loose, it rolls home, and it smacks into their palm.
	&"pull": [&"flight", -15.0, 0.02],
	&"tug": [&"sword", -7.0, 0.02],
	&"come": [&"flight", -15.0, 0.0],
	&"palm": [&"sword", -4.0, 0.02],
	# If there's a hook on it, whoever it hits comes along, until they lie at somebody's feet or the line snaps.
	&"hook": [&"duel", -9.0, 0.02],
	&"reel": [&"flight", -9.0, 0.0],
	&"hook_home": [&"duel", -11.0, 0.03],
	&"hook_lost": [&"duel", -11.0, 0.03],
	&"bore": [&"rock", -10.0, 0.04],
	&"hum": [&"fuse", -10.0, 0.0],
	&"boom": [&"blast", -4.0, 0.03],
	&"bulb": [&"blast", -8.0, 0.03],
	# And their boots. The whistle warns whoever is underneath.
	&"dive": [&"whistle", -7.0, 0.02],
	&"stomp": [&"fist", -5.0, 0.04],
	&"thud": [&"fist", -7.0, 0.04],
	&"plop": [&"fist", -8.0, 0.04],
	# A pit in a canyon that's lying down is one huge clay pot. It answers whoever comes down in it, and a new one is only
	# just finished.
	&"tumble": [&"duel", -5.0, 0.03],
	&"kip": [&"duel", -7.0, 0.03],
	&"pit": [&"blast", -10.0, 0.03],
	# A head that has been knocked off is a jack-in-the-box on its way home. It hops all the time, so only
	# just, and coming home is the best news there is.
	&"pop": [&"head", -5.0, 0.03],
	&"hop": [&"head", -17.0, 0.06],
	&"coil": [&"head", -4.5, 0.0],
	&"leap": [&"head", -4.5, 0.03],
	&"punt": [&"head", -6.0, 0.03],
	&"butt": [&"head", -4.0, 0.03],
	&"rescue": [&"head", -3.0, 0.0],
	&"fizzle": [&"head", -7.0, 0.0],
	# The Bro-Fu. Two teammates say the name of the game between them, each side in a voice of its own named after
	# ANIMALS. The first half climbs for as long as they hold it, because that's all the warning anyone gets.
	&"offer": [&"bro", -6.0, 0.02],
	&"answer": [&"bro", -3.0, 0.0],
	&"waver": [&"bro", -8.0, 0.0],
	&"snub": [&"bro", -6.0, 0.0],
	&"beam": [&"blast", -2.0, 0.0],
	&"bump": [&"blast", -2.0, 0.0],
	&"beam_rock": [&"rock", -4.0, 0.0],
	# Rock with dynamite in it is about to sneeze. Whoever that blows away yodels until they land, each side in a voice of
	# its own named after ANIMALS.
	&"fuse": [&"fuse", -1.0, 0.0],
	&"blast": [&"blast", 0.0, 0.02],
	&"fling": [&"fuse", -5.0, 0.0],
	# A shot that's sent back and forth. One side has a racket and the other a frying pan, and whoever swings has to put
	# their back into it. The crowd holds its breath until somebody misses, and a shot that gets in its way is a fly.
	&"rally": [&"rally", -4.0, 0.0],
	&"rally_pan": [&"rally", -2.0, 0.0],
	&"swing": [&"rally", -11.0, 0.0],
	&"cry": [&"rally", -3.0, 0.03],
	&"huff": [&"rally", -3.0, 0.03],
	&"breath": [&"rally", -9.0, 0.0],
	&"pity": [&"rally", -7.0, 0.0],
	&"swat": [&"rally", -1.0, 0.04],
	# Whoever dies at night can come back for a bite, once they've scratched their way along under the floor. What's left of
	# their hands is a xylophone, and all they have to say is "bro". The lid is for someone who has to stay down there.
	&"burrow": [&"grave", -9.0, 0.05],
	&"hand": [&"grave", -3.0, 0.0],
	&"rise": [&"grave", -4.0, 0.02],
	&"rear": [&"grave", -6.0, 0.02],
	&"pounce": [&"grave", -6.0, 0.02],
	&"bite": [&"grave", -3.0, 0.02],
	&"lid": [&"grave", -4.0, 0.0],
	# Whoever is out first chooses the next gun with a switch, and it only knows taunts: a tongue stuck out for the left
	# gun and "nee" on a kazoo for the right one.
	&"remote": [&"remote", -6.0, 0.0],
	&"pick": [&"remote", -6.0, 0.0],
	# Whoever is out can put a few chips on one of the others, and gets more back if they were right.
	&"bet": [&"remote", -5.0, 0.03],
	&"paid": [&"remote", -4.0, 0.0],
	# Four people do these all the time, so they stay under everything that matters more.
	&"jump": [&"move", -18.0, 0.04],
	&"flip": [&"move", -18.0, 0.04],
	&"kick": [&"move", -18.0, 0.04],
	&"land": [&"move", -21.0, 0.06],
	&"dash": [&"move", -14.0, 0.04],
	&"rush": [&"move", -10.0, 0.04],
	&"rush_level": [&"move", -12.0, 0.04],
	&"launch": [&"pad", -9.0, 0.02],
	&"warp": [&"pad", -7.0, 0.03],
	&"return": [&"pad", -7.0, 0.04],
	# What can hurt them. A roof of rock cracks with the first hit. Whatever comes loose shakes until it drops, and breaks
	# up where it lands.
	&"split": [&"hazard", -4.0, 0.02],
	&"loose": [&"hazard", -4.0, 0.0],
	&"crash": [&"hazard", -6.0, 0.04],
	&"crack": [&"hazard", -6.0, 0.03],
	&"glass": [&"hazard", -6.0, 0.03],
	&"teeth": [&"hazard", -5.0, 0.0],
	&"spikes": [&"hazard", -5.0, 0.02],
	&"warning": [&"hazard", -4.0, 0.0],
	# A point, named after Rules.Mode, then the gold and wherever the job has moved to. A bar that's thrown can be caught by
	# a bro or snatched by a rival.
	&"point": [&"job", -6.0, 0.0],
	&"carry": [&"job", -6.0, 0.02],
	&"carry_snatch": [&"job", -4.0, 0.02],
	&"hurl": [&"job", -4.0, 0.02],
	&"drop": [&"job", -6.0, 0.02],
	&"move": [&"job", -6.0, 0.02],
	# A side's animal, named after ANIMALS: a short call for taking a seat or a prize, a long one for a win.
	&"call": [&"call", -11.0, 0.03],
	# Half of a bleat is gaps, so it takes a louder goat to be heard as well as the others.
	&"call_goat": [&"call", -8.0, 0.03],
	&"win": [&"round", -7.0, 0.0],
	# What the bros have to say in a sword fight instead.
	&"says": [&"says", -6.0, 0.02],
	# How a map starts and ends.
	&"count": [&"round", -9.0, 0.0],
	&"clack": [&"round", -9.0, 0.02],
	# In a sword fight it's the clock on the town hall that counts down to sudden death, and then its bell strikes.
	&"tock": [&"round", -8.0, 0.0],
	&"toll": [&"round", -7.0, 0.0],
	# Where the last seconds pay double, there are twice as many drums in each as in the one before. If it's level after
	# that, somebody blows up a balloon until a point bursts it.
	&"double": [&"round", -4.0, 0.0],
	&"overtime": [&"round", -5.0, 0.0],
	&"go": [&"round", -3.0, 0.0],
	&"five": [&"round", -6.0, 0.03],
	&"done": [&"round", -5.0, 0.0],
	&"columns": [&"round", -7.5, 0.0],
	# A giant stone head that's rolling through the canyon: what it runs into, and what it has to say about all of it.
	&"roller": [&"roller", -5.0, 0.02],
	&"roller_trundle": [&"roller", -12.0, 0.04],
	&"rev": [&"roller", -2.0, 0.02],
	&"roll": [&"roller", -2.0, 0.02],
	&"ram": [&"roller", -4.0, 0.02],
	&"ram_hard": [&"roller", -2.0, 0.02],
	&"slam": [&"roller", -3.0, 0.02],
	&"smash": [&"roller", -3.0, 0.02],
	&"boing": [&"roller", -3.0, 0.03],
	# The ropes around the last ring throw people back too.
	&"rope": [&"roller", -6.0, 0.02],
	# People hear these while they're reading. A page is a dozen stones, one after the other.
	&"menu": [&"menu", -11.0, 0.02],
	&"menu_tap": [&"menu", -10.0, 0.04],
	&"stone": [&"stone", -17.0, 0.06],
}
# Every group has voices of its own, so a busy fight can't cut a kill short.
const VOICES := {
	&"kill": 8, &"chunk": 4, &"how": 3, &"prize": 4, &"world": 3, &"ammo": 4,
	&"shot": 10, &"tag": 6, &"burst": 4, &"guard": 4, &"rock": 4, &"move": 6, &"pad": 3, &"hazard": 4, &"job": 4,
	&"arm": 5, &"whistle": 4, &"fist": 5, &"head": 6, &"bro": 5, &"blast": 4, &"fuse": 7, &"rally": 10, &"grave": 6, &"remote": 3, &"call": 3,
	&"roller": 7, &"round": 6, &"menu": 3, &"stone": 5, &"sword": 8, &"flight": 8, &"duel": 7, &"silly": 4, &"says": 1,
}
# Who each side is. Teams are the first two, Moon and Sun.
const ANIMALS := ["coyote", "rooster", "donkey", "goat"]
# What everyone's sword is made of, in the order they sit.
const BLADES := ["deep", "glass", "steel", "hot"]
# What a press in a menu sounds like. The rest are a tap.
const PRESSES := {
	Controls.Cue.START: &"menu_press", Controls.Cue.SOLO: &"menu_press", Controls.Cue.GUIDE: &"menu_press", Controls.Cue.SETTINGS: &"menu_press",
	Controls.Cue.BACK: &"menu_back", Controls.Cue.LEAVE: &"menu_back", Controls.Cue.TOGGLE: &"menu_flip", Controls.Cue.JOIN: &"menu_join",
	Controls.Cue.NEED_DEVICE: &"menu_no", Controls.Cue.OCCUPIED: &"menu_no",
}
# Different sounds of a group that fall on the same tick are each this much quieter for every doubling of them. Four
# people firing at once would clip, and so would a punch and a stomp that both knock someone out.
const MAKE_ROOM := {&"shot": 1.5, &"fist": 3.0}
# A placed voice is half as loud on each side as one in the middle of the mix. This makes up for some of that: the
# rest, and Music.LEVEL, keep the busiest fights from clipping.
const PLACED_DB := 2.2
# The rewind takes this long, and stops as the world goes back.
const REWIND := 0.5
# The canyon turning back is the same turn a little lower.
const TURN_BACK := 0.94
# The gong swells for this long before a world prize. For a suit it's a fifth higher, and quicker.
const SWELL := 1.2
# Shells go in this quickly, and the pump is on its way back before the last one has stopped ringing.
const SHELL_GAP := 0.055
const PUMP_EARLY := 0.015
# A shot out of the piñata goes in once the sweets have stopped rattling.
const SWEET_WAIT := 0.16
# Someone waiting on the spot takes the prize sooner than this, and then only the prize sounds.
const GONG_WAIT := 0.06
# A shield that comes with a suit lets the suit say its name first.
const SHIELD_WAIT := 0.3
# The bell for one gate rings twice before the torch on the next one is lit.
const TORCH_WAIT := 0.32
# With a rival this close, whoever got the prize says so once the prize has said its name.
const CONTESTED := 90.0
const CALL_WAIT := 0.28
const CALL_DB := 4.0
# What people do all the time steps back this far when someone dies, so a busy fight can't hide it. So does whoever is
# already out and plays with the switch.
const EVERYDAY: Array[StringName] = [&"shot", &"tag", &"burst", &"guard", &"rock", &"ammo", &"pad", &"move", &"remote", &"roller",
	&"sword", &"silly"]
const STEP_BACK_DB := -6.0
# In a sword fight how loud something is says how much it matters. Whatever starts leaves everything before it this much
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
const LITTLE: Array[StringName] = [&"move", &"rock", &"chunk"]
const SMALL: Array[StringName] = [&"sword", &"silly", &"fist"]
const DROWNS := 8.0
const FADES := 40.0
# What computers do is this much softer there for as long as somebody who's playing is alive, unless it happens this close
# to them, and some of it isn't heard at all.
const AMONG_DB := -8.0
const BESIDE := 260.0
const UNSEEN: Array[StringName] = [&"draw", &"jump", &"flip", &"kick", &"land", &"dash", &"thud", &"dig"]
# Whoever dies this soon after someone else shares the blow. Two of them would peak far higher than one.
const BLOW_TIME := 0.09
# While two blades are locked, or somebody has been cut and hasn't burst yet, only these can be heard.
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
const LASTING: Array[StringName] = [&"fuse", &"roller", &"flight"]
const CLEAR := 0.2
const CLEAR_DB := -6.0
const LONE_DB := 3.0
const TAP_DB := -3.0
# How long it takes to pull the golden sword out of the rock.
const POPS := 0.15
# A sword on its way through rock growls this often. If one starts to hum this soon after another, nobody needs to hear both.
# An extra one that sticks or bounces is hardly worth a sound.
const BORE_GAP := 0.16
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
# In a sword fight this many are enough.
const PIECES := 3
# It steps back a little, and so does the music, while something is about to happen to the whole arena: until the
# spikes are out, or the world has changed.
const HUSH := 1.3
# How long after the blow whatever did it gets the last word.
const LAST_WORD := 0.14
# A head comes off just after the blow, and then the last word waits for it.
const POP_WAIT := 0.08
const POP_WORD := 0.5
# Someone under a rock has to be flat before they can breathe, dynamite has to stop ringing before anyone can cough, the
# Bro-Fu has more to say than anyone, a zombie has to swallow, and a skull only twangs once the splatter is off it.
const LONGER_WORDS := {&"how_rock": 0.3, &"how_beam": 0.45, &"how_blast": 0.8, &"how_bite": 0.42, &"how_gold": 0.3}
# A beam or a stick of dynamite has shaken the room by the time it gets someone, and the rock a beam cut comes down once
# its fists have met and opened.
const BANG_KO_DB := -2.0
const RUBBLE_WAIT := 0.45
# What a side catches the ball with, what it swings at it, how that sounds as it hits, and what comes out of whoever does
# it. The more often the ball has been sent back, the more that takes out of them. The third and fourth side share all
# of it with the first two, in a voice of their own.
const GEAR: Array[Array] = [[&"rally", &"swing_strings", &"rally_hit", "cry"], [&"rally_fry", &"swing_pan", &"rally_pan", "huff"]]
const EFFORTS := ["low", "low", "mid", "mid", "top"]
const LUNGS := [1.05, 1.0, 0.78, 1.33]
# How long before the hit a swing starts, a little quicker each time, and how long before it whoever swings starts to
# push. That way nearly all of a return is over before the ball gets to the next one.
const SWING := 0.12
const QUICKER := 0.06
const LEADS := {"low": 0.11, "mid": 0.16, "top": 0.21}
# From the third time on everybody watches, a little more out of breath each time, and by the eighth nothing can climb
# any further. A knockout after this many was worth standing up for.
const WATCHED := 3
const LONGEST := 8
const MATCH_POINT := 4
const SEMITONE := 1.0595
const BREATH_DB := 1.0
# The ball is faster every time, so it's hit harder, until they're giving it all they have.
const HARDER_DB := 0.8
# How long it stays quiet for the ball once it has left. The next one to catch it asks for more.
const QUIET := 0.9
# Four sides of zombies, or of people flying through the air, share two voices: a big one and a small one, and then one
# bigger and one smaller than those. They're a fourth away, so whoever yodels stays in tune.
const GHOULS := [1.0, 1.0, 0.749, 1.335]
# How many times a second someone under the floor scratches, lying still and at this many pixels a second. Lying still is
# also this much quieter.
const SCRATCHES := Vector2(4, 10)
const FULL_SPEED := Fighter.Grave.CRAWL
const LURK_DB := -3.0
# Somebody backs a fighter with one chip if that's the left one, two if it's the middle one and three if it's the right one.
# They go down this far apart. Then the fighter's animal says who it is, but not as loudly as when it takes a prize.
# The winnings are counted out after the round is over. On the next map everyone who was right gets their shell, as it drops
# into their gun on screen.
const CHIPS: Array[StringName] = [&"bet_left", &"bet_middle", &"bet_right"]
const CHIP_GAP := 0.09
const BACKED_WAIT := 0.075
const BACKED_DB := -2.0
const PAID_WAIT := 0.05
const PAID_SHELL := Marks.HANGS + Marks.DROPS
# The switch leans this far to either side of the middle, and it clacks a minor third lower on the left. Somebody who
# won't leave it alone for this long gets a mumble the second time, runs out of breath by the third, and from then on all
# it does is clack.
const ASIDE := 480.0
const LEFT_PITCH := 0.841
const PAUSE := 0.5
const WINDED := 3
const MUMBLE_DB := -3.0
const CLACK_DB := -8.0
# The shot that cracks a roof goes first. A loose rock shakes for this long at the pitch it was made at.
const SPLIT_WAIT := 0.05
const SHAKE := 0.5
# A dash at least this steep sounds like one that goes straight up or down.
const LEAN := 0.3
# A stone head that has been hit is numb on that side for this long, and its mouth stays full for this long after its last
# bite of rock. When it has run somebody over it's lost for words for this long, and then it's sorry.
const NUMB := 0.4
const MOUTHFUL := 0.15
const SPEECHLESS := 0.6
# It screams a semitone higher every so many seconds, up to this many. Once the round is over that's only a joke.
const PANIC := 1.5
const FRANTIC := 4.0
const JOKE_DB := -6.0
# The winner of a fist fight goes through the loser's pockets once the bell has rung.
const LOOT_WAIT := 0.5
const LOOT_GAP := 0.13
# An arm that's held back creaks this often at first, and with the gold in it that's a kettle's lid. For this long it gets
# steadily louder and climbs this far, and the higher it is the less time there is between creaks. Then it can't go back
# any further.
const STRAIN_GAP := 10.0 / 60
const STRAIN_TIME := 1.25
const STRAIN_DB := { &"strain": 6.0, &"boil": 3.0 }
const STRAIN_PITCH := { &"strain": 2.1, &"boil": 1.4 }
# What a sound that's cut short loses each tick, until there's nothing left of it.
const FADE_DB := 10.0
const SILENT_DB := -50.0
# Big rocks that break up and dynamite that goes off this close together have to share the room.
const CRASH_TIME := 0.3
const CRASH_DB := -3.0
# The rock slides into a new pit once the bang that has torn it open is almost over.
const SLIDE := 0.35
# Two rivals down within this long were one good move, and the clap comes this long after it.
const TOGETHER := 0.5
const CLAP_WAIT := 0.34
# The blocks start this long before the queue opens, and close on "go".
const COUNT_IN := 0.5
# A point that pays double rings twice, this far apart.
const TWICE := 0.1
const LAST_SECONDS := ["one", "two", "three", "four", "five"]
# Nobody blows up a balloon without a deep breath. The puffs come this far apart at first and by the time it can't get any
# bigger, and then they're this much higher and louder.
const BREATHE_IN := 0.62
const PUFF_GAP := Vector2(0.95, 0.45)
const FULL_PITCH := 1.9
const FULL_DB := 2.0
# The winner's animal lets go as the point lands on the board: see LAND in game/ui/board.gd.
const WIN_WAIT := Series.RESULT_GUARD + 0.26
# The fanfare lands on the third beat of a bar of the music, and that's when the word on the results page
# drops into place: see STANDS and DROPS in game/ui/podium.gd.
const LANDING := 2 * 60.0 / Music.TEMPOS[Music.BY_DAY]
# A gun that's only being shown off is quieter than one that's fired in earnest.
const DEMO_DB := -2.0
# So is whatever somebody tries on the page with the controls, where there's no fight to be heard over.
const GUIDE_DB := -2.0
# Moving a gun up or down by a fourth or a whole tone keeps it in key with the music.
const FOURTH := 1.335
const FIFTH := 1.498
const TONE := 1.122
# A fan's shots are strummed this far apart. What a gun does to people is heard this long after it has fired.
const STRUM := 3.0 / 60
const TAG_WAIT := 0.08
# The notes the music always has room for. Each side's points climb them from a step of its own.
const SCALE := [1.0, 1.122, 1.26, 1.498, 1.682]
const FIRST_STEP := [0, 3, -3, 5]
const TICK := 1.0 / 60

# A fist sends somebody flying until they sit on their backside, and boots leave them flat.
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


# A stone head that's rolling. Its face goes round with the rest of it.
class Head:
	# How far round it was a tick ago, and whether it has been upside down since it last opened its mouth.
	var spin := 0.0
	var over := false
	# How old it is when it'll feel being sent this way or that again.
	var numb: Dictionary[float, float] = {}
	# How much longer its mouth is full, and how long until it's sorry, or INF if it isn't.
	var full := 0.0
	var sorry := INF
	# How often it had run into bedrock, and how many things it has said. It can't say two at once.
	var knocks := 0
	var words := 0


var _rng := RandomNumberGenerator.new()
var _groups: Dictionary[StringName, Array] = {}
var _clips: Dictionary[StringName, AudioStream] = {}
var _takes: Dictionary[StringName, int] = {}
var _cold: Array[StringName] = []
var _packs: Dictionary[StringName, Array] = {}
var _kills: Array[Vector2] = []
var _blow := 0.0
# How much longer two blades stay locked and everything else stays back, and whether somebody has been cut and everybody
# waits for the blow.
var _lock := 0.0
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
# Which sword each player was last caught on.
var _lines: Dictionary[int, Sword] = {}
var _answered: Dictionary[int, float] = {}
# How much longer the next big rock or stick of dynamite shares the room with the last one, and the next sword that blows up.
var _crash := 0.0
var _boom := 0.0
# Where one of the small bangs beside a sword was last.
var _bulb := Vector2.INF
# Whether everyone's last slash was with their second sword, and when they last growled through rock.
var _second: Dictionary[int, bool] = {}
var _bored: Dictionary[int, float] = {}
# How many of the shots it held back each fighter's pattern has let go since they last pulled the trigger.
var _late: Dictionary[int, int] = {}
# Who has just dashed, and may still change their mind about the way.
var _dashes: Array[int] = []
# Who is digging along under the floor: where they were a tick ago, and how much of the wait for the next scratch is over.
var _moles: Dictionary[int, Vector2] = {}
# Who has a shot coming that they won, and how long until it's in their gun.
var _won: Dictionary[int, float] = {}
# The stone heads that are on the go, and what each of them is up to.
var _heads: Dictionary[Series.Arena.Roller, Head] = {}
# How long until somebody blows into the balloon again, or 0 if there isn't one.
var _puff := 0.0
# The gold that's on its way through the air, and how fast it was a tick ago if it has come off somebody's head.
var _thrown: Series.Objective.Gold
var _speed := Vector2.ZERO
var _landed := 0.0
# How many more pieces of whoever died last anyone gets to hear.
var _pieces := 0
var _settled := 0.0
var _queue: Array[Cue] = []
# The sounds that last only as long as somebody keeps doing something, and how to tell whether they still are.
var _held: Dictionary[AudioStreamPlayer2D, Callable] = {}
# What some of these come from, which gets about while they last.
var _follows: Dictionary[AudioStreamPlayer2D, Callable] = {}
# How long until the next creak, whose turn it is, and how long each arm has been all the way back.
var _creak := 0.0
var _turn := 0
var _tense: Dictionary[Fighter, float] = {}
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
# The last world there was, and how long it and the next prize had left a tick ago.
var _world := Rules.World.NORMAL
# How much longer whoever lands is coming down after the canyon.
var _aloft := 0.0
var _world_left := 0.0
var _prize_left := 0.0
var _music := Music.new()
# How much longer a warning needs room.
var _hush := 0.0
# Whether a beam is about to cut into its first rock.
var _cutting := false
# What has burst out of the piñata and can't be caught yet.
var _popped: Series.Pinata
# The ball the whole crowd is holding its breath for, and the voice that does it.
var _watched: Series.Rally
var _breath: AudioStreamPlayer2D
# How often somebody has flicked the switch without a pause, and how much longer that pause has to be.
var _flicks := 0
var _restless := 0.0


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
	if _series and _series.rules.swords:
		var strikes := cue in CLOCK and lift >= 0.0
		if _clear > 0.0 and not strikes and plan[0] not in BIG and cue != &"cut":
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
	if (_lock > 0.0 or _quiet) and plan[0] not in LOCKED:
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
	if plan[0] == &"move" and _series and _series.rules.swords:
		loud += FEET_DB
	return loud


## Someone pressed something in a menu. Several in one frame make one sound, and the last of them picks it.
func menu(cue: Controls.Cue) -> void:
	if cue:
		_pressed = PRESSES.get(cue, &"menu_tap")


## Someone sat down, and their bro says hello, or their side's animal.
func greet(id: int, side: int) -> void:
	var hello := _line(id, "ko")
	if hello:
		_hellos[hello] = _tone(id)
	else:
		_hellos[_animal("call", side)] = 1.0


## Part of the wall behind the menus moves or locks, or somebody lands on it, at a point on the screen. The wider
## it is, the lower.
func stone(at: Vector2, wide: float) -> void:
	if _settled <= 0.0:
		_settled = 2 * TICK
		play(&"stone", at, 0.0, clampf(pow(2.2 / wide, 0.3), 0.75, 1.3))


## Somebody tries a move on the page with the controls, at a point on the screen, and it sounds as it does in a match. The
## value of a cast is how many shots are left, of a dash where it goes (-1 is up, 1 down) and of a pickup the suit.
func act(kind: StringName, id: int, at: Vector2, value: int) -> void:
	_tries[id] = kind
	match kind:
		&"jump", &"flip", &"kick", &"land", &"thud", &"punch", &"throw", &"dodge": _soon(kind, at, GUIDE_DB)
		&"beam":
			_soon(kind, at, GUIDE_DB)
			_soon(&"bump", at, GUIDE_DB, 1.0, Series.BroFu.BURN_TIME)
		# These last until that player does the next thing.
		&"windup", &"dive": _hold(kind, at, func() -> bool: return _tries[id] == kind, GUIDE_DB)
		&"dash":
			_soon(kind, at, GUIDE_DB)
			_soon([&"rush_up", &"rush_level", &"rush_down"][value + 1], at, GUIDE_DB, 1.0, Fighter.LATE_WAY)
		&"cast":
			_soon(&"shot_temp", at, GUIDE_DB)
			if not value:
				_soon(&"shot_last", at, GUIDE_DB)
		&"dig": _dig(at, value, GUIDE_DB)
		&"rally": _send_back(id % 2, 1, at, Moves.SENDS - Moves.CAUGHT, GUIDE_DB)
		&"pickup": _soon(_named("suit", Powers.Family, value), at, GUIDE_DB)
		&"offer", &"answer": _soon(_animal(kind, id % 2), at, GUIDE_DB)
		&"slash", &"stick", &"fetch", &"lost": _soon(StringName("%s_%s" % [kind, BLADES[id % BLADES.size()]]), at, GUIDE_DB)
		&"sling", &"disarm", &"cut", &"sock", &"boop": _soon(kind, at, GUIDE_DB)


## How loud the music and the effects are, each from 0 to 1. They're squared because half the signal hardly
## sounds quieter, and a quarter of it sounds about half as loud.
func set_volumes(music: float, effects: float) -> void:
	_music.volume = music * music
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"Effects"), effects * effects)


func event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	# Whoever could be heard being knocked down can be heard landing, and after a canyon that falls over everybody can.
	var kills := kind == &"ko" or kind == &"touch" and value
	var soft := not kills and _aloft <= 0.0 and not _down.has(actor) and _among_computers(actor, target, at)
	_soft = AMONG_DB if soft else 0.0
	if not soft or kind not in UNSEEN:
		_tell(kind, actor, target, at, value)
	_soft = 0.0


# Whether this is only between computers, while somebody who's playing is busy elsewhere.
func _among_computers(actor: int, target: int, at: Vector2) -> bool:
	if not _series or not _series.rules.swords or actor < 0:
		return false
	var people := _series.controls.humans()
	if actor in people or target in people:
		return false
	var alive := _series.fighters.filter(func(body: Fighter) -> bool: return body.hp > 0 and body.id in people)
	return alive and not alive.any(func(body: Fighter) -> bool: return _series.arena.delta(body.center(), at).length() < BESIDE)


func _tell(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	if _thrown and _series.how == &"gold":
		_speed = _thrown.velocity
	if _series and _series.rules.swords and _duel(kind, actor, target, at, value):
		return
	match kind:
		&"land" when _aloft > 0.0: _soon(&"plop", at, 0.0, PLOPS[actor % PLOPS.size()], actor * PLOP_GAP)
		&"jump", &"flip", &"kick", &"land", &"launch", &"warp", &"crack", &"glass":
			_soon(kind, at)
		&"punch", &"clash", &"throw", &"clonk", &"stomp", &"thud":
			_soon(kind, at)
		&"dash":
			_soon(kind, at)
			_dashes.append(actor)
		&"windup", &"heave": _hold(kind, at, func() -> bool: return _back(_fighter(actor)) > 0)
		&"dive": _hold(kind, at, func() -> bool: return _fighter(actor).diving)
		&"pop":
			var word := _newest("how")
			if word:
				word.wait = maxf(word.wait, POP_WORD)
			_soon(&"pop_lost" if value else kind, at, 0.0, 1.0, POP_WAIT) # Nobody can bring this one home, so it's out for blood.
		&"hop", &"leap", &"punt", &"butt": _soon(kind, at)
		# A head that ran out of time, or on a night with zombies a grave the walls went over. After that it's a head again.
		&"fizzle": _soon(&"lid" if _series and _series.rules.zombies and _series.arena.night and not (_series.timed or _fighter(actor).rescued) else kind, at)
		&"coil": _hold(kind, at, func() -> bool: return _fighter(actor).head and _fighter(actor).head.windup > 0)
		&"rescue": _soon(&"rescue_air" if value else kind, at)
		&"return":
			# Someone whose head was carried home has had their welcome.
			if not (_series and _fighter(actor).rescued):
				_soon(kind, at)
		&"loot":
			for i: int in value:
				_soon(&"loot", at, 0.0, SCALE[i], LOOT_WAIT + i * LOOT_GAP)
		&"point":
			var bell := _named("point", Rules.Mode, _series.mode)
			var side := _series.side_of(actor)
			for i: int in _series.pay:
				_soon(bell, at, 0.0, _note(side, value + 1 - _series.pay + i), i * TWICE)
		# The gold turns over and over until it gets somewhere.
		&"hurl":
			_thrown = _series.job.gold
			_speed = Vector2.ZERO
			_hold(kind, at, func() -> bool: return _thrown and _thrown.hot, 0.0, 1.0, func() -> Vector2: return _thrown.pos)
		&"carry", &"drop", &"move":
			_soon([kind, &"carry_catch", &"carry_snatch"][value], at, 0.0, 1.0, TORCH_WAIT if _newest("point_run") else 0.0)
		# These happen all over the arena, so they play in the middle.
		&"teeth": _warn(kind)
		&"spikes", &"warning": play(kind)
		# The more there is of a roof, the lower it cracks. A piece that comes loose from it is in more of a hurry.
		&"split" when not _newest("loose") and not _burning(): _soon(kind, at, 0.0, clampf(pow(150.0 / value, 0.2), 0.7, 1.2), SPLIT_WAIT)
		&"loose":
			# It stops as the rock lets go. A big one holds on for longer, so it's lower too.
			var holds := _series.boulder.warning
			_soon(kind, at, holds, SHAKE / holds)
		# A small rock is one crunch. The more there is of a bigger one, the louder and lower it comes down.
		&"crash" when value < 40: _soon(&"crash_small", at, 1.0, minf(pow(40.0 / value, 0.25), 1.2))
		&"crash":
			_soon(kind, at, minf(1.5 * log(value / 40.0) / log(2), 3.0) + (CRASH_DB if _crash > 0 else 0.0), maxf(pow(40.0 / value, 0.25), 0.6))
			_crash = CRASH_TIME
		# It draws a breath for every beat of its ring, at half the speed in slow motion. If the canyon turns, it goes out.
		&"fuse":
			var stick := _series.cause as Series.Blast
			_hold(kind, at, func() -> bool: return stick in _series.pulses and not stick.burst, 0.0, 0.5 if _series.arena.world == Rules.World.SLOW else 1.0)
		&"blast":
			_step_back(STEP_BACK_DB)
			_music.dip()
			_soon(kind, at, CRASH_DB if _crash > 0 else 0.0)
			_crash = CRASH_TIME
		&"rev", &"roll", &"ram", &"slam", &"plough", &"smash": _knock(kind, _series.roller)
		&"boing": _soon(kind, at)
		&"fling":
			var body := _fighter(target)
			var side := _series.side_of(target)
			_hold(_animal(kind, side % 2), at, func() -> bool: return body.flung and body.hp > 0, 0.0, GHOULS[side], body.center)
		&"pickup":
			_drop("gong")
			# The number is what the winner holds now. The prize itself is still on show until this is over.
			var prize := _series.arena.special()
			if prize.power:
				_soon(_named("suit", Powers.Family, Powers.family(prize.power)), at)
			if prize.shield:
				_soon(&"shield", at, 0.0, 1.0, SHIELD_WAIT if prize.power else 0.0)
			var taker := _fighter(actor)
			var rival := _series.nearest_rival(taker)
			if rival and _series.arena.delta(taker.pos, rival.pos).length() < CONTESTED:
				_soon(_animal("call", taker.side), at, CALL_DB, 1.0, CALL_WAIT)
		&"gong": _soon(&"gong_world" if value else &"gong_suit", at, 0.0, 1.0, GONG_WAIT)
		&"ammo": _reload(_fighter(actor), at, value)
		&"whack":
			# Each hit is a step up from the last, and none are left when it bursts.
			_soon(kind if value else &"whack_burst", at, 0.0, SCALE[1] if value == 1 else 1.0)
			if _series and not value:
				_popped = _series.pinata
			var hitter := _fighter(actor)
			if hitter and hitter.refill_flash > 0: # It gives nothing to a full gun.
				_soon(&"ammo_shell", at, 0.0, 1.0 + 0.07 * (hitter.ammo - 1), SWEET_WAIT)
		&"omen":
			_drop("gong")
			# One that's ending winds itself back, unless the canyon has to turn again for it.
			if value or _turns(_world):
				_warn(_of_world("omen", value if value else _world))
		&"world":
			_drop("gong")
			if _series and _series.arena.turn:
				_drop("bump") # That puts a beam out before its fists can meet.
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
		&"cast", &"demo":
			_late.erase(actor)
			_shoot(value, at)
			var body := _fighter(actor)
			if kind == &"cast" and body and not body.ammo:
				_soon(&"shot_last", at)
		&"volley":
			# An echo says the same again. A stack climbs, and what comes flying back from the far side is the answer.
			_late[actor] = _late.get(actor, 0) + 1
			var step: float = {Powers.Pattern.STACK: pow(FOURTH, _late[actor]), Powers.Pattern.PINCER: FIFTH}.get(Powers.pattern(value), 1.0)
			_shot(_named("shot", Powers.Family, Powers.family(value)), value, at, 0.0, step)
		# Only some suits' shots do these, and each of those has a clip of its own.
		&"comeback", &"burst", &"bounce", &"catch": _shot(_named(kind, Powers.Family, Powers.family(value)), value, at)
		&"empty": _soon(&"shot_empty", at)

		&"absorb": _soon(&"guard", at)
		&"perfect":
			_drop("guard")
			_soon(&"perfect", at)
		&"dodge": _soon(&"dodge", at)
		&"cover":
			var gun := _series and _series.cause and _series.cause.empty_gun
			_soon(&"clatter" if gun else &"knock", at)
		&"dig" when _series and _series.how == &"beam":
			# It cuts up to four holes a tick, and all of them are one long crumble.
			if _cutting:
				_cutting = false
				_later(&"beam_rock", RUBBLE_WAIT)
		&"dig" when _series and _series.cause is Series.Blast: pass # The bang has that in it.
		&"dig":
			# The same shot has just knocked on the rock it's about to go through.
			_drop("knock")
			_dig(at, value)

		&"hit": _soon(&"break", at)
		&"ko":
			_kills.append(at)
			if _series and _series.how == &"rally":
				_watched = null # Nobody's sorry about that.
			for stone: Series.Arena.Roller in _heads:
				if _series.how == &"roll" and stone.struck & (1 << target):
					_heads[stone].words += 1
					_heads[stone].sorry = SPEECHLESS
			_cut_short(target)
			if not _gloat(actor, target, at):
				var word := _killer(target)
				_soon(word, at, 0.0, 1.0, LONGER_WORDS.get(word, LAST_WORD))
			_clap(actor, target)

		&"offer": _hold(_animal(kind, _series.side_of(actor)), at, func() -> bool: return _fighter(actor).arm > 0)
		&"answer":
			var pair := _series.bro(actor)
			var voice := _warn(_animal(kind, _series.side_of(actor)), Series.BroFu.HUM_TIME)
			if voice:
				_held[voice] = func() -> bool: return pair.hum > 0
		&"waver": _soon(kind, at)
		&"snub": _soon(_animal(kind, _series.side_of(actor)), at)
		&"beam":
			_cutting = true
			_step_back(STEP_BACK_DB)
			_music.dip()
			# Both pairs can fire at once, and two beams a flutter apart are one to the ear.
			var fresh := _series.bros.filter(func(pair: Series.BroFu) -> bool: return pair.beam > Series.BroFu.BEAM_TIME - BLOW_TIME)
			if fresh.size() < 2:
				_later(kind, 0.0)
				_soon(&"bump", at, 0.0, 1.0, Series.BroFu.BURN_TIME) # Its two fists meet halfway.

		# A press brings the hand up almost at once, so they begin with two scratches in a row.
		&"burrow": _moles[actor] = Vector2(at.x, 1.5)
		# The fingers drum on the ground until whoever they belong to leaps out after them. Rearing up and pouncing are one
		# long "Brrrr-OOOH!"
		&"hand": _hold(kind, at, func() -> bool: return _fighter(actor).grave and _fighter(actor).grave.out > 0)
		&"rise", &"rear", &"pounce":
			var side := _series.side_of(actor)
			_soon(_animal(kind, side % 2), at, 0.0, GHOULS[side])
		&"bite": _soon(kind, at)

		# It slides up to the score from where they went down, and says which gun is lit as it gets there. A picture that stands
		# still has it there at once.
		&"remote":
			var flies := 0.0 if _series.rules.still else Choice.FLY
			var body := _fighter(actor)
			_drop("pick")
			_restless = 0.0
			if flies:
				_soon(kind, body.head.pos if body.head else body.center())
			_lean(value, flies)
		&"pick": _flick(value)
		&"bet":
			_soon(CHIPS[value + 1], at, 0.0, pow(LEFT_PITCH, -value))
			_soon(_animal("call", _series.side_of(target)), at, BACKED_DB, 1.0, BACKED_WAIT + (value + 1) * CHIP_GAP)
		&"paid":
			_later(kind, PAID_WAIT)
			_won[actor] = INF

		# Someone caught a shot, or a whole fan of them, to send it back. It hangs there for a moment, and leaves as they
		# hit it. If they got a shot of their own out of it, that clicks in once the ball has gone.
		&"rally":
			for block: String in ["guard", "perfect"]:
				while _newest(block):
					_drop(block)
			var ball := _series.cause as Series.Rally
			var hangs := -ball.age
			var nth := mini(value, LONGEST)
			if nth > 1:
				# Whoever hit it last is still grunting. Now it's somebody else's turn.
				for voice: AudioStreamPlayer2D in _groups[&"rally"]:
					if voice.playing and voice != _breath:
						_held[voice] = func() -> bool: return false
			_send_back(_series.side_of(actor), nth, at, hangs)
			if nth >= WATCHED:
				# Quiet, please.
				_warn(&"", hangs + QUIET)
				_gasp(ball, nth - WATCHED)
			var catcher := _fighter(actor)
			if catcher.refill_flash > 0:
				_soon(&"ammo_shell", at, 0.0, 1.0 + 0.07 * (catcher.ammo - 1), hangs + SWEET_WAIT)
		&"swat": _soon(kind, at)

		&"map":
			_forget()
			var wait := PAID_SHELL
			for id: int in _won:
				_won[id] = wait
				wait += SHELL_GAP
		&"go":
			play(&"go")
			_music.go()
		&"double":
			_warn(StringName("double_" + LAST_SECONDS[value - 1]), 1.0)
		# It's level, so the next point wins.
		&"overtime":
			_warn(kind, BREATHE_IN)
			_puff = BREATHE_IN
		&"result":
			if _puff > 0.0 and actor >= 0:
				play(&"overtime_bang")
			elif _series and _series.timed: # Time's up.
				play(&"clack")
				_later(&"clack", 0.16)
			_puff = 0.0
			if actor < 0:
				_later(&"win_none", WIN_WAIT)
				return
			var hero := _hero(actor)
			if _line(hero, "ko"):
				# Whatever anybody was about to say, this is what counts now. What he has to say to the match can wait until the
				# results are up.
				_hold_back()
				_wins[actor] = _wins.get(actor, 0) + 1
				var over: bool = _series.scores.max() >= _series.to_win if _series.to_win else _series.map >= _series.map_limit
				if not over:
					_quip(hero, WINS.get(_wins[actor], "ko"), WIN_WAIT)
				return
			_later(_animal("win", actor), WIN_WAIT)
			if _queue.any(func(next: Cue) -> bool: return next.name == &"five"):
				# They did that together, so they both have something to say.
				_later(_animal("win", actor), WIN_WAIT + 0.13, SCALE[2])
		&"done":
			_forget()
			if not (_series and _series.rules.still): # Then they're up at once.
				_later(&"columns", Podium.WAIT)
			if actor < 0:
				# They all say they won, and then the air goes out of it.
				for i: int in _series.sides.size():
					_later(_animal("win", _series.sides[i]), i * 0.15)
				_later(&"win_none", LANDING)
				return
			play(&"done")
			_music.go()
			if _quip(_hero(actor), "win", LANDING + PROUD_WAIT):
				var rival := _series.side_of(_beaten) if _beaten >= 0 else actor
				if rival != actor and _wins.get(rival, 0) + 1 >= _wins.get(actor, 0):
					_quip(_beaten, "robbed", LANDING + PROUD_WAIT + ANSWER_WAIT)
				return
			for i: int in 3:
				_later(_animal("win", actor), LANDING + [0.0, 0.18, 0.33][i], [1.0, SCALE[2], 0.84][i])


# What happens in a sword fight. Says whether that's all there is to hear of it.
func _duel(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> bool:
	match kind:
		&"slash":
			# With one in each hand they take turns, and the second is a little higher.
			_second[actor] = _both(actor) and not _second.get(actor, true)
			_soon(_blade(kind, _fighter(actor).sword), at, 0.0, _size(actor) * (FOURTH if _second[actor] else 1.0))
			if not _soft and _has(actor, Perks.Perk.DOUBLE):
				_soon(&"whirl", at)
			if not _soft and _has(actor, Perks.Perk.GIANT):
				_soon(&"heft", at)
		&"draw": _soon(kind, at)
		&"throw":
			_soon(&"sling", at, 0.0, _size(actor))
			_fly(_fighter(actor).sword)
			if not _soft and _has(actor, Perks.Perk.DOUBLE):
				_soon(&"whirl", at)
			if not _soft and _has(actor, Perks.Perk.SPLIT):
				_soon(&"fan", at)
		# Everybody wants to know who has the golden sword, when nobody has it any more and where it is then. Nobody has to hear
		# what it earns twice a second.
		&"fetch" when value == 1:
			_warn(&"take_gold", NEWS, _spot(at))
			_music.dip(POPS) # Then the band is out, on a beat.
		&"drop":
			if not _series.job.sword.hot: # Or it has been thrown, and everybody can hear it fly.
				_soon(&"lost_gold", at, -_soft, 1.0, TICK)
		&"move": _soon(&"here_gold", at)
		&"carry", &"point": pass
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
				_soon(_blade(kind, _fighter(actor).own), at, SPARE_DB if sword and sword.spare else 0.0 if value < 2 else FELL_DB, _size(actor))
		# One they threw themselves comes if they keep calling, and it only answers if they don't. They strain at it until it
		# sets out.
		&"whistle":
			var body := _fighter(actor)
			if value:
				var strains := func() -> bool:
					return body.calling > 0.0 and not body.sword.called and not (body.other and body.other.called)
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
		&"recall" when value == 2: pass # Nobody has called it, but there's somebody on it. See hook.
		&"recall" when value:
			_drop(_blade("here", _fighter(actor).own))
			_soon(&"tug", at, 0.0, _size(actor))
			_come(_sword_at(at))
		&"recall": _soon(&"home", at) # However many sudden death calls, that's one sound.
		# The line goes tight as soon as the picture moves on, and what comes nearer from then on is the reel. Once somebody has
		# got off, the sword rolls on without them. Whoever had none to lose arrives flat on their back.
		&"hook":
			var hooked := _series.perks.hooked
			_lines[target] = hooked[target]
			_soon(kind, at, 0.0, 1.0, TICK)
			_hold(&"reel", at, func() -> bool: return hooked.has(target), _soft, 1.0, _fighter(target).center)
			if _fighter(target).daze > 0.0 and not _soft:
				_down[target] = Down.SITS
		&"unhook":
			_soon(&"hook_home" if value else &"hook_lost", at)
			if _lines.get(target) == _fighter(actor).sword:
				_come(_fighter(actor).sword)
		# The clock has been saying so for three seconds: see _count.
		&"warning": pass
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
		&"clash" when value == 1:
			for cue: StringName in _touched:
				_break_off(cue)
			_lock_blades(at)
		&"clash" when value == 2:
			_make_way()
			_soon(&"clash_bang", at, MIDAIR_DB)
		&"disarm":
			if kind not in _touched:
				_make_way()
				_soon(kind, at)
			_lose(target, at)
			var complains := (_sulk <= 0.0 or _itches(target)) and _silent_for(QUIET_FOR)
			if complains and target in _series.controls.humans() and _quip(target, "robbed", ROBBED_WAIT, _spot(at)):
				_sulk = SULKS
		&"windup": pass # It's over before anyone could do something about it.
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
		&"dig" when value == Sword.BITE and _fighter(actor).slashing(): _dig(at, value, DIRT_DB)
		# A thrown one says so itself when it sticks. One that goes on through the rock growls all the way.
		&"dig":
			var sword := _sword_at(at)
			if not sword or not sword.hot:
				return false
			if _has(sword.owner, Perks.Perk.PIERCE) and _series.elapsed - _bored.get(actor, -INF) > BORE_GAP:
				_bored[actor] = _series.elapsed
				_soon(&"bore", at, 0.0, _size(sword.owner))
		&"ko" when _series.how in [&"slash", &"sword"]:
			if &"cut" not in _touched:
				_soon(&"cut", at)
			return false
		_: return false
	return true


# Lets go of what a sword or a pit is just sounding like, because something else has come of it.
func _break_off(cue: StringName) -> void:
	for voice: AudioStreamPlayer2D in _groups[&"duel"]:
		if voice.playing and voice.stream.resource_path.get_file().begins_with(cue):
			_held[voice] = func() -> bool: return false


func _blade(kind: String, sword: Sword) -> StringName:
	return StringName("%s_%s" % [kind, "gold" if sword.golden else BLADES[sword.owner % BLADES.size()]])


# Their sword whirls away, as soon as the picture moves on. Only a blade does that to it, so everybody knows what has just
# happened to them: after a fist or boots theirs only drops. The golden one says so itself.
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


# Whether it's on its way to whoever has called it, with nobody on its hook.
func _rolls(sword: Sword) -> bool:
	return sword.called and sword.hot and sword not in _series.perks.hooked.values()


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


# Two blades meet with a tick. Then everybody holds their breath, and the bang comes as they fly apart.
func _lock_blades(at: Vector2) -> void:
	_soon(&"clash_touch", at)
	_soon(&"clash_bang", at, 0.0, 1.0, Fighter.LOCK_TIME)
	if not _soft:
		_lock = Fighter.LOCK_TIME
		_silence(_lock)
	_make_way()


# What people do all the time is hardly heard for a moment, and the music dips.
func _make_way() -> void:
	if not _soft:
		_awe = AWE
		_music.dip()


# There's nothing to hear but blades until _thaw, and no music for this many seconds.
func _silence(seconds: float) -> void:
	_music.rest(seconds)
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


func _animal(kind: String, side: int) -> StringName:
	return StringName("%s_%s" % [kind, ANIMALS[side]])


# Whether a world turns the canyon round. Only those need a sound for locking into place.
func _turns(world: int) -> bool:
	return _named("turned", Rules.World, world) != &""


# In a sword fight it swings or rolls by itself in every round, so that's nothing to shout about.
func _turn_db() -> float:
	return TURN_DB if _series and _series.rules.swords and _world != Rules.World.TILT else 0.0


# The pitch of a side's next point. It climbs four notes and starts again.
func _note(side: int, points: int) -> float:
	return _step(FIRST_STEP[side] + points % 4)


# Somebody flicks the switch over, whatever it was still going to say. After too much of that it has to catch its breath
# before it can tell which gun they ended up with.
func _flick(gun: int) -> void:
	_drop("pick")
	_flicks = _flicks + 1 if _restless > 0 else 1
	_restless = PAUSE
	if _flicks < WINDED:
		_lean(gun, 0.0, MUMBLE_DB if _flicks > 1 else 0.0)
		return
	var tired := _flicks == WINDED
	_queue.append(Cue.new(&"pick_wheeze" if tired else &"pick_clack", _aside(gun), MUMBLE_DB if tired else CLACK_DB, 1.0 if gun else LEFT_PITCH, 0.0))
	_lean(gun, PAUSE)


# The switch says which of the two guns is lit.
func _lean(gun: int, wait := 0.0, lift := 0.0) -> void:
	_queue.append(Cue.new(&"pick_right" if gun else &"pick_left", _aside(gun), lift, 1.0, wait))


func _aside(gun: int) -> Vector2:
	return CENTRE + Vector2(ASIDE if gun else -ASIDE, 0)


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
	_moles.clear()
	_heads.clear()
	_tries.clear()
	_popped = null
	_watched = null
	_thrown = null
	_puff = 0.0
	_lock = 0.0
	_awe = 0.0
	_quiet = false
	_touched.clear()
	_top = SILENT_DB
	_pieces = 0
	_boom = 0.0
	_thaw()
	_down.clear()
	_lines.clear()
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


# A gun going off: its suit's voice, in its pattern's rhythm, under a tag for what it does to people. The
# shots a pattern holds back sound as they leave.
func _shoot(power: int, at: Vector2) -> void:
	var voice := _named("shot", Powers.Family, Powers.family(power))
	var last := 0.0
	if not power:
		_shot(voice, power, at)
		return
	match Powers.pattern(power):
		Powers.Pattern.HEAVY:
			_shot(voice, power, at, 2.0, 1 / TONE)
			_shot(&"shot_heavy", power, at)
		Powers.Pattern.FAN:
			for i: int in 3:
				_shot(voice, power, at, -2.0, pow(FOURTH, i - 1), i * STRUM)
			last = 2 * STRUM
		Powers.Pattern.BACK:
			_shot(voice, power, at)
			_shot(_named("back", Powers.Family, Powers.family(power)), power, at)
		_:
			_shot(voice, power, at, 1.5)
	_shot(_named("tag", Powers.Effect, Powers.effect(power)), power, at, 0.0, 1.0, last + TAG_WAIT)


# Whatever a shot does sounds slower and lower, or faster and higher, just as it flies.
func _shot(cue: StringName, power: int, at: Vector2, lift := 0.0, pitch := 1.0, wait := 0.0) -> void:
	pitch *= pow(FOURTH, signf(Powers.tempo(power) - 1))
	if _series:
		if _series.arena.world == Rules.World.SLOW:
			pitch *= 0.5
		if _series.phase == Series.Phase.READY:
			lift += DEMO_DB
	_soon(cue, at, lift, pitch, wait)


# A hole in soft rock. The wider it is, the louder, and the more comes down after it.
func _dig(at: Vector2, wide: int, lift := 0.0) -> void:
	var cue := &"dig_small" if wide < 31 else &"dig_big" if wide > 45 else &"dig_usual"
	_soon(cue, at, lift + log(wide / 28.0) / log(2), minf(58.0 / wide, 1.0))


# A side catches the ball for the nth time, and hits it back once it has hung there for this long.
func _send_back(side: int, nth: int, at: Vector2, hangs: float, lift := 0.0) -> void:
	var higher := _step(nth - 1)
	var gear := GEAR[side % GEAR.size()]
	var harder := lift + HARDER_DB * (mini(nth, EFFORTS.size()) - 1)
	_soon(gear[0], at, harder, higher)
	var quick := 1.0 + QUICKER * (nth - 1)
	_soon(gear[1], at, lift, quick, hangs - SWING / quick)
	_soon(gear[2], at, harder, higher, hangs)
	var effort: String = EFFORTS[mini(nth, EFFORTS.size()) - 1]
	var lungs: float = LUNGS[side] * pow(SEMITONE, maxi(nth - EFFORTS.size(), 0))
	_soon(StringName("%s_%s" % [gear[3], effort]), at, harder, lungs, hangs - LEADS[effort] / lungs)


# The last word on whoever just died. Whatever gets a zombie, all that's left is a heap of bones.
func _killer(id: int) -> StringName:
	if not _series:
		return &""
	if _fighter(id).undead:
		return &"how_undead"
	if _series.how == &"rally" and (_series.cause as Series.Rally).count >= MATCH_POINT:
		return &"how_match"
	# A shot is known by its suit. These are known for what they are.
	if _series.cause and _series.how not in [&"rally", &"blast", &"gold"]:
		return _named("how", Powers.Family, _series.cause.family)
	# A house rule can find a new way to die before it has a sound.
	var word := StringName("how_%s" % _series.how)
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


# Whoever is under the floor scratches their way along until a hand comes up, and the faster they go the busier it gets.
func _scratch(dt: float) -> void:
	for id: int in _moles.keys():
		var grave := _fighter(id).grave
		if not grave or grave.out > 0 or _series.phase != Series.Phase.PLAY:
			_moles.erase(id)
			continue
		var speed := minf(absf(grave.pos.x - _moles[id].x) / dt / FULL_SPEED, 1.0)
		var over := _moles[id].y + dt * lerpf(SCRATCHES.x, SCRATCHES.y, speed)
		if over >= 1:
			over -= 1
			_hold(&"burrow", grave.pos, func() -> bool: return grave.out <= 0, lerpf(LURK_DB, 0.0, speed))
		_moles[id] = Vector2(grave.pos.x, over)


# Somebody or something has hit a stone head, or it has hit something.
func _knock(kind: StringName, stone: Series.Arena.Roller) -> void:
	if _series.phase == Series.Phase.DONE:
		return
	var head: Head = _heads.get_or_add(stone, Head.new())
	match kind:
		&"roll" when stone.away:
			head.over = false
			_say(kind, stone)
		&"rev", &"roll" when stone.age >= head.numb.get(stone.way, 0.0):
			head.numb[stone.way] = stone.age + NUMB
			_say(&"roll_again" if stone.age > 0 else kind, stone)
		&"ram":
			_say(&"ram_hard" if stone.knocks > head.knocks else kind, stone)
			head.knocks = stone.knocks
		&"slam": _say(kind, stone)
		&"plough": head.full = MOUTHFUL
		&"smash": _soon(kind, stone.pos)


# Whatever a stone head says next puts an end to what it was saying.
func _say(cue: StringName, stone: Series.Arena.Roller, pitch := 1.0) -> void:
	var head := _heads[stone]
	head.words += 1
	var word := head.words
	_ride(cue, stone, func() -> bool: return head.words == word, pitch)


# Plays something that goes along with a stone head until it bursts.
func _ride(cue: StringName, stone: Series.Arena.Roller, still: Callable, pitch := 1.0) -> void:
	_hold(cue, stone.pos, func() -> bool: return stone in _series.arena.rollers and still.call(),
		JOKE_DB if _series.phase == Series.Phase.RESULT else 0.0, pitch, func() -> Vector2: return stone.pos)


# It screams as it goes, and then once a turn, as its mouth comes up out of the dirt. If that's still full of it, it gargles.
func _tumble(dt: float) -> void:
	for stone: Series.Arena.Roller in _heads.keys():
		if stone not in _series.arena.rollers:
			_heads.erase(stone)
			continue
		var head := _heads[stone]
		head.full -= dt
		head.sorry -= dt
		var upright := absf(stone.spin) < PI / 2 and signf(stone.spin) != signf(head.spin)
		head.spin = stone.spin
		head.over = head.over or absf(stone.spin) > PI / 2
		if stone.rev > 0 or not (head.over and upright):
			continue
		head.over = false
		var panic := pow(SEMITONE, minf(stone.age / PANIC, FRANTIC))
		if stone.grounded and head.full <= 0:
			_ride(&"roller_trundle", stone, func() -> bool: return not stone.rev)
		if head.sorry <= 0:
			head.sorry = INF
			_say(&"roller_sorry", stone)
		elif head.sorry == INF:
			_say(&"roller_gargle" if head.full > 0 else &"roller_whoa", stone, panic)


# How far back an arm is, with nothing but a fist or with the gold in it.
func _back(body: Fighter) -> float:
	return maxf(body.windup, body.heave)


# An arm goes on creaking for as long as it's held back, or whistling if it's the gold, and several of them take turns. It
# starts as the one sound of the arm going back dies away. With swords nobody holds a punch back.
func _strain(dt: float) -> void:
	var fighting := _series.phase == Series.Phase.PLAY and not _series.rules.swords
	var arms := _series.fighters.filter(func(body: Fighter) -> bool: return fighting and _back(body) >= 1)
	for body: Fighter in _tense.keys():
		if body not in arms:
			_tense.erase(body)
	for body: Fighter in arms:
		_tense[body] = _tense.get(body, 0.0) + dt
	_creak = _creak - dt if arms else 2 * TICK
	if _creak < 0.001 and arms:
		_turn += 1
		var body: Fighter = arms[_turn % arms.size()]
		var cue := &"strain" if body.windup > 0 else &"boil"
		var tight := minf(_tense[body] / STRAIN_TIME, 1.0)
		var higher := pow(STRAIN_PITCH[cue], tight)
		_creak = STRAIN_GAP / higher
		_hold(cue, body.center(), func() -> bool: return _back(body) > 0, STRAIN_DB[cue] * tight, higher)


# Gold that was thrown and ran into rock is anybody's again, just as if it had been dropped. Off a head it goes on in a high
# arc, and comes down harder.
func _clank() -> void:
	if not _thrown:
		return
	var loose := _series.job.gold == _thrown
	var falls := _speed != Vector2.ZERO
	if loose and (_thrown.hot or falls and not _thrown.grounded and _thrown.velocity.distance_to(_speed) < _thrown.HARD):
		if falls:
			_speed = _thrown.velocity
		return
	if loose:
		play(&"drop", _spot(_thrown.pos), 2.0 if falls else 0.0, 1 / TONE if falls else 1.0)
	_thrown = null


# Whatever has been let go dies away in a few ticks. Stopping it dead would click. Nobody holds on to anything once a
# round is over, but dynamite that's lit still goes off, whoever it throws has to come down, a stone head rolls on, and the
# winner can still call their sword.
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


# One shell for each shot that goes in, higher as the gun fills up, then the pump when it's full.
func _reload(body: Fighter, at: Vector2, shots: int) -> void:
	for i: int in shots:
		_soon(&"ammo_shell", at, 0.0, 1.0 + 0.07 * (body.ammo - shots + i), i * SHELL_GAP)
	if body.ammo >= body.capacity:
		_soon(&"ammo_full", at, 0.0, 1.0, shots * SHELL_GAP - PUMP_EARLY)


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
			_sink(voice, by)


# Whatever is still ringing steps back until it's no louder than this, unless it has only just begun or has to be heard to
# its end. For the clock even that does, unless it matters more.
func _push(most: float, strikes := false) -> void:
	for group: StringName in _groups:
		for voice: AudioStreamPlayer2D in _groups[group]:
			if voice.playing and (group not in BIG if strikes else _safe.get(voice, 0.0) < _now):
				_sink(voice, minf(0.0, most - _frozen.get(voice, voice.volume_db)))


func _sink(voice: AudioStreamPlayer2D, by: float) -> void:
	if _frozen.has(voice):
		_frozen[voice] += by
	else:
		voice.volume_db += by


# Whether a beam is cutting through things right now, or dynamite or a sword is going off.
func _burning() -> bool:
	return _boom > 0 or _series and (_series.bros.any(func(pair: Series.BroFu) -> bool: return pair.beam > 0)
		or _series.pulses.any(func(one: Series.Cast.Pulse) -> bool: return one is Series.Blast and one.burst))


# Everyone who dies on the same tick shares one blow, and each bursts where they stood.
func _kill() -> void:
	if _series and _series.rules.swords:
		_awe = AWE
	else:
		_step_back(STEP_BACK_DB)
	var struck := _blow > 0
	var crowd := log(_kills.size() + int(struck)) / log(2)
	var burning := _burning()
	var room := BANG_KO_DB if burning else 0.0
	if not burning:
		# A beam that has burnt out is still ringing, and so are dynamite and the last return of a rally.
		_step_back(STEP_BACK_DB, [&"blast", &"rally"])
	if not struck:
		play(&"ko_blow", CENTRE, room + crowd)
		_blow = BLOW_TIME
	for at: Vector2 in _kills:
		play(&"ko_burst", _spot(at), room - 2.0 * crowd)
	_music.dip()
	_kills.clear()
	_landed = PIECE_WAIT
	_pieces = PIECES


# A torn-off piece slaps down where the view shows it land. How hard is how fast it came down, in pixels a second.
func slap(at: Vector2, hard: float, head: bool) -> void:
	var enough := _series and _series.rules.swords and _pieces <= 0
	if _kills or not head and (_landed > 0 or enough):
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
		if _lock <= 0.0 and not _quiet:
			_thaw()
		if series != _series:
			_series = series
			_forget()
			_won.clear()
			_wins.clear()
			_beaten = -1
			_heard.clear()
			_played = 0.0
		_play_due(moved)
		if series:
			_count()
			_inflate(dt)
			_pay_out(dt)
			_wind_back()
			_swell()
			_unfold()
			_watch()
			_rush(dt)
			_get_up()
			_scratch(dt)
			_tumble(dt)
			_strain(dt)
			_clank()
		if series or _tries:
			_let_go()
		_landed -= dt
		_blow -= dt
		_crash -= dt
		_boom -= dt
		_restless -= dt
		_lock -= moved
		_aloft -= moved
		_awe -= dt
		_clear -= dt
		_said += moved
		_sulk -= moved
		_played += moved
		_top -= FADES * dt
		_now += dt
		# They've been cut, but they only burst once the picture moves on. A bang goes on for all that.
		if _kills and moved:
			_kill()
		elif (_kills or &"cut" in _touched) and not _burning():
			if not _quiet:
				_quiet = true
				_silence(series.freeze)
			# It stands still a little longer once they're dead.
			_music.rest(series.freeze)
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
# before sudden death in a sword fight. If the band doesn't stop for it, it only taps along until the very last one. With guns
# the horn goes again.
func _count() -> void:
	match _series.phase:
		Series.Phase.READY:
			var start := _series.queue_opens_at() - COUNT_IN
			if _clock < start and _series.clock >= start:
				var blocks := play(&"count_last" if Music.deciding(_series) else &"count")
				if blocks:
					_safe[blocks] = INF # Everyone goes by them, whatever people are given meanwhile.
		Series.Phase.PLAY when _series.timed or _series.rules.swords:
			var left := _seconds_left(_series.elapsed)
			var waits := _series.timed or _music.waits()
			if left < _seconds_left(_elapsed) and left in [1, 2, 3]:
				var lift := 0.0 if waits else LONE_DB if left == 1 else TAP_DB
				var second := play(&"clack" if _series.timed else &"tock_low" if left == 2 else &"tock_high", CENTRE, lift)
				if second:
					_safe[second] = INF
				if not waits and left == 1:
					_music.dip(1.0 + NOON)
		Series.Phase.PLAY:
			if _elapsed < _series.sudden and _series.elapsed >= _series.sudden:
				play(&"warning", CENTRE, 0.0, SCALE[2])
	_clock = _series.clock
	_elapsed = _series.elapsed


# The tighter the balloon gets, the faster and higher they puff.
func _inflate(dt: float) -> void:
	if _puff <= 0.0:
		return
	_puff -= dt
	if _puff <= 0.0:
		var full := pow(clampf((_series.elapsed - _series.rules.seconds) / Series.OVERTIME, 0.0, 1.0), 0.75)
		_puff = lerpf(PUFF_GAP.x, PUFF_GAP.y, full)
		_warn(&"")
		play(&"overtime_puff", CENTRE, FULL_DB * full, lerpf(1.0, FULL_PITCH, full))


# The shot somebody won with a bet drops into their gun, unless they're out again by then.
func _pay_out(dt: float) -> void:
	for id: int in _won.keys():
		_won[id] -= dt
		if _won[id] <= 0.0:
			_won.erase(id)
			var body := _fighter(id)
			if body.hp > 0:
				play(&"ammo_shell", _spot(body.center()), 0.0, 1.0 + 0.07 * (body.ammo - 1))


# As the board shows it: until the map is over, or until sudden death.
func _seconds_left(elapsed: float) -> int:
	return ceili((float(_series.rules.seconds) if _series.timed else _series.sudden) - elapsed - 0.00001)


# The world's own sound runs backwards as its time runs out. A new map just drops the world, without a sound.
func _wind_back() -> void:
	var arena := _series.arena
	if arena.world and not _turns(arena.world) and arena.world_left <= REWIND and _world_left > REWIND:
		play(_of_world("end", arena.world))
	_world_left = arena.world_left


# The gong swells up to the moment its prize is ready, so nobody has to watch it to be there in time.
func _swell() -> void:
	var prize := _series.arena.special()
	if prize:
		var pitch := 1.0 if prize.world else FIFTH
		if prize.cooldown <= SWELL / pitch and _prize_left > SWELL / pitch:
			play(&"swell", _spot(prize.pos), 0.0, pitch)
	_prize_left = prize.cooldown if prize else 0.0


# What burst out of the piñata says when its parachute has opened, because from then on anyone can have it.
func _unfold() -> void:
	if _popped and _popped.catchable():
		# Someone may have been waiting for it up there.
		if _popped == _series.pinata:
			play(&"whack_chute", _spot(_popped.pos))
		_popped = null


# The crowd holds its breath for as long as the ball is in the air, a little higher each time somebody gets to it.
func _gasp(ball: Series.Rally, more: int) -> void:
	_watched = ball
	if _held.has(_breath) and _breath.playing:
		_breath.pitch_scale *= SEMITONE
		_breath.volume_db += BREATH_DB
		return
	_breath = play(&"breath", CENTRE, more * BREATH_DB, pow(SEMITONE, more))
	if _breath:
		_held[_breath] = func() -> bool: return _watched != null


# When nobody can get to it any more, they all breathe out.
func _watch() -> void:
	if _watched and _watched not in _series.pulses:
		_watched = null
		if _series.phase == Series.Phase.PLAY:
			play(&"pity")
