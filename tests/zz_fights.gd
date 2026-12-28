extends RefCounted
## The last seconds before every KO of a duel, tick by tick: how far apart the two are and what each of them does.

const Fighter = preload("res://game/fighter.gd")
const Series = preload("res://game/series.gd")
const Sword = preload("res://game/sword.gd")
const KEEPS := 240

var _rows: Array = []


func tick(frame: int, bout: Series) -> void:
	if bout.fighters.size() != 2 or bout.phase != Series.Phase.PLAY or bout.freeze > 0.0001:
		return
	var row: Array = [frame]
	var a: Fighter = bout.fighters[0]
	var b: Fighter = bout.fighters[1]
	if a.id > b.id:
		var c := a
		a = b
		b = c
	var gap := bout.arena.delta(a.center(), b.center())
	row.append_array([roundi(gap.x), roundi(gap.y), int(bout.arena.shot_cover(a.center(), gap).fraction <= 1)])
	for body: Fighter in [a, b]:
		var sword := body.sword
		var out: Variant = sword.get(&"out")
		row.append_array([roundi(body.velocity.x), roundi(body.velocity.y), int(body.ground != null), int(sword.state),
			roundi(sword.age * 60.0), roundi(sword.rest * 60.0), roundi(float(out) * 60.0) if out != null else 0,
			int(body.dash > 0.0), int(body.lock > 0.0 or body.daze > 0.0 or body.reel > 0.0), bout.controls.seats[body.id].held])
	_rows.append(row)
	if _rows.size() > KEEPS:
		_rows.pop_front()


func note(frame: int, bout: Series, kind: StringName, actor: int, target: int, _data: int) -> void:
	if kind == &"go":
		_rows.clear()
	elif kind == &"ko" and bout.fighters.size() == 2:
		print(JSON.stringify({"event": "fight", "frame": frame, "killer": actor + 1, "victim": target + 1, "how": str(bout.how), "rows": _rows}))
		_rows.clear()