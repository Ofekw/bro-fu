extends "res://game/ink.gd"

const Powers = preload("res://game/powers.gd")
const WorkerBody = preload("res://game/fighter.gd")
const Family = Powers.Family
const World = preload("res://game/rules.gd").World

enum Pose { IDLE, STRIDE, PASS, LEAP, RUSH, CAST, AIR_CAST, CLING, SLIDE, WIN }

# One pixel per stitch. The face, work clothes and trailing gear move separately.
const HEADS := [
	[ # Dispatch cap and headset
		"....########.....",
		"..##wllloooo#....",
		".#llooooswwwo#...",
		".#oooossoowoos#..",
		"#ssssooollllll##.",
		"#######ooooooooo#",
		"#loob#d#########.",
		"#owos#dwwdddww#..",
		"#soob#dwwdddww#..",
		".##sb#doodddoo#..",
		"..#bbooooo#dd#...",
		"...###ssbb###....",
	], [ # Split hood and high collar
		"##...........##..",
		"#l##.......##l#..",
		"#olw#######loo#..",
		"#osollllllloso#..",
		".#sooooooooooo#..",
		".#looosssssssos#.",
		"#looob#ddddddd#..",
		"#oosb#dwwdddww#..",
		".#osb#ddwwdwwd#..",
		".#oolloddddddo##.",
		"..#sooollllloo#..",
		"...#bssssoooo#...",
	], [ # Portable terminal
		"...#########.....",
		"...#ll###lo#.....",
		".##############..",
		"#wllloooooooooo#.",
		"#looosllllllllo#.",
		"#osso#dddddddds#.",
		"#ooob#dwwddddds#.",
		"#osob#ddwwdddds#.",
		"#ooob#dwwddwwws#.",
		"#soob#dddddddds#.",
		"#bsssooooooooss#.",
		".##############..",
	], [ # Swept crest and solar goggles
		"##..####.........",
		"#l##oool###......",
		".#lwllllool##....",
		"..#looooooool#...",
		"###ooooossssoo#..",
		"#lossood#######..",
		".#os###lwww#wwl#.",
		"..#ob#dowlw#lwo#.",
		".#sob#dooo#boo#..",
		"#loosobdddddod#..",
		".##ssoo#wwwld#...",
		"...##bsoooo##....",
	],
]
# On the field, cut each landmark into solid color instead of shrinking the seams.
const FIELD_HEADS := [
	[ # Long dispatch peak
		".....##########........",
		"...##############......",
		"..##lloooooooooo##.....",
		".##looooooooowooo##....",
		".##ooooooooowwwoo##....",
		"##ooooooooooowoooo###..",
		"##oooooooooooooooooo###",
		"##oossooooooooooooooo##",
		"##ooooo###############.",
		"##olooo##ddddddddd##...",
		"##olooo##wwwdddwww##...",
		"##ooooo##wwwdddwww##...",
		".##sooo##wwwdddwww##...",
		"..##sooooosdddddd##....",
		"...###soooooooo###.....",
		".....###########.......",
	], [ # Deep notch between the hood points
		"###..............###...",
		"####............####...",
		"##oo##........##oo##...",
		"##ooo##########ooo##...",
		"##ooooo######ooooo##...",
		".##ooooooooooooooo##...",
		".##oooooooooooooooo##..",
		".##oooooossssssssoo##..",
		".##ooooo###########....",
		".##oooo##wwwddddwww#...",
		".##oooo##dwwwddwwwd#...",
		"..##oooosddwwddwwds##..",
		"..##ooooooossssoooo##..",
		"...##ooooooooooooo##...",
		"....##ssooooooooo##....",
		".....#############.....",
	], [ # Cased terminal and carrying handle
		"....#############......",
		"....##ooooooooo##......",
		"....##oo#####oo##......",
		"######################.",
		"##oooooooooooooooooo##.",
		"##lloooooooooooooooo##.",
		"##oooooooooooooooooo##.",
		"##ooooooo#########oo##.",
		"##oooooo##wwddddddoo##.",
		"##oooooo##dwwdddddoo##.",
		"##oooooo##ddwwddddoo##.",
		"##oooooo##dwwdddddoo##.",
		"##oooooo##wwddwwwdoo##.",
		"##oooooooooooooooooo##.",
		"##soooooooooooooooos##.",
		"######################.",
	], [ # Swept vanes and sun lenses
		"#####..#####...........",
		"######.#######.........",
		".##ooo##looo####.......",
		"..##oooooooooo####.....",
		"...##ooooooooooo###....",
		"######oooooooooooo##...",
		".##oooooooooooooooo##..",
		"..##oooooo############.",
		"...##ooo##wwww##wwww##.",
		"...##ooo##wwwo##wwwo##.",
		"..##ooooo#wwos##wwo##..",
		".##ooooooosssddsss##...",
		".##ooossooddddddd##....",
		"..####sooooowwww##.....",
		".....##sooooooo##......",
		"......##########.......",
	],
]
const JACKETS := [
	[
		".########.",
		"#olwwowwo#",
		"#soowwwoo#",
		"#soodwdoo#",
		"#bssowsoo#",
		".#bsoooo#.",
		"..######..",
	], [
		"..#######.",
		".#soooll#.",
		".#bssooo#.",
		".#sooolo#.",
		".#oowwss#.",
		"#soosbso#.",
		"########..",
	], [
		"##########",
		"#oloooool#",
		"#ooosssso#",
		"#osbwwlbo#",
		"#osbbbbso#",
		"#bsoooosb#",
		"##########",
	], [
		".########.",
		".#oooowo#.",
		"#loowwoo#.",
		"#oowwooo#.",
		".#woosso#.",
		".#ssbbso#.",
		"..######..",
	],
]
const GEAR := [
	[ # Loose striped tie
		"...#####.....",
		".##llwoo#####",
		"#loowwooooooo",
		".#owwoossssoo",
		"..#ooss####ss",
		"...####....##",
	], [ # Two forked ribbons
		"######.......",
		".#lllo###....",
		".#loooooo###.",
		"#ooooossooo##",
		"#####ssoooooo",
		".....###ssooo",
		"........#sooo",
		"....####oooo#",
		".###looooos#.",
		"#loooooss##..",
		".#ooo####....",
		"######.......",
	], [ # Charge pack
		"..#####....",
		"..#lwo#....",
		".#######...",
		"#wllllloo#.",
		"#loooooso#.",
		"#obbbbbso#.",
		"#olllloso#.",
		"#obbbbbso#.",
		"#olllloso#.",
		"#obbbbbso#.",
		"#soooooss#.",
		".########..",
	], [ # Folding wing
		"###..........",
		"#wl###.......",
		".#llll###....",
		"..#looooo###.",
		"...##ooooooo#",
		".....##sssooo",
		".###...##sooo",
		".#ll####soooo",
		"..#loooooss##",
		"...#ooooss#..",
		"....##ss##...",
		"......##.....",
	],
]
const FORMS := {
	Family.SPIN: [
		"....#llwww#.....",
		"..##oo####oo##..",
		".#wsooooooooso#.",
		"..##ssssssss##..",
	],
	Family.HYPE: [
		"....########....",
		"...#looooooo#...",
		"..#oo######so#..",
		"..#s#......#o#..",
		".####......#s#..",
		"#looo#......#...",
		"#owso#..........",
		"#owso#..........",
		"#soo#...........",
		".###............",
	],
	Family.COMET: [
		"###...###.......",
		"#gg###ow#.......",
		".#ooowwww#......",
		"..##soowos#.....",
		"....##soo#......",
		"......###.......",
	],
	Family.SKIP: [
		"..##..##........",
		".#lo##lo#.......",
		"..#oo##oo#......",
		"...#oo##oo#.....",
		"..#oo##oo#......",
		".#so##so#.......",
		"..##..##........",
	],
	Family.BUZZ: [
		".#lo#.....#lo#..",
		".#oo#.....#oo#..",
		"..##o#...#o##...",
		"...#so###os#....",
		"....#ooooo#.....",
	],
	Family.CASH: [
		"....#######.....",
		"...#ossssso#....",
		"...#ggggwgg#....",
		"..#looooooos#...",
		"..###########...",
	],
	Family.ORBIT: [
		"..........###...",
		".........#lwo#..",
		"........##ooo#..",
		".....###oo###...",
		"...##loo##......",
		"..#ooo##........",
		".#wlo#..........",
		".#soo#..........",
		"..###...........",
	],
	Family.LAG: [
		"..##..##..##....",
		".#ol##oo##lo#...",
		".#ooo#wo#ooo#...",
		"..#oodwddoo#....",
		"...#odwwdo#.....",
		"....#oooo#......",
	],
}
const SUIT_SHADE := [Color("13838a"), Color("b42861"), Color("3959a9"), Color("de582c")]
const VISOR := Color("16162f")
const IDLE_HAND := [Vector2(7, -5), Vector2(8, -7), Vector2(7, -5), Vector2(7, -7)]
const WIN_HAND := [Vector2(-9, -14), Vector2(-9, -13), Vector2(-9, -15), Vector2(-5, -6)]
static var _heads: Dictionary[int, ImageTexture] = {}
static var _jackets: Dictionary[int, ImageTexture] = {}
static var _gear: Dictionary[int, ImageTexture] = {}
static var _forms: Dictionary[int, ImageTexture] = {}


func _stitch(rows: Array, suit: Color, shade: Color) -> ImageTexture:
	var palette := {
		"#": INK, "d": VISOR, "b": shade.lerp(VISOR, 0.45), "s": shade, "o": suit,
		"l": suit.lightened(0.55), "w": PAPER, "g": GOLD,
	}
	var sheet := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			if row[x] != ".":
				sheet.set_pixel(x, y, palette[row[x]])
	return ImageTexture.create_from_image(sheet)


func _shoulder_room(_actor: WorkerBody) -> Vector2:
	return Vector2.ZERO


func worker(at: Vector2, id: int, family: int, direction: float, pose: Pose, zoom := 2,
		flash := false, aim := Vector2.RIGHT, actor: WorkerBody = null, clock := 0.0,
		continuation := false, ready := false) -> void:
	var suit: Color = PAPER if flash else PAINT[id]
	var shade: Color = MUTED if flash else SUIT_SHADE[id]
	var trim: Color = FAMILY_INK[family] if family else suit
	var key := id + (HEADS.size() if flash else 0)
	var head_key := key + (2 * HEADS.size() if actor else 0)
	if not _heads.has(head_key):
		_heads[head_key] = _stitch(FIELD_HEADS[id] if actor else HEADS[id], suit, shade)
	if not actor and not _jackets.has(key):
		_jackets[key] = _stitch(JACKETS[id], suit, shade)
	if not _gear.has(id):
		_gear[id] = _stitch(GEAR[id], PAINT[id], SUIT_SHADE[id])

	var heavy := id == 2
	var crouch := 1 if id == 1 else 0
	var lean := Vector2(crouch, crouch)
	var rear := Vector2(-4 if id == 0 else -5, 0)
	var toe := Vector2(3 + crouch, 0)
	var far_hand := Vector2(-4 if heavy else -6, -5)
	var glove: Vector2 = IDLE_HAND[id]
	var swing := 0
	var spread := false
	var extend := 0
	var reverse_step := false
	var palm := Vector2.ZERO
	var rising := false
	var falling := false
	match pose:
		Pose.IDLE:
			if actor:
				var breath := sin(clock * 4.0 + id * 1.7)
				lean.y += int(breath > 0.48)
				swing = roundi(breath)
				glove.y += swing
		Pose.STRIDE, Pose.PASS:
			# First half of each step reaches out; the second plants the boot.
			var plant := floori(clock * 28) % 2
			reverse_step = floori(clock * 14) % 4 >= 2
			if pose == Pose.PASS:
				lean = Vector2(2 + crouch, 2 + crouch - plant)
				rear = Vector2(-4 + 4 * plant, -4)
				toe = Vector2(1 - 4 * plant, 0)
				far_hand = Vector2(-4, -4)
				glove = Vector2(5, -5)
				swing = 2 - plant
			else:
				lean = Vector2(2 + crouch, crouch + plant)
				rear = Vector2(-7, -2 - plant)
				toe = Vector2(6 - 2 * plant, -1 + plant)
				far_hand = Vector2(-7, -7)
				glove = Vector2(9, -7)
				swing = -2 + plant
			extend = 2
		Pose.LEAP, Pose.AIR_CAST:
			var fall := actor.velocity.y * actor.down if actor else 0.0
			var lift := clampf(-fall / WorkerBody.JUMP_SPEED, -1, 1)
			swing = roundi(lift * 5)
			spread = true
			extend = 1
			rising = fall < -160
			falling = fall > 160
			if rising:
				lean = Vector2(1, -1)
				rear = Vector2(-8, 0)
				toe = Vector2(9, -4)
				far_hand = Vector2(-7, -5)
				glove = Vector2(9, -22)
			elif falling:
				lean = Vector2(-1, 1)
				rear = Vector2(-5, -5)
				toe = Vector2(4, 0)
				far_hand = Vector2(-10, -14)
				glove = Vector2(12, -11)
			else:
				rear = Vector2(-6, -3)
				toe = Vector2(4 + 2 * crouch, -2)
				far_hand = Vector2(-6, -6)
				glove = Vector2(7, -6) if id == 1 else Vector2(9, -7 if heavy else -10)
			if id == 1:
				lean.x += 1
				toe.x += 1
			elif id == 3:
				glove.y -= 2
		Pose.RUSH:
			var progress := 1.0 - actor.dash / WorkerBody.DASH_WINDOW if actor else 0.5
			var drive := 0 if progress < 0.15 else (1 if progress > 0.8 else 2)
			var rise := 3 if actor and actor.velocity.y * actor.down < 0 else 0
			lean = Vector2(2 + drive, 1 + crouch + drive - rise)
			rear = Vector2(-6 - drive, -2 - drive)
			toe = Vector2(1 - drive * 2, -1)
			far_hand = Vector2(-5 - drive, -6)
			glove = Vector2(10 + drive, -5 - rise)
			if id == 1:
				glove = Vector2(-3, -4)
			elif heavy:
				glove.y += 1
			elif id == 3:
				glove = Vector2(5, -4)
			extend = 2 + drive
			swing = -4 + roundi(progress * 4) + rise
		Pose.CAST:
			rear.x -= 2
			far_hand.y -= 1
		Pose.CLING:
			# Face into the rail. Its center is 13 screen pixels from the feet.
			lean = Vector2(-2, 0)
			rear = Vector2(-1, 0)
			toe = Vector2(3, -2)
			far_hand = Vector2(5, -9)
			glove = Vector2(6, -15)
			swing = 2
		Pose.SLIDE:
			var brake := roundi(3 * actor.coast / WorkerBody.COAST_TIME) if actor else 3
			lean = Vector2(1 - brake, 1 + brake)
			rear = Vector2(-3, 0)
			toe = Vector2(4 + brake, 0)
			far_hand = Vector2(-7, -3)
			glove = Vector2(5, -5)
			swing = -brake
			extend = brake
		Pose.WIN:
			spread = true
			lean = Vector2(0, -1)
			far_hand = WIN_HAND[id]
			glove = Vector2(8, -7)
			if id == 3:
				rear.y = -2
			swing = 2
	var casting := pose == Pose.CAST or pose == Pose.AIR_CAST
	if casting:
		var reach := 1
		if actor:
			var age := Powers.interval(actor.power) - actor.cooldown
			reach = 2 if age < 0.035 else (0 if age < 0.08 else 1)
		palm = Vector2(absf(aim.x), aim.y)
		lean.x = reach - 1
		glove = Vector2(7 + reach + palm.x * 2, -7 + palm.y * (9 if palm.y < 0 else 4)).round()
		swing -= reach
		extend = 1

	var scale_at_feet := float(zoom)
	var look_back := false
	if actor:
		# Keep the field head at least one pixel per stitch, scaling about the soles.
		scale_at_feet = actor.down * maxf(1.6, 1.0 / actor.stage.view.x.x)
		far_hand.x -= 2
		if pose != Pose.CLING:
			glove.x += 2
		rear.x -= 1
		toe.x += 1
		lean.y -= 2
		if pose == Pose.RUSH:
			lean.x -= 1
		# Keep the boots and trailing gear in the travel frame. Only turn the
		# visor and casting hand when aiming back over the shoulder.
		var along := aim.x * direction * actor.down
		look_back = along < -0.01 if casting else (ready and pose != Pose.CLING and along < -0.25)
		if look_back:
			lean.x = 0
			far_hand = Vector2(7, -6)
			palm = Vector2(along, aim.y)
			glove = Vector2(-glove.x if casting else -11, -8 + aim.y * (10 if aim.y < 0 else 6)).round()
			extend = 0
	draw_set_transform(at.round(), 0, Vector2(scale_at_feet * direction, scale_at_feet))
	var shift := _shoulder_room(actor) if actor else Vector2.ZERO
	if actor:
		lean += (shift * Vector2(direction * actor.down, 1)).round()
	var body := (lean * 0.5).round()
	var head := lean + (Vector2(-10, -23) if actor else Vector2(-7, -19))
	var tuck := 0.0
	if actor and actor.ground and actor.down < 0:
		# Duck under the last rail so the seam cuts the crown, not the eyes.
		var room := floorf((actor.stage.bottom - actor.pos.y) / absf(scale_at_feet))
		if room <= 15 and not continuation:
			tuck = absf(shift.y) / (4 if shift.y < 0 else 5)
		head.y = maxf(head.y, -room - 6)
		head.y -= roundf(tuck)
	var face := _heads[head_key]
	var face_rect := Rect2(head, face.get_size())
	if look_back:
		face_rect.size.x *= -1
	if continuation:
		# A seam can expose all four corners. Keep only the translucent silhouette
		# opposite the contact point, with no second bright face or accessories.
		var echo := Color(suit, 0.35)
		draw_texture_rect(face, face_rect, false, Color(1, 1, 1, 0.35))
		box(body.x - 6, body.y - 8, 12, 5, echo)
		for foot: Vector2 in [rear, toe]:
			box(foot.x - 2, foot.y - 3, 7, 3, echo)
		for hand: Vector2 in [far_hand, glove]:
			box(hand.x - 2, hand.y - 2, 5, 5, echo)
		draw_set_transform(Vector2.ZERO)
		return
	var pin := Vector2(clampf(body.x - 4, -4, -3), body.y - 9)
	if actor:
		pin.x -= 4
		extend = mini(extend, 2)
	if tuck < 0.25:
		_back_gear(id, pin, swing, spread, extend)
	_joint(body + Vector2(-2, -5), rear + Vector2(0, -3), shade)
	_joint(body + Vector2(2, -5), toe + Vector2(0, -3), shade)
	_boot(rear, suit, shade, heavy, reverse_step)
	if not rising and not falling:
		_boot(toe, suit, shade, heavy, not reverse_step)
	if tuck > 0:
		# The seam clamps both visors to the same row. Share that row, not the feet.
		var edge := clampf(1 - minf(at.x, actor.stage.width - at.x) / 32, 0, 1)
		var scale_x := 1 - (0.32 + 0.24 * edge) * tuck
		var side := signf(shift.x) if shift.x else signf(shift.y)
		var span := (9 - 3.5 * edge) * absf(scale_at_feet) * tuck
		var center := clampf(at.x, span * 1.8, actor.stage.width - span * 1.8)
		var target := center + side * span - roundf(shift.x) * scale_x * absf(scale_at_feet)
		draw_set_transform(Vector2(target, at.y).round(), 0, Vector2(scale_at_feet * direction * scale_x, scale_at_feet))
	var shoulder := -3 if look_back else 3
	_joint(body + Vector2(-shoulder, -7), far_hand, shade)
	_joint(body + Vector2(shoulder, -7), glove, suit)
	if actor:
		box(body.x - 7, body.y - 12, 14, 9, INK)
		box(body.x - 6, body.y - 10, 12, 6, suit)
		box(body.x - 6, body.y - 5, 5, 1, shade)
	else:
		draw_texture(_jackets[key], body + Vector2(-5, -10))
	_glove(far_hand, trim if reverse_step else suit, shade, heavy)
	draw_texture_rect(face, face_rect, false)
	if pose == Pose.WIN:
		_celebrate(id, lean, far_hand, suit)
	elif pose == Pose.RUSH and not actor:
		_focus(id, lean, suit)
	if family:
		if not _forms.has(family):
			_forms[family] = _stitch(FORMS[family], trim, trim.darkened(0.46))
		# Ride the brow without crossing the dash meter above a jumping fighter.
		var brow := maxf(head.y - 1, -25 if actor else -20)
		draw_texture(_forms[family], Vector2(lean.x - 8, brow))
		box(body.x, body.y - 6, 2, 2, trim)
	if glove.y < -10:
		box(glove.x - 1, glove.y + 2, 4, -glove.y - 7, INK)
		box(glove.x, glove.y + 2, 2, -glove.y - 9, shade)
		box(glove.x - 3, -8, 5, 2, shade)
	_glove(glove, suit if reverse_step else trim, shade, heavy, palm.round())
	if rising or falling:
		# A tucked, high knee on takeoff; an open leg and reflective tread on descent.
		var knee := toe + (Vector2(1, -4) if rising else Vector2(-2, -6))
		box(knee.x - 3, knee.y - 2, 7, 7, INK)
		box(knee.x - 2, knee.y - 1, 5, 5, suit)
		_boot(toe, suit, shade, true, true)
		if rising:
			box(toe.x - 1, toe.y - 3, 6, 2, shade)
			box(toe.x + 4, toe.y - 3, 1, 2, PAPER)
		else:
			box(toe.x - 1, toe.y - 3, 6, 2, PAPER)
	if id == 0 and pose == Pose.IDLE and not look_back:
		_coffee(glove, suit)
	draw_set_transform(Vector2.ZERO)


func _focus(id: int, lean: Vector2, suit: Color) -> void:
	match id:
		0:
			box(lean.x, lean.y - 12, 7, 3, VISOR)
			box(lean.x, lean.y - 12, 3, 1, PAPER)
			box(lean.x + 2, lean.y - 11, 5, 1, PAPER)
		1:
			box(lean.x, lean.y - 11, 7, 1, PAPER)
		2:
			# The terminal prompt becomes a double chevron.
			box(lean.x + 3, lean.y - 13, 5, 3, VISOR)
			box(lean.x + 3, lean.y - 13, 2, 1, suit)
			box(lean.x + 4, lean.y - 12, 2, 1, suit)
			box(lean.x + 3, lean.y - 11, 2, 1, suit)
		3:
			box(lean.x, lean.y - 13, 8, 1, PAPER)


func _celebrate(id: int, lean: Vector2, hand: Vector2, suit: Color) -> void:
	if id == 0:
		_coffee(hand, suit)
	elif id == 1:
		for finger: int in [-1, 1]:
			box(hand.x + finger - 1, hand.y - 5, 3, 4, INK)
			box(hand.x + finger, hand.y - 4, 1, 3, suit)
	if id == 3:
		box(lean.x - 1, lean.y - 9, 4, 1, PAPER)
		return
	var y := lean.y - (13 if id == 2 else 12)
	box(lean.x - 1, y, 8, 3, VISOR)
	for x: int in [-1, 3]:
		box(lean.x + x, y + 1, 1, 1, PAPER)
		box(lean.x + x + 1, y, 1, 1, PAPER)
		box(lean.x + x + 2, y + 1, 1, 1, PAPER)


func _back_gear(id: int, pin: Vector2, swing: int, spread: bool, extend: int) -> void:
	var gear := _gear[id]
	match id:
		0:
			_fold(gear, pin - Vector2(9 + extend, 3), 0, swing)
		1:
			# Keep the split tips below the meter even during a falling cast.
			_fold(gear, pin - Vector2(9 + extend, 6), 0, maxi(-5, swing - int(spread)))
			_fold(gear, pin - Vector2(9 + extend, 0), 6, clampi(swing, -4, 1))
		2:
			# A rigid cell compresses on its slide rather than fluttering.
			var drop := clampi(swing, -1, 1)
			box(pin.x - 5, pin.y, 6, 5, INK)
			box(pin.x - 4, pin.y + 1, 4, 3, SUIT_SHADE[id])
			draw_texture(gear, pin + Vector2(-9, -7 + drop))
		3:
			_fold(gear, pin - Vector2(9 + extend, 7), 0, -3 if spread else clampi(swing + extend, -1, 3))
			_fold(gear, pin - Vector2(9 + extend, 1), 6, 2 if spread else clampi(swing, -2, 1))


# Bend the outer strips, keeping the last stitch pinned to the shoulder.
func _fold(gear: ImageTexture, corner: Vector2, row: int, swing: int) -> void:
	var width := gear.get_width()
	for x: int in range(0, width, 2):
		var strip := Rect2(x, row, mini(2, width - x), 6)
		var rise := roundf(swing * (1.0 - float(x) / (width - 1)))
		draw_texture_rect_region(gear, Rect2(corner + Vector2(x, rise), strip.size), strip)


func _boot(foot: Vector2, suit: Color, shade: Color, heavy: bool, front: bool) -> void:
	var x := foot.x
	var y := foot.y
	var width := 8 if heavy else 7
	box(x - 2, y - 5, width - 2, 5, INK)
	box(x - 2, y - 3, width, 3, INK)
	box(x - 1, y - 4, width - 4, 3, shade)
	box(x - 1, y - 3, width - 3, 1, suit if front else shade)
	box(x, y - 2, width - 3, 1, PAPER if front else suit)


func _joint(root: Vector2, tip: Vector2, shade: Color) -> void:
	var joint := root.lerp(tip, 0.5).round()
	box(joint.x - 2, joint.y - 2, 5, 5, INK)
	box(joint.x - 1, joint.y - 1, 3, 3, shade)


func _glove(at: Vector2, color: Color, shade: Color, heavy: bool, face := Vector2.ZERO) -> void:
	var size := 6 if heavy else 5
	box(at.x + 3 - size, at.y + 3 - size, size, size, INK)
	box(at.x + 4 - size, at.y + 4 - size, size - 2, size - 2, color)
	if face == Vector2.ZERO:
		box(at.x, at.y + 4 - size, 2, 1, PAPER)
		box(at.x + 4 - size, at.y + 1, size - 3, 1, shade)
	else:
		for i: int in [-1, 0, 1]:
			var tip := at + face + face.orthogonal() * i
			box(tip.x, tip.y, 1, 1, PAPER)
		box(at.x + 2 * face.x, at.y + 2 * face.y, 1, 1, PAPER)


func _coffee(at: Vector2, suit: Color) -> void:
	box(at.x - 2, at.y - 5, 6, 6, INK)
	box(at.x + 3, at.y - 4, 3, 5, INK)
	box(at.x - 1, at.y - 4, 4, 4, PAPER)
	box(at.x, at.y - 4, 3, 1, Color("905039"))
	box(at.x, at.y - 2, 2, 2, suit)
	box(at.x + 3, at.y - 3, 2, 3, PAPER)
	box(at.x + 3, at.y - 2, 1, 1, INK)


func emblem(family: int, pos: Vector2, color: Color, size := 1.0, angle := 0.0) -> void:
	draw_set_transform(pos.round(), angle, Vector2.ONE * size)
	match family:
		Family.SPIN:
			ring(Vector2.ZERO, 7, color, 3)
			box(-8, -2, 5, 3, PAPER)
			box(3, 0, 5, 3, PAPER)
		Family.HYPE:
			for i: int in 5:
				var h := 14 - 4 * absi(i - 2)
				box(i * 3 - 7, -h * 0.5, 2, h, PAPER if i == 2 else color)
		Family.COMET:
			kite(Vector2.ZERO, 8, color)
			cross_at(Vector2.ZERO, 7, PAPER)
			kite(Vector2.ZERO, 4, PAPER)
		Family.SKIP:
			for i: int in [-7, 0]:
				draw_polyline(PackedVector2Array([Vector2(i, -6), Vector2(i + 6, 0), Vector2(i, 6)]), color, 3)
		Family.BUZZ:
			box(-7, -5, 5, 6, color)
			box(2, -5, 5, 6, color)
			box(-5, -1, 10, 3, color)
			box(-2, -1, 4, 4, PAPER)
			box(-2, 5, 4, 2, PAPER)
		Family.CASH:
			draw_polyline(PackedVector2Array([Vector2(-7, -5), Vector2(0, 6), Vector2(7, -6)]), color, 3)
			box(3, -8, 6, 5, PAPER)
		Family.ORBIT:
			draw_polyline(PackedVector2Array([
				Vector2(-7, 4), Vector2(-6, 0), Vector2(1, -5), Vector2(7, -4),
				Vector2(6, 0), Vector2(-1, 5), Vector2(-7, 4),
			]), color, 2)
			box(-2, -2, 4, 4, PAPER)
			box(3, -6, 5, 5, color)
		Family.LAG:
			ring(Vector2.ZERO, 7, color)
			box(-1, -5, 2, 6, PAPER)
			box(0, 0, 5, 2, PAPER)
		_:
			kite(Vector2.ZERO, 6, color)
			box(-2, -2, 4, 4, PAPER)
	draw_set_transform(Vector2.ZERO)


func pattern_mark(at: Vector2, pattern: int, color: Color) -> void:
	var x := at.x
	var y := at.y
	match pattern:
		Powers.Pattern.HEAVY:
			kite(at, 7, GOLD)
			box(x - 2, y - 2, 4, 4, PAPER)
		Powers.Pattern.FAN:
			for i: int in [-1, 0, 1]:
				draw_line(at - Vector2(9, 0), at + Vector2(10, i * 6), color, 2)
		Powers.Pattern.ECHO:
			for i: int in [-1, 1]:
				box(x - 3 + i * 6, y - 3, 6, 6, color)
		Powers.Pattern.STACK:
			for i: int in 3:
				box(x - 9, y - 6 + i * 5, 18, 2, color)
		_:
			var outward := pattern == Powers.Pattern.BACK
			if outward:
				box(x - 12, y - 1, 24, 2, color)
			else:
				box(x - 2, y - 2, 4, 4, PAPER)
			for i: int in [-1, 1]:
				var tip := x + (12 if outward else 5) * i
				var base := x + (6 if outward else 11) * i
				draw_polyline(PackedVector2Array([Vector2(base, y - 5), Vector2(tip, y),
					Vector2(base, y + 5)]), color, 2)


func effect_mark(at: Vector2, effect: int) -> void:
	var x := at.x
	var y := at.y
	match effect:
		Powers.Effect.FROST:
			cross_at(at, 9, CRATE)
			for i: int in [-6, -3, 3, 6]:
				box(x + i - 1, y + i - 1, 3, 3, CRATE)
				box(x + i - 1, y - i - 1, 3, 3, CRATE)
			box(x - 2, y - 2, 5, 5, PAPER)
		Powers.Effect.HASTE:
			for i: int in 4:
				box(x - 1 - i * 2, y - 9 + i * 2, 7, 3, GOLD)
				box(x - 5 + i * 2, y + 6 - i * 2, 7, 3, GOLD)
			box(x - 7, y - 2, 14, 4, PAPER)
		Powers.Effect.LIFT:
			box(x - 2, y - 5, 4, 13, PAPER)
			for i: int in 4:
				box(x - 2 - i * 2, y - 8 + i * 2, 4 + i * 4, 2, PAPER)
		_:
			var dir := -1 if effect == Powers.Effect.PUSH else 1
			box(x - 6, y - 2, 12, 4, PAPER)
			for i: int in 4:
				box(x - 1 + dir * (8 - i * 2), y - 2 - i * 2, 2, 4 + i * 4, PAPER)


func world_glyph(at: Vector2, effect: World) -> void:
	if effect == World.SLOW:
		for i: int in 4:
			box(at.x - 7 + i * 2, at.y - 8 + i * 2, 14 - i * 4, 2, PAPER)
			box(at.x - 7 + i * 2, at.y + 6 - i * 2, 14 - i * 4, 2, VIOLET)
		return
	if effect == World.get("SWING", -1):
		# A block, and an arrow that goes round the front of it.
		box(at.x - 4, at.y - 8, 8, 16, VIOLET)
		var bend := PackedVector2Array()
		for i: int in 9:
			bend.append(at + Vector2(7, 4) * Vector2.from_angle(lerpf(PI * 1.12, 0.0, i / 8.0)))
		draw_polyline(bend, PAPER, 2)
		for i: int in 3:
			box(at.x + 4 + i, at.y - 1 - i * 2, 6 - i * 2, 2, PAPER)
		return
	if effect == World.get("ROLL", -1):
		# A block on its side, and an arrow over the top of it.
		box(at.x - 8, at.y + 1, 16, 8, VIOLET)
		draw_arc(at + Vector2(-1, 0), 7, -PI, -0.25, 9, PAPER, 2)
		for i: int in 3:
			box(at.x + 2 + i, at.y - 3 + i * 2, 8 - i * 2, 2, PAPER)
		return
	for i: int in 2:
		var down := effect == World.HEAVY or (effect == World.FLIP and i)
		var tip := (7 if not i or effect == World.FLIP else -1) * (1 if down else -1)
		for j: int in 3:
			var y := tip + j * (-2 if down else 2)
			var color := VIOLET if i else PAPER
			if effect == World.RUSH:
				box(at.x - y - 2, at.y - 2 - j * 3, 3, 4 + j * 6, color)
			else:
				box(at.x - 2 - j * 3, at.y + y - 2, 4 + j * 6, 3, color)
