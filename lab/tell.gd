extends Node
# Tells the page about everything that happens in a match, so a test can hold the pads' shakes against it.

var _seen: RefCounted


func _process(_dt: float) -> void:
	var main := get_tree().current_scene
	if not main or main.series == _seen:
		return
	_seen = main.series
	if _seen:
		_seen.event.connect(func(kind: StringName, actor: int, target: int, _at: Vector2, value: int) -> void:
			var seats: Array = main.controls.seats.map(func(seat: RefCounted) -> int: return seat.source)
			JavaScriptBridge.eval('window.events?.push({at: performance.now(), kind: "%s", actor: %d, target: %d, value: %d, seats: %s})' % [kind, actor, target, value, seats], true))
