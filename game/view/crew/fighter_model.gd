extends Node3D

# A fighter in 3D: origin at the feet, +Y up, facing +X, one unit to the 32 px hitbox. The stage
# places this node; everything else, mirroring, tumbling and gravity included, happens inside it.

const Bindings := preload("res://game/bindings.gd")
const Fighter := preload("res://game/fighter.gd")
const Head := preload("res://game/head.gd")
const Powers := preload("res://game/powers.gd")
const Perks := preload("res://game/perks.gd")
const Relief := preload("res://game/relief.gd")
const Rules := preload("res://game/rules.gd")
const Slopes := preload("res://game/slopes.gd")
const Sword := preload("res://game/sword.gd")
const Blade := preload("res://game/view/blade.gd")
const Ghost := preload("res://game/view/crew/ghost.gd")
const Physique := preload("res://game/view/crew/physique.gd")
const Suits := preload("res://game/view/crew/suits.gd")
const Roster := preload("res://game/view/crew/roster.gd")
const Hilts := preload("res://game/view/crew/hilts.gd")
const Rays := preload("res://game/view/crew/rays.gd")
const Perk := Rays.Blade.Perk
# How long the way of a slash can still be seen once it's over, in seconds. How much wider than usual his light glows while it cuts,
# and how much of it still shines on him while it can't.
const SWOOSH := 0.09
const HOT := 1.7
const DIMMED := 0.4
const SHADER := preload("res://game/view/crew/facet.gdshader")
const NATURAL := preload("res://game/view/crew/bro.gdshader")
const HAZE := preload("res://game/view/crew/ghost.gdshader")
const BODIES := [
	preload("res://game/view/crew/courier.gd"),
	preload("res://game/view/crew/trickster.gd"),
	preload("res://game/view/crew/heavy.gd"),
	preload("res://game/view/crew/acrobat.gd"),
]

enum Act { IDLE, RUN, LEAP, FALL, FLIP, CLING, KICK, DASH, SLIDE, DROP, LAUNCH, LAND, HURT, HANG, WIN, KO, LUNGE, TUCK, BOOTS, PERCH, KNEEL, CATCH, FLUNG, BOAST, SULK, PULL, DAZE, SQUASH, ENCORE, PANCAKE }

const UNIT := 32.0
const MIDDLE := 0.5
const TURN_TIME := 0.11
# Where shots leave an arm that is a cannon.
const CANNON := Vector3(0, 0.365, 0)
# How long the arm takes to throw an empty gun.
const THROW := 0.18
# And how long that takes with a sword. How long the arm needs to come back from a slash, how long two blades that have
# met throw the hands up, and how long a sword is held up high once it's back.
const HURL := 0.36
const SPENT := 0.12
# Between when and when the arm goes from the way the sword flies back to where he aims, and how far he can have turned round by then.
# If it's more than that, he lets it go.
const FOLLOWS := Vector2(0.10, 0.36)
const TURNS_AWAY := 1.4
# How far a slash has come round when another blade stops it, as a share of the way to where it kills.
const LOCKS := 0.33
# How far into a slash a double one is by then, which has to lie flatter to get across the other blade.
const LOCKS_TWO := 0.17
# How long an ordinary beam takes to come back or to get thinner, and how small solid gold is while it's out.
const DOUSED := 0.1
const STUB := 0.45
# How long the blade takes after a hit to be where the rules have it again, and how much of the way to the eye it's in front of
# everything else while the game stands still for it.
const SLIPS := 0.05
const IN_FRONT := 0.35
# How near somebody his sword isn't hitting has to be for its light to pass behind them, how many pixels before their outline it's there
# already, and how far behind them.
const AROUND := 170.0
const SPARES := 6.0
const PASSES := 0.65
# The middle of a body in the picture, in pixels from its feet and y up, and how far away from there all of it is.
const TRUNK := Vector2(0, 35)
const BULK := 70.0
# How far the light always comes out of whoever it's hitting, past their middle.
const THROUGH := 16.0
# What light.gdshader calls "level" and "beyond", for a light that's all where he has it himself.
const HERE := Vector3(-1, -1000, -1000)
const PARTED := 0.40
const REGAINED := 0.42
const ROBBED := 0.60
# How long the arm takes to go out for a sword that he calls and to come down again, and how long that sword throws him back once
# it's in his hand. It's the same for everybody.
const BECKONS := 0.07
const DROPS := 0.12
const SEIZED := 0.30
# How hard the air that comes with it pulls everything loose on him along, past him, and how far that swings on when the sword
# has pushed him back.
const DRAWS := 15.0
const BLOWS := 26.0
# How many pixels his shoulder is above his middle, and from how near he holds still for what's coming.
const SHOULDERS := 28.0
const NEARLY := 120.0
# How much of the way up or down the picture that is on the canyon's back: (1 - sin LEAN) / cos LEAN, see Actors.
const LOWERS := 0.625
# The last bit of a knockdown, in which they get up again, and the last bit of being flat, in which they pop up.
const RISE := 0.24
const POPS := 0.08
# From where to where the middle of the device can be, up from the feet, so that it stays out of the floor and of
# the badge over the head, and how far up and down the back it swings while the body leans. It also keeps this far
# from the head, and goes up to that much further back for it. At full speed it trails as much as the next one. And
# how long it takes to fold up.
const LOWEST := 0.32
const HIGHEST := 0.86
const SWING := Vector2(-0.9, 0.9)
const CLEAR := 0.25
const GIVE := 0.32
const TOW := 0.14
const FOLD := 0.08
# How much bigger a fist is at the moment it starts to fly, which makes it as wide as what it hits, and for the rest of
# the way, so that everybody can see the arm. How long it takes to shrink back, and how much thicker that arm gets.
const SWUNG := 1.8
const FLIES := 1.35
const SHRINK := 0.08
const BRAWN := 1.5
# How hot a fist or a pair of boots gets on its way. Only what can hit someone burns white.
const WARM := 0.45
# How long a punch hangs in the air once it's over, and the acts that let it. A dash is over at once.
const FOLLOW := 0.20
const BRAKE := 0.08
# How long the light flashes once he has wound up a throw all the way.
const FLASHES := 0.14
const CALM := [Act.IDLE, Act.RUN, Act.LEAP, Act.FALL, Act.SLIDE, Act.LAND]
# Seen from above, what goes straight along its own way is as flat as the map, and so is whoever lies on it. Everybody else stands
# there and turns to where they're going, this many radians a second.
const FLAT := [Act.DASH, Act.LUNGE, Act.FLUNG, Act.DAZE, Act.SQUASH, Act.TUCK, Act.BOOTS, Act.PERCH, Act.WIN, Act.ENCORE, Act.PANCAKE]
const TURNS := 21.0
# And in these his hands are too busy to reach for a sword.
const BUSY := [Act.LUNGE, Act.DASH, Act.DAZE, Act.SQUASH, Act.FLUNG, Act.HANG, Act.HURT, Act.PERCH, Act.BOOTS]
# What the undead do in their own way. One that wins still dances.
const LIMP := [Act.IDLE, Act.RUN, Act.LEAP, Act.FALL, Act.DROP, Act.SLIDE, Act.LAND]
# When a bro's sword lies along the line where he would slash with it.
const POINTS := [Act.IDLE, Act.RUN, Act.LEAP, Act.FALL, Act.FLIP, Act.CLING, Act.KICK, Act.DROP, Act.LAUNCH, Act.LAND]
# How long both hands stay out after a shot they have sent back, and how hard one blows until then.
const SENT := 0.09
const BLAST := 16.0
# A loose head is hit as a ball this big, in this model's own units at the size the stage draws it.
const BALL := Head.RADIUS / UNIT / 1.35
# How many links of a scarf come away with a head.
const SCRAP := 3
# Where bones go that aren't drawn. Never quite to nothing: one without a size has no normals either.
const NOWHERE := Transform3D(Basis(Vector3(0.001, 0, 0), Vector3(0, 0.001, 0), Vector3(0, 0, 0.001)), Vector3(0, 0, 0.16))
# How long the old pose lingers when an act begins.
const EASE := {
	Act.IDLE: 0.16, Act.RUN: 0.10, Act.LEAP: 0.07, Act.FALL: 0.20, Act.FLIP: 0.06, Act.CLING: 0.0,
	Act.KICK: 0.0, Act.DASH: 0.03, Act.SLIDE: 0.09, Act.DROP: 0.07, Act.LAUNCH: 0.07,
	Act.LAND: 0.05, Act.HURT: 0.04, Act.HANG: 0.14, Act.WIN: 0.20, Act.KO: 0.01, Act.LUNGE: 0.03,
	Act.TUCK: 0.05, Act.BOOTS: 0.04, Act.PERCH: 0.0, Act.KNEEL: 0.0, Act.CATCH: 0.035, Act.FLUNG: 0.05,
	Act.BOAST: 0.20, Act.SULK: 0.22, Act.PULL: 0.08, Act.DAZE: 0.06, Act.SQUASH: 0.02, Act.ENCORE: 0.12,
	Act.PANCAKE: 0.0,
}
# How long somebody who was thrown takes to get upright again once they're down.
const ROLL_OUT := 0.16
# How long somebody who has let go of a wall still has his face to it, and how hard the air goes up past whoever slides down one.
const LOSES := 0.28
const UPDRAUGHT := 4.0
# How far into their tumble they are the moment it begins, in seconds. Nobody may look as if they'd jumped.
const HEAD_START := 0.10


# What is left of a fighter the moment it is knocked out, in the pose it was in. The gore takes it
# from here.
class Remains:
	var id := 0
	var player := 0
	# Which bro from roster.gd it was, or -1.
	var bro := -1
	var figure: Physique
	var mesh: ArrayMesh
	# Its gun and its device, or null.
	var kit: ArrayMesh
	var material: ShaderMaterial
	var stance: Transform3D
	var place: Vector3
	var velocity: Vector2
	var impact: Vector2
	var down := 1.0
	var grounded := false
	# Its head is still in play, so it isn't one of the pieces.
	var headless := false
	# What did it, in the rules' words: a shot, a punch, a stomp, spikes or the closing walls.
	var how := &"shot"
	# Two spots on the blade that went through him, in the picture: from his feet, y up. Empty when there wasn't any.
	var wound := PackedVector2Array()
	# What it was doing, for a body that carries on without its head.
	var act := Act.IDLE
	var dials: PackedFloat32Array
	var hand := 1.0
	var tip := 0.0
	var lift := 0.0
	# Whether the canyon lay on its back, and then which line of the map it stood on, how far it leaned back and which way it
	# had turned.
	var lies := false
	var over := 0.0
	var lean := 0.0
	var front := 0.0


# Which bro from roster.gd each player is, or -1 for one of the fighters with guns. For whoever isn't in here, the roster
# has one in the game with swords.
static var cast: Array[int] = []

static var fallen: Array[Remains] = []
# Somebody else's blood, by fighter id: the share of their facets that wears it. The gore sprays it
# on, and it wears off.
static var soaked := {}
# Where the light stands in whoever a slash has just hit, by their number: two points of the picture, seen from their feet.
static var wounds := {}
# Whose model is whose, so that a blade finds whoever it has hit.
static var _crowd := {}
static var _meshes := {}
static var _extras := {}
static var _bared := {}

# Set this from outside: the round's winner celebrates.
var winner := false
# And a fist or a pair of boots that can't hurt anyone, because the round was decided before, never burns white.
var harmless := false
# Everyone floats while the world turns round them, in a wind, y up and at most 1, that goes the way
# the rock beside them does. The body follows a little: it faces away as the near side of a Swing goes
# past, and tips over with a Roll. See whirl().
var hanging := false
var gust := Vector2.ZERO
var veer := 0.0
var keel := 0.0
# How far a punch is wound up, whether that's gold being held up for a throw instead, and whether the hand has nothing
# left to shoot with.
var windup := 0.0
# How much of the wait that has cost him so far, where that isn't the same.
var strain := -1.0
var hefts := false
var unarmed := false
# Which way that punch goes, y down, while a dash has the aim. None: the way they aim.
var blow := Vector2.ZERO
# How far back they had the gold a tick ago.
var _heave := 0.0
# Back from the grave, until it has bitten somebody, and how far it has reared up for a pounce.
var undead := false
var rear := 0.0
# A Bro-Fu: how long an arm has been up, how near the pair is to going off, how much longer their beam
# burns and which way the other one is, y down. See bond().
var arm := 0.0
var hum := 0.0
var beam := 0.0
var mate := Vector2.RIGHT
# The simulation's aim and speed: y down, in units a second. Menus may set them by hand.
var aim := Vector2.RIGHT
var pace := Vector2.ZERO
# How far the canyon lies on its back, as far as anybody can see: 0 to 1. "rises" is how fast they go up from the ground there, and
# "risen" how much of that was in this tick.
var lain := 0.0
var rises := 0.0
var risen := 0.0
# Which way a blast has thrown it: 1 right, -1 left.
var tossed := 1.0
# The side the gripped wall is on: 1 right, -1 left.
var wall := -1.0
var player := 0
# Which one of the roster this is, or -1 for the fighter that has always belonged to that player.
var bro := -1
var figure: Physique

var _body: Fighter
var _act := Act.IDLE
var _inner: Node3D
var _parts: Array[MeshInstance3D] = []
var _echoes: Array[Node3D] = []
var _material: ShaderMaterial
var _rows := PackedVector4Array()
var _shown := PackedFloat32Array()
var _carry := PackedFloat32Array()
var _carry_time := 0.1
var _carry_left := 0.0
var _side := 1.0
var _turn := 1.0
# The side of whatever threw them up last, or 0 for the wall they hang on.
var _kicked := 0.0
# Which way on the map they face, how much of a turn that is for what they're doing, and how far they turn to the camera anyway.
var _front := 0.0
# While they turn half way round: 1 or -1, for which way.
var _way_round := 0.0
var _upright := 1.0
var _cheat := 0.0
var _was_height := 0.0
var _down := 1.0
var _tip := 0.0
var _lift := 0.0
var _center := Vector2.ZERO
var _was_ground := true
var _was_jump := true
var _was_cooldown := 0.0
var _was_protection := 0.0
var _was_fall := 0.0
var _air := Act.LEAP
var _air_time := 0.0
# How long it has been going round in the air, clockwise above 0, and which way it's going now.
var _tumbled := 0.0
var _reeling := 0.0
var _land_time := 1.0
var _hurt_time := 1.0
var _shot_time := 1.0
var _throw_time := 1.0
# The way the last thing he threw went, and the sword he had in his hand a moment ago.
var _threw := Vector2.RIGHT
var _wielded: Sword
# How far through a slash with the sword, from 0 to 1, or below 0 without one.
var swipe := -1.0
# What's left of one afterwards, from 1 to 0, and how long ago two blades met and a lost sword came back.
var _spent := 0.0
# Which of all the things he can do with a sword he's doing, to tell when it's a new one.
var _does := 0
# Whoever this slash has only just hit, where their feet are from here and how much higher up one of the two is, everybody it has
# hit so far, and how old it was in the last moment. Then how far the blade is ahead of the rules because it has shown the last
# hit, and how far it was at first.
var _struck: Array[Array] = []
# Everybody around him his sword isn't hitting, each with where their feet are from here in the picture, in pixels and y up. And how far
# its light gets to either side of its middle.
var _spared: Array[Array] = []
var _wide := 0.0
var _cut := 0
var _aged := INF
# Whether he was slashing a moment ago, and whether he still is although the rules have stopped him.
var _slashes := false
var _goes_on := false
var _slip := 0.0
var _slipped := 0.0
# Seconds since he let go of a wall without jumping off it.
var _unhanded := 10.0
# Where his chest was when he died, in this node's space: when his killer asks, he may already have his next body.
var _heart := Vector3.ZERO
var _fore := 0.0
# How far in front of the fight he stands and the way of a slash hangs. And where the light in either hand passes behind somebody, the way
# HERE has it.
var stands := 0.0
var _back := -1.0
var _passes: Array[Vector3] = [HERE, HERE]
var _swept := -1.0
var _parted := 1.0
var _regained := 1.0
# How long ago somebody's blade knocked his sword away, which one that was, and in the picture with y down which way it
# pushed him and where the sword has got to.
var _robbed := 1.0
var _lost: Sword
var _shoved := Vector2.ZERO
var _gone := Vector2.UP
# How long he has been calling his sword, how far his arm is out for it, how far it has shaken loose and how long ago it came
# loose, and how long ago it landed in his hand. And where it is or came from, with y down.
var _calls := 0.0
var _begs := 0.0
var _strain := 0.0
var _free := -1.0
var _seized := SEIZED
var _there := Vector2.RIGHT
# Where he looks while something else than the stick decides that: a slash, or being knocked down.
var _facing := Vector2.RIGHT
# How long they're still down, whether that was a jump on the head, and how far they've got up.
var _dazed := 0.0
var _booped := false
var _rising := 0.0
# The light in his sword hand, the one in his other hand, and the way of his slash.
var _lights: Array[Node3D] = []
# How much of the beam has come out of the hilt, and how full its battery is.
var _long := 1.0
var _full := 1.0
# What his power-ups have made of his sword: the list, what can be seen of it as one number, and whether he has one in either
# hand right now.
var _kit: Array = []
var _look := -1
var _two := false
# Whether the one in his hand is the golden one, and for how long.
var _gilt := false
var _shone := 0.0
# How far he has wound up for a throw in an arc, and how much is left of the flash once he can't any further.
var _charge := 0.0
var _flash := 0.0
# The way of his slash: where he aims in the picture, how far it goes to either side of that and how many pixels out, and which
# side the blade comes from. How far along it the ends of the lights have been and where they came from, the upper and the lower
# one of his sword and then of the other one, as Rays.route() wants it, and where they are now. And how much of it hasn't faded yet.
var _route := Vector3(0, 1.2, 58)
var _way := 1.0
var _arcs: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _ends: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _lingers := 0.0
# How thick his light is, how wide it glows, how far the wind-up has got it and how much of its flash is left, and whether he has to
# wait before he can slash again.
var _kindled := Vector4.INF
var _rests := false
# How a pixel of the picture lies in this node's own space, for whoever stands upright as large as in the fights. The stage says so
# for everybody else.
var pixel := Basis.from_scale(Vector3.ONE / (UNIT * 1.35))
# How far the arm is drawn back for a punch, how big a bare hand and a bare foot are next to the fist, the
# open hand and the boot that grow around them, and how far those have grown.
var _raised := 0.0
# Whether he's in a fight. Then his sword always points where he'd slash. In a picture for a menu he stands as he likes.
var wary := false
# Where it points, y down like his aim, and whether that has just changed.
var _points := Vector2.ZERO
var _veers := false
var _bare := 0.5
var _bare_palm := 0.5
var _barefoot := 0.5
var _balled := 0.0
var _open := 0.0
var _soled := 0.0
# The gun hand opens as well for a shot that is caught. How long ago the last one left, and how far the device has got
# out of its way.
var _both := 0.0
var _sent := 1.0
var _held := 0.0
# How much of its extra size a fist that hits has.
var _swung := 0.0
# Both legs as they were before the boots swallowed them, and both hands before the open ones did.
var _legs: Array[Transform3D] = []
var _hand := Transform3D.IDENTITY
var _gun_hand := Transform3D.IDENTITY
# The head and what's on it before it swelled for a bite.
var _crown: Array[Transform3D] = []
# What was last painted in front of the body: 1 is the open hands, 2 the gun.
var _grabs := 0.0
# How far an arm is up for a Bro-Fu, how far down again to point at the other one, and how big the
# fist is by now.
var _hailed := 0.0
var _hummed := 0.0
var _fist := 0.0
# How much longer the last punch hangs in the air.
var _follow := 0.0
# The glow as it was last painted.
var _hot := Vector2(-1, 0)
var _soaked := 0.0
var _frantic := false
# The hero whose power it wears, how long it has, how much of the gun is in the hand and how surely
# that follows the aim.
var _hero := -1
var _worn := 1.0
var _drawn := 1.0
var _on_line := 1.0
# How far the device trails, how far it has folded up for a fist, and how far it has come round to the open side of a
# wall.
var _towed := 0.0
var _folded := 0.0
var _round := 0.0
# The head a knocked-out fighter plays on as, and the bones that are part of it. "_skull" is how much
# of it counts as the ball, on the head bone, and "_from" is where it was cut off, from the ball.
var _head: Head
var _kept: Array[bool] = []
var _skull := AABB()
var _from := Vector3.ZERO
var _big := 1.0
var _grown := 1.0
var _whole := Transform3D.IDENTITY
var _night := false
var _blazing := false
# Whether it glows the way the undead do, and which way it's leaping.
var _eerie := false
var _leap := Vector2.UP
var _haze: ShaderMaterial
# Where its meshes are kept, and what else hangs on a bro's near and far foot.
var _key := 0
var _shod: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]


static func build(who: int, power: int, which := -1) -> Node3D:
	var model = new()
	model.bro = which if which >= 0 else bro_of(who)
	model._assemble(who, power)
	return model


# Whether that's somebody all in black.
static func is_dark(who: int) -> bool:
	var which := bro_of(who)
	return which >= 0 and Roster.LIST[which].get("dark", false)


static func bro_of(who: int) -> int:
	if who < cast.size():
		return cast[who]
	return Roster.SEATS[who] if Bindings.swords else -1


# Somebody to move a body that fell: see stagger() and limb(). It has nothing of its own to draw.
static func revive(left: Remains) -> Node3D:
	var model = new()
	model.player = left.player
	model.figure = left.figure
	model._inner = Node3D.new()
	model.add_child(model._inner)
	model._carry.resize(Physique.DIALS)
	model._shown = left.dials
	model._act = left.act
	model._side = left.hand
	model._down = left.down
	model._tip = left.tip
	model._frantic = true
	if left.lies:
		model.lain = 1.0
		model._front = left.front
	return model


func _assemble(who: int, power: int) -> void:
	player = who % BODIES.size()
	_key = player if bro < 0 else 100 + bro
	_embody()
	_material = ShaderMaterial.new()
	if bro >= 0:
		_dress_up()
		return
	_material.shader = SHADER
	paint(&"glint", figure.glint)
	paint(&"spark", figure.spark)
	paint(&"split", figure.split)
	paint(&"soft", figure.soft)
	paint(&"sleeve", figure.sleeve * 3)
	paint(&"gore_ink", Vector3(figure.blood.r, figure.blood.g, figure.blood.b))
	dress(false)
	_inner = Node3D.new()
	add_child(_inner)
	_parts.append(_part(_meshes[_key]))
	_inner.add_child(_parts[0])
	if not _extras.has(player):
		_extras[player] = BODIES[player].new().extras()
	_parts.append(_part(_extras[player]))
	_parts[1].visible = false
	_inner.add_child(_parts[1])
	_parts.append(_part(null))
	_inner.add_child(_parts[2])
	if not _bared.has(player):
		_bared[player] = BODIES[player].new().bared()
	_parts.append(_part(_bared[player]))
	_parts[3].visible = false
	_inner.add_child(_parts[3])
	_haze = ShaderMaterial.new()
	_haze.shader = HAZE
	var ink: Color = figure.by_night[0]
	_haze.set_shader_parameter(&"ink", Vector3(ink.r, ink.g, ink.b))
	_parts.append(_part(Ghost.mesh(), _haze))
	_parts[4].visible = false
	_inner.add_child(_parts[4])
	# Building one can take a browser more than a frame, so it can't wait for the first pickup.
	for hero: int in Suits.MUZZLES.size():
		Suits.mesh(hero)
	wear(Powers.family(power))
	_worn = 1.0
	_ready_up()


# A bro has the same parts in the same places, but nothing a power brings and nothing undead. The handle of the sword is
# where the gear would be.
func _dress_up() -> void:
	_material.shader = NATURAL
	paint(&"gore_ink", Vector3(figure.blood.r, figure.blood.g, figure.blood.b))
	dress(false)
	_inner = Node3D.new()
	add_child(_inner)
	if not _extras.has(_key):
		_extras[_key] = Roster.LIST[bro].body.new().extras()
	if not _bared.has(_key):
		_bared[_key] = Roster.LIST[bro].body.new().bared()
	for mesh: Mesh in [_meshes[_key], _extras[_key], Hilts.mesh(Roster.LIST[bro].hilt), _bared[_key], null]:
		_parts.append(_part(mesh))
		_inner.add_child(_parts[-1])
	_parts[1].visible = false
	_parts[3].visible = false
	var owners := figure.pieces()
	for bone: int in range(Physique.TRAIL, owners.size()):
		if owners[bone] in [Physique.CALF, Physique.FAR_CALF]:
			_shod[0 if owners[bone] == Physique.CALF else 1].append(bone)
	_lights = [Hilts.beam(Roster.INKS[player]), Hilts.beam(Roster.INKS[player]), Rays.wake(Roster.INKS[player])]
	for light: Node3D in _lights:
		_inner.add_child(light)
	_ready_up()


func _ready_up() -> void:
	_rows.resize(figure.bones.size() * 3)
	_shown.resize(Physique.DIALS)
	_carry.resize(Physique.DIALS)
	_reset(1.0)


func _embody() -> void:
	figure = (Roster.LIST[bro].body if bro >= 0 else BODIES[player]).new()
	figure.suit = maxi(0, _hero)
	if not _meshes.has(_key):
		_meshes[_key] = figure.build_mesh()
	var boxes: Array = _meshes[_key].get_meta(&"boxes")
	var hand: AABB = boxes[figure.puncher]
	var other: AABB = boxes[Physique.OFF_HAND]
	_skull = figure.skull(boxes)
	_barefoot = minf(1.0, boxes[Physique.FOOT].size.x * 1.05 / (Physique.HEEL + Physique.CAP))
	_bare = minf(1.0, maxf(hand.size.x, hand.size.y) * 1.05 / Physique.MITT_WIDE)
	_bare_palm = minf(1.0, maxf(other.size.x, other.size.y) * 1.05 / Physique.PALM_WIDE)


func _part(mesh: Mesh, ink: Material = null) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = ink if ink else _material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


# The world wraps, so a fighter by a seam is drawn again at these offsets. Copies share every bone.
func echo(offsets: PackedVector3Array) -> void:
	while _echoes.size() < offsets.size():
		var copy := Node3D.new()
		for part: MeshInstance3D in _parts:
			copy.add_child(_part(part.mesh, part.material_override))
		for light: Node3D in _lights:
			copy.add_child(light.duplicate())
		add_child(copy)
		_echoes.append(copy)
	for i: int in _echoes.size():
		_echoes[i].visible = _inner.visible and i < offsets.size()
		if _echoes[i].visible:
			_echoes[i].transform = _inner.transform.translated(offsets[i])
			for part: int in range(1, _parts.size()):
				_echoes[i].get_child(part).visible = _parts[part].visible
			for light: int in _lights.size():
				var twin: Node3D = _echoes[i].get_child(_parts.size() + light)
				twin.visible = _lights[light].visible
				twin.transform = _lights[light].transform


# A point on a bone, in this node's space.
func spot(bone: int, at := Vector3.ZERO) -> Vector3:
	return _inner.transform * (figure.bones[bone] * at)


# Where shots leave the body.
func muzzle() -> Vector3:
	return spot(Physique.GUN, Suits.MUZZLES[figure.suit]) if figure.kitted() else spot(Physique.HAND, CANNON)


func paint(parameter: StringName, value: Variant) -> void:
	_material.set_shader_parameter(parameter, value)


# The colours and lines each fighter needs to stand out at this hour.
func dress(night: bool) -> void:
	_night = night
	if bro >= 0:
		var own: Color = Roster.INKS[player]
		paint(&"halo_ink", Vector3(own.r, own.g, own.b))
		paint(&"rim", 0.55 if night else 0.25)
		paint(&"rim_ink", Vector3(1.0, 0.42, 0.95) if night else Vector3(0.75, 0.95, 1.0))
		return
	var inks: Array[Color] = figure.by_night if night else figure.by_day
	var slots: Array[StringName] = [&"flag", &"flag_low", &"flag_far", &"halo_ink"]
	for i: int in slots.size():
		paint(slots[i], Vector3(inks[i].r, inks[i].g, inks[i].b))
	var line: Vector2 = figure.lines[1 if night else 0]
	paint(&"fine", line.x)
	paint(&"halo", line.y)
	paint(&"rim", 0.75 if night else 0.35)
	paint(&"rim_ink", Vector3(1.0, 0.42, 0.95) if night else Vector3(0.75, 0.95, 1.0))


# Once a tick, after placing it and before pose(): the arena's turn while the world is turning, or null.
func whirl(turn: Object) -> void:
	hanging = turn != null
	gust = Vector2.ZERO
	veer = 0.0
	keel = 0.0
	if not turn:
		return
	var pull: float = turn.way * sin(PI * turn.progress)
	if turn.kind in [Rules.World.ROLL, Rules.World.FLIP]:
		var wide: float = turn.from.ground.columns * 8.0
		var off: Vector2 = Vector2(position.x, -position.y - MIDDLE * _down) * UNIT - turn.pivot
		off.x = wrapf(off.x, -wide * 0.5, wide * 0.5)
		gust = Vector2(-off.y, -off.x) / maxf(off.length(), 80.0) * pull
		keel = -0.35 * pull
	else:
		gust.x = pull
		veer = pull * 0.6


# Once a tick, before pose(): the pair a fighter could Bro-Fu with, or null.
func bond(pair: Object, id: int) -> void:
	hum = 0.0
	beam = 0.0
	if not pair:
		return
	beam = pair.beam
	hum = 1.0 if beam > 0.0 else pair.hum
	mate = (pair.to - pair.from).normalized() * (1.0 if id == pair.ids[0] else -1.0)


# Kicks the firing arm. pose() does this itself when a shot leaves.
func fire() -> void:
	_shot_time = 0.0


# Throws the empty gun. Somebody with a gun for an arm fires the end of it off.
func throw() -> void:
	_throw_time = 0.0
	_threw = aim
	if bro >= 0:
		# The arm has come over with it, so there's nothing left to lower.
		_raised = 0.0
	if figure.puncher == Physique.OFF_HAND and bro < 0:
		fire()


# The sword is gone, but he didn't let go of it himself. Whatever he was doing with it is over.
func _rob(body: Fighter) -> void:
	_robbed = 0.0
	_lost = body.other if body.sword.in_hand() else body.sword
	_throw_time = 1.0
	_raised = 0.0
	_spent = 0.0
	_parted = PARTED
	_regained = REGAINED


static func _bare_handed(body: Fighter) -> bool:
	return body.undead or (not body.sword.in_hand() if body.sword else body.unarmed)


func pose(body: Fighter, dt: float) -> void:
	wary = true
	# Rock is climbed in small steps; "settle" is what smooths them out.
	var center := body.center() + Vector2(0, body.settle)
	var up: Variant = body.get(&"arm")
	arm = up if up else 0.0
	if body.hp <= 0:
		if _inner.visible and body == _body:
			_fall(body)
		undead = false
		var points := body.grave != null and body.grave.out > 0.0 and arm <= 0.0 and body.head == null
		if body.head:
			_carry_on(body.head, dt)
		elif arm > 0.0:
			_raise_dead(body, dt)
		elif points:
			point(body.grave.aim, body.grave.out, body.down, dt)
		if not points:
			_unearth(false)
		_inner.visible = body.head != null or arm > 0.0 or points
		return
	_inner.visible = true
	if body != _body:
		if _head:
			_regrow()
		_body = body
		_join(body)
		# Whoever he was slashing at when the last round ended isn't there any more.
		_struck.clear()
		_spared.clear()
		swipe = -1.0
		soaked.erase(body.id)
		if body.undead:
			soaked[body.id] = figure.stained
		_center = center
		_was_ground = body.ground != null
		_was_jump = body.air_jump
		_was_cooldown = body.cooldown
		_was_protection = body.protection
		_land_time = 1.0
		_hurt_time = 1.0
		_shot_time = 1.0
		_throw_time = 1.0
		_raised = 0.0
		_points = Vector2.ZERO
		_balled = 0.0
		_open = 0.0
		_soled = 0.0
		_swung = 0.0
		_hailed = 0.0
		_follow = 0.0
		_both = 0.0
		_worn = 1.0
		_drawn = 1.0
		_towed = 0.0
		_folded = 0.0
		_round = 0.0
		_sent = 1.0
		_held = 0.0
		_spent = 0.0
		_parted = PARTED
		_robbed = ROBBED
		_seized = SEIZED
		_begs = 0.0
		_free = -1.0
		_dazed = 0.0
		# Everybody shows their sword when they come in.
		_regained = 0.0
		_was_height = body.height
		_front = body.aim.angle()
		_cheat = 0.0
		undead = body.undead
		unarmed = _bare_handed(body)
		_down = body.down
		_tip = 0.0 if body.down > 0 else PI
		aim = body.aim
		_reset(1.0 if body.aim.x >= 0 else -1.0)
	wear(Powers.family(body.power))
	if undead and not body.undead:
		# It has bitten its way back, and everything it was missing pops into place.
		_worn = 0.0
		_drawn = 0.0
	undead = body.undead
	var shift := (center - _center) / UNIT
	if shift.length() > 2.0:
		# A seam or a door, not a step.
		shift = body.velocity * dt / UNIT
	_center = center
	var wet := maxf(figure.stained if undead else 0.0, soaked.get(body.id, 0.0) - dt * 0.03)
	if wet != _soaked:
		_soaked = wet
		soaked[body.id] = wet
		paint(&"gore", wet)
	_down = body.down
	lain = body.stage.leant if body.stage else 0.0
	risen = (body.height - _was_height) / UNIT
	_was_height = body.height
	rises = body.rising / UNIT
	aim = body.aim
	pace = (body.velocity + Vector2(body.gust(), 0)) / UNIT
	wall = -body.wall if body.wall else wall
	# Nobody runs up a wall any more, so the pose starts where they hang on it.
	figure.climb = 0.32 + body.grip_time
	# It rears up for a pounce the way others wind up a punch.
	windup = 0.0 if undead else maxf(body.windup, body.heave)
	strain = -1.0
	rear = body.windup if undead else 0.0
	if windup > 0.0:
		hefts = body.heave > 0.0
		if not hefts:
			# Nearly level counts as level on the floor.
			aim = body.punch_way()
			blow = aim
	elif bro >= 0 and body.sword and not undead:
		# A sword that's drawn back goes where he aims.
		hefts = false
		windup = body.drawn
		if windup > 0.0 and body.stage.rules.arc:
			# His arm goes back at once, and along the way it's going to set out, which is a little above that.
			windup = minf(1.0, body.drawn * Fighter.WIND_TIME / Fighter.DRAW_TIME)
			strain = body.wound()
			aim = body.sword.launch(aim, strain).normalized()
	var wound := body.wound() if body.sword and body.stage and body.stage.rules.arc and body.sword.in_hand() else 0.0
	_flash = 0.0 if wound < 1.0 else 1.0 if _charge < 1.0 else maxf(0.0, _flash - dt / FLASHES)
	_charge = wound
	if hum > 0.0:
		aim = mate
	var bare := _bare_handed(body)
	var had := _two
	var known := _look >= 0
	if bro >= 0:
		equip(body.kit, not bare and body.other != null and body.other.in_hand())
		if body.sword:
			gild(body.sword.golden)
			# Once it's out it's gone at once, or it would look as if it could still cut somebody.
			_long = 0.0 if body.sword.out > 0.0 else move_toward(_long, 1.0, dt / DOUSED)
			_full = move_toward(_full, body.sword.beam, dt / DOUSED)
	_robbed += dt
	_seized += dt
	if bro >= 0 and body.sword and body.reel > 0.0 and body.daze <= 0.0 and body.protection > _was_protection + 0.05:
		_rob(body)
	elif (bare and not unarmed or not bare and had and not _two and body.other) and body.daze <= 0.0:
		throw()
		# It sets out higher than he aims, and he follows it with his arm and his eyes.
		if _wielded and _wielded.hot and not _wielded.in_hand():
			_threw = _wielded.way
	elif body.sword and not bare and (unarmed or known and _two and not had):
		_regained = 0.0
		_throw_time = 1.0
		if _free >= 0.0:
			# It came flying, so he didn't have to pick it up.
			_seized = 0.0
			_regained = REGAINED
	elif _heave > 0.9 and body.heave <= 0.0:
		_throw_time = 0.0
		_threw = aim
	_heave = body.heave
	_wielded = body.sword if body.sword and body.sword.in_hand() else null
	# Nobody has a hand to spare for their gun with gold in their arms.
	unarmed = bare or body.laden
	# The others have no hilt yet for the sword that blades.gd draws at them, but a gun as well would be wrong.
	figure.armed = 0.0 if unarmed or body.sword and bro < 0 else 1.0
	_lift = -body.settle / UNIT
	if absf(body.gust()) > 20.0:
		tossed = signf(body.gust())
	figure.footed = body.ground != null
	var act := _read(body, dt)
	if act == Act.CLING:
		_unhanded = 0.0
	else:
		_unhanded = _unhanded + dt if act in [Act.LEAP, Act.FALL] and not body.tow else 10.0
	figure.let_go = body.catching if body.catching > 0.0 else -_sent
	if act == Act.LUNGE and beam <= 0.0:
		aim = body.swing
	elif act == Act.DASH and undead:
		# Along the leap. It turns over at the top of one, but never in a single tick.
		if _act != Act.DASH and body.velocity:
			_leap = body.velocity.normalized()
		elif body.velocity.length() > 40.0:
			_leap = _leap.rotated(clampf(_leap.angle_to(body.velocity), -9.0 * dt, 9.0 * dt))
		aim = _leap
	elif act == Act.DASH:
		aim = _heading(body)
	elif act == Act.CATCH:
		aim = body.dash_way
	elif bro >= 0 and _throw_time < HURL and windup <= 0.0 and absf(_threw.angle_to(aim)) < TURNS_AWAY:
		# He follows what he threw for a moment, wherever he aims by now, unless he has turned round.
		aim = _threw.rotated(_threw.angle_to(aim) * smoothstep(FOLLOWS.x, FOLLOWS.y, _throw_time))
	if body.sword:
		_fence(body, act, dt)
	perform(act, dt, shift)
	_was_ground = body.ground != null
	_was_jump = body.air_jump
	_was_cooldown = body.cooldown
	_was_protection = body.protection
	_was_fall = _falling(body)


# Hands the body over and starts a new one, ready for its return.
func _fall(body: Fighter) -> void:
	if bro >= 0 and body.ko_how in [&"slash", &"sword"]:
		_spring_up()
	if undead:
		if bro < 0:
			figure.bones[Physique.OFF_FORE] = figure.bones[Physique.BARE]
			figure.bones[Physique.FORE] = figure.bones[Physique.BARE + 1]
		for i: int in _crown.size():
			figure.bones[figure.crown[i]] = _crown[i]
	if _soled > 0.0:
		for i: int in _legs.size():
			figure.bones[Physique.THIGH + i] = _legs[i]
	if _open > 0.0:
		figure.bones[Physique.OFF_HAND] = _hand
	if _both > 0.0:
		figure.bones[Physique.HAND] = _gun_hand
	figure.snap()
	figure.wreck()
	_from = spot(Physique.HEAD, figure.skull(_meshes[_key].get_meta(&"boxes")).get_center()) - Vector3(0, BALL * body.down, 0)
	var left := Remains.new()
	left.id = body.id
	left.player = player
	left.bro = bro
	left.figure = figure
	left.mesh = _meshes[_key]
	left.kit = _parts[2].mesh if figure.kitted() and not undead else null
	# What's left of them doesn't glow. But a bro who was grey stays grey.
	var grey := _material.duplicate() if bro >= 0 else null
	_unearth(false)
	left.material = grey if grey else _material.duplicate()
	left.material.set_shader_parameter(&"heat", Vector2(-1, 0))
	left.material.set_shader_parameter(&"grabs", 0.0)
	left.stance = _inner.transform
	# The stage may already have moved this node to the head.
	left.place = Vector3(body.pos.x, body.settle * (scale.y - 1.0) - body.pos.y, 0) / UNIT
	if _lies(body):
		# Where it stood is a place on the map, and what's high up shows further up the screen.
		left.lies = true
		left.over = body.center().y
		left.lean = rotation.x
		left.front = _front
		left.place.y = (body.settle * scale.y * cos(rotation.x) + Relief.RISE * body.height - left.over) / UNIT
		left.stance = Transform3D(Basis(Vector3.RIGHT, rotation.x)) * left.stance
	left.velocity = body.velocity
	left.impact = body.impact
	left.down = body.down
	left.grounded = body.ground != null
	left.headless = body.head != null
	if body.ko_how:
		left.how = body.ko_how
	left.act = _act
	left.dials = _shown.duplicate()
	left.hand = _side if _turn >= 0.5 else -_side
	left.tip = _tip
	left.lift = _lift
	fallen.append(left)
	if fallen.size() > 8:
		fallen.remove_at(0)
	_heart = spot(Physique.CHEST)
	_embody()
	_body = null


func _read(body: Fighter, dt: float) -> Act:
	var fall := _falling(body)
	var grounded := body.ground != null
	if body.cooldown > _was_cooldown + 0.05:
		_shot_time = 0.0
	_hurt_time = 0.0 if body.protection > _was_protection + 0.05 else _hurt_time + dt
	_air_time += dt
	_land_time += dt
	if grounded and not _was_ground:
		figure.thud = clampf((_was_fall - 200.0) / 720.0, 0, 1)
		_land_time = 0.0
	if not grounded:
		var leapt := fall < -300 and fall < _was_fall - 260
		if _was_ground:
			_air = Act.LAUNCH if fall < -1050 else Act.LEAP if fall < -100 else Act.DROP if fall > 150 else Act.FALL
			_air_time = 0.0
		elif _was_jump and not body.air_jump:
			_air = Act.FLIP
			_air_time = 0.0
		elif leapt and _hurt_time > 0.05:
			_air = Act.LAUNCH if _act == Act.PERCH else Act.KICK
			_air_time = 0.0
			# The next wall may be close, and other things than a wall can throw them up as well.
			_kicked = -signf(body.facing)
	figure.airtime = -1.0
	if hanging:
		if not _lies(body) or body.stage.tilt < body.stage.SLAM:
			return Act.HANG
		# The canyon has just landed on its back, and that throws everybody up.
		if _act != Act.FLUNG:
			tossed = -_side
		figure.airtime = (body.stage.tilt - body.stage.SLAM) / (1.0 - body.stage.SLAM)
		return Act.FLUNG
	if body.daze > 0.0:
		return _floor(body)
	_dazed = 0.0
	if body.lock > 0.0:
		# Blade against blade, whatever he was doing until then.
		return Act.IDLE
	if body.lunge > 0.0 or beam > 0.0:
		return Act.LUNGE
	if body.tow:
		# Off to his sword, and all he does about that is hold on.
		return Act.LEAP
	if body.hang > 0.0:
		return Act.TUCK if body.diving else Act.PERCH
	if body.diving:
		return Act.BOOTS
	if body.knee > 0.0:
		return Act.KNEEL
	_sent = 0.0 if body.catching > 0.0 else _sent + dt
	if body.catching > 0.0:
		return Act.CATCH
	if (_hurt_time < 0.2 or body.reel > 0.0) and not body.slashing() and body.drawn <= 0.0:
		return Act.HURT
	if body.dash > 0 and _heading(body):
		return Act.DASH
	if _act == Act.CATCH and _sent < SENT and _shot_time > 0.0:
		# After it with both arms, unless there's something else to do.
		return Act.CATCH
	if undead and body.thrown and not grounded:
		return Act.DASH
	if body.gripping:
		return Act.CLING
	if body.flung and body.air_jump and not grounded:
		# Until they catch themselves with a jump, or on something.
		return Act.FLUNG
	if not grounded:
		var over := {Act.FLIP: 0.36, Act.KICK: 0.24, Act.DROP: 0.24}
		if _air in over and _air_time < over[_air]:
			return _air
		if _air == Act.LAUNCH and fall < -260:
			return _air
		return Act.LEAP if fall < 90 else Act.FALL
	var fast := body.velocity.length() if _lies(body) else absf(body.velocity.x)
	if body.coast > 0 and fast > 180:
		return Act.SLIDE
	if fast > 45:
		return Act.RUN
	if winner:
		return Act.WIN
	return Act.LAND if _land_time < 0.10 + figure.lands * figure.thud else Act.IDLE


# On its back the canyon has a floor everywhere, and nobody falls down the picture.
static func _lies(body: Fighter) -> bool:
	return body.stage != null and body.stage.lies


static func _falling(body: Fighter) -> float:
	return -body.rising if _lies(body) else body.velocity.y * body.down


# Off their feet: wheeling through the air from a fist, then flat on their back until they get up. A jump on the head only
# folds them up on the spot. They keep facing whoever it was.
func _floor(body: Fighter) -> Act:
	if body.daze > _dazed:
		_booped = body.daze < (Fighter.DAZE_TIME + Fighter.SQUASH_TIME) * 0.5
		tossed = signf(body.impact.x) if body.impact.x else -_side
		_facing = Vector2(-tossed if not _booped else _side, 0)
	_dazed = body.daze
	_rising = clampf(1.0 - body.daze / (POPS if _booped else RISE), 0.0, 1.0)
	aim = _facing
	if _booped:
		return Act.SQUASH
	return Act.DAZE if body.ground else Act.FLUNG


# What he does with his sword on top of everything else. After a slash he stays down there until he can slash again, so everybody
# can see that he can't, and then the arm comes back in a moment. Unless he turns round.
func _fence(body: Fighter, act: Act, dt: float) -> void:
	swipe = -1.0
	_parted += dt
	_regained += dt
	_spent = maxf(0.0, _spent - dt / SPENT)
	_struck.clear()
	_spared.clear()
	_rests = body.sword != null and body.sword.in_hand() and (body.sword.rest > 0.0 or body.dash > 0.0 or body.daze > 0.0)
	var age := _slash_age(body, dt)
	if age >= 0.0:
		swipe = clampf(age / Sword.SLASH_TIME, 0.0, 1.0)
		_route = Vector3(_route.x, body.sword.arc, body.sword.reach + lerpf(Fighter.HALF_WIDTH, Slopes.GIRTH, lain))
		_find_struck(body, age, dt)
		_facing = body.swing
		_spent = 1.0 + maxf(0.0, body.sword.rest) / SPENT
		_parted = PARTED
		_seized = SEIZED
		_regained = REGAINED
	elif body.lock > 0.0:
		# Blade across blade, before it could get to the other one, and both of them push.
		swipe = LOCKS_TWO if Perk.DOUBLE in _kit else LOCKS * Sword.LANDS / Sword.SLASH_TIME
		swipe += 0.02 * sin(body.lock * 200.0)
		_slip = 0.0
		_facing = body.swing
		_spent = 0.0
		_parted = 0.0
	elif act in [Act.DAZE, Act.SQUASH, Act.FLUNG, Act.LUNGE, Act.DASH] or (_facing.dot(aim) if lain > 0.0 else _facing.x * aim.x) < 0.0:
		_spent = 0.0
	# Whatever he does next shows at once, no matter how much is left of what he did before.
	if windup > 0.0 or act in [Act.LUNGE, Act.DASH]:
		_spent = 0.0
		_parted = PARTED
		_seized = SEIZED
		_regained = REGAINED
	if swipe >= 0.0 or windup > 0.0 or act in [Act.LUNGE, Act.DASH]:
		_throw_time = maxf(_throw_time, HURL)
	if swipe >= 0.0 or _spent > 0.0:
		aim = _facing
	if age >= 0.0 or body.sword and body.sword.in_hand():
		_find_spared(body, age)
	if bro >= 0:
		_beckon(body, act, dt)
	if _robbed < ROBBED:
		_shoved = body.impact
		if _lost:
			_gone = _lost.stage.delta(body.center(), _lost.pos)
		if windup > 0.0 or act in [Act.LUNGE, Act.DASH, Act.DAZE, Act.SQUASH]:
			# His hands have something better to do.
			_robbed = ROBBED


# His sword comes back for as long as he holds the button, or for the bell. He turns to it and reaches for it whatever his legs
# do, unless his hands have something better to do.
func _beckon(body: Fighter, act: Act, dt: float) -> void:
	var blade := _astray(body)
	_calls = body.calling
	var busy := swipe >= 0.0 or _spent > 0.0 or windup > 0.0 or act in BUSY
	if act in BUSY:
		_seized = SEIZED
	if blade == null or _calls <= 0.0 and not blade.called:
		_strain = 0.0
		_free = -1.0
		_begs = maxf(0.0, _begs - dt / DROPS)
	else:
		# He reaches out from his shoulder. The last bit of the way it comes up to his hand by itself.
		var there: Vector2 = blade.stage.delta(body.center(), blade.pos)
		if _free < 0.0 or there.length() > NEARLY:
			_there = there + Vector2(0, SHOULDERS * body.down) * (1.0 - lain)
		_strain = blade.tug
		_free = maxf(_free, 0.0) + dt if blade.called else -1.0
		if not busy and _seized >= SEIZED:
			_begs = minf(1.0, _begs + dt / BECKONS)
			_throw_time = 1.0
			aim = _there.normalized()
	if busy:
		_begs = 0.0
	if _seized < SEIZED * 0.5 and not busy:
		aim = _there.normalized()


# Which of his swords he can call: the one that's coming already, or the first that he has thrown.
static func _astray(body: Fighter) -> Sword:
	var astray: Sword
	for blade: Sword in [body.sword, body.other]:
		if blade and not blade.in_hand() and (blade.thrown or blade.called) and (astray == null or blade.called and not astray.called):
			astray = blade
	return astray


# How old his slash is, and less than nothing without one. The cut that ends a map makes the rules put every sword away in that very
# moment, which is the one that everybody gets to look at the longest. So here the slash goes on to its end, and it also does that
# when the blade is still behind the rules because it has shown a late hit. But whoever it hit can still slash back, and then it stops
# at their blade.
func _slash_age(body: Fighter, dt: float) -> float:
	var age := -1.0
	if body.slashing():
		age = body.sword.age
		_goes_on = false
	elif _slashes and body.sword.in_hand() and body.dash <= 0.0 and body.daze <= 0.0 and body.lock <= 0.0:
		if not _goes_on:
			_goes_on = _slip != 0.0 or _crowd.keys().any(func(rival: Fighter) -> bool: return _strikes(body, rival))
		if _goes_on:
			age = _aged + dt * body.sword.pace
	_slashes = age >= 0.0 and (age <= Sword.SLASH_TIME + 0.001 or _slip != 0.0)
	return age if _slashes else -1.0


# Whether his slash has hit this one since the last moment. It gets to them first and stands still there, and if they die of it,
# that's another hit. The rules only look once at somebody who can't be hurt yet, but that's no hit.
func _strikes(body: Fighter, rival: Fighter) -> bool:
	return not _cut & _mark(rival) and body.sword.has_cut(rival.id) and rival.stage == body.stage and is_instance_valid(_crowd[rival]) \
		and rival.entry <= 0.0 and rival.protection <= 0.0


static func _mark(rival: Fighter) -> int:
	return 1 << (2 * rival.id + int(rival.hp <= 0))


func _join(body: Fighter) -> void:
	for other: Fighter in _crowd.keys():
		if not is_instance_valid(_crowd[other]) or _crowd[other] == self:
			_crowd.erase(other)
	_crowd[body] = self


# Everybody this slash has hit since the last moment. The rules have the blade everywhere in front of him at once.
func _find_struck(body: Fighter, age: float, dt: float) -> void:
	if age <= _aged:
		_cut = 0
		_slip = 0.0
	_aged = age
	_slip = move_toward(_slip, 0.0, _slipped * dt / SLIPS)
	for rival: Fighter in _crowd:
		if not _strikes(body, rival):
			continue
		_cut |= _mark(rival)
		_struck.append([rival, _away(body, rival) / UNIT, absf(_above(body, rival)) / UNIT])


# Everybody around him his sword isn't hitting just now. Between two slashes that's everyone, and whoever a slash is just about to get is
# as good as hit.
func _find_spared(body: Fighter, age: float) -> void:
	for rival: Fighter in _crowd:
		if rival == body or rival.hp <= 0 or rival.stage != body.stage or not is_instance_valid(_crowd[rival]) \
				or _struck.any(func(one: Array) -> bool: return one[0] == rival):
			continue
		var away := _away(body, rival)
		if away.length() < AROUND and (age < 0.0 or age >= Sword.LANDS or rival.side == body.side or rival.guards() or rival.over(body) \
				or rival.entry > 0.0 or rival.protection > 0.0 \
				or not body.cuts(rival.center() + (rival.velocity - body.velocity) * (Sword.LANDS - age))):
			_spared.append([rival, away])


# Where somebody's feet are from his in the picture, in pixels and y up. The rules don't care who's jumping on the canyon's back, but it's
# a long way there.
static func _away(body: Fighter, rival: Fighter) -> Vector2:
	var way := body.stage.delta(body.center(), rival.center())
	return Vector2(way.x, _above(body, rival) - way.y)


static func _above(body: Fighter, rival: Fighter) -> float:
	return Relief.RISE * (rival.height - body.height) if body.stage.lies else 0.0


# The game stands still when a slash has hit somebody, and everybody looks. So that's where the blade is, right across their belly,
# and from there it catches up with the rules again.
func _meet() -> void:
	# Somebody turning over in the air isn't where he was a moment ago.
	_stand()
	var rival: Fighter = _struck[0][0]
	var there: Vector3 = _crowd[rival].belly(rival.hp <= 0)
	var seen := Transform3D(transform.basis, Vector3.ZERO) * _inner.transform
	var at := figure.meets(swipe, Vector2(there.x, there.y) + _struck[0][1], seen, minf(0.9, _struck[0][2] / transform.basis.y.length()))
	_slip = at - swipe
	_slipped = absf(_slip)


# The middle of him in the picture, from his feet: that's what a blade goes for. If it's the last he sees, he's at his full height.
func belly(dead: bool) -> Vector3:
	if dead and _body:
		_spring_up()
	return transform.basis * (spot(Physique.CHEST) if _body else _heart)


# Somebody who's cut while he's still flat from a jump on his head springs up again. Half an accordion isn't anybody.
func _spring_up() -> void:
	if figure.dials[Physique.STRETCH] < 0.0:
		figure.dials[Physique.STRETCH] = 0.0
		_stand()


# Nothing hides his light while everybody looks at what it has just done.
func _bring_forward(share: float) -> void:
	if share == _fore:
		return
	_fore = share
	for light: Node3D in [_lights[0], _lights[1]]:
		for layer: MeshInstance3D in light.get_children():
			(layer.material_override as ShaderMaterial).set_shader_parameter(&"fore", share)


# If the light of a sword goes through somebody, that's a hit. So from where it gets to anybody else on it's behind them.
func _pass_behind() -> void:
	for i: int in 2:
		var passes := _passing(i)
		var fresh := passes != _passes[i]
		_passes[i] = passes
		for part: int in _lights[i].get_child_count():
			# A glint and the rays aren't as long as the blade, so all of them are where their middle is.
			var whole := part > 3
			if fresh or whole and _gilt and passes.x >= 0.0:
				var at := (_lights[i].get_child(part) as MeshInstance3D).position.x
				var layer: ShaderMaterial = (_lights[i].get_child(part) as MeshInstance3D).material_override
				layer.set_shader_parameter(&"level", passes.x if not whole or at > passes.y or at < passes.z else -1.0)
				layer.set_shader_parameter(&"beyond", Vector2(HERE.y, HERE.z) if whole else Vector2(passes.y, passes.z))


# Where one of his lights passes behind somebody: how far in front of the fight it is there, and where along it that begins, to either
# side for one that goes both ways. Whoever stands in front of him hides it anyway, unless it has been brought forward because it's
# hitting somebody else. That one it always goes right through.
func _passing(which: int) -> Vector3:
	# How far he leans back says how far he'll throw. A sword lies across him like a line and hides none of that, and behind him it
	# would hardly show. The light of a giant one is as wide as he is, so that's behind him while he winds up.
	if windup > 0.0 and Perk.GIANT in _kit:
		return Vector3(_back, HERE.y, HERE.z)
	if _spared.is_empty() or not _lights[which].visible:
		return HERE
	var passes := Vector3(INF, -HERE.y, HERE.z)
	var seen := Transform3D(pixel.inverse(), Vector3.ZERO) * _inner.transform * _lights[which].transform
	var from := Vector2(seen.origin.x, seen.origin.y)
	var room := SPARES + _wide * Rays.thick(_kit, _full) / pixel.x.length()
	for lower: bool in [false, true] if Perk.DOUBLE in _kit else [false]:
		var end := _beam_end(lower)
		var reaches := seen * end
		var way := Vector2(reaches.x, reaches.y) - from
		var left := 1.0
		for one: Array in _spared:
			var rival: Node3D = _crowd[one[0]]
			if _struck or rival.stands < stands:
				var until: float = rival.blocks(from - one[1], from + way - one[1], room)
				if until < 1.0:
					left = minf(left, until)
					passes.x = minf(passes.x, rival.stands - PASSES)
		if left < 1.0:
			passes[2 if lower else 1] = end.x * maxf(left, _takes(from, way))
	return passes if passes.x < INF else HERE


# How much of a way through the picture it takes to go right through everybody he's hitting. "from" is where it begins, in pixels from his
# feet and y up.
func _takes(from: Vector2, way: Vector2) -> float:
	var most := 0.0
	for one: Array in _struck:
		most = maxf(most, ((TRUNK + one[1] * UNIT - from).dot(way) / way.length() + THROUGH) / way.length())
	return minf(most, 1.0)


# How much there is of a line in the picture until it's this close to him, and 1 if that's all of it. Both of its ends are in pixels
# from his feet and y up. What only dangles from him doesn't count.
func blocks(from: Vector2, to: Vector2, room: float) -> float:
	var left := 1.0
	if not _inner.visible or Geometry2D.get_closest_point_to_segment(TRUNK, from, to).distance_to(TRUNK) > BULK + room:
		return left
	var seen := Transform3D(pixel.inverse(), Vector3.ZERO) * _inner.transform
	for part: MeshInstance3D in [_parts[0], _parts[1], _parts[3]]:
		if part.visible and part.mesh:
			var boxes: Array[AABB] = part.mesh.get_meta(&"boxes")
			for bone: int in _firm(part.mesh):
				var at := seen * figure.bones[bone]
				var middle := at * boxes[bone].get_center()
				var spot := Vector2(middle.x, middle.y)
				# Most of him isn't anywhere near it.
				if Geometry2D.get_closest_point_to_segment(spot, from, to).distance_to(spot) < (at.basis.get_scale() * boxes[bone].size).length() * 0.5 + room * 1.5:
					left = minf(left, _box_blocks(at, boxes[bone], from, to - from, room, left))
	return left


# The bones of a mesh that carry a part of his body.
func _firm(mesh: Mesh) -> PackedInt32Array:
	if not mesh.has_meta(&"firm"):
		var owners := figure.pieces()
		var boxes: Array = mesh.get_meta(&"boxes")
		var firm := PackedInt32Array()
		for bone: int in boxes.size():
			if boxes[bone].size and owners[bone] < Physique.LOOSE:
				firm.append(bone)
		mesh.set_meta(&"firm", firm)
	return mesh.get_meta(&"firm")


# How far along this way through the picture a box begins, if that's sooner than "left". A box looks like a hexagon there, so that's
# where the way is between all of its three pairs of sides. The upright rectangle around it is quicker to check, so that comes first.
static func _box_blocks(seen: Transform3D, box: AABB, from: Vector2, way: Vector2, room: float, left: float) -> float:
	var middle := seen * box.get_center()
	var off := from - Vector2(middle.x, middle.y)
	var half := box.size * 0.5
	var sides: Array[Vector2] = [Vector2(seen.basis.x.x, seen.basis.x.y) * half.x, Vector2(seen.basis.y.x, seen.basis.y.y) * half.y,
		Vector2(seen.basis.z.x, seen.basis.z.y) * half.z]
	var enter := 0.0
	var leave := left
	for across: Vector2 in [Vector2.RIGHT, Vector2.UP, sides[0].orthogonal(), sides[1].orthogonal(), sides[2].orthogonal()]:
		var far := absf(across.dot(sides[0])) + absf(across.dot(sides[1])) + absf(across.dot(sides[2])) + room * across.length()
		var at := across.dot(off)
		var speed := across.dot(way)
		if absf(speed) < 0.0001:
			if absf(at) > far:
				return left
			continue
		enter = maxf(enter, (-far * signf(speed) - at) / speed)
		leave = minf(leave, (far * signf(speed) - at) / speed)
		if enter >= leave:
			return left
	return enter


# Where his light goes through whoever it has hit: that's where they come apart.
func _wound() -> void:
	if not _lights[0].visible:
		return
	var grip := Transform3D(transform.basis, Vector3.ZERO) * _inner.transform * _lights[0].transform
	var from := grip * _beam_end(true) if Perk.DOUBLE in _kit else grip.origin
	var to := grip * _beam_end()
	for one: Array in _struck:
		wounds[one[0].id] = PackedVector2Array([Vector2(from.x, from.y) - one[1], Vector2(to.x, to.y) - one[1]])


# Which way a dash goes, y down: along the floor once it has landed, and nowhere if it came straight down.
func _heading(body: Fighter) -> Vector2:
	var way := body.dash_way
	if body.ground and way.y * body.down > 0.0 and not _lies(body):
		way.y = 0.0
	return way.normalized() if way.length() > 0.1 else Vector2.ZERO


# A slash without a simulation behind it, over any act: how long ago it began.
func swing(since: float) -> void:
	swipe = since / Sword.SLASH_TIME if since < Sword.SLASH_TIME else -1.0
	_spent = maxf(0.0, 1.0 + (Sword.REST - since) / SPENT)


# Another blade stops his slash without a simulation behind it: how long ago. Both push for a moment, and then his hands fly up.
func clash(since: float) -> void:
	swipe = -1.0
	if since < Fighter.LOCK_TIME:
		swipe = (LOCKS_TWO if Perk.DOUBLE in _kit else LOCKS * Sword.LANDS / Sword.SLASH_TIME) + 0.02 * sin(since * 200.0)
	_spent = 0.0
	_parted = clampf(since - Fighter.LOCK_TIME, 0.0, PARTED)


# His sword leaves his hand without a simulation behind it: how long ago, and with y down which way that pushed him and where
# the sword has got to. And how long ago one came back.
func rob(since: float, push := Vector2.ZERO, to := Vector2.UP) -> void:
	_robbed = since
	_shoved = push
	_gone = to


func regain(since: float) -> void:
	_regained = since


# The same for one that he calls: how long he has been doing that, where it is, how far it has shaken loose, and how long it has
# been on its way or less than nothing. And how long ago it landed in his hand and where it came from.
func beckon(since: float, to: Vector2, strain := 0.0, free := -1.0) -> void:
	_calls = since
	_begs = clampf(since / BECKONS, 0.0, 1.0)
	_there = to
	_strain = strain
	_free = free


func seize(since: float, from: Vector2) -> void:
	_begs = 0.0
	_seized = since
	_there = from


# Puts the golden sword in his hand, or his own again.
func gild(golden: bool) -> void:
	if golden != _gilt:
		_gilt = golden
		_shone = 0.0
		_kindled = Vector4.INF
		for light: Node3D in _lights:
			Rays.gild(light, golden, Roster.INKS[player])
		_show_gold()


# Whether he holds metal instead of light.
func _solid() -> bool:
	return _gilt and Rays.solid()


# The golden sword takes the place of his light and of the hilt that it comes out of.
func _show_gold() -> void:
	_parts[2].visible = not _solid()
	var all := _lights.slice(0, 2)
	for copy: Node3D in _echoes:
		all.append_array([copy.get_child(_parts.size()), copy.get_child(_parts.size() + 1)])
	for light: Node3D in all:
		for i: int in light.get_child_count():
			light.get_child(i).visible = not _solid() or i == 0 and Rays.crowned() if i < 3 else _solid() if i < 5 else _gilt and Rays.crowned()


# Plays an act without a simulation behind it. Menus use this directly.
func perform(act: Act, dt: float, shift := Vector2.ZERO) -> void:
	dt = clampf(dt, 0.0001, 0.05)
	if _parts:
		_unearth(undead)
	_face(act, dt)
	_shone += dt
	figure.clock += dt
	figure.fresh = maxf(0.0, figure.fresh - dt)
	var fresh := act != _act
	var dashed := fresh and _act == Act.DASH
	var rolled := fresh and _act == Act.FLUNG and act in CALM
	if fresh:
		_act = act
		figure.since = 0.0
	else:
		figure.since += dt
	figure.stride += absf(figure.speed) * dt / figure.gait
	figure.jolt = exp(-_shot_time * 13.0) if _shot_time < 0.6 else 0.0
	_shot_time += dt
	_throw_time += dt
	var punching := act == Act.LUNGE
	var catching := act == Act.CATCH
	# In a dash the hands are open for a shot, and with swords there's none to catch.
	var grabs := catching or act == Act.DASH and bro < 0
	# The undead keep both hands open. It's all they have.
	var spread := grabs or undead
	# Nearly all the way back within a few ticks. It's the only warning anybody gets. Nobody has a fist to spare with
	# a shot in their hands. A sword is up at once, and with swords so is most of a fist.
	var fenced := bro >= 0 and figure.armed > 0.5
	var back := 0.0 if catching or windup <= 0.0 else 1.0 if fenced else lerpf(0.0 if bro < 0 else 0.6, 1.0, 1.0 - pow(1.0 - windup, 5.0))
	_raised = 0.0 if punching or catching else maxf(back, _raised - dt * 10.0)
	# Whoever has a sword draws that back, not a fist.
	var fist_back := 0.0 if fenced else back
	_balled = 1.0 if punching else maxf(fist_back, _balled - dt / (0.05 if grabs else FOLLOW))
	_open = minf(1.0, _open + dt / 0.03) if spread else maxf(0.0, _open - dt / BRAKE)
	_both = minf(1.0, _both + dt / 0.03) if undead or catching and figure.holder == Physique.HAND else maxf(0.0, _both - dt / BRAKE)
	# The same fist goes up for a Bro-Fu, but it only glows once the other one is up as well.
	_greet(dt)
	if punching:
		# Straight out of pointing at the other one.
		_hailed = maxf(0.0, _hailed - dt / 0.02)
		_fist = 1.25 if beam > 0.0 else 1.0
	_swung = 1.0 if punching and beam <= 0.0 else maxf(0.0, _swung - dt / SHRINK)
	_fist = maxf(_fist, _balled * lerpf(1.0, lerpf(SWUNG, FLIES, smoothstep(0.0, 0.035, figure.since) if punching else 1.0), _swung))
	figure.brawn = lerpf(1.0, BRAWN, _swung)
	if act == Act.BOOTS:
		_soled = 1.0
	elif act != Act.PERCH:
		# Kneeling is what tells everybody that a dive has missed, so there they go sooner.
		_soled = clampf(_soled + dt * (8.0 if act == Act.TUCK else -16.0 if act == Act.KNEEL else -8.0), 0.0, 1.0)
	_follow = FOLLOW if punching and beam <= 0.0 else maxf(0.0, _follow - dt) if act in CALM else 0.0
	figure.tug = move_toward(figure.tug, 1.0, dt * 4.0)
	figure.pulled = move_toward(figure.pulled, 1.0, dt * (4.0 if _follow > 0.0 else 12.0))
	_play(act)
	if fresh:
		_carry_time = EASE[act] if punching else maxf(minf(EASE[act], BRAKE) if dashed else ROLL_OUT if rolled else EASE[act], _follow)
		_carry_left = _carry_time
		for i: int in Physique.DIALS:
			_carry[i] = _shown[i] - figure.dials[i]
		for i: int in [Physique.SPIN, Physique.TWIRL, Physique.TOES]:
			_carry[i] = wrapf(_carry[i], -PI, PI)
	if _open > 0.0 and not spread and _shot_time <= dt:
		# Nobody can shoot in a dash, so a shot often goes off right after one. The gun can't still be behind him.
		_both = 0.0
		_carry_left = 0.0
		_on_line = 1.0
	_carry_left = maxf(0.0, _carry_left - dt)
	# With swords the first picture of everything is all of it.
	var does := 0 if bro < 0 else 1 if _parted <= 0.0 else 2 if swipe >= 0.0 else 3 if windup > 0.0 else 4 if _throw_time < HURL else 5 if _parted < PARTED else 0
	if does and does != _does:
		_carry_left = 0.0
	_does = does
	if _seized <= 0.0:
		# The palm is where the sword comes in.
		_carry_left = 0.0
	if _robbed <= 0.0:
		# The game stands still on this very moment, so he has to be all the way there.
		_carry_left = 0.0
	if fresh and _loses(act):
		_carry_left = 0.0
	var pointing := wary and _spare(act) > 0.5
	if swipe >= 0.0 or pointing and _veers:
		# The blade is where it cuts, whatever he was doing a moment ago. And on a keyboard the same key jumps and points up.
		for i: int in range(Physique.GUN_X, Physique.OFF_X + (6 if _two or pointing else 0)):
			_carry[i] = 0.0
	if swipe >= 0.0 or pointing:
		for i: int in 6 if _two else 3:
			_carry[Physique.BLADE_X + i] = 0.0
	if _carry_left > 0:
		var left := _carry_left / _carry_time
		left *= left * (3.0 - 2.0 * left)
		for i: int in Physique.DIALS:
			figure.dials[i] += _carry[i] * left
	if punching:
		# The fist goes first, and the body after it.
		figure.reach_out()
	elif _follow > 0.0:
		# It's stopped, but the body hasn't.
		figure.overrun(sin(PI * _follow / FOLLOW))
	for i: int in Physique.DIALS:
		_shown[i] = figure.dials[i]
	# Somebody coming out of a punch is still in the air, whatever they're about to do.
	figure.solve((catching and figure.footed) or (_follow <= 0.0 and act in [Act.IDLE, Act.RUN, Act.SLIDE, Act.LAND, Act.WIN, Act.PERCH, Act.KNEEL, Act.BOAST, Act.SULK, Act.PULL, Act.DAZE, Act.SQUASH, Act.ENCORE, Act.PANCAKE]))
	# Remember where the hand really is, not what it held, so the next act eases away from there.
	_shown[Physique.HOLD] = 0.0
	for i: int in 3:
		_shown[Physique.OFF_X + i] = figure.reached[i]
	var stage := _balance() if _head else _stand()
	_trail(stage, Vector3(shift.x, -shift.y, 0).lerp(Vector3(shift.x, risen, shift.y), lain), dt)
	figure.fuss(dt)
	if undead:
		figure.rot()
	# What burns white is what hits you, for as long as it can.
	var fist := 1.0 if punching and not harmless else WARM * _balled * _balled
	var boots := 1.0 if act == Act.BOOTS and not harmless else WARM * _soled * _soled
	var heat := Vector2(-4.0 if bro >= 0 else -3.0, boots) if _soled > _balled else Vector2(Physique.MITT, maxf(fist, _hailed * hum))
	if not _head:
		_glow(heat)
	# Whoever tumbles through the air would keep covering the gun.
	var nearer := 1.0 if grabs else 2.0 if act == Act.FLUNG else 0.0
	if nearer != _grabs and _material:
		_grabs = nearer
		paint(&"grabs", nearer)
	_wield(stage)
	_gear(stage, dt)
	if bro >= 0:
		_flag()
		_swoosh(dt)
		_bring_forward(IN_FRONT if _struck else 0.0)
		_pass_behind()
		if _struck:
			_wound()
	if undead:
		_bare_bones()
	if _head:
		_strip()
		if _hailed > 0.0:
			_lone(Vector3(0, 0, 0.16), false)
	if _parts:
		_upload()


# A bro's own colours say nothing about whose it is. The sword does, and its light on whoever holds it.
func _flag() -> void:
	var lit := figure.armed > 0.5 and not _head
	var long := (1.0 - figure.doused) * _long
	paint(&"beam_on", minf(1.0, long) * (DIMMED if _is_dull() else 1.0) if lit else 0.0)
	var more := Rays.STRETCHED
	if _solid():
		# Metal has nowhere to go. All of it gets smaller or bigger.
		long = maxf(STUB, _long)
		more = Rays.HEAVIER
	_lights[0].visible = lit and long > 0.0
	_lights[1].visible = _lights[0].visible and _two
	if _lights[0].visible:
		# It goes back into the hilt.
		var left := Transform3D(Basis.from_scale(Vector3(long * (1.0 + more * pow(_charge, Rays.EARLY)), 1, 1)), Vector3.ZERO)
		var grip := _straight(figure.bones[Physique.GUN] * Hilts.mouth(hilt_kind())) * left
		_lights[0].transform = grip
		# The other one is its mirror image, or two bent ones that cross would be a sign that nobody wants to see.
		_lights[1].transform = _straight(figure.bones[Hilts.OTHER] * Hilts.mouth(hilt_kind())) * left * Transform3D(Basis.from_scale(Vector3(1, -1, 1)), Vector3.ZERO)
		paint(&"beam_from", grip * _beam_end(true) if Perk.DOUBLE in _kit else grip.origin)
		paint(&"beam_to", grip * _beam_end())
		if _gilt and Rays.gold != Rays.BEAM:
			_polish(transform.basis * _inner.transform.basis * grip.basis)


# Whether his sword can't cut anybody right now, because he has just slashed or he's dashing. Then it doesn't look as if it could, or
# people would see it go right through somebody.
func _is_dull() -> bool:
	return _rests and swipe < 0.0 and _charge <= 0.0


# However he's turned, the golden sword has its flat side to whoever's watching, and the side of its blade that's up is bright. A
# glint runs along it, or waits at its point while he winds up for a throw. The rays round one that's still a beam turn slowly.
func _polish(held: Basis) -> void:
	var flat := _straight(Transform3D(held, Vector3.ZERO)).basis
	var turn := Transform3D(held.inverse() * flat * held.x.length(), Vector3.ZERO)
	var metal := Hilts.solid(_kit, flat.y.dot(Vector3(-0.35, 0.65, 0)) > 0.0)
	var gleam := Blade.gleam(_kit, Blade.RUNS if _charge > 0.0 else _shone)
	if _charge > 0.0:
		gleam.z = lerpf(Rays.GLINTS.x, Rays.GLINTS.y, _charge) + Rays.GLINTS.z * _flash
	elif _is_dull():
		gleam.z = 0.0
	var glint := Transform3D(Basis.from_scale(Vector3.ONE * maxf(gleam.z, 0.001)), Vector3(gleam.x, -gleam.y, 0.03) * Rays.REACH)
	var rays := Transform3D(Basis(Vector3.BACK, _shone * 0.7) * (Rays.HUSHED if _is_dull() else 1.0), _beam_end() * 0.5)
	var slim := Transform3D(Basis.from_scale(Vector3(1, lerpf(Rays.THIN_GOLD, 1.0, _full), 1)), Vector3.ZERO)
	for copy: Node3D in [_inner] + _echoes:
		var light := copy.get_child(_parts.size())
		(light.get_child(3) as MeshInstance3D).mesh = metal
		(light.get_child(3) as MeshInstance3D).transform = turn * slim
		var skin: ShaderMaterial = (light.get_child(3) as MeshInstance3D).material_override
		skin.set_shader_parameter(&"blank", _flash)
		skin.set_shader_parameter(&"lit", Rays.DULL_GOLD if _is_dull() else 1.0)
		(light.get_child(4) as MeshInstance3D).transform = turn * glint
		(light.get_child(5) as MeshInstance3D).transform = turn * rays


# Where the light ends, from where it starts. A double sword has a lower one as well.
func _beam_end(lower := false) -> Vector3:
	var tip := Rays.tip(_kit)
	return Vector3(-Hilts.gap(_kit) - tip.x, tip.y, 0) if lower else tip


# The way of his slash, from the first moment on. It goes where he goes.
func _swoosh(dt: float) -> void:
	# Two blades that push against each other don't leave anything.
	var cuts := swipe >= 0.0 and _parted > 0.0 and _lights[0].visible
	var middle := Vector3(0, MIDDLE * _down + _lift, 0)
	if cuts:
		# Another slash doesn't begin where the last one ended. The other sword comes from the other side.
		var fresh := _swept < 0.0 or swipe < _swept
		if fresh:
			_way = _side
			_arcs.assign([Vector2(PI, PI), Vector2.ZERO, Vector2(-PI, -PI), Vector2.ZERO])
			_ends.assign([PI, 0.0, -PI, 0.0])
		_route.x = -aim.angle()
		for i: int in _arcs.size():
			var other := i > 1
			var lower := i % 2 == 1
			if (_two or not other) and (Perk.DOUBLE in _kit or not lower):
				var out := transform.basis * (_inner.transform * (_lights[int(other)].transform * _beam_end(lower)) - middle)
				_ends[i] += wrapf((atan2(out.y, out.x) - _route.x) * _way - _ends[i], -PI, PI)
				if fresh and lower:
					_arcs[i] = Vector2.ONE * _ends[i]
				# It may have to go back to show whom it has hit, but where it has been stays bright.
				_arcs[i].x = maxf(_arcs[i].x, _ends[i]) if other else minf(_arcs[i].x, _ends[i])
	elif _swept > 0.8:
		# It has come all the way round.
		_arcs[0].x = minf(_arcs[0].x, -_route.y)
	_swept = swipe if cuts else -1.0
	if cuts and (_struck or not _cut):
		_lingers = 1.0
	elif _parted <= 0.0 or windup > 0.0 or not _lights[0].visible:
		_lingers = 0.0
	else:
		_lingers = maxf(0.0, _lingers - dt / SWOOSH)
	_lights[2].visible = _lingers > 0.0
	if _lingers > 0.0:
		_lights[2].transform = _inner.transform.affine_inverse()
		var place := Transform3D(pixel * _route.z, middle + pixel.orthonormalized() * Vector3(0, 0, Rays.BEHIND))
		Rays.route((_lights[2] as MeshInstance3D).mesh, place, _route.x, _route.y, _way, _arcs, _lingers)
	var glows := Vector4(Rays.thick(_kit, _full), HOT if cuts else 0.0 if _is_dull() else 1.0, _charge, _flash)
	if _solid():
		# The pale light round whoever is king is always as big. The blade itself isn't.
		glows.x = 1.0
		glows.y = Rays.AURA[1] * (Rays.HUSHED if _is_dull() else 1.0)
	if glows != _kindled:
		_kindled = glows
		for light: Node3D in [_lights[0], _lights[1]]:
			Rays.kindle(light, glows.x, glows.y, glows.z, glows.w)


# How far in front of the fight the way of his slash hangs, wherever he stands himself. Then it hides nobody. So does the light
# of a giant sword while he winds up for a throw.
func put_back(level: float) -> void:
	_back = level
	if _lights:
		((_lights[2] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"level", level)


# What his power-ups make of his sword, and whether he has one in either hand.
func equip(kit: Array, both := false) -> void:
	_two = both
	figure.wield(Perk.DOUBLE in kit, Perk.GIANT in kit, both, Rays.tip(kit))
	var look := Rays.key(kit) * 2 + int(Perk.TWIN in kit)
	if look == _look:
		return
	_look = look
	_kit = kit.duplicate()
	_wide = Rays.wide(kit)
	# So far a slash gets with them. Where there's no simulation nobody else says so.
	var plain := Sword.new(0, null)
	Perks._fit(plain, kit)
	_route = Vector3(_route.x, plain.arc, plain.reach + Fighter.HALF_WIDTH)
	_parts[2].mesh = Hilts.mesh(hilt_kind(), Perk.DOUBLE in kit, Perk.TWIN in kit)
	var all := _lights.slice(0, 2)
	for copy: Node3D in _echoes:
		(copy.get_child(2) as MeshInstance3D).mesh = _parts[2].mesh
		all.append_array([copy.get_child(_parts.size()), copy.get_child(_parts.size() + 1)])
	for light: Node3D in all:
		Rays.dress(light, kit, Hilts.gap(kit))


# Where a bro's beam starts, in this node's space: it leaves along +X and is Hilts.REACH long. +Y is up in the picture or
# to the side of it, and never mirrored, whichever way he looks.
func hilt() -> Transform3D:
	return _straight(_inner.transform * figure.bones[Physique.GUN] * Hilts.mouth(hilt_kind()))


# The same place and the same line, without the stretching and the mirroring of a body.
static func _straight(grip: Transform3D) -> Transform3D:
	var along_it := grip.basis.x.normalized()
	var over := Vector3.BACK.cross(along_it)
	over = over.normalized() if over.length() > 0.01 else Vector3.UP
	return Transform3D(Basis(along_it, over, along_it.cross(over)), grip.origin)


# One for every hand that has a sword in it, and none while his is gone.
func hilts() -> Array[Transform3D]:
	var held: Array[Transform3D] = []
	if bro >= 0 and _inner.visible and figure.armed > 0.5 and not _head:
		held.append(hilt())
		if _two:
			held.append(_straight(_inner.transform * figure.bones[Hilts.OTHER] * Hilts.mouth(hilt_kind())))
	return held


# The middle of the fist that a sword has just left, in this node's space. Of two it was the one in his far hand.
func fist() -> Vector3:
	var hand: Transform3D = figure.bones[Physique.OFF_HAND if figure.armed > 0.5 else Physique.HAND]
	return _inner.transform * (hand.origin + hand.basis.orthonormalized() * figure.grasp)


# The middle of the hand that a bro calls his sword with, in this node's space.
func palm() -> Vector3:
	return _inner.transform * figure.called_to()


# Which of the hilts in hilts.gd is his, or -1 for somebody with a gun.
func hilt_kind() -> int:
	return Roster.LIST[bro].hilt if bro >= 0 else -1


# An arm out of the ground, for somebody who is out and still wants that Bro-Fu. The stage puts this
# node where it comes up.
func _raise_dead(body: Fighter, dt: float) -> void:
	if not _inner.visible:
		_hailed = 0.0
		_hummed = 0.0
	_down = body.down
	_tip = 0.0 if body.down > 0 else PI
	_side = 1.0
	figure.clock += dt
	_greet(dt)
	_inner.transform = Transform3D.IDENTITY
	figure.bones.fill(NOWHERE)
	if bro >= 0:
		figure.armed = 0.0
		_unearth(false)
		_flag()
	# Its raw end would show in front of the rock.
	_lone(Vector3(0, 0.08 * _down, 0), true)
	_upload()


# The hand somebody points with from their grave: which way, y down, and how long it has been up. The stage puts this
# node on the floor there. Menus may call it in place of perform().
func point(way: Vector2, out: float, down: float, dt: float) -> void:
	_down = down
	_hailed = 0.0
	_hummed = 0.0
	figure.clock += dt
	_inner.transform = Transform3D.IDENTITY
	figure.bones.fill(NOWHERE)
	figure.point(Vector2(way.x, -way.y), out, down)
	_glow(Vector2(-1, 0))
	if bro >= 0:
		figure.armed = 0.0
		_flag()
		_dig_up(true)
	else:
		_parts[1].visible = false
		_unearth(true, figure.bones[Physique.GUN] * Vector3(0, 0.2, 0), 0.7)
	_upload()


# Only the hand that points out of a bro's grave, or everything but that.
func _dig_up(on: bool) -> void:
	for i: int in _parts.size():
		_parts[i].visible = on == (i == 3)


# Shows what only the undead have, or only that hand. Both use the bones of the power's gear. And they glow
# in their own colour, with a light round "middle" that reaches that far and a paler line around them. A bro doesn't
# glow. All the colour goes out of him.
func _unearth(on: bool, middle := Vector3(0, 0.6, 0), reach := 1.0) -> void:
	if bro >= 0:
		if _parts[3].visible:
			_dig_up(false)
		if on != _eerie:
			_eerie = on
			paint(&"dead", 0.86 if on else 0.0)
		return
	if on or _eerie:
		_parts[4].visible = on
		_parts[3].visible = on
		_parts[2].visible = figure.kitted() and not on
	if on:
		var ink: Color = figure.by_night[0]
		var pale: Color = figure.by_night[3]
		var flag := ink.lerp(pale, figure.ashen)
		paint(&"flag", Vector3(flag.r, flag.g, flag.b))
		paint(&"halo", 3.2 + 0.8 * sin(figure.clock * 6.0))
		paint(&"halo_ink", Vector3(pale.r, pale.g, pale.b))
		paint(&"rim", 1.4)
		paint(&"rim_ink", Vector3(ink.r, ink.g, ink.b))
		_haze.set_shader_parameter(&"clock", figure.clock)
		_haze.set_shader_parameter(&"middle", middle)
		_haze.set_shader_parameter(&"reach", reach)
		_haze.set_shader_parameter(&"up", _down)
	elif _eerie:
		dress(_night)
	_eerie = on


# Both arms are down to the bone from the elbow on, except on a bro. And whatever is about to bite gets a head to do it
# with.
func _bare_bones() -> void:
	if bro < 0:
		for bone: int in [Physique.GUN, Physique.GUN + 1, Physique.PACK]:
			figure.bones[bone] = NOWHERE
		for i: int in 2:
			var fore: int = [Physique.OFF_FORE, Physique.FORE][i]
			var palm: int = [Physique.PALM, Physique.OTHER_PALM][i]
			var limb := figure.bones[fore]
			figure.bones[Physique.BARE + i] = limb
			figure.bones[fore] = Transform3D(limb.basis * 0.001, limb.origin)
			figure.bones[Physique.CLAW + i] = figure.bones[palm]
			figure.bones[palm] = NOWHERE
	var gape: float = figure.dials[Physique.GAPE]
	var bite := smoothstep(0.4, 1.0, gape)
	var by := lerpf(1.0 + 0.2 * (figure.maw - 1.0), figure.maw, bite)
	var neck := figure.bones[Physique.HEAD].origin
	var along := figure.bones[Physique.CHEST].basis.y.normalized()
	var up := figure.bones[Physique.HEAD].basis.y.normalized()
	var ahead := neck + (along * figure.crane - up * figure.sink * (1.0 - maxf(0.0, along.dot(up)))) * bite
	_crown.clear()
	for bone: int in figure.crown:
		var part := figure.bones[bone]
		_crown.append(part)
		figure.bones[bone] = Transform3D(part.basis * by, ahead + (part.origin - neck) * by)
	if bro < 0:
		figure.bones[Physique.JAW] = figure.bones[Physique.HEAD] * figure.jaw(gape)


# How far the arm is up by now.
func _greet(dt: float) -> void:
	_hailed = minf(1.0, _hailed + dt / 0.1) if arm > 0.0 else maxf(0.0, _hailed - dt / 0.12)
	_hummed = move_toward(_hummed, hum, dt / 0.1)
	_fist = _hailed * (1.0 + 0.25 * hum) * (1.25 if beam > 0.0 else 1.0)


# The arm of somebody who's out, from a spot in the picture: away from the floor, waving, and then
# at the other one. One that is stuck in the ground points with only its forearm, or it would lie down.
func _lone(from: Vector3, stuck: bool) -> void:
	var down := smoothstep(0.0, 0.3, _hummed)
	var wave := 0.22 * sin(figure.clock * 11.0)
	var angle := lerp_angle(_tip + PI * 0.5 + wave, Vector2(mate.x, -mate.y).angle(), down)
	angle += 0.05 * _hummed * sin(figure.clock * 70.0)
	var way := Vector3(cos(angle), sin(angle), 0)
	var stem := Vector3(0, _down, 0).rotated(Vector3.BACK, wave * 0.5 * (1.0 - down)) if stuck else way
	var back := _inner.transform.affine_inverse()
	figure.lone(back * from, back.basis * stem, back.basis * way, _hailed * (1.0 + 0.5 * sin(PI * _hailed)))
	_clench(_inner.transform)
	_glow(Vector2(Physique.MITT, _hailed * hum))
	_parts[1].visible = true


# Which bone is hot, and how hot.
func _glow(heat: Vector2) -> void:
	if heat != _hot and _material:
		_hot = heat
		paint(&"heat", heat)


# Moves a body with nobody in it. "shift" is how far it went, in units, y down. "wave" swings its
# aim up and down, and stays short of a quarter turn so that it never turns round.
func stagger(act: Act, dt: float, shift: Vector2, wave: float, down: float) -> void:
	_down = down
	_lift = 0.0
	var way := Vector2(_side * cos(wave), sin(wave)).rotated(_tip)
	aim = Vector2(way.x, -way.y)
	if lain > 0.0:
		aim = Vector2.from_angle(_front - 0.6 * wave)
	pace = shift / dt
	perform(act, dt, shift)


# Where a bone is, in this node's space.
func limb(bone: int) -> Transform3D:
	return _inner.transform * figure.bones[bone]


func _play(act: Act) -> void:
	figure.dials[Physique.STRETCH] = 0.0
	figure.dials[Physique.SPIN] = 0.0
	figure.dials[Physique.TWIRL] = 0.0
	figure.dials[Physique.FLARE] = 0.0
	figure.dials[Physique.TOES] = 0.0
	figure.dials[Physique.SPLAY] = 0.0
	figure.dials[Physique.ASTRIDE] = 0.0
	figure.dials[Physique.HOLD] = 0.0
	figure.dials[Physique.GAPE] = 0.0
	for i: int in range(Physique.BLADE_X, Physique.DIALS):
		figure.dials[i] = 0.0
	figure.thumbs = Vector2.ONE
	figure.palms.fill(Vector3.ZERO)
	figure.downed = false
	figure.kneeward = 0.0
	figure.backed = 0.0
	figure.skids = 0.0
	match act:
		Act.IDLE: figure.idle()
		Act.RUN: figure.run()
		Act.LEAP: figure.leap()
		Act.FALL: figure.fall()
		Act.FLIP: figure.flip()
		Act.CLING: figure.cling()
		Act.KICK: figure.kick()
		Act.DASH: figure.dash()
		Act.SLIDE: figure.slide()
		Act.DROP: figure.drop()
		Act.LAUNCH: figure.launch()
		Act.LAND: figure.land()
		Act.HURT: figure.hurt()
		Act.HANG: figure.hang()
		Act.WIN: figure.win()
		Act.ENCORE: figure.encore()
		Act.PANCAKE: figure.pancake()
		Act.KO: figure.hurt()
		Act.LUNGE:
			figure.lunge()
			if beam > 0.0:
				figure.dials[Physique.SPIN] += 0.04 * sin(figure.clock * 80.0)
		Act.TUCK: figure.tuck()
		Act.BOOTS: figure.boots()
		Act.PERCH: figure.perch()
		Act.KNEEL: figure.kneel()
		Act.BOAST: figure.boast()
		Act.SULK: figure.sulk()
		Act.PULL: figure.pull(figure.since)
		Act.DAZE: figure.daze(figure.since, _rising)
		Act.SQUASH: figure.squash(figure.since, _rising)
		Act.CATCH: figure.hold()
		Act.FLUNG:
			if figure.airtime >= 0.0:
				figure.trick(player % 4)
			else:
				figure.flung()
			# The bang itself pulls them long.
			figure.lengthen(0.32 * exp(-figure.since * 9.0))
	if bro >= 0:
		if _loses(act):
			figure.lose(_unhanded)
		figure.bear(_footing(act))
		figure.point_out(_spare(act), _footing(act), 1.0 if act == Act.FLIP else lain * _upright)
	if undead:
		if act == Act.DASH:
			figure.pounce()
		elif act in LIMP:
			figure.haunt(act == Act.RUN, act in [Act.LEAP, Act.FALL, Act.DROP], rear)
		elif act == Act.FLUNG:
			figure.flail()
			figure.dials[Physique.GAPE] = 0.8
	figure.hailed = 0.0 if _head else _hailed
	if figure.hailed > 0.0 and act != Act.LUNGE:
		figure.hail(_hailed, _hummed, act == Act.CLING)
	if _raised > 0.0:
		# Where a sword always flies the same way, that's a throw and not all he has.
		var fenced := bro >= 0 and figure.armed > 0.5
		figure.cock(_raised, windup * (0.5 if fenced else 1.0) if strain < 0.0 else strain, _footing(act))
	if swipe >= 0.0:
		if _struck:
			_meet()
		figure.slash(minf(swipe + _slip, 1.0))
	elif _spent > 0.0:
		figure.slash(1.0, smoothstep(0.0, 1.0, _spent))
	elif _parted < PARTED:
		figure.recoil(_parted)
	elif _seized < SEIZED:
		figure.seize(_seized, _ahead(_there), _footing(act))
	elif _begs > 0.0:
		figure.summon(_calls, _begs, _ahead(_there), _strain, _free, _footing(act))
	elif _robbed < ROBBED:
		figure.robbed(_robbed, _ahead(_shoved).x, _ahead(_gone))
	elif _regained < REGAINED:
		figure.regain(_regained / REGAINED)
	if bro >= 0:
		if _throw_time < HURL:
			figure.hurl(_throw_time / HURL)
	elif _throw_time < THROW and act != Act.CATCH:
		figure.hurl(smoothstep(0.0, THROW, _throw_time))
	if _head:
		figure.alone(_head.windup, _head.leaping, _head.tumbling or not _head.loose())
	if _frantic:
		figure.flail()


# What the body has left for a fist that's drawn back. Gold is held up with both hands, so the rest stays as it was.
func _footing(act: Act) -> Physique.Footing:
	if act == Act.CLING or _loses(act):
		return Physique.Footing.WALLED
	if hefts:
		return Physique.Footing.BUSY
	if act == Act.DASH:
		return Physique.Footing.FLYING
	match act:
		Act.IDLE, Act.LAND: return Physique.Footing.STANDING
		Act.RUN: return Physique.Footing.RUNNING
		Act.LEAP, Act.FALL, Act.FLIP, Act.DROP, Act.LAUNCH, Act.KICK: return Physique.Footing.ALOFT
	return Physique.Footing.BUSY


# How much of a bro isn't busy with a sword, and can point.
func _spare(act: Act) -> float:
	if undead or _head or _hailed > 0.0 or hefts or swipe >= 0.0 or act not in POINTS or _robbed < ROBBED:
		return 0.0
	var free := (1.0 - minf(1.0, _raised)) * (1.0 - smoothstep(0.0, 1.0, _spent)) * (1.0 - minf(1.0, _begs))
	for left: float in [_parted / PARTED, _seized / SEIZED, _regained / REGAINED]:
		free *= smoothstep(0.5, 1.0, left)
	return free


# Whether his sword takes all of him: a slash, a throw or a clash.
func _fences() -> bool:
	return swipe >= 0.0 or _spent > 0.0 or windup > 0.0 or _throw_time < HURL or _parted < PARTED


# Whether he has only just let go of a wall, and looks like it.
func _loses(act: Act) -> bool:
	return bro >= 0 and _unhanded < LOSES and act in [Act.LEAP, Act.FALL] and not _fences() and aim.x * wall <= 0.1


# Turns the body to the side it aims at, passing the camera on the way round, and hands the aim
# and speed to the figure in its own mirrored space.
func _face(act: Act, dt: float) -> void:
	var upright := Vector2(aim.x, -aim.y).rotated(-_tip)
	if bro >= 0 and act == Act.CLING and not wary and aim.x:
		# Nobody tells a menu's fighters where the rock is, but they look at it.
		wall = signf(aim.x)
	var rock := (_kicked if act == Act.KICK and _kicked else wall) * (1.0 if cos(_tip) >= 0.0 else -1.0)
	if lain > 0.0:
		_turn_to(act, dt)
	elif bro >= 0 and act == Act.KICK:
		# Off the rock, and with his face to where he's going, whatever he points at.
		_side = -rock
	elif bro >= 0 and (act == Act.CLING and not _fences() or _loses(act)):
		# It takes him a hand and both boots, so he's turned to it. Only his sword and his eyes aren't.
		if _side != rock:
			_side = rock
			_turn = 1.0 - _turn
	elif upright.x * _side < -0.12:
		_side = -_side
		_turn = 1.0 - _turn
	var at_once := swipe >= 0.0 or windup > 0.0 or act == Act.KICK if bro >= 0 else swipe >= 0.0
	_turn = 1.0 if lain > 0.0 or at_once or act in [Act.LUNGE, Act.DASH, Act.CATCH] else minf(1.0, _turn + dt / TURN_TIME)
	var goal := 0.0 if _down > 0 else PI
	_tip = move_toward(_tip, goal, dt * PI / 0.2)
	var hand := _side if _turn >= 0.5 else -_side
	upright = upright.rotated(-keel)
	figure.flat = Vector2(upright.x * hand, upright.y).normalized()
	figure.aim = figure.flat
	# There in the very next picture, or nearly, whichever way it was before.
	var pointed := _points
	_points = _points.lerp(aim.normalized(), 1.0 - exp(-dt / 0.012)) if wary else Vector2.ZERO
	if wary and _points.length() < 0.2:
		_points = aim.normalized()
	_veers = absf(pointed.angle_to(_points)) > 0.1
	figure.points = _seen(_points)
	figure.bearing = 0.0
	figure.swerve = 0.0
	if lain > 0.0:
		# He turns as far as he has to, and the little that everybody turns to the camera anyway is gone by the time he faces it.
		var turned := lain * _upright
		var front := Vector2.from_angle(_front)
		var round := atan2(front.y, front.x * hand)
		figure.swerve = _cheat * (1.0 - cos(round)) * turned
		figure.bearing = round * turned - figure.swerve
		figure.aim = Vector2.RIGHT.rotated(figure.flat.angle() * (1.0 - turned))
	figure.blow = _seen(blow).normalized() if blow else figure.aim
	var going := Vector2(pace.x, -pace.y).rotated(-_tip)
	figure.speed = going.x * hand
	figure.rise = going.y
	if lain > 0.0:
		var back := pace.dot(Vector2.from_angle(_front)) < -0.3 * pace.length()
		figure.speed = lerpf(figure.speed, -pace.length() if back else pace.length(), lain)
		figure.rise = lerpf(figure.rise, rises, lain)
	# Upside down, what's on the right of the picture is on the left of the body.
	figure.grip = wall * hand * (1.0 if cos(_tip) >= 0.0 else -1.0)
	figure.gust = gust.rotated(-_tip).x * hand
	# Off a wall it goes round the other way, but not from one tick to the next.
	var way := tossed if cos(_tip) >= 0.0 else -tossed
	_tumbled = HEAD_START * way if act != _act else _tumbled + _reeling * dt
	_reeling = way if act != _act else move_toward(_reeling, way, dt / 0.08)
	figure.tumbled = _tumbled * hand


# On the canyon's back there's more than left and right. They turn to where they run, and to whoever they're fighting as soon as
# they do. From one side to the other they come past the camera, and from up to down or back on the side where they are. They
# change hands a little late, or they'd do it all the time on the way straight up or down.
func _turn_to(act: Act, dt: float) -> void:
	var flat := act in FLAT
	_upright = clampf(_upright + (-dt / 0.03 if flat else dt / 0.06), 0.0, 1.0)
	_cheat = lerpf(_cheat, _shown[Physique.YAW], 1.0 - exp(-dt / 0.12))
	var struck := swipe >= 0.0 or _spent > 0.0 or _begs > 0.5 or _seized < SEIZED * 0.5 or _throw_time < HURL and bro >= 0
	var goal := aim if flat or struck or windup > 0.0 or pace.length() * UNIT < 45.0 else pace
	if flat or struck:
		_front = goal.angle()
	else:
		var off := wrapf(goal.angle() - _front, -PI, PI)
		if absf(off) < 2.6:
			_way_round = 0.0
		elif _way_round == 0.0:
			_way_round = signf(cos(_front)) if absf(cos(_front)) > 0.5 else -_side * signf(sin(_front))
		if _way_round != 0.0:
			off = PI * _way_round
		_front = wrapf(_front + clampf(off, -TURNS * dt, TURNS * dt), -PI, PI)
	# Not if a wreck moves them, though: the parts that came off already stay as they were.
	if not _frantic and cos(_front) * _side < (-0.12 if flat else -0.35):
		_side = -_side


# Where something is for somebody who has turned to face it: how far ahead of them, and how far up. On the canyon's back the
# camera sees them from above, so what's nearer to it is lower in the picture without their pointing at it. The rest they do
# themselves, and so their arm is in line with it.
func _ahead(way: Vector2) -> Vector2:
	return _seen(way).lerp(Vector2(way.dot(Vector2.from_angle(_front)), -LOWERS * way.y), lain * _upright)


# A direction in the picture, y down like in the rules, as the figure sees it once _face() has turned it.
func _seen(way: Vector2) -> Vector2:
	var upright := Vector2(way.x, -way.y).rotated(-_tip - keel)
	return Vector2(upright.x * (_side if _turn >= 0.5 else -_side), upright.y)


# Where the body stands around the middle of its hitbox: the one point a gravity flip leaves alone.
func _stand() -> Transform3D:
	var d := figure.dials
	var hand := _side if _turn >= 0.5 else -_side
	var yaw := PI * (_turn if _turn < 0.5 else 1.0 - _turn) + d[Physique.TWIRL] + figure.bearing - veer * cos(_tip) * hand
	var tall := 1.0 + d[Physique.STRETCH]
	var wide := 1.0 / sqrt(maxf(0.3, tall))
	var turn := Basis(Vector3.BACK, _tip + keel) * Basis.from_scale(Vector3(hand, 1, 1))
	turn = turn * Basis(Vector3.BACK, -d[Physique.SPIN]) * Basis(Vector3.UP, -yaw)
	turn = turn * Basis.from_scale(Vector3(wide, tall, wide))
	# Squash toward the feet, not the waist, or a landing would hover.
	var stage := Transform3D(turn, turn * Vector3(0, -MIDDLE / tall, figure.nearer.z))
	_inner.transform = stage.translated(Vector3(0, MIDDLE * _down + _lift, 0))
	return stage


func _trail(stage: Transform3D, shift: Vector3, dt: float) -> void:
	# It hangs behind them, wherever that is.
	var back := Vector2(-_side, 0).lerp(-Vector2.from_angle(_front), lain)
	var breeze := Vector3(back.x * figure.breeze.x * (1.0 - absf(gust.x)) + gust.x * 15.0, (figure.breeze.y + UPDRAUGHT * figure.skids) * (1.0 - absf(gust.y)) + gust.y * 15.0, back.y * figure.breeze.x)
	if _act == Act.CATCH and figure.let_go > 0.0:
		breeze += Vector3(-aim.x, aim.y, 0) * BLAST
	if _begs > 0.0 or _seized < SEIZED:
		var to := _there.normalized()
		breeze += Vector3(to.x, -to.y * (1.0 - lain), to.y * lain) * (-DRAWS * _begs if _begs > 0.0 else BLOWS * exp(-12.0 * _seized))
	var flare := figure.dials[Physique.FLARE]
	for trail: Physique.Trail in figure.trails:
		var bone := stage * figure.bones[trail.root]
		var anchor := bone * trail.at
		var out := (bone.basis * trail.rest).normalized()
		if flare > 0.0:
			# A spin throws loose cloth out from the axis, whichever way it was hanging.
			out = out.lerp(bone.basis * Vector3(trail.at.x, 0.012, trail.at.z).normalized(), flare).normalized()
		if figure.fresh > 0.0:
			trail.settle(anchor, out)
		trail.step(anchor, out, shift, breeze, figure.clock, dt, flare * 34.0)
	figure.drape(stage)


# The fist everyone punches with, the open hands everyone dashes and catches with and the boots everyone dives in.
func _wield(stage: Transform3D) -> void:
	if _parts.size() < 2:
		return
	_parts[1].visible = _fist > 0.0 or _open > 0.0 or _soled > 0.0
	if not _parts[1].visible:
		return
	_clench(stage)
	_spread(stage)
	_shoe()


# The boots close around the feet. One is taller than a folded leg, so the shin shrinks away inside it
# and the thigh goes straight in at the top.
func _shoe() -> void:
	var bones := figure.bones
	_legs = bones.slice(Physique.THIGH, Physique.THIGH + 8)
	# They swell a little past their full size on the way.
	var size := lerpf(_barefoot, 1.0, smoothstep(0.0, 1.0, _soled)) * (1.0 + 0.35 * sin(PI * _soled))
	var gone := smoothstep(0.0, 0.6, _soled)
	var shrunk := Basis.from_scale(Vector3.ONE * maxf(0.001, 1.0 - gone))
	for side: int in 2:
		var boot := Physique.BOOT + side
		if _soled <= 0.0:
			bones[boot] = NOWHERE
			continue
		var hip := Physique.THIGH + side * 4
		var foot := bones[hip + 3]
		var turn := foot.basis.orthonormalized()
		var under := foot.origin - turn.y * figure.ankle
		if _act in [Act.PERCH, Act.KNEEL]:
			# Neither end of it sinks into the floor.
			under.y = maxf(under.y, maxf(-turn.x.y * Physique.CAP, turn.x.y * Physique.HEEL) * size)
		bones[boot] = Transform3D(turn * Basis.from_scale(Vector3.ONE * size), under)
		var knee := bones[hip + 1].origin.lerp(under + turn.y * Physique.SHAFT * size, gone)
		var line := knee - bones[hip].origin
		var along := line.normalized() if line.length() > 0.02 else bones[hip].basis.y
		var out := bones[hip].basis.x
		out = (out - along * out.dot(along)).normalized()
		bones[hip].basis = Basis(out, along, out.cross(along)) * Basis.from_scale(Vector3(1, maxf(0.02, line.length()) / figure.thigh, 1))
		for i: int in [1, 2]:
			bones[hip + i] = Transform3D(bones[hip + i].basis * shrunk, knee)
		bones[hip + 3] = Transform3D(turn * shrunk, under + turn.y * figure.ankle)
		for bone: int in _shod[side]:
			bones[bone] = Transform3D(bones[bone].basis * shrunk, bones[hip + 3].origin)


# The fist, around the hand. A bigger one grows backwards, so its knuckles stay where it hits. Its bone is
# right-handed on purpose: a mirrored one would show its insides.
func _clench(stage: Transform3D) -> void:
	var hand := figure.bones[figure.puncher]
	var up := figure.inside(Vector3(figure.aim.x, figure.aim.y, 0)) if _act == Act.LUNGE else hand.basis.y.normalized()
	var across := up.cross(stage.basis.inverse().z).normalized()
	var size := lerpf(_bare, 1.0, minf(1.0, _fist)) * maxf(1.0, _fist) if _fist > 0.0 else 0.001
	var from := hand.origin - up * Physique.KNUCKLES * maxf(0.0, size - 1.0)
	figure.bones[Physique.MITT] = Transform3D(Basis(across, up, across.cross(up)) * size, from)


# The open hands, around the bare ones, unless one is drawn back for a punch. The second is only for a caught shot.
func _spread(stage: Transform3D) -> void:
	var clear := 1.0 - minf(1.0, _fist)
	_hand = _unfold(stage, 0, _open * (clear if figure.puncher == Physique.OFF_HAND else 1.0))
	_gun_hand = _unfold(stage, 1, _both * (clear if figure.puncher == Physique.HAND else 1.0))


# The free one, or the one with the gun. Returns the bare hand as it was.
func _unfold(stage: Transform3D, which: int, open: float) -> Transform3D:
	var bones := figure.bones
	var hand := Physique.OFF_HAND if which == 0 else Physique.HAND
	var palm := Physique.PALM if which == 0 else Physique.OTHER_PALM
	var bare := bones[hand]
	if open <= 0.0:
		bones[palm] = NOWHERE
		return bare
	var up := figure.palms[which].normalized() if figure.palms[which] else bare.basis.y.normalized()
	var across := up.cross(stage.basis.inverse().z).normalized() * figure.thumbs[which]
	# It opens a little too far on the way.
	var size := lerpf(_bare_palm, 1.0, smoothstep(0.0, 1.0, open)) * (1.0 + 0.3 * sin(PI * open))
	bones[palm] = Transform3D(Basis(across, up, across.cross(up)) * size, bare.origin)
	bones[hand] = Transform3D(bare.basis * 0.001, bare.origin)
	return bare


# Puts on what a hero's power brings. 0 is the plain gun everybody starts with.
func wear(hero: int) -> void:
	if hero == _hero or bro >= 0:
		return
	_hero = hero
	_worn = 0.0
	figure.suit = hero
	_parts[2].mesh = Suits.mesh(hero)
	_parts[2].visible = figure.kitted()
	for copy: Node3D in _echoes:
		copy.get_child(2).mesh = _parts[2].mesh


# The device hangs on the back like a cabin on a big wheel. Whatever the body is up to, it stays upright
# with its face to the camera, and out of the way of the head and the badge over that. With a wall at its back it
# comes round to the open side. While a fist is drawn back or on its way, that's all there is to see, and the device is
# folded up. The gun points right down the line of fire while the arm is on target.
func _gear(stage: Transform3D, dt: float) -> void:
	if not figure.kitted():
		return
	var bones := figure.bones
	_worn += dt
	# The match is over, and what they do now takes both hands.
	_drawn = maxf(0.0, _drawn - dt / 0.1) if _act in [Act.BOAST, Act.SULK] else minf(figure.armed, _drawn + dt / 0.1)
	var pop := 1.0 - 0.7 * exp(-12.0 * _worn) * cos(20.0 * _worn)
	# From the body's own space to that of somebody on the same floor who only looks the same way.
	var hand_side := _side if _turn >= 0.5 else -_side
	var card := Basis(Vector3.BACK, _tip + keel) * Basis.from_scale(Vector3(hand_side, 1, 1)) * Basis(Vector3.UP, -PI * minf(_turn, 1.0 - _turn))
	var seen := Transform3D(card.inverse(), Vector3(0, MIDDLE, 0)) * stage
	var chest := seen * bones[Physique.CHEST].origin
	# Upside down counts as upright, or it would go right round with every flip.
	var lean := asin(clampf((seen.basis * bones[Physique.CHEST].basis.y).normalized().x, -1.0, 1.0))
	# Nobody straining behind a shot needs it next to the face.
	_held = move_toward(_held, 1.0 if _act == Act.CATCH else 0.0, dt / 0.06)
	lean = lerpf(lean, minf(lean, 0.0), _held)
	var seat := figure.saddle - Vector3(0.03 * figure.jolt, 0, 0)
	var far := Vector2(seat.x, seat.y).length()
	var rise := chest.y + far * sin(clampf(atan2(seat.y, -seat.x) + lean, SWING.x, SWING.y))
	rise = clampf(rise, LOWEST, HIGHEST)
	var back := sqrt(maxf(0.0, far * far - (rise - chest.y) * (rise - chest.y)))
	var skull := seen * (bones[Physique.HEAD] * _skull.get_center())
	var apart := CLEAR + 0.25 * (_skull.size.x + _skull.size.y)
	back = clampf(chest.x - skull.x + sqrt(maxf(0.0, apart * apart - (skull.y - rise) * (skull.y - rise))), back, maxf(back, far + GIVE))
	_towed = move_toward(_towed, smoothstep(10.0, 20.0, figure.speed), dt / 0.08)
	var at := Vector3(chest.x - back - TOW * _towed, rise, chest.z + seat.z)

	_round = move_toward(_round, 1.0 if _act == Act.CLING and figure.grip < 0.0 else 0.0, dt / 0.12)
	# Between the camera and the body, and under the head.
	var porch := figure.porch
	var beside := Vector2(porch.x - skull.x, porch.y - skull.y)
	beside = beside.normalized() * maxf(0.0, apart - 0.05 - beside.length())
	porch += Vector3(beside.x, beside.y, 0)
	at = at.lerp(porch, smoothstep(0.0, 1.0, _round)) + Vector3(0, -0.12, 0.35) * sin(PI * _round)
	_folded = move_toward(_folded, 1.0 if _raised > 0.3 or (_act == Act.LUNGE and beam <= 0.0) else 0.0, dt / FOLD)
	var folded := smoothstep(0.0, 1.0, _folded)
	bones[Physique.PACK] = seen.affine_inverse() * Transform3D(
		Basis(Vector3.BACK, 0.25 * figure.jolt - 0.25 * lean * (1.0 - _round))
		* Basis.from_scale(Vector3.ONE * maxf(0.001, pop * Suits.HEFT * (1.0 - folded))), at.lerp(chest, folded))
	var hand := _gun_hand if _both > 0.0 and figure.holder == Physique.HAND else bones[figure.holder]
	_on_line = move_toward(_on_line, 1.0 if figure.sighted else 0.0, dt / 0.08)
	var goal := figure.inside(Vector3(figure.aim.x, figure.aim.y, 0))
	var line := hand.basis.y.normalized().slerp(goal, smoothstep(0.0, 1.0, _on_line)).normalized()
	# Its side stays to the camera.
	var near := stage.basis.inverse().z
	near -= line * near.dot(line)
	near = near.normalized() if near.length() > 0.05 else hand.basis.x.normalized()
	var share := maxf(0.001, pop * _drawn * (1.0 - _both) * (maxf(0.0, 1.0 - _fist) if figure.puncher == figure.holder else 1.0))
	bones[Physique.GUN] = Transform3D(
		Basis(line, near.cross(line), near) * Basis(Vector3.BACK, 0.35 * figure.jolt) * Basis.from_scale(Vector3.ONE * share),
		hand * figure.grasp - line * 0.05 * figure.jolt)
	Suits.stir(figure.suit, bones, figure.clock, _shot_time)


# --- A loose head --------------------------------------------------------------------------------


# Plays a knocked-out fighter on as their head. The stage puts this node at its middle.
func _carry_on(head: Head, dt: float) -> void:
	if head != _head:
		_lose(head)
	var shift := (head.pos - _center) / UNIT
	if shift.length() > 2.0:
		shift = head.velocity * dt / UNIT
	_center = head.pos
	_down = head.down
	aim = Vector2(head.facing, 0)
	pace = head.velocity / UNIT
	_land_time += dt
	if head.grounded and not _was_ground:
		figure.thud = clampf(_was_fall / 900.0, 0.2, 1.0)
		_land_time = 0.0
	_was_ground = head.grounded
	_was_fall = head.velocity.y * head.down
	perform(Act.IDLE, dt, shift / _grown)
	# It glows as a leap winds up and all through it, and flashes once it can be touched.
	var since := Head.LIFE - Head.LOOSE - head.left
	var hot := 0.4 * head.windup * head.windup
	if head.leaping:
		hot = 0.35 + 0.15 * sin(figure.clock * 45.0)
	elif since > 0.0:
		hot = maxf(hot, exp(-since * 10.0))
	if _hailed <= 0.0:
		_glow(Vector2(-2.0, hot))
	paint(&"cold", 0.8 if head.left < 1.5 and fposmod(head.left, 0.25) < 0.1 else 0.0)
	if head.leaping != _blazing:
		_blazing = head.leaping
		dress(_night)
		if _blazing:
			paint(&"halo", 3.5)
			paint(&"halo_ink", Vector3(1.0, 0.96, 0.6))


# The head has just come off: sorts out which bones are part of it.
func _lose(head: Head) -> void:
	_head = head
	_big = 0.0
	_grown = 1.0
	var owners := figure.pieces()
	var over := figure.parents()
	_kept.resize(owners.size())
	for bone: int in owners.size():
		var part := owners[bone]
		_kept[bone] = part == Physique.SKULL or (part >= Physique.LOOSE and part < over.size() and over[part] == Physique.SKULL)
	_center = head.pos
	_down = head.down
	_tip = 0.0 if head.down > 0 else PI
	_was_ground = false
	_was_fall = 0.0
	_land_time = 1.0
	_shot_time = 1.0
	_throw_time = 1.0
	windup = 0.0
	_raised = 0.0
	_balled = 0.0
	_open = 0.0
	_soled = 0.0
	_swung = 0.0
	_hailed = 0.0
	_follow = 0.0
	_both = 0.0
	_sent = 1.0
	_hot = Vector2(-1, 0)
	aim = Vector2(head.facing, 0)
	_reset(head.facing * head.down)
	paint(&"severed", 1 << Physique.SKULL)
	paint(&"part", 0.14)


# Picked up, or a new round: a whole body again.
func _regrow() -> void:
	_head = null
	_blazing = false
	_embody()
	_hot = Vector2(-1, 0)
	paint(&"severed", 0)
	paint(&"part", 0.07)
	paint(&"heat", Vector2(-1.0, 0.0))
	paint(&"cold", 0.0)
	dress(_night)


# Sits the head on the bottom of its ball, turned as far as it has rolled. A leap winding up and a
# landing squash it, and flight draws it out.
func _balance() -> Transform3D:
	var hand := _side if _turn >= 0.5 else -_side
	var yaw := PI * (_turn if _turn < 0.5 else 1.0 - _turn)
	var turn := Basis(Vector3.BACK, _tip - _head.spin * _down) * Basis.from_scale(Vector3(hand, 1, 1)) * Basis(Vector3.UP, -yaw)
	var seat := figure.bones[Physique.HEAD]
	var inward := (turn * seat.basis).inverse()
	if not _big:
		# Everyone's looks as big as the ball that can be hit, seen from where the camera is.
		_big = 2.0 * BALL / (_reach(inward * Vector3.RIGHT) + _reach(inward * Vector3.UP))
	var age := Head.LIFE - _head.left
	var pop := exp((Head.LOOSE - age) * 12.0) if _head.loose() else 0.0
	_grown = lerpf(1.0, _big, smoothstep(0.0, 0.35, age)) * (1.0 + 0.22 * pop)
	var stage := Transform3D(turn, turn * -(seat * _skull.get_center()))
	var tall := 1.0 - 0.5 * _head.windup
	if _head.grounded:
		tall *= 1.0 - 0.45 * figure.thud * exp(-_land_time * 11.0) * cos(_land_time * 26.0)
	var wide := 1.0 / sqrt(tall)
	var way := Vector2(_head.velocity.x, -_head.velocity.y)
	var long := 1.0
	if not (_head.grounded or _head.tumbling):
		long += 0.35 * minf(1.0, way.length() / 1000.0)
	var slim := 1.0 / sqrt(long)
	var along := Basis(Vector3.BACK, way.angle())
	var press := along * Basis.from_scale(Vector3(long, slim, slim)) * along.inverse() * Basis.from_scale(Vector3(wide, tall, wide))
	var low := _reach(inward * Vector3.UP) * tall
	var shiver := 0.016 * sin(figure.clock * 75.0) if _head.windup >= 1.0 else 0.0
	var place := Vector3(shiver, (low * _grown - BALL) * _down, 0.16).lerp(_from, exp(-age * 9.0))
	_inner.transform = Transform3D(Basis.from_scale(Vector3(hand, 1, 1)), Vector3.ZERO)
	_whole = _inner.transform.affine_inverse() * Transform3D(press.scaled(Vector3.ONE * _grown), place) * stage
	# Without the size, so that cloth keeps its length.
	return stage


# How far it reaches from its middle, along a direction of its own: like an egg, or like a box.
func _reach(way: Vector3) -> float:
	var to := way * _skull.size * 0.5
	return lerpf(to.length(), absf(to.x) + absf(to.y) + absf(to.z), figure.boxy)


# Folds away every bone that isn't part of the head, and what's too long of its scarf.
func _strip() -> void:
	var folded := NOWHERE
	if bro >= 0:
		# Skin that ran down into the neck ends there.
		folded.origin = _whole * figure.bones[Physique.HEAD].origin
	for bone: int in figure.bones.size():
		figure.bones[bone] = _whole * figure.bones[bone] if _kept[bone] else folded
	for trail: Physique.Trail in figure.trails:
		if trail.loose and _kept[trail.first]:
			var torn := figure.bones[trail.first + SCRAP - 1] * Transform3D(NOWHERE.basis, Vector3(0, trail.link, 0))
			for bone: int in range(trail.first + SCRAP, trail.first + trail.spots.size() - 1):
				figure.bones[bone] = torn


func _upload() -> void:
	var at := 0
	for bone: Transform3D in figure.bones:
		var x := bone.basis.x
		var y := bone.basis.y
		var z := bone.basis.z
		var o := bone.origin
		_rows[at] = Vector4(x.x, y.x, z.x, o.x)
		_rows[at + 1] = Vector4(x.y, y.y, z.y, o.y)
		_rows[at + 2] = Vector4(x.z, y.z, z.z, o.z)
		at += 3
	_material.set_shader_parameter(&"bones", _rows)


func _reset(side: float) -> void:
	_side = side
	_turn = 1.0
	_act = Act.IDLE
	figure.fresh = 0.05
	figure.since = 0.0
	figure.aim = Vector2.RIGHT
	_play(Act.IDLE)
	for i: int in Physique.DIALS:
		_shown[i] = figure.dials[i]
		_carry[i] = 0.0
	_carry_left = 0.0
