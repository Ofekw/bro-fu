extends Node2D

const INK := Color("080916")
const PAPER := Color("f0f7ff")
const MUTED := Color("96a6c1")
const GOLD := Color("ffd15a")
const LIME := Color("d1ff68")
const MINT := Color("4dfbd6")
const ROSE := Color("ff5c80")
const CRATE := Color("82efff")
const VIOLET := Color("d8a1ff")
# Each player's color, taken from the body of their 3D fighter.
const PAINT := [Color("4dfa9c"), Color("ff2c62"), Color("2fa2ff"), Color("ffcc18")]
const FAMILY_INK := [PAPER, Color("ffda55"), Color("f87df9"), Color("ff9559"), Color("51edec"),
	Color("cdff65"), Color("80fbc2"), Color("92a2ff"), Color("ff709b")]
const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const MID := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
# Side 0 is P1 and P3 in cool colors; side 1 is P2 and P4 in warm ones.
const TEAM := ["MOON", "SUN"]

# A tiny bespoke alphabet. Five columns per glyph, seven rows.
const GLYPHS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!?-+:/<>.[]'|#=,()Ñ"
const ROWS := [
	"0e11111f111111", "1e11111e11111e", "0f10101010100f", "1e11111111111e",
	"1f10101e10101f", "1f10101e101010", "0f10101311110f", "1111111f111111",
	"1f04040404041f", "0702020202120c", "11121418141211", "1010101010101f",
	"111b1515111111", "11191915131311", "0e11111111110e", "1e11111e101010",
	"0e11111115120d", "1e11111e141211", "0f10100e01011e", "1f040404040404",
	"1111111111110e", "11111111110a04", "1111111515150a", "11110a040a1111",
	"11110a04040404", "1f01020408101f", "0e11131519110e", "040c040404040e",
	"1e01010e10101f", "1e01010601011e", "021212121f0202", "1f10101e01011e",
	"0e10101e11110e", "1f010204040404", "0e11110e11110e", "0e11110f01010e",
	"04040404040004", "0e110106040004", "0000001f000000", "0004041f040400",
	"00040000000400", "01010204081010", "01020408040201", "10080402040810",
	"00000000000606", "0e08080808080e", "0e02020202020e", "04040800000000",
	"04040404040404", "000a1f0a1f0a00", "00001f001f0000", "00000000040408",
	"02040808080402", "08040202020408", "0e001119151311",
]

static var _letters: ImageTexture
static var _glow: ImageTexture


func _init() -> void:
	if _letters:
		return
	var sheet := Image.create(GLYPHS.length() * 6, 8, false, Image.FORMAT_RGBA8)
	for i: int in GLYPHS.length():
		for y: int in 7:
			var mask := String(ROWS[i]).substr(y * 2, 2).hex_to_int()
			for x: int in 5:
				if mask & (16 >> x):
					sheet.set_pixel(i * 6 + x, y, Color.WHITE)
	_letters = ImageTexture.create_from_image(sheet)
	var disc := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y: int in 128:
		for x: int in 128:
			var k := maxf(0, 1.0 - Vector2(x - 64, y - 64).length() / 64.0)
			disc.set_pixel(x, y, Color(1.0, 1.0, 1.0, k * k))
	_glow = ImageTexture.create_from_image(disc)


func box(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(roundf(x), roundf(y), roundf(w), roundf(h)), color)


func halo(point: Vector2, radius: float, color: Color) -> void:
	var size := Vector2.ONE * radius
	draw_texture_rect(_glow, Rect2(point - size, size * 2), false, color)


func plate(x: float, y: float, w: float, h: float, c: Color, cut := 6.0) -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(x, y + cut), Vector2(x + cut, y), Vector2(x + w, y),
		Vector2(x + w, y + h - cut), Vector2(x + w - cut, y + h), Vector2(x, y + h),
	]), c)


func text(line: String, x: float, y: float, size: int, color: Color, align := LEFT) -> void:
	var width := (line.length() * 6 - 1) * size
	if align == MID:
		x -= width * 0.5
	elif align == RIGHT:
		x -= width
	var rect := Rect2(roundf(x), roundf(y), size * 5, size * 7)
	for letter: String in line:
		var glyph := GLYPHS.find(letter)
		if glyph >= 0:
			draw_texture_rect_region(_letters, rect, Rect2(glyph * 6, 0, 5, 7), color)
		rect.position.x += size * 6


func ring(point: Vector2, radius: float, color: Color, width := 2.0) -> void:
	draw_arc(point, radius, 0, TAU, 24, color, width)


func kite(at: Vector2, r: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0),
	]), color)


func cross_at(point: Vector2, r: float, c: Color) -> void:
	box(point.x - r, point.y - 1, r * 2, 2, c)
	box(point.x - 1, point.y - r, 2, r * 2, c)


func shield_badge(at: Vector2, color: Color) -> void:
	box(at.x - 9, at.y - 8, 18, 10, color)
	for i: int in 4:
		box(at.x - 7 + i * 2, at.y + 2 + i * 2, 14 - i * 4, 2, color)
	box(at.x - 6, at.y - 5, 12, 6, INK)
	box(at.x - 4, at.y + 1, 8, 2, INK)
	box(at.x - 2, at.y + 3, 4, 2, INK)
	box(at.x - 1, at.y - 5, 5, 6, color)


# Leave a wider punch between groups of three, even when the rack is empty.
static func cell_span(count: int) -> int:
	return 10 + (count - 1) * 14 + floori((count - 1) / 3.0) * 4


func cells(left: Vector2, capacity: int, loaded: int, tint: Color, refill := false) -> void:
	for i: int in capacity:
		var x := left.x + cell_span(i + 1) - 10
		var y := left.y
		if i >= loaded:
			box(x + 2, y - 8, 6, 3, Color("637299"))
			box(x, y - 5, 10, 14, Color("637299"))
			box(x + 2, y - 3, 6, 10, INK)
			continue
		var fresh := refill and i == loaded - 1
		var color := GOLD if fresh else tint
		box(x + 2, y - 9, 6, 3, PAPER)
		box(x, y - 5, 10, 14, color)
		box(x + 2, y - 4, 2, 9, PAPER)
		box(x, y + 6, 10, 3, color.darkened(0.34))
		if fresh:
			box(x + 1, y, 8, 2, INK)
			box(x + 4, y - 3, 2, 8, INK)


# The nugget everyone chases in Gold Rush.
func envelope(at: Vector2, s := 1) -> Rect2:
	const RIM := [Vector2(-10, 1), Vector2(-7, -6), Vector2(-1, -8), Vector2(6, -7),
		Vector2(11, -1), Vector2(9, 6), Vector2(3, 8), Vector2(-6, 7)]
	var edge := PackedVector2Array()
	for point: Vector2 in RIM:
		edge.append(at + point * s)
	draw_colored_polygon(edge, INK)
	var heart := at + Vector2(1, -1) * s
	for i: int in RIM.size():
		var a: Vector2 = RIM[i] * 0.8
		var b: Vector2 = RIM[(i + 1) % RIM.size()] * 0.8
		var light := 0.5 - 0.5 * (a + b).normalized().dot(Vector2(0.5, 0.86))
		draw_colored_polygon(PackedVector2Array([heart, at + a * s, at + b * s]),
			Color("e88a1c").lerp(Color("fff3a6"), light))
	return Rect2((at - Vector2(11, 8) * s).round(), Vector2(22, 16) * s)


func stop_mark(at: Vector2, gate: bool, color: Color) -> void:
	for side: int in [-1, 1]:
		box(at.x + side * 10 - 2, at.y - 7, 4, 16, color)
		if not gate:
			box(at.x + side * 10 - 3, at.y - 8, 6, 5, color)
	if gate:
		box(at.x - 12, at.y - 9, 24, 3, color)
		for i: int in 3:
			box(at.x - 7 + i * 5, at.y - 6, 4, 4, color)
	else:
		box(at.x - 10, at.y + 6, 20, 3, color)
		box(at.x - 3, at.y - 8, 6, 5, color)
		box(at.x - 4, at.y - 1, 8, 5, color)
