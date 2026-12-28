extends "res://tests/drive.gd"
## Lists the flat places of maps, so that people can be stood on them: --from=100 --to=150 --count=2.
## Each is [left, right, height of the ground, room above it] in pixels of the map.

const Arena = preload("res://game/arena.gd")

var first := 100
var last := 110
var crowd_size := 2


func _takes(arg: String) -> bool:
	var value := arg.get_slice("=", 1).to_int()
	match arg.get_slice("=", 0):
		"--from": first = value
		"--to": last = value
		"--count": crowd_size = value
		_: return false
	return true


func _run() -> void:
	if not _parse():
		quit(2)
		return
	for number: int in range(first, last):
		var arena := Arena.new(number, crowd_size, options)
		var ground := arena.ground
		var flats: Array[Array] = []
		for y: int in range(int(Arena.TOP) + 8, int(arena.bottom), 8):
			var start := -1
			for x: int in range(0, int(arena.width) + 8, 8):
				var solid := x < arena.width and ground.hits(Rect2(x + 1, y + 1, 6, 6)) and not ground.hits(Rect2(x + 1, y - 7, 6, 6))
				if solid and start < 0:
					start = x
				elif not solid and start >= 0:
					if x - start >= 96:
						var head := 0
						while head < 400 and not ground.hits(Rect2(start + 8, y - 8 - head, x - start - 16, 6)):
							head += 8
						if head >= 72:
							flats.append([start, x, y, head])
					start = -1
		var roofs: Array[Array] = []
		for panel: Arena.Platform in arena.platforms:
			roofs.append([roundi(panel.left()), roundi(panel.right()), roundi(panel.surface(1.0)), int(panel.kind)])
		print(JSON.stringify({"seed":number, "night":arena.night, "shape":int(arena.shape), "width":arena.width, "height":arena.height, "flats":flats, "roofs":roofs,
			"spawns":arena.spawns.map(func(at: Vector2) -> Array: return [roundi(at.x), roundi(at.y)])}))
		arena.close()
	quit()
