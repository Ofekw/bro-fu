extends "drive.gd"
# Who could cut right now, and how long until then.
func _locate(bout: Series) -> void:
	var all := {}
	for body: Fighter in bout.fighters:
		if body.hp > 0 and body.sword.in_hand():
			all["P%d" % (body.id + 1)] = {"rest":snappedf(body.sword.rest, 0.001), "dark":body.sword.dark, "spent":body.sword.spent, "state":body.sword.state, "daze":snappedf(body.daze, 0.01), "reel":snappedf(body.reel, 0.01), "kit":body.kit}
	print(JSON.stringify({"tick":frame, "who":all}))
