extends RefCounted

# The light of a sword, in the round: every line that blade.gd draws for somebody's power-ups becomes a beam here. A mesh only
# holds where the middle of the beam is, which way its skin lies from there and how thick it is. What glows, what has the
# colour and what's white inside it are the same mesh three times, each as wide as light.gdshader makes it.

const Blade := preload("res://game/view/blade.gd")
const LIGHT := preload("res://game/view/crew/light.gdshader")

# How long an ordinary beam is.
const REACH := 0.72
const SIDES := 10
# The rings of a round end: how much of the thickness is left there, and how far out they are. The first one closes it. An
# end lies a little flat, because the beam is as long as it is without it.
const ENDS := [Vector2(0.0, 0.55), Vector2(0.5, 0.48), Vector2(0.87, 0.28)]
# How far a corner may stick out, as a share of how thick the beam is.
const SHARPEST := 1.8
# What glows, the colour and the white: how wide they are for a thin beam and for a thick one, as light.gdshader wants it, and
# how much all of them get on top, always and when they're small. An ordinary beam is slimmer than blade.gd says, because a
# fist holds it. A giant one, a ball and a spearhead are as big.
const LAYERS := [
	[Vector3(0.664, 1.29, -0.0407), Vector2(0.057, 0.055), 2.2],
	[Vector3(0.664, 1.29, -0.0407), Vector2(0.0, 0.0237), 0.0],
	[Vector3(0.293, 0.87, -0.0374), Vector2(0.0, 0.0105), 0.0],
]

# The way of a slash hangs behind whoever swings the sword. How wide it is in its middle, as a share of how far the slash gets, how
# wide one is that goes all the way round, how blunt its ends are, and how many pieces it has. There's a white rim, a dark line
# around that, so that it also stands out from the sky, and what's inside it: where they start and end, as a share of how wide it is,
# how much colour is in them and how bright that is, and how strong they are where the light has yet to come, right behind it, and
# where it came from.
const BEHIND := -0.2
const WIDE := 0.50
const RING := 0.14
const BLUNT := 0.7
const PIECES := 12
const BANDS := [
	[-0.09, 0.0, 1.0, 0.42, 0.30, 0.9, 0.7],
	[0.0, 0.16, 0.20, 1.0, 0.70, 1.0, 0.90],
	[0.16, 1.0, 1.0, 1.0, 0.16, 1.0, 0.65],
]
# What's see-through is drawn one after the other. The way of a slash comes after the patches that calm the canyon behind everyone,
# or they'd wash it out, and the light in somebody's hand after that and after everything that's still flat.
const AFTER_CALM := 2
const AFTER_FLAT := 3
# The golden sword as a beam, whoever has it: what glows, the colour and the white. It's much paler than the yellow player's.
const GILT := [Color(1.0, 0.6, 0.08, 0.9), Color("ffe996"), Color.WHITE]
# Whoever winds up for a throw has a light that's fatter by up to this much, for what glows, the colour and the white, and longer by
# up to this share. Most of that comes early, because hardly anybody winds up all the way. Once they have, it flashes: it's this
# much fatter still for a moment.
const CHARGED: Array[float] = [0.13, 0.058, 0.04]
const STRETCHED := 0.65
const EARLY := 0.7
const FLASHES: Array[float] = [0.05, 0.03, 0.075]
# A light that can't cut is solid and as big as ever, but all of it is a step darker: nothing glows, what had the colour is a dark rim,
# and what was white has the colour. How bright those two are and how much wider the inner one is than the white, how bright solid gold
# is then, and how big the pale light and the rays round that still are.
const DULL: Array[float] = [0.25, 0.9, 0.0]
const INNER := 0.014
const DULL_GOLD := 0.45
const HUSHED := 0.5
# How thick a light is says how much is left of its battery: this many times what LAYERS say with one more slash in it, and this many
# times once it's full. For a giant one that's less, because it's fat already. It stays just as long and just as bright, because it
# cuts just as well. The blade of solid gold gets narrower, down to this share.
const THIN := 0.5
const FULL := 1.4
const FULL_GIANT := 1.15
const THIN_GOLD := 0.5
# Pressing Slash much too early makes a light flicker, like a neon tube with a loose contact: how much of it there is in every step of
# that, and how many seconds a step takes. There's always this much of one that cuts, or it would look as if it didn't. What it lights
# up only gets dark once, down to so much of that light, and is back between these two moments. A big light that flickers hurts.
const FLICKER: Array[float] = [0.1, 1.0, 0.0, 0.8, 0.2, 1.0]
const BLINK := 1.0 / 30
const FAINT := 0.4
const DIMS := 0.1
const RETURNS := Vector2(0.06, 0.22)
# What the golden sword is: a beam like everybody's, solid gold, a beam that makes its holder king, or both. Whoever is king has a
# crown on their number and rays round the blade. It's both, and the others are only still there for the address. What a slash with
# solid gold leaves in the air.
enum { BEAM, METAL, CROWNED, ROYAL }
const LOOKS: Array[String] = ["beam", "metal", "crown", "royal"]
const SHEEN := Color("fff2c8")
static var gold := ROYAL
# Metal can't get fatter for a throw. All of it gets bigger, by up to this share, which is about as big as it flies. A glint waits at
# its point, first this big and then that, and once they've wound up all the way it flares up by this much more.
const HEAVIER := 0.3
const GLINTS := Vector3(0.6, 1.4, 1.2)
# It's also darker than light, and nobody may lose sight of whoever is king. So they have a pale light round it, whatever they do with
# it: its tone, how many times as wide as the glow of a beam it is, and how much weaker it gets towards its edge.
const AURA := [Color(1.0, 0.965, 0.86, 0.95), 3.8, 1.6]

static var _made := {}
static var _tips := {}


## Whether the golden sword is metal instead of light.
static func solid() -> bool:
	return gold == METAL or gold == ROYAL


## Whether whoever has it wears a crown.
static func crowned() -> bool:
	return gold == CROWNED or gold == ROYAL


# What can be seen of these power-ups, as one number. Their order matters, because blade.gd shows the newest best. Two swords
# are only the same one twice.
static func key(kit: Array) -> int:
	var all := 0
	for perk: int in kit:
		if perk != Blade.Perk.TWIN:
			all = all * 9 + perk + 1
	return all


# The tip of a sword with these power-ups, from where its light starts.
static func tip(kit: Array) -> Vector3:
	var which := key(kit)
	if not _tips.has(which):
		var most := Vector3.ZERO
		for line: PackedVector3Array in Blade.strokes(kit):
			for point: Vector3 in line:
				if point.x > most.x:
					most = Vector3(point.x, -point.y, 0)
		_tips[which] = most * REACH
	return _tips[which]


# "gap" is how far apart both ends of the hilt are, for a beam at either of them.
static func mesh(kit: Array, gap: float) -> ArrayMesh:
	var which := key(kit)
	if not _made.has(which):
		var lines := Blade.strokes(kit)
		if Blade.Perk.DOUBLE in kit:
			# The lower ones once more, because our hilt is longer than the one in blade.gd. They have to stay the mirror image
			# of the upper ones: turned round instead, two curved ones crossed would be a sign that nobody wants to see.
			lines = lines.slice(0, lines.size() / 2)
			for line: PackedVector3Array in lines.duplicate():
				lines.append(Blade.moved(line, Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(-gap / REACH, 0))))
		_made[which] = _round(lines)
	return _made[which]


# The three of them, from the back to the front.
static func build(ink: Color, kit: Array, gap: float) -> Node3D:
	var made := Node3D.new()
	var inks := _inks(ink)
	for i: int in LAYERS.size():
		var part := MeshInstance3D.new()
		part.material_override = paint(inks[i], LAYERS[i], AFTER_FLAT + i)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		made.add_child(part)
	dress(made, kit, gap)
	kindle(made, thick(kit, 1.0), 1.0, 0.0, 0.0)
	return made


static func _inks(ink: Color) -> Array:
	return [Color(ink, 0.85), _deep(ink), Color.WHITE.lerp(ink, 0.06)]


# Makes a light or the way of a slash golden, or gives it back this colour.
static func gild(light: Node3D, golden: bool, ink: Color) -> void:
	var inks: Array = GILT if golden else _inks(ink)
	if light is MeshInstance3D:
		var trail: Color = SHEEN if golden and solid() else inks[1]
		((light as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"ink", trail)
		return
	for i: int in LAYERS.size():
		((light.get_child(i) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"ink", inks[i])
	var glow := (light.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
	glow.set_shader_parameter(&"fades", LAYERS[0][2])
	if golden and gold == ROYAL:
		glow.set_shader_parameter(&"ink", AURA[0])
		glow.set_shader_parameter(&"fades", AURA[2])


# A deeper shade of the player's colour, because pale green gets lost against the sky.
static func _deep(ink: Color) -> Color:
	return Color.from_hsv(ink.h, minf(1.0, ink.s * 1.25), ink.v * 0.94)


# The way of a slash. route() draws it.
static func wake(ink: Color) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = ImmediateMesh.new()
	made.material_override = paint(_deep(ink), [Vector3.ZERO, Vector2.ZERO, 0.0], AFTER_CALM)
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.visible = false
	return made


# All of the way of a slash at once, so that the first picture of it already says where it goes. It's a crescent, as far out as the
# slash gets, pale where the light has yet to come and bright where it has been. "turn" is where he aims in the picture. All other
# angles count from there to the side the blade comes from, which is the left one if "way" is 1. For every end of a light "cuts"
# has where it is and where it came from, and "left" is how much of all this hasn't faded yet.
static func route(into: ImmediateMesh, place: Transform3D, turn: float, arc: float, way: float, cuts: Array[Vector2], left: float) -> void:
	into.clear_surfaces()
	var ends := minf(arc, PI)
	var stops: Array[float] = []
	for i: int in PIECES + 1:
		stops.append(lerpf(-ends, ends, float(i) / PIECES))
	for cut: Vector2 in cuts:
		for stop: float in [cut.x, cut.y, cut.x + TAU, cut.x - TAU]:
			if absf(stop) < ends:
				stops.append(stop)
	stops.sort()
	into.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	into.surface_set_normal(Vector3.BACK)
	for i: int in range(1, stops.size()):
		if stops[i] - stops[i - 1] < 0.002:
			continue
		# The light that has been here, if any, and the nearest if there are several.
		var light := INF
		for cut: Vector2 in cuts:
			for lap: float in [-TAU, 0.0, TAU]:
				var at := (stops[i] + stops[i - 1]) * 0.5 - lap
				if (at - cut.x) * (at - cut.y) < 0.0 and absf(at - cut.x) < absf(at + lap - light):
					light = cut.x + lap
		for band: Array in BANDS:
			var corners: Array[Vector3] = []
			var tones: Array[Color] = []
			for angle: float in [stops[i - 1], stops[i]]:
				var out := Vector3(cos(turn + way * angle), sin(turn + way * angle), 0)
				var wide := (RING if arc >= PI else WIDE * pow(maxf(0.0, cos(PI * 0.5 * angle / ends)), BLUNT)) * left
				corners.append(place * (out * (1.0 - wide * band[0])))
				corners.append(place * (out * (1.0 - wide * band[1])))
				var strong: float = band[4] if light == INF else lerpf(band[5], band[6], minf(1.0, absf(angle - light) / (2.0 * ends)))
				tones.append(Color(band[2], band[3], 0, strong * left))
			# The shader only draws the far side of things.
			for corner: int in ([0, 2, 1, 1, 2, 3] if way > 0.0 else [0, 1, 2, 2, 1, 3]):
				into.surface_set_color(tones[corner / 2])
				into.surface_add_vertex(corners[corner])
	into.surface_end()


# How many times what LAYERS say a light is thick with this much left of its battery, 0 to 1.
static func thick(kit: Array, left: float) -> float:
	return lerpf(THIN, FULL_GIANT if Blade.Perk.GIANT in kit else FULL, left)


# How much of a light there is so long after somebody has pressed too early.
static func flicker(since: float) -> float:
	var step := int(minf(since / BLINK + 0.01, FLICKER.size()))
	return FLICKER[step] if step < FLICKER.size() else 1.0


# And how much of what falls on everything round it.
static func dip(since: float) -> float:
	return lerpf(DIMS, 1.0, smoothstep(RETURNS.x, RETURNS.y, since))


# Makes a light "by" times as thick as LAYERS say, and its glow "hot" times as wide as it usually is, or turns that off if it's 0,
# because it can't cut. "share" is how far somebody has wound up for a throw, and "flash" how much is left of the flash once they can't
# any further, both 0 to 1.
static func kindle(light: Node3D, by: float, hot: float, share: float, flash: float) -> void:
	for i: int in LAYERS.size():
		var from: Array = LAYERS[i] if hot > 0.0 else LAYERS[mini(i + 1, 2)]
		var more: Vector2 = from[1] * (hot if hot > 0.0 and i == 0 else 1.0)
		if hot <= 0.0 and i == 1:
			more.x += INNER
		more *= by
		more.x += CHARGED[i] * pow(share, EARLY) + FLASHES[i] * flash
		var layer: ShaderMaterial = (light.get_child(i) as MeshInstance3D).material_override
		layer.set_shader_parameter(&"wide", from[0] * by)
		layer.set_shader_parameter(&"more", more)
		layer.set_shader_parameter(&"lit", 1.0 if hot > 0.0 else DULL[i])


static func paint(ink: Color, layer: Array, order: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = LIGHT
	material.render_priority = order
	material.set_shader_parameter(&"ink", ink)
	material.set_shader_parameter(&"wide", layer[0])
	material.set_shader_parameter(&"more", layer[1])
	material.set_shader_parameter(&"fades", layer[2])
	return material


# Gives a light that build() has made the shape of other power-ups.
static func dress(light: Node3D, kit: Array, gap: float) -> void:
	for i: int in LAYERS.size():
		(light.get_child(i) as MeshInstance3D).mesh = mesh(kit, gap)


static func _round(lines: Array[PackedVector3Array]) -> ArrayMesh:
	var middles := PackedVector3Array()
	var ways := PackedVector3Array()
	var skins := PackedFloat32Array()
	var corners := PackedInt32Array()
	var box := AABB()
	for line: PackedVector3Array in lines:
		var first := middles.size()
		var last := line.size() - 1
		for i: int in range(-ENDS.size(), line.size() + ENDS.size()):
			var at := clampi(i, 0, last)
			# blade.gd counts down the screen, and here up is up.
			var spot := Vector3(line[at].x, -line[at].y, 0) * REACH
			var into := _way(line, maxi(at - 1, 0))
			var on := _way(line, mini(at, last - 1))
			var along := (into + on).normalized()
			var side := Vector3(-along.y, along.x, 0)
			var mitre := minf(SHARPEST, 1.0 / maxf(0.1, side.dot(Vector3(-on.y, on.x, 0))))
			var wide := 1.0
			var out := 0.0
			if i < 0:
				wide = ENDS[i + ENDS.size()].x
				out = -ENDS[i + ENDS.size()].y
			elif i > last:
				wide = ENDS[last + ENDS.size() - i].x
				out = ENDS[last + ENDS.size() - i].y
			for k: int in SIDES:
				var turn := TAU * k / SIDES
				var way := (side * mitre * cos(turn) + Vector3.BACK * sin(turn)) * wide + along * out
				middles.append(spot)
				ways.append(way.normalized())
				skins.append_array([way.x, way.y, way.z, line[at].z * REACH])
			box = box.merge(AABB(spot, Vector3.ZERO).grow(line[at].z * REACH + 0.12))
		for ring: int in (middles.size() - first) / SIDES - 1:
			for k: int in SIDES:
				var a := first + ring * SIDES + k
				var b := first + ring * SIDES + (k + 1) % SIDES
				corners.append_array([a, a + SIDES, b, b, a + SIDES, b + SIDES])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = middles
	arrays[Mesh.ARRAY_NORMAL] = ways
	arrays[Mesh.ARRAY_CUSTOM0] = skins
	arrays[Mesh.ARRAY_INDEX] = corners
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	made.custom_aabb = box
	return made


# Which way a line goes from this point to the next.
static func _way(line: PackedVector3Array, i: int) -> Vector3:
	var step := line[i + 1] - line[i]
	return Vector3(step.x, -step.y, 0).normalized()
