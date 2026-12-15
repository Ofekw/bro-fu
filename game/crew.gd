extends "res://game/ink.gd"

const Powers = preload("res://game/powers.gd")
const Family = Powers.Family

enum Pose { IDLE, STRIDE, PASS, LEAP, RUSH, CAST, AIR_CAST }

# One pixel per stitch. The cap, split hood, monitor and swept crest stay
# recognizable under the different shift uniforms.
const HEADS := [
	[
		"....#######.....",
		"...#wlllooo#....",
		"..#looooool##...",
		".#ooss###wwww##.",
		".#so##dddddd###.",
		".#l##ddwwddww#..",
		".#o##ddllddll#..",
		"..#s##dddddd#...",
		"..#ssollloo##...",
		"...##sooos#.....",
		".....#####......",
	], [
		"..##......##....",
		"..#w##..##l#....",
		"..#lo####oo#....",
		".#loolwwlloo#...",
		".#oshhoolosh##..",
		".#so##ddd####...",
		".#ss#dwwddww#...",
		"..#o#ddlddld#...",
		"..#ss#ddwdd#....",
		"...#sollllo#....",
		"....#######.....",
	], [
		"...##....##.....",
		"....#...##......",
		"..###########...",
		".#wwlllooooos#..",
		"#los##########..",
		"#os#ddddddddd#..",
		"#os#dwwddwwdd#..",
		"#ss#dllddlldd#..",
		"#so#ddddddwdd#..",
		".#soooooooss#...",
		"..##########....",
	], [
		".###.....###....",
		"..#l#####ww##...",
		"#..#lllooolo#...",
		"####soooooolo#..",
		".#lloss######...",
		"..#oo##lwddww#..",
		"##so##llldllw#..",
		".#loo#dddddd#...",
		"..#sso##aaa#....",
		"...#ssooos#.....",
		"....######......",
	],
]
static var _heads: Dictionary[int, ImageTexture] = {}


func _helmet(id: int, flash: bool) -> ImageTexture:
	var key := id + (4 if flash else 0)
	if not _heads.has(key):
		var c: Color = PAPER if flash else PAINT[id]
		var palette := {
			"#": INK, "d": Color("211b3b"), "s": c.darkened(0.51), "o": c,
			"l": c.lightened(0.47), "w": PAPER, "h": Color("a42b61"), "a": Color("ff8640"),
		}
		var sheet := Image.create(16, 11, false, Image.FORMAT_RGBA8)
		for y: int in HEADS[id].size():
			var row: String = HEADS[id][y]
			for x: int in row.length():
				if row[x] != ".":
					sheet.set_pixel(x, y, palette[row[x]])
		_heads[key] = ImageTexture.create_from_image(sheet)
	return _heads[key]


func worker(at: Vector2, id: int, family: int, direction: float, pose: Pose, zoom := 2, flash := false, aim := Vector2.RIGHT) -> void:
	var suit: Color = PAPER if flash else PAINT[id]
	var shade := suit.darkened(0.5)
	var light := suit.lightened(0.45)
	var trim: Color = FAMILY_INK[family] if family else suit
	var casting := pose in [Pose.CAST, Pose.AIR_CAST]
	var airborne := pose in [Pose.LEAP, Pose.AIR_CAST]
	var bend := 2 if pose == Pose.RUSH else 1 if casting or pose == Pose.PASS else 0
	draw_set_transform(at.round(), 0, Vector2(zoom * direction, zoom))
	_back_gear(id, -1 if airborne or pose == Pose.STRIDE else bend)
	var stride := 3 if pose == Pose.STRIDE else -1 if pose == Pose.PASS else 1
	var heel := -3 if airborne or pose == Pose.RUSH else -1 if pose == Pose.PASS else 0
	box(-5 - stride, heel - 5, 5, 5, INK)
	box(-4 - stride, heel - 4, 3, 2, shade)
	box(-4 - stride, heel - 2, 4, 1, light)
	box(stride - 1, -5, 6, 5, INK)
	box(stride, -4, 3, 2, suit)
	box(stride, -2, 4, 1, light)
	box(-5, -10, 10, 7, INK)
	box(-4, -9, 8, 4, shade)
	box(-2, -8, 6, 4, Color("302543"))
	box(-2, -8, 5, 2, PAPER)
	box(0, -7, 2, 3, trim)
	box(-7, -9 + bend, 5, 5, INK)
	box(-6, -8 + bend, 3, 3, suit)
	box(-6, -8 + bend, 2, 1, light)
	draw_texture(_helmet(id, flash), Vector2(-7 + bend, -18 + bend))
	if family:
		_uniform(family, trim)
	var glove := Vector2(5, -5)
	if casting:
		glove = Vector2(6 + absf(aim.x) * 3, -7 + aim.y * 6).round()
		box(3, -8, 5, 4, INK)
		box(4, -7, 4, 2, shade)
		box(5, minf(-7, glove.y), 3, absf(glove.y + 7) + 1, suit)
	elif pose == Pose.RUSH:
		glove = Vector2(8, -7)
	elif pose == Pose.STRIDE:
		glove = Vector2(6, -7)
	box(glove.x - 2, glove.y - 2, 5, 5, INK)
	box(glove.x - 1, glove.y - 1, 3, 3, trim)
	box(glove.x, glove.y - 1, 2, 1, PAPER)
	if casting:
		box(glove.x + 1, glove.y, 1, 2, PAPER)
	draw_set_transform(Vector2.ZERO)


func _uniform(family: int, trim: Color) -> void:
	match family:
		Family.SPIN:
			box(-6, -20, 12, 3, INK)
			box(-5, -19, 10, 1, trim)
			box(-3, -20, 6, 1, PAPER)
		Family.HYPE:
			box(-7, -16, 3, 6, trim)
			box(-5, -18, 9, 2, trim)
			box(5, -15, 2, 3, trim)
		Family.COMET:
			box(-7, -18, 9, 2, trim)
			box(-9, -19, 5, 1, GOLD)
			box(-4, -20, 3, 2, PAPER)
		Family.SKIP:
			box(-7, -15, 3, 1, trim)
			box(-8, -13, 5, 1, trim)
			box(2, -16, 4, 2, trim)
		Family.BUZZ:
			for x: int in [-3, 3]:
				box(x, -19, 1, 4, trim)
				box(x - 1, -20, 3, 2, trim)
		Family.CASH:
			box(-4, -20, 8, 4, INK)
			box(-6, -17, 13, 1, trim)
			box(-4, -19, 8, 1, GOLD)
		Family.ORBIT:
			box(-6, -17, 3, 4, trim)
			box(4, -17, 2, 4, trim)
			box(-2, -17, 4, 2, trim)
		Family.LAG:
			box(-4, -17, 10, 2, trim)
			for x: int in [-4, 0, 4]:
				box(x, -19, 2, 2, trim)


func _back_gear(id: int, bend: int) -> void:
	# Seat silhouettes stay in the pilot's color through transformations and hit flashes.
	var c: Color = PAINT[id]
	var shade := c.darkened(0.4)
	match id:
		0: # Loose tie
			box(-10, -11, 9, 5, INK)
			box(-13, -12 + bend, 5, 5, INK)
			box(-12, -11 + bend, 4, 3, c)
			box(-11, -10 + bend, 3, 1, PAPER)
			box(-9, -10, 7, 3, shade)
			box(-9, -10, 6, 1, c)
		1: # Split ribbons
			for i: int in [-1, 1]:
				box(-9, -10 + i * 2, 6, 4, INK)
				box(-12, -10 + i * 4 + bend, 5, 4, INK)
				box(-8, -9 + i * 2, 5, 2, shade)
				box(-9, -9 + i * 3 + bend, 3, 2, c)
				box(-11, -9 + i * 4 + bend, 4, 2, c)
		2: # Battery pack
			box(-11, -13, 8, 11, INK)
			box(-10, -12, 5, 9, shade)
			box(-10, -11, 3, 7, c)
			box(-9, -14, 2, 3, PAPER)
			for i: int in 3:
				box(-10, -10 + 2 * i, 3, 1, INK)
		3: # Swept wing
			for i: int in 3:
				box(-12 + i * 2, -16 + i * 2 + bend, 5, 8, INK)
				box(-11 + i * 2, -15 + i * 2 + bend, 3, 6, shade)
				box(-11 + i * 2, -15 + i * 2 + bend, 2, 4, c)
			box(-11, -15 + bend, 2, 2, PAPER)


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
				box(i * 3 - 7, -h * 0.5, 2, h, color)
		Family.COMET:
			kite(Vector2.ZERO, 8, color)
			cross_at(Vector2.ZERO, 9, PAPER)
		Family.SKIP:
			for i: int in [-7, 0]:
				draw_polyline(PackedVector2Array([Vector2(i, -6), Vector2(i + 6, 0), Vector2(i, 6)]), color, 3)
		Family.BUZZ:
			box(-7, -6, 5, 8, color)
			box(2, -6, 5, 8, color)
			box(-2, 0, 4, 7, PAPER)
		Family.CASH:
			draw_polyline(PackedVector2Array([Vector2(-7, -5), Vector2(0, 6), Vector2(7, -6)]), color, 3)
			box(3, -8, 6, 5, PAPER)
		Family.ORBIT:
			ring(Vector2.ZERO, 6, color)
			box(-2, -2, 4, 4, PAPER)
			box(3, -7, 5, 5, color)
		Family.LAG:
			ring(Vector2.ZERO, 7, color)
			box(-1, -5, 2, 6, PAPER)
			box(0, 0, 5, 2, PAPER)
		_:
			kite(Vector2.ZERO, 6, color)
			box(-2, -2, 4, 4, PAPER)
	draw_set_transform(Vector2.ZERO)
