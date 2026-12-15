extends "res://game/ink.gd"

const Powers = preload("res://game/powers.gd")
const Family = Powers.Family

enum Pose { IDLE, STRIDE, PASS, LEAP, RUSH, CAST, AIR_CAST }


func worker(at: Vector2, id: int, family: int, direction: float, pose: Pose, zoom := 2, flash := false) -> void:
	var suit: Color = PAPER if flash else PAINT[id]
	var shade := suit.darkened(0.43)
	var light := suit.lightened(0.45)
	var trim: Color = FAMILY_INK[family] if family else suit
	var casting := pose in [Pose.CAST, Pose.AIR_CAST]
	var bend := 1 if casting or pose in [Pose.PASS, Pose.RUSH] else 0
	draw_set_transform(at.round(), 0, Vector2(zoom * direction, zoom))
	_back_gear(id, bend)
	var spread := 3 if pose == Pose.STRIDE else 1
	var foot := -4 if pose in [Pose.LEAP, Pose.AIR_CAST] else -2
	box(-4 - spread, foot - 3, 5, 5, INK)
	box(-3 - spread, foot - 1, 3, 2, shade)
	box(-4 - spread, foot + 1, 4, 1, light)
	box(spread - 1, -5, 5, 5, INK)
	box(spread, -3, 3, 2, suit)
	box(spread, -1, 5, 1, INK)
	if pose == Pose.RUSH:
		box(-8, -6, 9, 3, shade)
	box(-5, -10, 9, 7, INK)
	box(-4, -9, 7, 5, shade)
	box(-2, -8, 5, 3, Color("243151"))
	box(0, -8, 2, 3, light)
	box(-4, -5, 7, 1, suit)
	box(-6, -9 + bend, 4, 5, INK)
	box(-6, -8 + bend, 3, 2, trim)
	var glove := 7 if casting else 4
	box(2, -8, glove, 4, INK)
	box(glove - 1, -9, 4, 5, INK)
	box(glove - 1, -8, 3, 3, trim)
	box(glove, -8, 2, 1, PAPER)
	# Chunky helmet, dark faceplate and an offset visor indicate facing.
	box(-5 + bend, -15 + bend, 10, 7, INK)
	box(-4 + bend, -16 + bend, 8, 9, INK)
	box(-4 + bend, -14 + bend, 9, 5, shade)
	box(-3 + bend, -15 + bend, 7, 3, suit)
	box(-3 + bend, -15 + bend, 4, 1, light)
	box(-1 + bend, -13 + bend, 7, 4, INK)
	box(1 + bend, -12 + bend, 5, 2, PAPER)
	box(2 + bend, -11 + bend, 3, 1, light)
	box(-5 + bend, -12 + bend, 3, 3, suit)
	box(-3 + bend, -9 + bend, 7, 1, suit)
	match family:
		Family.SPIN:
			box(-5, -18, 9, 1, trim)
			box(-6, -17, 11, 1, trim.darkened(0.4))
		Family.HYPE:
			box(-5, -14, 2, 5, trim)
			box(-3, -17, 7, 2, trim)
			box(5, -14, 2, 3, trim)
		Family.COMET:
			box(-6, -16, 7, 2, trim)
			box(-4, -17, 3, 1, GOLD)
		Family.SKIP:
			box(-7, -15, 3, 1, trim)
			box(-8, -13, 5, 1, trim)
			box(2, -16, 4, 2, trim)
		Family.BUZZ:
			box(-3, -17, 1, 3, trim)
			box(2, -17, 1, 3, trim)
			box(-5, -18, 2, 2, trim)
			box(3, -18, 2, 2, trim)
		Family.CASH:
			box(-4, -18, 7, 3, INK)
			box(-6, -16, 12, 1, trim)
		Family.ORBIT:
			box(-6, -17, 3, 4, trim)
			box(4, -17, 2, 4, trim)
			box(-2, -17, 4, 2, trim)
		Family.LAG:
			box(-4, -16, 9, 1, trim)
			box(-4, -18, 2, 2, trim)
			box(0, -18, 1, 2, trim)
			box(3, -18, 2, 2, trim)
		_:
			box(-3 + bend, -14 + bend, 8, 1, PAPER)
	draw_set_transform(Vector2.ZERO)


func _back_gear(id: int, bend: int) -> void:
	# Seat silhouettes stay in the pilot's color through transformations and hit flashes.
	var c: Color = PAINT[id]
	var shade := c.darkened(0.4)
	match id:
		0: # Loose tie
			box(-11, -11 + bend, 9, 5, INK)
			box(-12, -10 + bend, 3, 3, INK)
			box(-10, -10 + bend, 7, 3, c)
			box(-11, -9 + bend, 4, 1, PAPER)
			box(-8, -8 + bend, 5, 1, shade)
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
