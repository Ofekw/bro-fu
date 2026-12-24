extends Node2D
## The ground, drawn flat: layered canyon rock with a pale crust wherever there is air above it.
## One texel per cell, blended and cut at half, so edges sit on the cells that stop you.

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
varying vec2 world;

void vertex() {
	world = VERTEX;
}

float rock(vec2 offset) {
	return texture(cells, (world + offset - origin) / extent).r;
}

float inside(float amount) {
	return clamp((amount - 0.5) / max(fwidth(amount), 0.001) + 0.5, 0.0, 1.0);
}

float zigzag(float t) {
	return abs(fract(t) - 0.5) * 2.0;
}

void fragment() {
	vec2 at = (world - origin) / extent;
	vec2 cell = texture(cells, at).rg;
	float material = 3.0 * cell.g / max(cell.r, 0.001);

	// Bands sag and kink across the map, and meet themselves at every seam.
	float sag = zigzag(at.x * 3.0) * 13.0 + zigzag(at.x * 8.0 + 0.3) * 7.0;
	vec3 color = texture(bands, vec2(0.5, at.y + sag / extent.y)).rgb;

	// Flat facets, tiled a whole number of times.
	vec2 tiles = floor(extent / 38.0);
	vec2 tile = floor(at * tiles);
	vec2 corner = fract(at * tiles);
	corner.x = mod(tile.x + tile.y, 2.0) > 0.5 ? 1.0 - corner.x : corner.x;
	float half_tile = step(1.0, corner.x + corner.y);
	float facet = fract(sin(dot(tile + half_tile * 0.37, vec2(12.9898, 78.233))) * 43758.5453);

	float tough = smoothstep(1.4, 1.6, material);
	float base = smoothstep(2.4, 2.6, material);
	color = mix(color, hard.rgb, tough * 0.62);
	float hatch = step(0.72, fract((world.x + world.y) / 16.0));
	color = mix(color, mix(bed.rgb, rim.rgb, hatch * 0.34), base);
	color *= 0.86 + facet * 0.2;

	// Deep rock sinks back. Faces towards the sun, up and to the right, come forward.
	float depth = min(min(rock(vec2(26.0, 0.0)), rock(vec2(-26.0, 0.0))), min(rock(vec2(0.0, -26.0)), rock(vec2(0.0, 26.0))));
	color = mix(color, shade.rgb, 0.2 * depth);
	color = mix(shade.rgb, color, 0.35 + 0.65 * inside(rock(vec2(-6.0, 9.0))));
	color = mix(crust.rgb, color, 0.45 + 0.55 * inside(rock(vec2(5.0, 0.0))));
	color = mix(mix(crust.rgb, rim.rgb, base), color, inside(rock(vec2(0.0, -8.0))));

	float body = inside(cell.r);
	COLOR = vec4(mix(ink.rgb, color, body), max(body, smoothstep(0.08, 0.22, cell.r)));
}
"

var ground: Ground
var _paint := ShaderMaterial.new()
var _texels := PackedByteArray()
var _cells: ImageTexture
var _strata: Image


func _ready() -> void:
	show_behind_parent = true
	_paint.shader = Shader.new()
	_paint.shader.code = CODE
	material = _paint


# Follow the current map and any holes since the last call.
func tick(arena: Arena) -> void:
	if not visible:
		return
	var latest := arena.ground if arena else null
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
	_cells.update(Image.create_from_data(ground.columns, ground.rows, false, Image.FORMAT_RG8, _texels))


func _dress(arena: Arena) -> void:
	var extent := Vector2(ground.columns, ground.rows) * Ground.CELL
	_texels.resize(ground.columns * ground.rows * 2)
	_copy(Rect2i(0, 0, ground.columns, ground.rows))
	ground.changes.clear()
	_cells = ImageTexture.create_from_image(
		Image.create_from_data(ground.columns, ground.rows, false, Image.FORMAT_RG8, _texels))
	_strata = _layers(arena.map_seed, int(extent.y), arena.night)
	_paint.set_shader_parameter(&"cells", _cells)
	_paint.set_shader_parameter(&"bands", ImageTexture.create_from_image(_strata))
	_paint.set_shader_parameter(&"origin", ground.origin)
	_paint.set_shader_parameter(&"extent", extent)
	_paint.set_shader_parameter(&"crust", Look.NEON_PINK if arena.night else Look.CREAM)
	_paint.set_shader_parameter(&"shade", Look.INK if arena.night else Look.PLUM)
	_paint.set_shader_parameter(&"hard", Look.COBALT if arena.night else Look.VIOLET)
	_paint.set_shader_parameter(&"bed", Look.NAVY)
	_paint.set_shader_parameter(&"rim", Look.NEON_CYAN)
	_paint.set_shader_parameter(&"ink", Look.INK)


func _copy(area: Rect2i) -> void:
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			var index := row * ground.columns + column
			var material_here := ground.cells[index]
			_texels[index * 2] = 255 if material_here else 0
			_texels[index * 2 + 1] = material_here * 85


# One row per pixel of height, so a layer keeps its colour all the way across the map.
func _layers(key: int, height: int, night: bool) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = key ^ 0x57A7A
	var stops := [Look.ORANGE, Look.MAGENTA, Look.BUTTER, Look.MAGENTA.lerp(Look.PLUM, 0.4), Look.ORANGE, Look.TEAL]
	var image := Image.create(1, height, false, Image.FORMAT_RGB8)
	var y := 0
	var band := rng.randi_range(0, stops.size() - 1)
	while y < height:
		var thick := rng.randi_range(11, 34)
		var color: Color = stops[band]
		var seam: Color = [Look.NEON_PINK, Look.NEON_CYAN, Look.NEON_AMBER][band % 3]
		for row: int in range(y, mini(y + thick, height)):
			var tone := color
			if night:
				tone = seam if row < y + 2 else color.lerp(Look.NIGHT_ROCK, 0.78)
			image.set_pixel(0, row, tone)
		y += thick
		band = (band + rng.randi_range(1, stops.size() - 2)) % stops.size()
	return image


# The layer at a point, for the rubble that flies out of it.
func color_at(point: Vector2) -> Color:
	if not _strata:
		return Look.ORANGE
	return _strata.get_pixel(0, posmod(int(point.y - ground.origin.y), _strata.get_height()))


func _draw() -> void:
	if ground:
		var extent := Vector2(ground.columns, ground.rows) * Ground.CELL
		draw_rect(Rect2(ground.origin - extent, extent * 3), Color.WHITE)
