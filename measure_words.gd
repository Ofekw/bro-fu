extends "res://tests/drive.gd"
# How often the word for a turn hangs over somebody: where it really hangs, and where main had it before. Same arguments as
# tests\drive.gd. Never committed.

const MatchHud = preload("res://game/ui/match_hud.gd")
const Herald = preload("res://game/ui/herald.gd")


class Watch extends Ledger:
	const HALVES := {6: Vector2(184, 36), 7: Vector2(151, 36), 8: Vector2(119, 36)}
	const NAMED := {6: "SWING", 7: "ROLL", 8: "TILT"}
	const FROM := 10
	const UNTIL := 62

	var hud := MatchHud.new()
	# Picks the old place, and never says anything.
	var herald := Herald.new()
	# The real one. It hears everything that happens.
	var built := Herald.new()
	var flat := Herald.Overlay.new()
	var open: Array[Dictionary] = []
	var done: Array[Dictionary] = []

	func tick(frame: int, bout: Series) -> void:
		hud.refresh(1.0 / 60.0, bout, false, false)
		herald._series = bout
		herald._arena = bout.arena
		herald.skulls = hud.marks.skulls
		if built._series != bout:
			flat.series = bout
			flat.arena = bout.arena
			built.skulls = hud.marks.skulls
			built.slot = hud.marks.slot
			built.show_match(flat)
		elif built._arena != bout.arena:
			built.clear()
		built.tick(1.0 / 60.0, Vector3(0, 0, 20))
		for one: Dictionary in open:
			var age: int = frame - one.frame
			if one.map != bout.map or bout.phase != Series.Phase.PLAY:
				one.over = true
				continue
			var half: Vector2 = HALVES[one.effect]
			if not one.has("spots"):
				bout.rules.swords = false
				var place := herald._emptiest(Rect2(-half.x, -32, half.x * 2.0, 64))
				bout.rules.swords = true
				one.spots = {}
				for title: String in ["before", "built"]:
					one.spots[title] = {"at":place, "moves":0, "travel":0.0, "hid":0, "most":0, "near":0}
				one.spots.built.at = built._place
				one.spots.built.start = built._place.x
			if age < 0:
				continue
			var told := smoothstep(0.0, 1.0, minf(1.0, age / 60.0))
			var spreads := 0.0 if one.effect == 8 else 18.0 * told
			var words := {"before": Rect2((one.spots.before.at as Vector2) - Vector2(half.x, 36), Vector2(half.x * 2.0, 72)).grow_individual(0, spreads, 0, spreads)}
			var now: Dictionary = one.spots.built
			if built.word:
				now.slid = absf(built._place.x - float(now.start))
				if built._glides == 0.0:
					now.moves += 1
					now.travel += built._place.distance_to(built._was)
				now.at = built._place
				var middle := built._place if built._glides >= Herald.GLIDES else built._was.lerp(built._place, 1.0 - pow(1.0 - built._glides / Herald.GLIDES, 3.0))
				var word := built.box().grow(4.0)
				word.position += middle - built._place
				words["built"] = word
			if age >= UNTIL:
				one.over = true
				continue
			if age < FROM:
				continue
			one.ticks += 1
			for title: String in words:
				var spot: Dictionary = one.spots[title]
				var word: Rect2 = words[title]
				var share := 0.0
				var near := false
				for body: Fighter in bout.fighters:
					if body.hp > 0:
						var box: Rect2 = hud.marks._figure(body)
						share = maxf(share, word.intersection(box).get_area() / box.get_area())
						near = near or word.grow(24.0).intersects(box)
				spot.hid += int(share >= 0.25)
				spot.most += int(share >= 0.6)
				spot.near += int(near)
		for one: Dictionary in open:
			if one.has("over"):
				var spots := {}
				for title: String in one.get("spots", {}):
					var spot: Dictionary = one.spots[title]
					spots[title] = [spot.hid, spot.most, spot.near, spot.moves, roundi(spot.travel), roundi(spot.at.x), roundi(spot.at.y), roundi(spot.get("slid", 0.0))]
				done.append({"frame":one.frame, "effect":NAMED[one.effect], "ticks":one.ticks, "plans":spots})
		open = open.filter(func(one: Dictionary) -> bool: return not one.has("over"))

	func note(frame: int, bout: Series, kind: StringName, actor: int, _target: int, at: Vector2, data: int) -> void:
		if built._series == bout:
			built.hear(kind, actor, at, data)
		if kind == &"omen" and HALVES.has(data):
			open.append({"frame":frame, "map":bout.map, "effect":data, "ticks":0})

	func report(_bout: Series) -> Dictionary:
		return {"event":"words", "done":done}


func _parse() -> bool:
	var fine := super()
	ledger = Watch.new()
	return fine