extends "res://tests/drive.gd"
## Looks for stages where two who stand on the ledge in the middle still stand next to each other when the canyon has rolled onto its
## side: --from=100 --to=150. Only the rock is looked at, nothing is played.

const Arena = preload("res://game/arena.gd")
const Rules = preload("res://game/rules.gd")
const LEFT := 528
const RIGHT := 624

var first := 100
var last := 110


func _takes(arg: String) -> bool:
	var value := arg.get_slice("=", 1).to_int()
	match arg.get_slice("=", 0):
		"--from": first = value
		"--to": last = value
		_: return false
	return true


# How high the ground below a place is, or -1 if somebody there would be inside of it or if there's none for a while.
func _floor(ground: Object, x: int, from: int) -> int:
	if ground.hits(Rect2(x - 8, from - 34, 16, 32)):
		return -1
	for y: int in range(from, from + 120, 8):
		if ground.hits(Rect2(x - 6, y, 12, 8)):
			return y
	return -1


func _run() -> void:
	if not _parse():
		quit(2)
		return
	for number: int in range(first, last):
		var arena := Arena.new(number, 4, options)
		var here := arena.ground
		for y: int in range(296, 408, 8):
			if _floor(here, LEFT, y) != y or _floor(here, RIGHT, y) != y or _floor(here, 576, y) != y or here.hits(Rect2(480, y - 150, 190, 140)):
				continue
			var there: Object = arena.other_side(Rules.World.ROLL).ground
			var left := _floor(there, LEFT, y)
			var right := _floor(there, RIGHT, y)
			if left < 0 or right < 0 or absi(left - right) > 8:
				break
			var gap := 0
			for x: int in range(LEFT, RIGHT, 8):
				if absi(_floor(there, x, y) - left) > 8:
					gap += 8
			var head := 0
			while head < 300 and not there.hits(Rect2(LEFT, left - 8 - head, RIGHT - LEFT, 6)):
				head += 8
			var ends := [LEFT, RIGHT]
			for side: int in 2:
				while ends[side] > 300 and ends[side] < 900 and absi(_floor(there, ends[side], y) - left) <= 8:
					ends[side] += 8 if side else -8
			print(JSON.stringify({"seed":number, "night":arena.night, "shape":int(arena.shape), "ledge":y, "after":left, "ends":ends, "gap":gap, "head":head, "tipped":there.tipped}))
			break
		arena.close()
	quit()
