extends RefCounted

const Ink = preload("res://game/ink.gd")

const SIZE := 25
const READY := 8
const ENAMEL := {"t": Color.WHITE, "v": Color("aeabdf")}
const INKS := {
	"#": Ink.INK, "s": Color("29203b"), "m": Color("533b62"), "b": Color("8878a5"), "h": Ink.PAPER,
	"p": Color("fff1bc"), "o": Color("edaa79"), "r": Ink.ROSE,
	"1": Ink.PAINT[0], "2": Ink.PAINT[1], "3": Ink.PAINT[2], "4": Ink.PAINT[3],
}

# Top-down cuts, back to front, with depth foreshortened to five rows.
const FOOT := [
	"..mmmmmmmmmmmmmmmmm..",
	"..bmm###########bmm..",
	"..bmm##bbbbbbb##bmm..",
	".vmmmmmmmmmmmmmmmmms.",
	".sssssssssssssssssss.",
]
const JAW := [
	"..sssssssssssssssss..",
	".bbbbbbbbbbbbbbbbbbb.",
	"hhttttttttttttttttttv",
	"htttttttttttttttttttv",
	".vmmmmmmmmmmmmmmmmms.",
]
const CASE := [
	"...vvvvvvvvvvvvvvv...",
	"..ttttttttttttttttm..",
	".tttttttttttttttttvm.",
	".tvvvvvvvvvvvvvvvvms.",
	"..vttmmmmmmmmmmmvmms.",
]
const DIAL := [
	"..hhhtt..",
	".hpppppt#",
	"tpp#ppppv",
	"tpp#ppppv",
	"tppprpppv",
	"vppppppov",
	"voppppo#.",
	".vooom#..",
	"..smm#...",
]
const UNLIT := [
	"..bbtbb..",
	".bvsssss#",
	"vvsb####m",
	"vs#b####m",
	"t###r###v",
	"v#######m",
	"m######s.",
	".msssss..",
	"..smms...",
]
const CARD := [
	"ppppppp...",
	"p#pppppo..",
	"ppprrrrro.",
	"p#ppppppo.",
	"pppbbbppo.",
]

static var _sheet: ImageTexture


static func paint(canvas: CanvasItem, center: Vector2, tint: Color, charge: float, clock: float, zoom: int = 2) -> void:
	if not _sheet:
		_bake()
	var frame := floori(clampf(charge, 0, 1) * READY)
	if frame == READY and fposmod(clock, 1.0) > 0.88:
		frame += 1
	var size := Vector2.ONE * SIZE * zoom
	var dest := Rect2((center - size * 0.5).round(), size)
	var src := Rect2(frame * SIZE, 0, SIZE, SIZE)
	canvas.draw_texture_rect_region(_sheet, dest, src)
	src.position.y = SIZE
	canvas.draw_texture_rect_region(_sheet, dest, src, tint)


static func _stamp(tile: PackedStringArray, x: int, y: int, rows: Array) -> void:
	for row: String in rows:
		for i: int in row.length():
			if row[i] != ".":
				tile[y * SIZE + x + i] = row[i]
		y += 1


static func _stack(tile: PackedStringArray, frame: int) -> void:
	var ready := frame >= READY
	var pull := 0 if ready else frame
	var squeeze := floori(pull / 3.0)
	_stamp(tile, 2, 19, FOOT)
	_stamp(tile, 2, 17 - squeeze, JAW)
	for y: int in range(18, 20 - squeeze):
		_stamp(tile, 4, y, ["v##11#22#33#44##m" if ready else "v##bb#bb#bb#bb##m"])
	for z: int in range(6, 15):
		_stamp(tile, 2, 19 - z, CASE)
	for y: int in range(8, 17):
		_stamp(tile, 6, y, ["ts#########st#s"])
	_stamp(tile, 6, 17, ["vtttttttttttv"])
	_stamp(tile, 10, 4, [".tttttttttv.", "v##########m"])
	if ready:
		_stamp(tile, 11, 1 + frame - READY, CARD)
	_stamp(tile, 10, 6, ["m##########m", "hhttttttttvm"])
	_stamp(tile, 19, 7 + pull, ["..hh.", "ttrrr", "vtrrr", ".#mm."])
	_stamp(tile, 1, 2, DIAL if ready else UNLIT)
	var hand := Vector2.from_angle(lerpf(PI / 2, -PI / 6 + TAU, minf(frame / float(READY), 1.0)))
	for r: int in [1, 2, 3]:
		var p := Vector2i(5, 6) + Vector2i((hand * r).round())
		tile[p.y * SIZE + p.x] = "#" if ready else "t"


static func _bake() -> void:
	# Separate the enamel from the fixed inks so even a changing tint can reuse the bake.
	var sheet := Image.create((READY + 2) * SIZE, 2 * SIZE, false, Image.FORMAT_RGBA8)
	for frame: int in READY + 2:
		_bake_frame(sheet, frame)
	_sheet = ImageTexture.create_from_image(sheet)


static func _bake_frame(sheet: Image, frame: int) -> void:
	var tile := PackedStringArray()
	tile.resize(SIZE * SIZE)
	_stack(tile, frame)
	var left := frame * SIZE
	for y: int in range(1, SIZE - 1):
		for x: int in range(1, SIZE - 1):
			var index := y * SIZE + x
			var mark := tile[index]
			if mark.is_empty():
				continue
			if ENAMEL.has(mark):
				sheet.set_pixel(left + x, y + SIZE, ENAMEL[mark])
			else:
				sheet.set_pixel(left + x, y, INKS[mark])
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if tile[index + d.x + d.y * SIZE].is_empty():
					sheet.set_pixel(left + x + d.x, y + d.y, Ink.INK)
