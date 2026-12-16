extends "res://game/ink.gd"

const Powers = preload("res://game/powers.gd")
const Family = Powers.Family

enum Pose { IDLE, STRIDE, PASS, LEAP, RUSH, CAST, AIR_CAST, CLING, SLIDE, WIN }

# One pixel per stitch. The face, work clothes and trailing gear move separately.
const HEADS := [
	[ # Dispatch cap and headset
		"...########.....",
		"..#wllooooo#....",
		".#looooswwo#....",
		".#oosss#woo###..",
		"#ss###looooooo##",
		"###ddd###llllll#",
		"#lo#dwwdddww###.",
		"#so#dwwdddww#...",
		".###doodddoo#...",
		"..#ss#ddddd#....",
		"...##soooo#.....",
	], [ # Split hood and high collar
		".##........##...",
		".#w##....##l#...",
		".#olo####loo#...",
		".#osooolloso#...",
		"#olooooooooso#..",
		"#oo###dddd###...",
		"#so#dwwdddww#...",
		".#o#ddwwdwwd#...",
		".#os#dddddlol#..",
		"..#oollloooo#...",
		"...#ssoooo##....",
	], [ # Portable terminal
		"...########.....",
		"...#lo##ol#.....",
		".#############..",
		"#wlllooooooool#.",
		"#lo###########..",
		"#os#dwwdddddd#..",
		"#os#ddwwddddd#..",
		"#os#dwwddwwwd#..",
		"#so#ddddddddd#..",
		"#soooooossllo#..",
		".############...",
	], [ # Swept crest and solar goggles
		"##...###........",
		"#w###loo##......",
		".#lllloloo##....",
		"..#loooooool#...",
		"##soosooolloo#..",
		".#los##########.",
		"..#o#loww#lww#..",
		".#so#dowl#lw#...",
		"#lo#ssdddddo#...",
		".##soo#www#.....",
		"...##soooo#.....",
	],
]
const JACKETS := [
	[
		".########.",
		"#oowwowwo#",
		"#sowwowws#",
		"#sowwdwwo#",
		"#ssowdwos#",
		".#ssodoo#.",
		"..######..",
	], [
		"..#######.",
		".#oooooo#.",
		".#sssoos#.",
		".#ooodwo#.",
		".#sodwos#.",
		"#sssoooo#.",
		"########..",
	], [
		"##########",
		"#oloooool#",
		"#o#wwww#o#",
		"#os####so#",
		"#ooooollo#",
		"#ss#ww#ss#",
		"##########",
	], [
		".########.",
		".#ooowwo#.",
		"#soowwoo#.",
		"#sswwooo#.",
		".#woooss#.",
		".#oos##o#.",
		"..######..",
	],
]
const GEAR := [
	[ # Loose striped tie
		"..####.....",
		".#olwo##...",
		"#oowoooo###",
		".#woosoosoo",
		"..#osssssss",
		"...########",
	], [ # Two forked ribbons
		"####.......",
		".#loo##....",
		".#oloo###..",
		"#ooossooo##",
		"#####sooooo",
		".....####oo",
		"......##soo",
		"...###oooo#",
		".##oloo###.",
		"#looo##....",
		".#os#......",
		"####.......",
	], [ # Charge pack
		"..####.....",
		"..#ll#.....",
		"########...",
		"#lloooo##..",
		"#o####so#..",
		"#olooolo#..",
		"#o####so#..",
		"#oloooso#..",
		"#o####so#..",
		"#oloooso#..",
		"#ssssss#...",
		".#######...",
	], [ # Folding wing
		"##.........",
		"#l##.......",
		"#loo##.....",
		".#looo#....",
		"..#oooo#...",
		"...##soo##.",
		"##...#ooo##",
		"#lo###osso#",
		".#loooossoo",
		"..#oosssooo",
		"...##ooss##",
		".....####..",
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
const IDLE_HAND := [Vector2(6, -6), Vector2(7, -8), Vector2(6, -5), Vector2(6, -6)]
const WIN_HAND := [Vector2(-9, -14), Vector2(-9, -13), Vector2(-9, -15), Vector2(-5, -6)]
static var _heads: Dictionary[int, ImageTexture] = {}
static var _jackets: Dictionary[int, ImageTexture] = {}
static var _gear: Dictionary[int, ImageTexture] = {}
static var _forms: Dictionary[int, ImageTexture] = {}


func _stitch(rows: Array, suit: Color, shade: Color) -> ImageTexture:
	var palette := {
		"#": INK, "d": VISOR, "s": shade, "o": suit, "l": suit.lightened(0.55), "w": PAPER, "g": GOLD,
	}
	var sheet := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			if row[x] != ".":
				sheet.set_pixel(x, y, palette[row[x]])
	return ImageTexture.create_from_image(sheet)


func worker(at: Vector2, id: int, family: int, direction: float, pose: Pose, zoom := 2, flash := false, aim := Vector2.RIGHT) -> void:
	var suit: Color = PAPER if flash else PAINT[id]
	var shade: Color = MUTED if flash else SUIT_SHADE[id]
	var trim: Color = FAMILY_INK[family] if family else suit
	var key := id + (4 if flash else 0)
	if not _heads.has(key):
		_heads[key] = _stitch(HEADS[id], suit, shade)
		_jackets[key] = _stitch(JACKETS[id], suit, shade)
	if not _gear.has(id):
		_gear[id] = _stitch(GEAR[id], PAINT[id], SUIT_SHADE[id])

	var wide := 1 if id == 1 or id == 3 else 0
	var heavy := id == 2
	var lean := Vector2(1, 1) if id == 1 else Vector2.ZERO
	var rear := Vector2(-4 if id == 0 else -5, 0)
	var toe := Vector2(3 + wide, 0)
	var far_hand := Vector2(-4 if heavy else -5, -5)
	var glove: Vector2 = IDLE_HAND[id]
	var swing := 0
	match pose:
		Pose.STRIDE:
			lean = Vector2(1 + wide, 1 if id == 1 else 0)
			rear = Vector2(-6 - wide, -2 if wide else -1)
			toe = Vector2(5 + wide, 0)
			far_hand = Vector2(-4 if heavy else -6, -6)
			glove = Vector2(7 + wide, -8)
			swing = -2
		Pose.PASS:
			lean = Vector2(1 + wide, 2 if id == 1 else 1)
			rear = Vector2(-4, -2)
			toe = Vector2(1, 0)
			far_hand = Vector2(-4 - wide, -5)
			glove = Vector2(2 + wide, -5)
			swing = 1
		Pose.LEAP, Pose.AIR_CAST:
			lean = Vector2(0, -1)
			rear = Vector2(-5, -3)
			toe = Vector2(3, 0)
			far_hand = Vector2(-5, -6)
			glove = Vector2(8, -12)
			if id == 1:
				rear = Vector2(-2, -1)
				toe = Vector2(6, -3)
				glove = Vector2(5, -8)
			elif heavy:
				rear = Vector2(-5, -1)
				toe = Vector2(4, -1)
			elif id == 3:
				rear = Vector2(-4, 0)
				toe = Vector2(5, -2)
				glove = Vector2(8, -14)
			swing = -2
		Pose.RUSH:
			lean = Vector2(3, 2)
			rear = Vector2(-7, -2)
			toe = Vector2(-3, 0)
			far_hand = Vector2(-4, -5)
			glove = Vector2(-2, -7) if id == 1 else Vector2(9, -6)
			swing = -3
		Pose.CAST:
			lean = Vector2(1, 1)
			rear.x -= 1
			far_hand = Vector2(-4 if heavy else -6, -6)
			swing = -1
		Pose.CLING:
			# Face into the rail. Its center is 13 screen pixels from the feet.
			lean = Vector2(-2, 0)
			rear = Vector2(-1, 0)
			toe = Vector2(3, -2)
			far_hand = Vector2(5, -9)
			glove = Vector2(6, -15)
			swing = 2
		Pose.SLIDE:
			lean = Vector2(-1, 3)
			rear = Vector2(-2, 0)
			toe = Vector2(7, 0)
			far_hand = Vector2(-7, -3)
			glove = Vector2(4, -5)
			swing = -2
		Pose.WIN:
			lean = Vector2(0, -1)
			far_hand = WIN_HAND[id]
			glove = Vector2(8, -7)
			if id == 3:
				rear.y = -2
			swing = 2
	var palm := Vector2.ZERO
	if pose == Pose.CAST or pose == Pose.AIR_CAST:
		palm = Vector2(absf(aim.x), aim.y)
		glove = Vector2(7 + palm.x * 2, -7 + palm.y * (9 if palm.y < 0 else 4)).round()

	draw_set_transform(at.round(), 0, Vector2(zoom * direction, zoom))
	var body := (lean * 0.5).round()
	var pin := Vector2(clampf(body.x - 4, -4, -3), body.y - 9)
	_back_gear(id, pin, swing, pose in [Pose.LEAP, Pose.AIR_CAST, Pose.WIN])
	_joint(body + Vector2(-2, -5), rear + Vector2(0, -3), shade)
	_joint(body + Vector2(2, -5), toe + Vector2(0, -3), shade)
	_boot(rear, shade, suit, heavy)
	_boot(toe, suit, PAPER, heavy)
	_joint(body + Vector2(-3, -7), far_hand, shade)
	_joint(body + Vector2(3, -7), glove, suit)
	draw_texture(_jackets[key], body + Vector2(-5, -10))
	_glove(far_hand, suit, shade, heavy)
	draw_texture(_heads[key], lean + Vector2(-7, -18))
	if pose == Pose.WIN:
		_celebrate(id, lean, far_hand, suit)
	if family:
		if not _forms.has(family):
			_forms[family] = _stitch(FORMS[family], trim, trim.darkened(0.46))
		# Ride the brow without crossing the dash meter above a jumping fighter.
		draw_texture(_forms[family], Vector2(lean.x - 8, maxf(lean.y, 0) - 20))
		box(body.x, body.y - 6, 2, 2, trim)
	if glove.y < -10:
		box(glove.x - 1, glove.y + 2, 4, -glove.y - 7, INK)
		box(glove.x, glove.y + 2, 2, -glove.y - 9, shade)
		box(glove.x - 1, -8, 3, 2, shade)
	_glove(glove, trim, shade, heavy, palm.round())
	if id == 0 and pose == Pose.IDLE:
		_coffee(glove, suit)
	draw_set_transform(Vector2.ZERO)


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
	box(lean.x - 2, y, 7, 3, VISOR)
	for x: int in [-2, 2]:
		box(lean.x + x, y + 1, 1, 1, PAPER)
		box(lean.x + x + 1, y, 1, 1, PAPER)
		box(lean.x + x + 2, y + 1, 1, 1, PAPER)


func _back_gear(id: int, pin: Vector2, swing: int, spread: bool) -> void:
	var gear := _gear[id]
	match id:
		0:
			_fold(gear, pin - Vector2(9, 3), 0, swing)
		1:
			_fold(gear, pin - Vector2(9, 6), 0, swing)
			_fold(gear, pin - Vector2(9, 0), 6, swing - signi(swing))
		2:
			# A rigid cell compresses on its slide rather than fluttering.
			var drop := clampi(swing, -1, 1)
			box(pin.x - 5, pin.y, 6, 5, INK)
			box(pin.x - 4, pin.y + 1, 4, 3, SUIT_SHADE[id])
			draw_texture(gear, pin + Vector2(-9, -5 + drop))
		3:
			_fold(gear, pin - Vector2(9, 7), 0, -3 if spread else maxi(swing, -1))
			_fold(gear, pin - Vector2(9, 1), 6, 1 if spread else swing)


# Bend the outer strips, keeping the last stitch pinned to the shoulder.
func _fold(gear: ImageTexture, corner: Vector2, row: int, swing: int) -> void:
	var width := gear.get_width()
	for x: int in range(0, width, 2):
		var strip := Rect2(x, row, mini(2, width - x), 6)
		var rise := roundf(swing * (1.0 - float(x) / (width - 1)))
		draw_texture_rect_region(gear, Rect2(corner + Vector2(x, rise), strip.size), strip)


func _boot(foot: Vector2, color: Color, sole: Color, heavy: bool) -> void:
	var x := foot.x
	var y := foot.y
	var width := 7 if heavy else 6
	box(x - 2, y - 5, width - 2, 4, INK)
	box(x - 2, y - 3, width, 3, INK)
	box(x - 1, y - 4, width - 4, 2, color)
	box(x - 1, y - 2, width - 2, 1, sole)


func _joint(root: Vector2, tip: Vector2, shade: Color) -> void:
	var joint := root.lerp(tip, 0.5).round()
	box(joint.x - 2, joint.y - 2, 5, 5, INK)
	box(joint.x - 1, joint.y - 1, 3, 3, shade)


func _glove(at: Vector2, color: Color, shade: Color, heavy: bool, face := Vector2.ZERO) -> void:
	var size := 6 if heavy else 5
	box(at.x + 3 - size, at.y + 3 - size, size, size, INK)
	box(at.x + 4 - size, at.y + 4 - size, size - 2, size - 2, color)
	if face == Vector2.ZERO:
		box(at.x - 1, at.y + 4 - size, 3, 1, PAPER)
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
	box(at.x, at.y - 3, 2, 2, suit)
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
