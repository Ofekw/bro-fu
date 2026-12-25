extends Node2D
## The ground, drawn flat: layered canyon rock with a pale crust wherever there is air above it,
## and dark rock at the back of caves. One texel per cell, blended and cut at half, so edges sit
## on the cells that stop you. Layers, facets and hatching stay with the rock when it's tipped onto
## its side. Crust and light don't: they follow the screen.

const Arena = preload("res://game/arena.gd")
const Ground = preload("res://game/ground.gd")
const Look = preload("res://game/view/look.gd")
const CODE := "
shader_type canvas_item;
uniform sampler2D cells : filter_linear, repeat_enable;
uniform sampler2D bands : source_color, filter_linear, repeat_enable;
uniform vec2 origin;
uniform vec2 extent;
uniform vec4 crust : source_color;
uniform vec4 shade : source_color;
uniform vec4 hard : source_color;
uniform vec4 bed : source_color;
uniform vec4 rim : source_color;
uniform vec4 ink : source_color;
uniform vec4 gloom : source_color;
uniform float tipped;
uniform vec2 right = vec2(1.0, 0.0);
varying vec2 world;

void vertex() {
	world = VERTEX;
}

float rock(vec2 offset) {
	vec2 aside = offset.x * right + offset.y * vec2(-right.y, right.x);
	return texture(cells, (world + aside - origin) / extent).r;
}

float inside(float amount) {
	return clamp((amount - 0.5) / max(fwidth(amount), 0.001) + 0.5, 0.0, 1.0);
}

float zigzag(float t) {
	return abs(fract(t) - 0.5) * 2.0;
}

void fragment() {
	vec2 at = (world - origin) / extent;
	vec3 cell = texture(cells, at).rgb;
	float material = 3.0 * cell.g / max(cell.r, 0.001);

	// Where this was before the canyon tipped over.
	vec2 off = (at - 0.5) * extent;
	vec2 level = tipped == 0.0 ? at : 0.5 + vec2(off.y, -off.x) * tipped / extent;

	// Bands sag and kink across the map, and meet themselves at every seam.
	float sag = zigzag(level.x * 3.0) * 4.0 + zigzag(level.x * 8.0 + 0.3) * 2.0 - 3.0;
	vec3 color = texture(bands, vec2(0.5, level.y + sag / extent.y)).rgb;

	// Flat facets, tiled a whole number of times.
	vec2 tiles = floor(extent / 38.0);
	vec2 tile = floor(level * tiles);
	vec2 corner = fract(level * tiles);
	corner.x = mod(tile.x + tile.y, 2.0) > 0.5 ? 1.0 - corner.x : corner.x;
	float half_tile = step(1.0, corner.x + corner.y);
	float facet = fract(sin(dot(tile + half_tile * 0.37, vec2(12.9898, 78.233))) * 43758.5453);

	float tough = smoothstep(1.4, 1.6, material);
	float base = smoothstep(2.4, 2.6, material);
	color = mix(color, hard.rgb, tough);
	float hatch = step(0.72, fract(dot(level, extent) / 16.0));
	color = mix(color, mix(bed.rgb, rim.rgb, hatch * 0.34), base);
	color *= 0.86 + facet * 0.2;
	vec3 wall = mix(gloom.rgb, color, 0.13);

	// Deep rock sinks back. Faces towards the sun, up and to the right, come forward.
	float depth = min(min(rock(vec2(26.0, 0.0)), rock(vec2(-26.0, 0.0))), min(rock(vec2(0.0, -26.0)), rock(vec2(0.0, 26.0))));
	color = mix(color, shade.rgb, 0.2 * depth);
	color = mix(shade.rgb, color, 0.35 + 0.65 * inside(rock(vec2(-6.0, 9.0))));
	color = mix(crust.rgb, color, 0.45 + 0.55 * inside(rock(vec2(5.0, 0.0))));
	color = mix(mix(crust.rgb, rim.rgb, base), color, inside(rock(vec2(0.0, -8.0))));

	// The back of a cave is in the shadow of its roof.
	wall = mix(wall, ink.rgb, 0.55 * inside(rock(vec2(0.0, -11.0))));
	float body = inside(cell.r);
	float back = inside(cell.r + cell.b);
	float edge = smoothstep(0.08, 0.22, cell.r);
	COLOR = vec4(mix(mix(ink.rgb, wall, back * (1.0 - edge)), color, body), max(max(body, edge), back));
}
"

## Only draw the two ends of a side, either side of the square it shares with the one it tips over to.
var ends_only := false
var ground: Ground
var _paint := ShaderMaterial.new()
var _texels := PackedByteArray()
var _cells: ImageTexture
var _strata: Image
# How a map looks from the front: all of it, unless it's turning.
var _card := Transform2D.IDENTITY


func _ready() -> void:
	show_behind_parent = true
	_paint.shader = Shader.new()
	_paint.shader.code = CODE
	material = _paint


# Follow the current map and any holes since the last call. While the rock turns, side is the one
# that shows, and card is how it looks from the front.
func tick(arena: Arena, side: Arena.Slice = null, card := Transform2D.IDENTITY) -> void:
	if not visible:
		return
	if card != _card:
		_card = card
		_paint.set_shader_parameter(&"right", Vector2.from_angle(-card.get_rotation()))
		queue_redraw()
	if arena:
		# Stay on the copy of the map that's in view.
		position.x = arena.lap()
	var latest: Ground = side.ground if side else arena.ground if arena else null
	if latest != ground:
		ground = latest
		queue_redraw()
		if ground:
			_dress(arena)
	if not ground or ground.changes.is_empty():
		return
	for area: Rect2i in ground.changes:
		_copy(area)
	ground.changes.clear()
	_cells.update(Image.create_from_data(ground.columns, ground.rows, false, Image.FORMAT_RGB8, _texels))


func _dress(arena: Arena) -> void:
	var extent := Vector2(ground.columns, ground.rows) * Ground.CELL
	_texels.resize(ground.columns * ground.rows * 3)
	_copy(Rect2i(0, 0, ground.columns, ground.rows))
	ground.changes.clear()
	_cells = ImageTexture.create_from_image(
		Image.create_from_data(ground.columns, ground.rows, false, Image.FORMAT_RGB8, _texels))
	_strata = _layers(arena)
	_paint.set_shader_parameter(&"cells", _cells)
	_paint.set_shader_parameter(&"bands", ImageTexture.create_from_image(_strata))
	_paint.set_shader_parameter(&"origin", ground.origin)
	_paint.set_shader_parameter(&"extent", extent)
	_paint.set_shader_parameter(&"tipped", float(ground.tipped))
	_paint.set_shader_parameter(&"crust", Look.NEON_PINK if arena.night else Look.CREAM)
	_paint.set_shader_parameter(&"shade", Look.INK if arena.night else Look.PLUM)
	_paint.set_shader_parameter(&"hard", Look.COBALT if arena.night else Look.VIOLET)
	_paint.set_shader_parameter(&"bed", Look.NAVY)
	_paint.set_shader_parameter(&"rim", Look.NEON_CYAN)
	_paint.set_shader_parameter(&"ink", Look.INK)
	_paint.set_shader_parameter(&"gloom", Look.INK.darkened(0.45) if arena.night else Look.NAVY.lerp(Look.PLUM, 0.35).darkened(0.3))


func _copy(area: Rect2i) -> void:
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			var index := row * ground.columns + column
			# Rock that has come loose is drawn by itself, because it moves.
			var loose := ground.loose[index]
			var material_here := 0 if loose else ground.cells[index]
			_texels[index * 3] = 255 if material_here else 0
			_texels[index * 3 + 1] = material_here * 85
			_texels[index * 3 + 2] = 0 if material_here or loose or not ground.back[index] else 255


# One row per pixel of height, so a layer keeps its colour all the way across the map. Violet is
# kept for the band that's hard to dig.
func _layers(arena: Arena) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = arena.map_seed ^ 0x57A7A
	var stops := [Look.ORANGE, Look.MAGENTA, Look.BUTTER, Look.MAGENTA.lerp(Look.PLUM, 0.4), Look.ORANGE, Look.TEAL]
	var image := Image.create(1, ground.rows * Ground.CELL, false, Image.FORMAT_RGB8)
	var tint := rng.randi_range(0, stops.size() - 1)
	for band: int in arena.strata.size():
		var top := arena.strata[band] * Ground.CELL
		var end := arena.strata[band + 1] * Ground.CELL if band + 1 < arena.strata.size() else image.get_height()
		var color: Color = Look.VIOLET if band == arena.hard else stops[tint]
		var seam: Color = [Look.NEON_PINK, Look.NEON_CYAN, Look.NEON_AMBER][tint % 3]
		for row: int in range(top, end):
			var tone := color
			if arena.night:
				tone = seam if row < top + 2 else color.lerp(Look.NIGHT_ROCK, 0.78)
			image.set_pixel(0, row, tone)
		tint = (tint + rng.randi_range(1, stops.size() - 2)) % stops.size()
	return image


# The layer at a point, for the rubble that flies out of it.
func color_at(point: Vector2) -> Color:
	if not _strata:
		return Look.ORANGE
	return _strata.get_pixel(0, posmod(int(ground.level(point).y - ground.origin.y), _strata.get_height()))


func _draw() -> void:
	if not ground:
		return
	var extent := Vector2(ground.columns, ground.rows) * Ground.CELL
	var tall := Rect2(ground.origin - Vector2(0, extent.y), Vector2(extent.x, extent.y * 3))
	if _card == Transform2D.IDENTITY:
		# All in one piece, so nothing can show between the copies.
		draw_rect(tall.grow_individual(extent.x, 0, extent.x, 0), Color.WHITE)
		return
	if _card.get_rotation():
		# One loose piece while it tips over, with sky past its corners.
		draw_set_transform_matrix(_card)
		var end := Vector2(ground.wing * Ground.CELL, extent.y) if ends_only else extent
		draw_rect(Rect2(ground.origin, end), Color.WHITE)
		if ends_only:
			draw_rect(Rect2(ground.origin + Vector2(extent.x - end.x, 0), end), Color.WHITE)
		return
	# Each copy turns about its own middle, like doors in a row.
	for copy: int in [-1, 0, 1]:
		draw_set_transform_matrix(Transform2D(0, Vector2(extent.x * copy, 0)) * _card)
		draw_rect(tall, Color.WHITE)
