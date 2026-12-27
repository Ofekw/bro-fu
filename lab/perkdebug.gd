extends "res://tests/sound.gd"

# The power-up part of the sound suite on its own, and before that everything that happens in a few of its scenes.


func _run() -> void:
	print("=== PIERCE")
	var duel := Duel.new(root, 600, [Perks.Perk.PIERCE])
	Stage.rock(duel.game.arena, Vector2(560, Stage.FLOOR - 96), Vector2(800, Stage.FLOOR), Stage.Ground.DIRT)
	_trace(duel, 44, Vector2.INF)
	_perks()
	_rumbles()
	print("failures: %d" % failures)
	quit(failures)


func _trace(duel: Duel, ticks: int, hold: Vector2) -> void:
	duel.game.event.connect(_told.bind(duel.ears))
	duel.press(0, Controls.THROW)
	for i: int in ticks:
		duel.run(1)
		if hold.is_finite():
			duel.game.fighters[0].center_on(hold)
		var sword := duel.game.fighters[0].sword
		print("%3d sword %s %s hot %s age %.2f, elapsed %.2f, phase %d" % [duel.ears.now, sword.state, sword.pos.round(), sword.hot, sword.age, duel.game.elapsed, duel.game.phase])
	print(duel.ears.told)
	duel.ears.free()


func _told(kind: StringName, actor: int, target: int, at: Vector2, value: int, ears: Ears) -> void:
	print("%3d %s %d>%d %s =%d" % [ears.now, kind, actor, target, at.round(), value])