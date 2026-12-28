extends "game.gd"

const Cast = preload("res://game/ui/cast.gd")
const Choose = preload("res://game/ui/pages/choose.gd")
const Drill = preload("res://game/ui/drill.gd")
const Fighters = preload("res://game/ui/pages/fighters.gd")
const Herald = preload("res://game/ui/herald.gd")
const Lineup = preload("res://game/ui/lineup.gd")
const Menu = preload("res://game/ui/menu.gd")
const Options = preload("res://game/ui/pages/options.gd")
const Pause = preload("res://game/ui/pages/pause.gd")
const Podium = preload("res://game/ui/podium.gd")
const Results = preload("res://game/ui/pages/results.gd")
const Roster = preload("res://game/view/crew/roster.gd")
const Row = preload("res://game/ui/row.gd")
const Title = preload("res://game/ui/title.gd")

# Who can sit on the four seats of the fighters page: people with the keyboard (-2) or a gamepad, a computer player (-3), nobody (-4),
# or a computer player only until somebody touches the gamepad it stands in for (-5). In two against two, the first and the third are
# on the left.
const SEATED := [
	[-4, -4, -4, -4], [-2, -4, -4, -4], [5, -2, -4, -4], [5, -5, -4, -4], [5, 6, -3, -4], [-2, -3, -3, -3], [5, -3, 6, -3], [-3, 5, 6, -3],
	[5, -3, -3, 6], [-5, 5, 6, -3], [5, -5, 6, -3], [5, -5, -5, 6], [-3, 5, 6, -2], [5, -3, 6, -2], [5, 6, 7, -3], [5, 6, 7, -2],
]


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Run the HUD checks with a display and --audio-driver Dummy.")
		quit(1)
		return
	root.unfocusable = true
	await process_frame
	_house_pages()
	_volumes()
	_shakes()
	_title_buttons()
	_title_run()
	await _every_move()
	_fenced_out()
	_tipped_over()
	_where_to()
	_signs()
	_tried_out_loud()
	_runs_dry()
	await _sword_moves()
	_sword_scenes()
	_falls_in_two()
	_block_pages()
	await _line_up()
	await _faces()
	await _who_they_are()
	_take_over()
	await _kept_places()
	_late_comer()
	await _on_their_own()
	_stand_ins()
	_company()
	await _how_good()
	await _break_page()
	_kit_buttons()
	await _results()
	_put_away()
	await _markers()
	await _skull()
	await _blade_light()
	await _see_through_the_blast()
	await _turning_card()
	await _quiet()
	await _scrum()
	await _sign_makes_way()
	await _next_cut()
	await _who_took_it()
	await _to_their_sword()
	_beam_in_sight()
	await _counts_down()
	await _one_hit()
	_over_their_heads()
	_under_their_feet()
	await _blows()
	await _lit_rock()
	_calm_canyon()
	await _living_canyon()
	_jolts()
	for seats: int in [3, 4]:
		_announcer(seats)
	_match_point()
	_comes_in_front()
	_turn_signs()
	_brought_along()
	await _brought_back()
	await _rounds_won()
	_rows_make_way()
	await _longest_leads()
	_names_the_shield()
	_makes_way()
	await _beside_their_number()
	_which_way()
	await _turning_rock()
	_links()
	game.free()
	await create_timer(0.2).timeout
	quit(failures)


func _fresh_3d() -> void:
	_boot()


# The links to night and to other hills still do what they say.
func _links() -> void:
	_opened("user://test-links", ["night=1", "hills=wave"])
	if game.stage.night_choice != 1 or Main.Ui.Look.hills != Main.Ui.Look.HILLS.find("wave"):
		_fail("?night=1 and ?hills=wave must bring night and those hills")
	Main.Ui.Look.hills = 0


# Each fighter's marker hangs over their head, on the screen and apart from everyone else's. Whatever happens around it, the stone
# keeps saying who they are.
func _markers() -> void:
	_open_air()
	var bout := game.series
	var fighters := bout.fighters
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var screen := Rect2(0, 0, 1280, 720)
	var row := func(id: int) -> Rect2: return marks._marks[id].box()
	fighters[2].pos = Vector2(1000, 650)
	fighters[3].pos = Vector2(1150, 650)
	Rules.upends = false
	for flipped: bool in [false, true]:
		bout.arena.world = Rules.World.FLIP if flipped else Rules.World.NORMAL
		for spot: Vector2 in [Vector2(640, 90), Vector2(640, 718), Vector2(1, 400), Vector2(1279, 400)]:
			# P2 stands almost on top of P1, wherever P1 is.
			for id: int in 2:
				fighters[id].down = bout.arena.down
				fighters[id].pos = spot + Vector2(id, 0)
			marks.tick(1.0)
			var where := "at %s, upside down: %s" % [spot, flipped]
			for id: int in 2:
				if not screen.encloses(row.call(id)):
					_fail("P%d's marker must stay on screen (%s)" % [id + 1, where])
			if row.call(0).intersects(row.call(1)):
				_fail("P1's and P2's markers must not cover each other (%s)" % where)
	bout.arena.world = Rules.World.NORMAL
	Rules.upends = true
	marks.still = false
	for step: int in 121:
		for id: int in 2:
			fighters[id].down = 1
			fighters[id].pos = Vector2(520 + 2 * (120 - step if id else step), 400 - 6 * id)
		marks.tick(1.0 / 60.0)
		if row.call(0).intersects(row.call(1)):
			_fail("P1's and P2's markers must stay apart while they run through each other (step %d)" % step)
			break
	marks.still = true
	fighters[0].pos = Vector2(300, 400)
	marks.tick(1.0)
	var mark := marks._marks[0]
	var stone := _stone_shows(await _picture(), mark)
	var big := mark.zoom
	for step: String in ["over another fighter", "without their sword", "with the golden sword", "in sudden death"]:
		match step:
			"over another fighter":
				fighters[1].pos = fighters[0].pos - Vector2(0, 40)
			"without their sword":
				fighters[1].pos = Vector2(900, 400)
				fighters[0].sword.drop(Vector2(640, 600))
			"with the golden sword":
				fighters[0].sword.home()
				fighters[0].sword.golden = true
			"in sudden death":
				fighters[0].sword.golden = false
				bout.elapsed = bout.sudden
		marks.tick(1.0)
		var shows := _stone_shows(await _picture(), mark)
		# The stone itself may be smaller. The thin number then loses more than the rest, depending on where it falls between two pixels.
		var due := Vector2(stone) * Vector2(0.6, 0.4) * mark.zoom * mark.zoom / (big * big)
		if shows.x < due.x or shows.y < due.y:
			_fail("P1's stone must keep P1's color and number %s (%d and %d pixels of them, %s wanted)" % [step, shows.x, shows.y, due])


# A knockout's skull wears the color of whoever is out, not of whoever did it, and covers nobody who's still fighting. The stone of
# whoever did it is only there if somebody did. It grows to its size, so it never takes more room than it has looked for.
func _skull() -> void:
	_open_air()
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var fighters := game.series.fighters
	# P2 goes down right behind P1.
	fighters[0].pos = Vector2(250, 330)
	marks.tick(1.0)
	var stood := marks._marks[0].at
	fighters[1].hp = 0
	marks.hear(&"ko", 0, 1, fighters[0].center() + Vector2(6, 0))
	for i: int in 2: # It stays away for the blow itself, then it fades in.
		marks.tick(0.2)
	var skull := marks._marks[1]
	if _painted(await _picture(), Rect2i(skull.box()), Main.Ui.Look.CREW[1][0]) < 60:
		_fail("When P1 takes P2's head, the skull should be in P2's color")
	if marks._marks[0].at != stood:
		_fail("The marker of whoever is out must not push a living fighter's marker away")
	if skull.box().intersects(marks._marks[0].box()) or skull.box().intersects(marks._space(fighters[0])):
		_fail("The skull should land where it covers nobody who is still fighting")
	fighters[2].hp = 0
	marks.hear(&"ko", -1, 2, fighters[2].center())
	for i: int in 2:
		marks.tick(0.2)
	if skull.by != 0 or marks._marks[2].by >= 0:
		_fail("Only the skull of somebody who was cut should name who did it")
	marks.still = false
	fighters[3].hp = 0
	marks.hear(&"ko", 0, 3, fighters[3].center())
	var last := marks._marks[3]
	var largest := 0.0
	for i: int in 24:
		marks.tick(1.0 / 60)
		largest = maxf(largest, last.box().size.x * float(marks._shown(last) > 0.0))
	if not largest or largest > last.box().size.x + 0.5:
		_fail("P4's skull should grow to its size of %.0f px, not come down to it from %.0f" % [last.box().size.x, largest])


# How much of the middle of a marker's stone is plainly its player's color, and how much is their dark number.
func _stone_shows(image: Image, mark: Main.Ui.MatchHud.Marks.Mark) -> Vector2i:
	var reach := Vector2.ONE * mark.STONE * mark.zoom * 0.8
	var box := Rect2i(mark.stone() - reach, reach * 2.0)
	var number := 0
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			number += int(image.get_pixel(x, y).v < 0.6)
	return Vector2i(_painted(image, box, Main.Ui.Look.CREW[mark.id][0]), number)


# The part of a marker that's beside its stone.
func _beside(mark: Main.Ui.MatchHud.Marks.Mark) -> Rect2i:
	var box := mark.box()
	var from := mark.at.x + (mark._start + mark.STONE * mark.grow) * mark.zoom
	return Rect2i(Rect2(from, box.position.y, box.end.x - from, box.size.y))


func _picture() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


# The screen belongs to a blow while it can hit and right after. The markers of everyone in its way all but go, and come back. Those
# farther off stay, and so does whoever has lost their sword.
func _quiet() -> void:
	_open_air()
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = false
	var fighters := game.series.fighters
	var striker := fighters[1]
	var wait := func(count: int) -> void:
		for i: int in count:
			marks.tick(1.0 / 60)
	# Only somebody without their sword punches. After a while that's no news any more.
	striker.sword.drop(Vector2(60, 650))
	wait.call(90)
	fighters[2].pos = striker.pos + Vector2(70, 0)
	striker.swing = Vector2.RIGHT
	striker.lunge = Main.Fighter.LUNGE_TIME
	wait.call(4)
	await _only_stones(marks, [0, 1, 3], "While P2 punches")
	striker.lunge = 0.0
	fighters[2].pos = Vector2(770, 400)
	wait.call(30)
	await _only_stones(marks, [0, 1, 2, 3], "After that")
	fighters[2].hp = 0
	marks.hear(&"ko", 1, 2, fighters[0].center() + Vector2(50, 0))
	wait.call(1)
	await _only_stones(marks, [1, 3], "Next to a knockout")
	wait.call(30)
	await _only_stones(marks, [0, 1, 3], "Half a second later")


# Fails unless these stones show, and next to nothing of the others does.
func _only_stones(marks: Main.Ui.MatchHud.Marks, shown: Array[int], when: String) -> void:
	var image := await _picture()
	for mark: Main.Ui.MatchHud.Marks.Mark in marks._marks:
		if game.series.fighters[mark.id].hp <= 0:
			continue # All they leave is a skull.
		var stays := mark.id in shown
		var pixels := _stone_shows(image, mark).x
		if pixels < 30 if stays else pixels > 5:
			_fail("%s, P%d's stone should %s (%d pixels)" % [when, mark.id + 1, "stay" if stays else "all but go", pixels])


# A marker that would cover somebody else draws in to a small stone beside everyone there, so fighters stay visible when they run
# into each other. A skull gets out of the way of whoever runs into it.
func _scrum() -> void:
	_open_air()
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = false
	var fighters := game.series.fighters
	var arena := game.series.arena
	var in_arena := arena.view.affine_inverse()
	var mark := marks._marks[0]
	var alone := mark.box().size
	for close: bool in [true, false]:
		fighters[1].pos = in_arena * mark.box().get_center() if close else Vector2(900, 400)
		for i: int in 30:
			marks.tick(1.0 / 60)
		var size := mark.box().size
		if close and size.x > alone.x * 0.9:
			_fail("With P2 in front of it, P1's marker should draw in (%s, not %s)" % [size, alone])
		if not close and not size.is_equal_approx(alone):
			_fail("With P2 gone, all of P1's marker should be back (%s, not %s)" % [size, alone])
	var spots: Array[Vector2] = []
	for step: int in range(-8, 9, 2):
		fighters[1].pos = in_arena * (mark.head + Vector2(step, 0))
		var stands := absi(step) == 8
		for i: int in (30 if stands else 1):
			marks.tick(1.0 / 60)
		spots.append(mark.stone() - mark.head)
		if stands and (mark.box().intersects(marks._figure(fighters[0])) or mark.box().intersects(marks._figure(fighters[1]))):
			_fail("With P2 on P1's head, P1's stone should lie beside both of them (%s)" % mark.box())
	if spots[0].x * spots[-1].x < 0.0:
		_fail("P1's stone should stay on its side when P2 walks across P1's head (%s)" % [spots])
	# With all of them around P1, the stone lies farther away. It points at P1 then, but never across somebody's face.
	for body: Main.Fighter in fighters:
		body.pos = in_arena * [Vector2(640, 400), Vector2(648, 354), Vector2(606, 370), Vector2(682, 370)][body.id]
	for i: int in 30:
		marks.tick(1.0 / 60)
	var toward := (mark.owner - mark.stone()).normalized()
	var tip := Rect2i(mark.stone() + toward * 14.0 - Vector2(2, 2), Vector2i(4, 4))
	if _painted(await _picture(), tip, Main.Ui.Look.CREW[0][0], 4) < 6:
		_fail("P1's stone at %s should point at P1, %d away" % [mark.stone(), mark.near])
	fighters[2].pos += in_arena.basis_xform(mark.stone() + toward * 30.0 - marks._face(fighters[2]).get_center())
	marks.tick(1.0 / 60)
	if mark.near > 30.0:
		_fail("P1's stone should point no farther than P3's face (%d)" % mark.near)
	# P2's stone doesn't fit above them at the top of the screen, but under them it would look like P1's.
	for body: Main.Fighter in fighters:
		body.pos = in_arena * [Vector2(648, 111), Vector2(640, 62), Vector2(900, 400), Vector2(1100, 400)][body.id]
	for i: int in 30:
		marks.tick(1.0 / 60)
	var gap := marks._marks[1].stone() - mark.stone()
	if gap.dot(marks._marks[1].owner - mark.owner) < 0.0:
		_fail("The stones of P1 and P2 should lie like P1 and P2 do, not the other way round (%s)" % gap)
	# In a corner with P2 on P1's head and P3 and P4 around them, there's no room beside everyone.
	for body: Main.Fighter in fighters:
		body.pos = in_arena * [Vector2(16, 712), Vector2(20, 685), Vector2(80, 712), Vector2(46, 618)][body.id]
	for i: int in 30:
		marks.tick(1.0 / 60)
	for body: Main.Fighter in fighters.slice(0, 2):
		if mark.box().intersects(arena.view * Rect2(body.pos - Vector2(9, 43), Vector2(18, 18))):
			_fail("With no room beside everyone, P1's stone should still stay off P%d's face (%s)" % [body.id + 1, mark.box()])
	for body: Main.Fighter in fighters:
		body.pos = Vector2(250 + 260 * body.id, 400)
	fighters[1].pos = Vector2(900, 400)
	fighters[2].hp = 0
	marks.hear(&"ko", 0, 2, fighters[2].center())
	for i: int in 50:
		if i == 20:
			fighters[3].pos = in_arena * marks._marks[2].at
		marks.tick(1.0 / 60)
	if marks._marks[2].box().intersects(marks._figure(fighters[3])):
		_fail("P3's skull should get out of the way when P4 runs into it")


# The sign over the golden sword makes way for fighters. It's gone while anyone is behind it, and comes back afterwards.
func _sign_makes_way() -> void:
	_open_air(0, Series.Mode.PAY)
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = false
	bout.job.cash = Vector2(640, 500)
	var over := marks._over_gold()
	var area := Rect2i(over - Vector2(16, 16), Vector2(32, 32))
	for one: Array in [["stands beside it", Vector2(510, 400), true], ["jumps up behind it", over + Vector2(0, 20), false],
			["has left", Vector2(510, 400), true]]:
		bout.fighters[1].pos = one[1]
		for i: int in 20:
			marks.tick(1.0 / 60)
		var dark := _painted(await _picture(), area, Main.Ui.Look.NAVY)
		if (dark > 100) != one[2] or (dark > 0 and not one[2]):
			_fail("When P2 %s, the golden sword's sign should %s (%d dark pixels)" % [one[0], "stay" if one[2] else "be gone", dark])


# A fist beside the stone says that the next cut kills. It's there on the very tick the sword leaves the hand,
# and stays in a crowd, during a punch and next to a knockout.
func _next_cut() -> void:
	_open_air()
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = false
	var victim := bout.fighters[0]
	var mark := marks._marks[0]
	var in_arena := bout.arena.view.affine_inverse()
	for place: String in ["alone", "in a crowd", "as they punch", "next to a knockout"]:
		victim.sword.home()
		victim.lunge = 0.0
		for body: Main.Fighter in bout.fighters:
			body.pos = Vector2(250 + 260 * body.id, 400)
		if place == "in a crowd":
			for body: Main.Fighter in bout.fighters:
				body.pos = in_arena * [Vector2(640, 400), Vector2(648, 354), Vector2(606, 370), Vector2(682, 370)][body.id]
		for i: int in 30:
			marks.tick(1.0 / 60)
		if mark.holds != mark.Holds.NOTHING:
			_fail("Nothing should be beside P1's stone as long as they hold their sword (%s)" % place)
		if place == "as they punch":
			victim.lunge = Main.Fighter.LUNGE_TIME
			victim.swing = Vector2.RIGHT
		elif place == "next to a knockout":
			bout.fighters[2].hp = 0
			marks.hear(&"ko", 1, 2, victim.center() + Vector2(50, 0))
		victim.sword.drop(victim.center())
		marks.hear(&"disarm", 1, 0, victim.center())
		marks.tick(1.0 / 60)
		var fist := _painted(await _picture(), _beside(mark), Main.Ui.Look.PAPER)
		if mark.holds != mark.Holds.FISTS or fist < 30:
			_fail("The fist should be beside P1's stone on the tick they lose their sword (%s, %d pixels)" % [place, fist])
		for i: int in 20:
			marks.tick(1.0 / 60)
			if mark.box().size.x < mark.box().size.y * 1.2 or minf(marks._shown(mark), mark.seen) < 1.0:
				_fail("The fist should stay beside P1's stone (%s, tick %d, %s)" % [place, i, mark.box().size])
				break
		if place == "in a crowd":
			for body: Main.Fighter in bout.fighters:
				if mark.box().intersects(marks._figure(body)):
					_fail("In a crowd, P1's stone and fist should cover nobody, not P%d" % (body.id + 1))


# When a sword is knocked out of a hand, the stone of whoever did it stands on the left of the loser's for a moment and
# points at it. Then only the fist is left. It's gone at once when they have their sword back, or both of them if they had two.
func _who_took_it() -> void:
	_open_air()
	game._blades.visible = false # Their beams move from one picture to the next.
	var bout := game.series
	bout.rules.disarms = true
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = false
	var thief := bout.fighters[1]
	var loser := bout.fighters[3]
	var mark := marks._marks[loser.id]
	thief.swing = Vector2.RIGHT
	bout.cut(thief.sword, loser, &"slash")
	for i: int in 15:
		marks.tick(1.0 / 60)
	var room := Rect2i(mark.box())
	var left := Rect2i(room.position, Vector2i(int(mark.stone().x) - room.position.x, room.size.y))
	var shown := await _picture()
	mark.taken = 0.0
	marks.queue_redraw()
	var bare := await _picture()
	var red: Color = Main.Ui.Look.CREW[thief.id][0]
	var stone := _painted(shown, left, red) - _painted(bare, left, red)
	if loser.sword.in_hand() or stone < 100 or _changed(shown, bare, Rect2i(0, 0, 1280, 720)) != _changed(shown, bare, room.grow(2)):
		_fail("P2's red stone should stand on the left of P4's, all in its room (%d pixels)" % stone)
	marks.hear(&"disarm", thief.id, loser.id, loser.center())
	for i: int in 60:
		marks.tick(1.0 / 60)
	if mark.taken or mark.news or mark.holds != mark.Holds.FISTS:
		_fail("A second later only the fist should be left beside P4's stone")
	marks.hear(&"disarm", thief.id, loser.id, loser.center())
	loser.sword.home()
	for i: int in 12:
		marks.tick(1.0 / 60)
	if mark.taken or mark.holds != mark.Holds.NOTHING:
		_fail("Nothing should be left of that once P4 has their sword back")
	loser.other = Main.Ui.MatchHud.Marks.Fighter.Sword.new(loser.id, bout.arena)
	loser.other.fly(loser.center(), Vector2.RIGHT)
	marks.hear(&"disarm", thief.id, loser.id, loser.center())
	for i: int in 12:
		marks.tick(1.0 / 60)
	if not mark.taken or not mark.news:
		_fail("P2 should have the credit for one of P4's two swords while P4 still holds the other")
	loser.other = null
	for armed: bool in [true, false]:
		# A fist or a falling rock knocks it out of their hand as well, if there's one in it.
		for means: StringName in [&"punch", &"rock"]:
			loser.sword.home()
			if not armed:
				loser.sword.fly(loser.center(), Vector2.RIGHT)
			loser.protection = 0.0
			loser._steady = 0.0
			mark.taken = 0.0
			mark.thief = -1
			bout.knock_down(loser, thief, Vector2.RIGHT, means)
			marks.tick(1.0 / 60)
			if (mark.taken > 0.0 and mark.thief == thief.id) != armed or loser.sword.in_hand():
				_fail("P2 should have the credit for a %s only if that costs P4 their sword (%s in hand)" % [means, armed])


# Beside whoever has lost their sword a pair of arrows points at it, until they're near it or have it back.
func _to_their_sword() -> void:
	_open_air()
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = true
	var body := bout.fighters[1]
	var mark := marks._marks[body.id]
	var tint: Color = Main.Ui.Look.CREW[body.id][0]
	var middle := marks.pin(body.center())
	body.aim = Vector2.RIGHT
	for far: Vector2 in [Vector2(-330, -60), Vector2(30, -320), Vector2(0, -130)]:
		body.sword.fly(body.center() + far, Vector2.RIGHT)
		body.sword.pos = body.center() + far
		marks.tick(1.0 / 60)
		var way := marks.pin(body.sword.pos) - middle
		if absf((mark.dart - middle).angle_to(way)) > 0.05:
			_fail("P2's arrows should be on the way to their sword at %s and not at %s" % [way, mark.dart - middle])
		var drawn := _painted(await _picture(), Rect2i(Rect2(mark.dart, Vector2.ZERO).grow(12)), tint)
		if (drawn > 25) != (way.length() > 200.0):
			_fail("P2's arrows cover %d pixels with their sword %d px away" % [drawn, way.length()])
	body.sword.home()
	# Back in their hand, the sword itself shows where they point, and nothing else does.
	body.aim = Vector2.UP
	marks.tick(1.0 / 60)
	var left := _painted(await _picture(), Rect2i(Rect2(mark.dart, Vector2.ZERO).grow(12)), tint)
	if left > 25:
		_fail("With their sword in their hand, P2 shouldn't have an arrow, but there are %d pixels of one" % left)


# The beam in somebody's hand is all that says where their next slash goes. So the number over their head never covers any of it,
# wherever they point, and it still hangs over them.
func _beam_in_sight() -> void:
	_open_air()
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	Stage.rock(bout.arena, Vector2(160, 520), Vector2(1120, 560))
	for way: Vector2 in [Vector2.UP, Vector2(-0.7, -0.7), Vector2.RIGHT, Vector2.UP]:
		for i: int in 30:
			for body: Main.Fighter in bout.fighters:
				body.center_on(Vector2(340 + 200 * body.id, 504))
				body.velocity = Vector2.ZERO
				body.find_footing()
				game.controls.seats[body.id].motion(way, false)
			_ticks(1)
		for body: Main.Fighter in bout.fighters:
			var ends: PackedVector2Array = game.stage.actors.beams(body.id, game.stage.camera)
			var box := marks._marks[body.id].box()
			var hidden := range(21).filter(func(k: int) -> bool: return box.grow(2.0).has_point(ends[0].lerp(ends[1], k / 20.0))).size()
			var off := absf(box.get_center().x - marks.pin(body.center()).x)
			if ends.size() != 2 or ends[0].distance_to(ends[1]) < 20.0 or hidden or off > 24.0:
				_fail("Pointing %s, P%d has %d%% of their beam behind their number, which is %.0f px off to the side" % [way, body.id + 1, hidden * 100 / 21, off])


# The ropes never close in out of nowhere. For ten seconds a line under the score burns down, and it counts the last three.
func _counts_down() -> void:
	const STEP := 1.0 / 60
	for disarms: bool in [false, true]:
		_open_air()
		var bout := game.series
		bout.rules.disarms = disarms
		var board: Main.Ui.MatchHud.Board = game.hud._match.board
		var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
		var burns: Array[int] = []
		for left: float in [11.0, 3.5, 6.0, 9.0]:
			bout.elapsed = bout.sudden - left
			for i: int in 30:
				board.tick(STEP)
			burns.append(_painted(await _picture(), Rect2i(board.area().grow(4.0)), Main.Ui.Look.BUTTER, 3))
			if board._said or not marks.SCORE.encloses(board.area()):
				_fail("%.1f s before the ropes close in, only the line should say so, inside the space signs leave the score" % left)
		# The crown and P4's score are of its color, too.
		var each := (burns[3] - burns[0]) / 9.0
		if each < 30.0 or absf(burns[1] - burns[0] - each * 3.5) > each * 0.5 or absf(burns[2] - burns[0] - each * 6.0) > each * 0.5:
			_fail("The line under the score should burn down evenly for the last ten seconds, and not be there before: %s" % [burns])
		for count: int in [3, 2, 1]:
			bout.elapsed = bout.sudden - count + 0.5
			for i: int in 20:
				board.tick(STEP)
			var due := "%s IN %d" % ["ONE HIT" if disarms else "ROPES", count]
			if board._words != due or board._said < 1.0 or board._wide < board._length + board.PAD or not marks.SCORE.encloses(board.area()):
				_fail("%d s before the bell the score should say \"%s\" on a plate that holds it, not \"%s\" (%.2f, %s)" % [count, due, board._words, board._said, board.area()])


# In sudden death even a first cut is the end, and people look at the fight, not at the score. So from the bell on, everybody has a
# small white skull beside their stone, even in a crowd or without their sword. For a moment all markers are bigger, and the score
# shouts ONE HIT. Where every cut is the end anyway, nothing of that shows.
func _one_hit() -> void:
	const STEP := 1.0 / 60
	for disarms: bool in [false, true]:
		_open_air()
		var bout := game.series
		bout.rules.disarms = disarms
		var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
		var board: Main.Ui.MatchHud.Board = game.hud._match.board
		var mark := marks._marks[0]
		var usual := mark.zoom
		if mark.holds != mark.Holds.NOTHING or board._said:
			_fail("Nothing should say that one hit is the end before it is")
		bout.elapsed = bout.sudden - STEP * 0.5
		_ticks(1)
		if not disarms:
			for i: int in 20:
				board.tick(STEP)
			if mark.holds != mark.Holds.NOTHING or mark.news or board._said:
				_fail("Where every cut is the end, the bell and the ropes say it all")
			continue
		var image := await _picture()
		for body: Main.Fighter in bout.fighters:
			var theirs := marks._marks[body.id]
			var skull := _painted(image, _beside(theirs), Main.Ui.Look.PAPER)
			if theirs.holds != theirs.Holds.DOOM or skull < 100:
				_fail("P%d should have a white skull beside their stone as the bell rings (%d pixels)" % [body.id + 1, skull])
		for i: int in 20:
			marks.tick(STEP)
			board.tick(STEP)
		var plate := board.area()
		var word := _painted(await _picture(), Rect2i(plate), Main.Ui.Look.PAPER, 8)
		if board._words != "ONE HIT " + Main.Ui.Icon.SKULL or board._said < 1.0 or board._big < 1.5 or plate.size.y < 50.0 or word < 3000:
			_fail("The score should shout ONE HIT: \"%s\", %.2f times as big, on a plate of %s (%d pixels)" % [board._words, board._big, plate.size, word])
		if board._wide < board._length * board._big + board.PAD or board._fold < 0.95 or not marks.SCORE.encloses(plate):
			_fail("What the score shouts should fit on its plate, and all of it in the space signs leave it: %.0f, %s" % [board._wide, plate])
		if mark.zoom < usual * 1.4:
			_fail("The bell should make all markers bigger, not %.2f times as big" % (mark.zoom / usual))
		# The bell calls every lost sword home, and later somebody may throw theirs.
		var holder := bout.fighters[0]
		holder.sword.drop(holder.center())
		for since: float in [0.0, marks.TOLLS]:
			bout.elapsed = bout.sudden + since
			marks.tick(STEP)
			if mark.holds != mark.Holds.DOOM:
				_fail("P1 should keep the skull while their sword is gone, %.1f s after the bell too" % since)
		holder.sword.home()
		marks.tick(STEP)
		for i: int in 100:
			marks.tick(STEP)
			board.tick(STEP)
		if board._said or board._fold > 0.05 or board._big > 1.05 or board._wide > board._length or absf(mark.zoom - usual) > 0.02:
			_fail("A moment later the scores should be back and everything at its usual size: %.2f, %.2f" % [board._big, mark.zoom / usual])
		for body: Main.Fighter in bout.fighters:
			body.pos = bout.arena.view.affine_inverse() * [Vector2(640, 400), Vector2(648, 354), Vector2(606, 370), Vector2(682, 370)][body.id]
		for i: int in 40:
			marks.tick(STEP)
		await _picture()
		for body: Main.Fighter in bout.fighters:
			var room := marks._marks[body.id].box()
			if marks._marks[body.id].holds != mark.Holds.DOOM or room.size.x < room.size.y * 1.2:
				_fail("In a crowd, the skull should stay beside P%d's stone (%s)" % [body.id + 1, room.size])
		# A round that ends right away doesn't go on shouting.
		board.open_map()
		board.tick(STEP)
		bout.phase = Series.Phase.RESULT
		bout.round_winner = 0
		board.hear(&"result", 0)
		for i: int in 10:
			marks.tick(STEP)
			board.tick(STEP)
		if mark.holds != mark.Holds.NOTHING or board._said:
			_fail("Nobody should have a skull any more once the round is over, and the score shouldn't say anything about it")


# The stones hang over the whole bro, and over the empty hand that goes up after a sword somebody has just knocked out of it.
func _over_their_heads() -> void:
	_open_air()
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = false
	var victim := bout.fighters[0]
	var mark := marks._marks[0]
	# How far P1's stone is over the ground they stand on.
	var over := func() -> float:
		return victim.center().y + 16.0 - (bout.arena.view.affine_inverse() * mark.box().end).y
	for i: int in 30:
		marks.tick(1.0 / 60)
	if over.call() < 62.0:
		_fail("P1's stone should hang over the tallest bro there is, not %.0f px over the ground" % over.call())
	victim.sword.drop(victim.center())
	marks.hear(&"disarm", 1, 0, victim.center())
	for i: int in 6:
		marks.tick(1.0 / 60)
	if over.call() < 75.0 or mark.holds != mark.Holds.FISTS:
		_fail("P1's stone and fist should make way for the empty hand that goes up, not stay %.0f px over the ground" % over.call())
	for i: int in 60:
		marks.tick(1.0 / 60)
	if over.call() > 72.0:
		_fail("P1's stone should come down again with their hand, not stay %.0f px over the ground" % over.call())


# Where the screen ends over somebody's head, their stone hangs under their feet. It's never on them on its way to the other side,
# however slowly they come down from up there, and it doesn't go to and fro.
func _under_their_feet() -> void:
	_open_air()
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var body := bout.fighters[0]
	var mark := marks._marks[0]
	var in_arena := bout.arena.view.affine_inverse()
	for still: bool in [false, true]:
		marks.still = still
		for step: float in [0.5, 4.0]:
			body.pos = in_arena * Vector2(400, 200)
			for i: int in 30:
				marks.tick(1.0 / 60)
			var sides := [mark.low]
			var pops := 0
			for y: float in range(ceili(200 / step)) + range(ceili(200 / step), -1, -1):
				# Up over the edge and down again.
				body.pos = in_arena * Vector2(400, 200 - y * step)
				var fresh := mark.fresh
				marks.tick(1.0 / 60)
				pops += int(mark.fresh > fresh)
				if mark.low != sides[-1]:
					sides.append(mark.low)
				if mark.box().intersects(marks._figure(body)):
					_fail("P1's stone should never be on them, not even on its way to the other side (%.1f px a tick, feet at %.0f)" % [step, 200 - y * step])
					return
			if sides != [false, true, false] or pops != (0 if still else 2):
				_fail("P1's stone should go under their feet once and back once, not %s, %d pops (%.1f px a tick)" % [sides, pops, step])


# The score's middle plate does the talking. The score lies over the arena, so it keeps to a small space there, signs hang below it
# and it fades for anyone behind it.
func _announcer(seats: int) -> void:
	_fresh_3d()
	game.rules.mode = Series.Mode.LAST
	game.rules.tilt = Rules.Tilt.NEVER
	game.rules.restless = false
	game.rules.dynamic_camera = false
	game.next_seed = 108
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	for id: int in seats:
		_pad(id, JOY_BUTTON_A)
	_play()
	var board: Main.Ui.MatchHud.Board = game.hud._match.board
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var heard: Array[String] = []
	for step: int in 110:
		_ticks(1)
		if not marks.SCORE.encloses(board.area()):
			_fail("With %d players, the score must stay in the space signs leave it (tick %d): %s" % [seats, step, board.area()])
			break
		if board._said == 0.0:
			continue
		if board._words not in heard:
			heard.append(board._words)
		if board._wide < board._length:
			_fail("\"%s\" must fit on its plate while it shows (tick %d)" % [board._words, step])
			break
	if heard.size() != 2 or not heard[0].ends_with("FIRST TO 7") or heard[1] != "GO!":
		_fail("With %d players, the plate should say how many rounds win and then GO!, not %s" % [seats, heard])
	var under := game.series.arena.view.affine_inverse()
	for y: float in [20.0, 60.0, 144.0]:
		if marks.SCORE.grow(marks.STONE).has_point(marks._perch(under * Vector2(640, y), 44.0)):
			_fail("A sign for something %d px down should hang below the score" % y)
	var climber := game.series.fighters[0]
	for behind: bool in [false, true, false]:
		for step: int in 15:
			for body: Main.Fighter in game.series.fighters:
				body.pos = under * Vector2(200 + 150 * body.id, 400)
				body.velocity = Vector2.ZERO
				body.ground = null # Or whatever they stood on last takes them back.
			climber.pos.y = (under * Vector2(0, 60 if behind else 400)).y
			climber.pos.x = (under * Vector2(640, 0)).x
			_ticks(1)
		if (board.modulate.a < 0.7) != behind:
			_fail("The score should fade for someone behind it, and only then: %.2f" % board.modulate.a)
	# In a mode with a clock, the last five seconds belong to the clock.
	board.say("GO!", 9.0)
	_ticks(10)
	var said := board._said
	game.series.mode = Series.Mode.SLAYER
	game.series.elapsed = game.rules.seconds - 4.0
	board.tick(0.2)
	if said < 1.0 or board._said > 0.0 or board._idle < 1.0:
		_fail("The last seconds of a map must stay readable, whatever happens in them")
	game.series.mode = Series.Mode.LAST
	game.series.map = 2
	game.series.arena.start_lying()
	board.open_map()
	if board._words != "TILT WORLD":
		_fail("A canyon that has fallen over before the round starts should be named, not \"%s\"" % board._words)


# Before a map that can decide the match the score says so, and it never leaves the space signs keep free for it.
func _match_point() -> void:
	for mode: Series.Mode in [Series.Mode.LAST, Series.Mode.SLAYER]:
		_open_air(0, mode)
		var bout := game.series
		var board: Main.Ui.MatchHud.Board = game.hud._match.board
		var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
		for decides: bool in [false, true]:
			if mode == Series.Mode.LAST:
				bout.map = 2
				bout.scores[0] = bout.to_win - (1 if decides else 2)
			else:
				bout.map = bout.map_limit - (0 if decides else 1)
			board.say("", 0.0)
			board.open_map()
			var due: String = "" if not decides else board.DECIDER if mode == Series.Mode.LAST else "FINAL MAP"
			if board._words != due:
				_fail("Before map %d with %s the score should say \"%s\", not \"%s\"" % [bout.map, bout.scores, due, board._words])
			for i: int in 12:
				board.tick(1.0 / 60)
				if not marks.SCORE.encloses(board.area()):
					_fail("The score must stay in the space signs leave it, not %s, whatever it says" % board.area())
					break


# Whoever comes in stands in front of everybody else until they're there.
func _comes_in_front() -> void:
	_open_air()
	var fighters := game.series.fighters
	fighters[3].pos = fighters[1].pos
	for comes: bool in [true, false]:
		fighters[1].entry = 0.5 if comes else 0.0
		game.stage.tick(0.0, true)
		var ahead: bool = game.stage.actors._models[1].position.z > game.stage.actors._models[3].position.z
		if ahead != comes:
			_fail("P2 should only stand in front of P4 while they come in (%s)" % comes)


# Before the canyon turns, there's an arrow with the number of whoever did it, and only the arrow if nobody did. It hangs between the
# rock and everyone who fights, moves the way it points and is gone before turning rock gets to it. With motion off it stays where it
# is. All of its pieces have been cut before it comes, so nothing ever stops for it.
func _turn_signs() -> void:
	const STEP := 1.0 / 60
	const ROUND := [Rules.World.ROLL, Rules.World.FLIP]
	_open_air()
	var bout := game.series
	var herald: Main.Ui.MatchHud.Herald = game.hud._match.herald
	var eye: Vector3 = game.stage.camera.position
	for i: int in 240:
		herald.tick(STEP, eye)
	var cut := herald._shapes.size()
	var arrows := {}
	for still: bool in [false, true]:
		game.stage.overlay.still = still
		for kind: Rules.World in Herald.TALLER:
			for way: int in [-1, 1]:
				# A canyon that lies on its back only gets up.
				var back := kind == Rules.World.TILT and way < 0
				var who := 1 if way > 0 else -1
				bout.arena.way = way
				bout.arena.world = kind if back else Rules.World.NORMAL
				bout.arena.world_left = Series.HEADS_UP
				bout.coming = Rules.World.NORMAL if back else kind
				bout.coming_in = Series.HEADS_UP
				herald.hear(&"omen", who, Vector2(640, 500), bout.coming)
				var says := herald.arrow
				arrows[says] = true
				var reach := Vector2(INF, -INF)
				var spots: Array[Vector2] = []
				var turns: Array[float] = []
				var ticks := 0
				while herald.arrow and ticks < 180:
					if ticks == 60:
						herald.hear(&"world", who, Vector2.ZERO, bout.coming)
					bout.arena.world_left = maxf(0.0, bout.arena.world_left - STEP)
					bout.coming_in = maxf(0.0, bout.coming_in - STEP)
					herald.tick(STEP, eye)
					ticks += 1
					var many := 0
					for part: MultiMeshInstance3D in herald._parts:
						many += part.multimesh.visible_instance_count
						for i: int in part.multimesh.visible_instance_count:
							var room := part.multimesh.get_instance_transform(i) * part.multimesh.mesh.get_aabb()
							reach = Vector2(minf(reach.x, room.position.z), maxf(reach.y, room.end.z))
					if many != (2 if who >= 0 else 1) and herald.arrow:
						_fail("Before a turn there should be the arrow and P2's number, or only the arrow, not %d pieces" % many)
						return
					if ticks in [20, 58]:
						var form := herald._shapes[says].multimesh.get_instance_transform(0)
						spots.append(Vector2(form.origin.x, -form.origin.y))
						turns.append(form.basis.x.angle_to(Vector3.RIGHT))
				var after := ticks - 60
				if after < 1 or after > (26 if still else 13):
					_fail("The arrow for a turn should go right after that has begun, not after %d ticks" % after)
				if reach.x < 0.3 or reach.y > 0.8:
					_fail("The arrow should hang between the rock and the fighters the whole time, not from %.2f to %.2f" % [reach.x, reach.y])
				var moved := spots[1] - spots[0]
				var goes := Vector2(way, 0) if kind == Rules.World.SWING else Vector2(0, -way) if kind == Rules.World.TILT else Vector2.ZERO
				if still:
					if moved.length() > 0.001 or turns[0] != turns[1]:
						_fail("With motion off, the arrow should stay as it is, not move by %s" % moved)
				elif (turns[1] > turns[0] - 0.3) if kind in ROUND else (moved.normalized().dot(goes) < 0.95):
					_fail("The arrow should move the way it points (%s, %d): %s, %s" % [Rules.world_name(kind), way, moved, turns])
	if arrows.size() != 2 * Herald.TALLER.size():
		_fail("Every way the canyon can turn should have an arrow of its own: %s" % [arrows.keys()])
	if herald._shapes.size() != cut:
		_fail("Every arrow should have been cut before it comes, not %d of them on the way" % (herald._shapes.size() - cut))
	# A round that ends in the middle of the warning: the arrow goes, and the picture swings back instead of jumping.
	bout.coming = Rules.World.SWING
	bout.coming_in = 0.1
	herald.hear(&"omen", -1, Vector2.ZERO, Rules.World.SWING)
	game.stage.tick(STEP)
	var leant := _leaning(Rules.World.SWING, bout.arena.way)
	bout.phase = Series.Phase.RESULT
	var most := 0.0
	for i: int in 26:
		herald.tick(STEP, eye)
		game.stage.tick(STEP)
		var now := _leaning(Rules.World.SWING, bout.arena.way)
		most = maxf(most, leant - now)
		leant = now
	if herald.arrow or leant > 0.001 or most > 1.0:
		_fail("Once a round is decided, the arrow should go and the picture should swing back: %.1f degrees left, %.1f in one tick" % [leant, most])


# Before a duel goes on, everything the two of them carry stands in a row beside their number with its name, on the screen and clear of
# the other one, and it goes as the fight begins. With more people nothing does, because nobody could read all that in a second.
func _brought_along() -> void:
	const KITS := [["GIANT", "BOUNCE", "SPLIT"], ["HOOK"]]
	for many: int in [2, 3]:
		_fresh_3d()
		game.next_seed = 108
		_key(KEY_ENTER)
		_key(KEY_ENTER)
		for id: int in many:
			_pad(id, JOY_BUTTON_A)
		_play()
		_ticks(90)
		var bout := game.series
		var herald: Main.Ui.MatchHud.Herald = game.hud._match.herald
		var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
		for id: int in 2:
			for perk: String in KITS[id]:
				bout.perks.give(id, Series.Perks.NAMES.find(perk) as Series.Perks.Perk)
		for id: int in range(1, many):
			bout.fighters[id].hp = 0
		for i: int in 240:
			if bout.map == 2:
				break
			_ticks(1)
		_ticks(40)
		for id: int in 2:
			var signs := herald.gifts.filter(func(gift: Herald.Gift) -> bool: return gift.id == id)
			signs.sort_custom(func(one: Herald.Gift, other: Herald.Gift) -> bool: return one.past < other.past)
			var says := signs.map(func(gift: Herald.Gift) -> String: return gift.words)
			var kit := bout.perks.kits[id].map(func(perk: int) -> String: return Series.Perks.NAMES[perk])
			var shown := kit if many == 2 else []
			if bout.phase != Series.Phase.READY or bout.fighters.size() != many or kit != KITS[id] or says != shown:
				_fail("Before the second round, %d people should read %s beside P%d, not %s" % [bout.fighters.size(), shown, id + 1, says])
			for sign: Herald.Gift in signs:
				var clear := not sign.box().intersects(marks._figure(bout.fighters[1 - id]))
				for other: Herald.Gift in herald.gifts:
					clear = clear and (other == sign or not other.box().intersects(sign.box()))
				if not clear or not Rect2(Vector2.ZERO, Arena.SCREEN).encloses(sign.box()):
					_fail("%s beside P%d should be on the screen and clear of everything else: %s" % [sign.words, id + 1, sign.box()])
		_ticks(60)
		if bout.phase != Series.Phase.PLAY or herald.gifts:
			_fail("Once the fight is on, nothing of that should be left")


# Somebody whose partner can bring them back lies on a bar in their own colour. Their skull is at its left end from its first picture on,
# whoever is standing there, and it doesn't say who did it. While their partner stands there the bar fills up. Once they're back all of it
# is gone, and once the round is over too.
func _brought_back() -> void:
	_open_air()
	var bout := game.series
	Stage.rock(bout.arena, Vector2(160, 432), Vector2(1120, 480))
	_ticks(30)
	game.hud._match.marks.still = false
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var skull := marks._marks[1]
	var out := bout.fighters[1]
	var on_bar := func() -> Rect2i: return _around(out.pos + Vector2(0, 12), Vector2(Series.BESIDE.x, 10))
	var beside := func() -> bool:
		var bar: Rect2i = on_bar.call()
		return marks._is_there(skull) and skull.seen == 1.0 and bar.grow(14).has_point(skull.at) and skull.at.x < bar.position.x
	bout.cut(bout.fighters[0].sword, out, &"slash")
	var largest := 0.0
	for i: int in 150:
		_ticks(1)
		if marks._shown(skull) <= 0.0:
			continue
		largest = maxf(largest, skull.box().size.x)
		if not beside.call() or skull.by >= 0:
			_fail("P2's skull should be at the end of their bar from its first picture on and name nobody, not at %s with P%d in tick %d" % [
				skull.at, skull.by + 1, i])
			break
	if not largest or largest > skull.box().size.x + 0.5:
		_fail("P2's skull should grow to its size of %.0f px, not come down to it from %.0f" % [skull.box().size.x, largest])
	var strip: Rect2i = on_bar.call()
	var empty := await _as_it_is()
	var lit := _painted(empty, strip, Main.Ui.Look.CREW[1][0], 90)
	if lit < 60 or not beside.call():
		_fail("P2 lies there, with %d pixels of their colour on the ground and their skull at %s, not on the left of %s" % [lit, skull.at, strip])
	bout.fighters[3].center_on(out.center())
	bout.fighters[3].ground = null # Or they'd still be standing on what they stood on before.
	_ticks(roundi(bout.rules.revive * 60 * 0.7))
	var filled := _changed(empty, await _as_it_is(), strip)
	if not beside.call() or filled < 150:
		_fail("While P4 stands on them, the skull should stay where it is, at %s, and the bar should fill up (%d pixels)" % [skull.at, filled])
	_ticks(45)
	if bout.fighters[1].hp <= 0 or game.stage.beds._beds:
		_fail("P2 should be back by now, with nothing left where they lay: %d hp, %.2f s to go, %d places" % [
			bout.fighters[1].hp, bout.fighters[1].return_in, game.stage.beds._beds.size()])
	# With one from each side in the same place, one bar is under the other.
	for id: int in 2:
		bout.fighters[id].entry = 0.0
		bout.fighters[id].center_on(out.center())
		bout.fighters[id].ground = null
		bout.cut(bout.fighters[1 - id].sword, bout.fighters[id], &"slash")
	_ticks(20)
	var bars := [0, 1].map(func(id: int) -> Vector2: return game.stage.beds.middle(bout.fighters[id], bout))
	if absf(bars[0].x - bars[1].x) > 1.0 or absf(bars[0].y - bars[1].y) < 24.0:
		_fail("P1 and P2 lie in the same place, with their bars at %s" % [bars])
	if not marks._is_there(marks._marks[0]) or not marks._is_there(marks._marks[1]):
		_fail("P1 and P2 should each have their skull at their own bar")
	bout.cut(bout.fighters[2].sword, bout.fighters[3], &"slash")
	_ticks(30)
	if bout.phase != Series.Phase.RESULT or marks._is_there(marks._marks[0]) or marks._is_there(marks._marks[1]):
		_fail("Once the round is over nobody can be brought back, so nothing of that should be left")


# Where a side's row is while the score is open between two maps.
func _row_of(board: Main.Ui.MatchHud.Board, side: int) -> Rect2i:
	var sides := board.series.sides
	var size := Vector2(board._row_width(), board.TALL)
	return Rect2i(board.transform * Rect2(Vector2(0, board.ROW * (sides.find(side) - (sides.size() - 1) * 0.5)) - size * 0.5, size))


# However many rounds win and whoever plays, the score at the top keeps to the space signs leave it and says how many it takes. Between
# two rounds it has a row for each side, all of it in the picture, with a stone for every round they've won and none for those they
# haven't. Behind the rows of those who get a shield there's one in the color of whoever is going to have it.
func _rounds_won() -> void:
	const STEP := 1.0 / 60
	for people: Array in [[2, false], [4, false], [3, true], [4, true]]:
		_fresh_3d()
		game.rules.solo = people[1]
		game.rules.tilt = Rules.Tilt.NEVER
		game.next_seed = 108
		_key(KEY_ENTER)
		_key(KEY_ENTER)
		for id: int in people[0]:
			_pad(id, JOY_BUTTON_A)
		_play()
		_ticks(110)
		var bout := game.series
		var board: Main.Ui.MatchHud.Board = game.hud._match.board
		game.hud._match.marks.visible = false
		for between: bool in [false, true]:
			if between:
				for body: Main.Fighter in bout.fighters:
					if body.side != bout.sides[0]:
						body.hp = 0
				for i: int in 120:
					_ticks(1)
					if bout.phase == Series.Phase.RESULT and board.focus == 1.0:
						break
			for wins: int in Rules.OPTIONS[&"to_win"]:
				var who := "%d sides that need %d rounds" % [bout.sides.size(), wins]
				bout.rules.to_win = wins
				for i: int in bout.sides.size():
					bout.scores[bout.sides[i]] = maxi(0, wins - 1 - i * 2)
				bout.clock = bout.RESULT_GUARD + board.LAND + board.GUARDS
				if between:
					board.focus = 0.0 # It looks for a place for its rows only when it opens.
				for i: int in 40:
					board.tick(STEP)
				if not between:
					if not game.hud._match.marks.SCORE.encloses(board.area()):
						_fail("With %s, the score must stay in the space signs leave it: %s" % [who, board.area()])
					for i: int in 100:
						board.tick(STEP)
					if _painted(await _picture(), Rect2i(board.area()), Main.Ui.Look.BUTTER, 12) < 60:
						_fail("With %s, the score should say how many it takes while nothing else is going on" % who)
					continue
				var image := await _picture()
				for side: int in bout.sides:
					var row := _row_of(board, side)
					if not Rect2i(0, 0, 1280, 720).encloses(row):
						_fail("With %s, every row should be in the picture: %s" % [who, row])
					# Stones have two tones and stand on navy, so each is one stretch of color on a line right through all of them.
					var tones: Array = Main.Ui.Look.TEAM[side] if bout.pairs else Main.Ui.Look.CREW[side]
					var stones := 0
					var on := false
					for x: int in range(roundi(row.end.x - (board.SLOT_STEP * wins + 12.0) * board.scale.x), row.end.x - roundi(11.0 * board.scale.x)):
						var spot := Rect2i(x, row.get_center().y - roundi(3.0 * board.scale.y), 1, 1)
						var lit := _painted(image, spot, tones[0], 12) + _painted(image, spot, tones[1], 12) > 0
						stones += int(lit and not on)
						on = lit
					if stones != bout.scores[side]:
						_fail("With %s, side %d has won %d rounds, and its row shows %d" % [who, side, bout.scores[side], stones])
					var tab := Rect2i(row.end.x + ceili(board.SEAM * board.scale.x), row.position.y, floori(board.GUARD * board.scale.x), row.size.y)
					var due := board._crew(side).filter(bout.gets_shield)
					if due and not Rect2i(0, 0, 1280, 720).encloses(tab):
						_fail("With %s, the shield behind side %d's row should be in the picture: %s" % [who, side, tab])
					var plate := _painted(image, tab, Main.Ui.Look.NAVY, 8) > 200
					if plate != not due.is_empty() or (due and _painted(image, tab, Main.Ui.Look.CREW[due[0]][0], 12) < 100):
						_fail("With %s, %s should start the next round with a shield, and behind side %d's row there's %s" % [
							who, due, side, "one in another color" if plate else "none"])


# Between two rounds the rows open in the middle, right under the top of the picture. Only if they'd cover whoever has won or somebody
# who has only just gone down, they make way, and even then all of them stay in the picture.
func _rows_make_way() -> void:
	const UP := Vector2(640, 130)
	const DOWN := Vector2(640, 620)
	for scene: Array in [[DOWN, DOWN, false], [UP, DOWN, false], [DOWN, UP, false], [UP, DOWN, true]]:
		_open_air()
		game.rules.still = scene[2]
		var bout := game.series
		var board: Main.Ui.MatchHud.Board = game.hud._match.board
		var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
		var winner := bout.fighters[0]
		for id: int in [1, 3]:
			bout.fighters[id].hp = 0
		bout.event.emit(&"ko", 0, 3, scene[1], 1)
		for i: int in 120:
			# There's nothing to stand on in here, so this holds both winners where they are.
			winner.center_on(scene[0])
			bout.fighters[2].center_on(Vector2(300, 620))
			for id: int in [0, 2]:
				bout.fighters[id].velocity = Vector2.ZERO
			_ticks(1)
			if board.focus == 1.0:
				break
		var rows := Rect2(_row_of(board, bout.sides[0])).merge(Rect2(_row_of(board, bout.sides[1])))
		if board.focus < 1.0 or not Rect2(Vector2.ZERO, Arena.SCREEN).encloses(rows):
			_fail("Between two rounds every row should be in the picture: %s" % rows)
		if scene[0] == DOWN and scene[1] == DOWN:
			if rows.position.y > 24.0 or absf(rows.get_center().x - 640.0) > 1.0:
				_fail("With nobody in their way, the rows should open in the middle, right under the top: %s" % rows)
		elif rows.intersects(marks._reach(winner)) or rows.intersects(Rect2(_around(scene[1], Vector2.ONE * 20.0))):
			_fail("With %s up there%s, the rows should leave them in sight: %s" % ["a winner" if scene[0] == UP else "the last one to go down",
					" and nothing moving" if scene[2] else "", rows])


# The first time a side is so far behind that somebody gets a shield, the score says what it's called: once the point that has put
# them there has landed, and again as the next round begins. After that they know.
func _names_the_shield() -> void:
	_open_air()
	var bout := game.series
	var board: Main.Ui.MatchHud.Board = game.hud._match.board
	bout.rules.handicap = 3
	bout.scores[0] = 2
	for first: bool in [true, false]:
		for body: Main.Fighter in bout.fighters:
			if body.side == 1:
				body.hp = 0
		var said := []
		for i: int in 240:
			_ticks(1)
			if board._hold > 0.0 and board._words == board.COMEBACK:
				var moment := "early" if bout.phase == Series.Phase.RESULT and board._shown[0] < bout.scores[0] else str(bout.phase)
				if moment not in said:
					said.append(moment)
			if said and bout.phase == Series.Phase.PLAY:
				break
		var should := [str(Series.Phase.RESULT), str(Series.Phase.READY)] if first else []
		if said != should:
			_fail("SUN are %d behind for the %s time, so the score should name the shield in phases %s, not %s" % [
				bout.scores[0], "first" if first else "second", should, said])


# In a timed game there's no telling how many it takes to win. So whoever leads has the longest bar, everybody else's says how far
# they are behind, and what this map has brought lies at its end.
func _longest_leads() -> void:
	_fresh_3d()
	game.rules.solo = true
	game.rules.mode = Rules.Mode.SLAYER
	game.rules.tilt = Rules.Tilt.NEVER
	game.next_seed = 108
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(110)
	var bout := game.series
	var board: Main.Ui.MatchHud.Board = game.hud._match.board
	game.hud._match.marks.visible = false
	var before: Array[int] = [4, 10, 0, 6]
	board._before.assign(before)
	bout.scores.assign([20, 14, 0, 6])
	bout.elapsed = bout.rules.seconds
	for i: int in 120:
		_ticks(1)
		if bout.phase == Series.Phase.RESULT and bout.clock > bout.RESULT_GUARD + board.LAND + board.GROWS * 2.0:
			break
	var image := await _picture()
	for side: int in 4:
		var row := _row_of(board, side)
		var from := row.end.x - roundi((board.LONGEST + 12.0) * board.scale.x)
		var tones: Array = Main.Ui.Look.CREW[side]
		var old := 0
		for x: int in range(from, row.end.x - roundi(8.0 * board.scale.x)):
			# Its ends are cut at a slant, so they have the colors in between.
			var spot := Rect2i(x, row.get_center().y - roundi((board.SLOT.y * 0.5 - 1.5) * board.scale.y), 1, 1)
			for k: int in 5:
				if _painted(image, spot, (tones[0] as Color).lerp(tones[1], k / 4.0), 24):
					old += 1
					break
		var should := (board.LONGEST - board.GAIN - board.SLANT) * board.scale.x * before[side] / 20.0
		if absf(old - should) > 4.0:
			_fail("P%d had %d of 20 before this map, so that part of their bar should be %.0f px long, not %d" % [side + 1, before[side], should, old])


# The part of the screen these signs take up right now.
func _taken(herald: Main.Ui.MatchHud.Herald) -> Rect2:
	var from := Vector2.INF
	var to := -Vector2.INF
	for part: MultiMeshInstance3D in herald._parts:
		for k: int in part.multimesh.visible_instance_count:
			var form := part.global_transform * part.multimesh.get_instance_transform(k)
			for corner: Vector3 in part.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				var spot := game.stage.camera.unproject_position(form * corner)
				from = from.min(spot)
				to = to.max(spot)
	return Rect2(from, to - from)


# The icon of what somebody has picked up and its name are in one row with the number over their head, with or without a fist there,
# and go along with it. There's no second number, and a second later they're gone.
func _beside_their_number() -> void:
	_open_air()
	var bout := game.series
	var herald: Main.Ui.MatchHud.Herald = game.hud._match.herald
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var eye: Vector3 = game.stage.camera.position
	var body := bout.fighters[1]
	for perk: int in Series.Perks.NAMES.size():
		herald.hear(&"perk", 1, body.center(), perk)
		herald.tick(0.5, eye)
		var seen := func(what: String) -> int: return herald._shapes[what].multimesh.visible_instance_count if what in herald._shapes else 0
		if herald.gifts.size() != 1 or seen.call("S%d" % perk) != 1 or seen.call(Series.Perks.NAMES[perk][0]) < 1 or seen.call("P2"):
			_fail("Whoever picks up %s should see its icon and its name, and not their number once more" % Series.Perks.NAMES[perk])
	game.stage.tick(0.0, true)
	herald.tick(0.0, game.stage.camera.position)
	if _painted(await _picture(), Rect2i(herald.gifts[0].box()), Main.Ui.Look.CREW[1][0], 8) < 30:
		_fail("The icon of what P2 has picked up should have a rim in P2's color")
	for armed: bool in [true, false]:
		if not armed:
			body.sword.fly(Vector2(640, 100), Vector2.RIGHT)
		for x: float in [500.0, 1262.0]:
			body.pos = bout.arena.view.affine_inverse() * Vector2(x, 420)
			marks.tick(1.0)
			herald.clear()
			herald.hear(&"perk", 1, body.center(), Series.Perks.Perk.GIANT)
			var ticks := 0
			while herald.gifts and ticks < 90:
				body.pos.x -= 2.0
				marks.tick(1.0 / 60)
				herald.tick(1.0 / 60, eye)
				ticks += 1
				if ticks != 20:
					continue
				var tag := marks._marks[1].box()
				var sign := herald.gifts[0].box()
				var gap := (tag.get_center() - sign.get_center()).abs() - (tag.size + sign.size) * 0.5
				if tag.intersects(sign) or maxf(gap.x, gap.y) > 8.0 or sign.end.x > 1280.0:
					_fail("What P2 picks up should be right beside their number at %s: %s" % [tag, sign])
				var spots := ["S%d" % Series.Perks.Perk.GIANT, "G"].map(
						func(what: String) -> float: return herald._shapes[what].multimesh.get_instance_transform(0).origin.x)
				if (spots[1] > spots[0]) != (sign.get_center().x > tag.get_center().x):
					_fail("The icon should be nearer to P2's number than its name, on both sides of it: %s" % [spots])
			if ticks < 40 or ticks > 75:
				_fail("What P2 has picked up should be gone after about a second and not after %d ticks" % ticks)


# The arrow for a turn comes up at the bottom edge, where people rarely are, in the middle below the crowd. If somebody runs in
# front of it, it makes way and then stays there. With motion off, it does that at once.
func _makes_way() -> void:
	_open_air()
	var bout := game.series
	var under := bout.arena.view.affine_inverse()
	var herald: Main.Ui.MatchHud.Herald = game.hud._match.herald
	var runs := bout.fighters[1]
	for still: bool in [false, true]:
		game.stage.overlay.still = still
		for kind: int in Herald.TALLER:
			for body: Main.Fighter in bout.fighters:
				body.pos = under * Vector2(250 + 260 * body.id, 300)
				body.velocity = Vector2.ZERO
			bout.coming = kind
			bout.coming_in = Series.HEADS_UP
			herald.clear()
			herald.hear(&"omen", -1, Vector2.ZERO, kind)
			var stands: Array[Rect2] = []
			for i: int in 40:
				if i == 20:
					runs.pos = under * Vector2(herald._place.x, 700)
				bout.coming_in -= 1.0 / 60
				herald.tick(1.0 / 60, game.stage.camera.position)
				if i in [0, 18, 20, 32, 39]:
					stands.append(_taken(herald))
				if i == 18 and absf(herald._place.x - 640.0) > 1.0:
					_fail("With everyone in the middle, the arrow for %s should be there too, not at %s (%s)" % [Rules.world_name(kind), herald._place, herald._others()])
			var says := "The arrow for " + Rules.world_name(kind)
			var figure: Rect2 = game.hud._match.marks._figure(runs)
			var comes: Rect2 = stands.pop_front()
			if absf(comes.size.x - stands[0].size.x) > 40.0 or (comes.position.y < stands[0].position.y + 60.0) != still:
				_fail("%s should %s: %s, then %s" % [says, "be there at once" if still else "come from below in its full size", comes, stands[0]])
			if stands[0].position.y < 525.0 or stands[0].end.y > 720.0:
				_fail("With nobody there, %s should be at the bottom edge: %s" % [says, stands[0]])
			if stands[2].intersects(figure) or stands[3].intersects(figure):
				_fail("%s should make way for P2 within 0.2 s: %s, and they're at %s" % [says, stands[2], figure])
			var goes := stands[1].get_center().distance_to(stands[2].get_center())
			if (goes < 30.0) != still:
				_fail("%s should %s when it makes way (%.0f px after a tick)" % [says, "be there at once" if still else "glide", goes])
			if absf(stands[3].get_center().x - stands[2].get_center().x) > 30.0:
				_fail("Once it has made way, %s should stay there: %s and %s" % [says, stands[2], stands[3]])


# The arrow points where the rock then goes, there and back, and it's at the end it points to. Until then the picture leans that way,
# together with everything that's drawn flat over it, and once the rock has turned it's level again. Whoever plays with the mouse still
# aims right at what they point at. The sky goes over with the canyon and never jumps. The arrow is at the bottom edge, out of the
# fight, and the score stays where it is.
func _which_way() -> void:
	_fresh_3d()
	game.rules.tilt = Rules.Tilt.NEVER
	game.rules.dynamic_camera = false
	game.next_seed = 108
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	_key(KEY_F)
	for id: int in range(1, 4):
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(90)
	var bout := game.series
	var arena := bout.arena
	var board: Main.Ui.MatchHud.Board = game.hud._match.board
	var herald: Main.Ui.MatchHud.Herald = game.hud._match.herald
	for kind: int in arena.STIRS:
		arena.other_side(kind)
		arena._stir = kind
		arena._stir_in = 0.0
		for back: bool in [false, true]:
			var trip := "The arrow for %s%s" % [Rules.world_name(kind), " back" if back else ""]
			if back:
				# Only somebody who takes a prize turns it back.
				bout.turn_over(bout.fighters[0], kind)
			for i: int in 30:
				if herald.arrow:
					break
				_ticks(1)
			_ticks(20)
			var way := herald._way
			if herald.arrow != Herald.Icon.world(kind, way) or absi(way) != 1:
				_fail("%s should be on its way, not \"%s\" (%d)" % [trip, herald.arrow, way])
				break
			if herald.box().end.y < 640.0 or board.away:
				_fail("%s should be at the bottom edge, and the score where it was: %s" % [trip, herald.box()])
			var pieces := herald._boxes()
			if pieces.size() != 1 + int(back) or signf(pieces[-1].get_center().x - pieces[0].get_center().x) != (way if back else 0):
				_fail("%s should have the number of whoever did it at its other end (%d): %s" % [trip, way, pieces])
			var low := 0.0
			var leans := 0.0
			for i: int in 60:
				if arena.turn:
					break
				low = maxf(low, _taken(herald).end.y)
				leans = maxf(leans, _leaning(kind, way))
				for body: Main.Fighter in bout.fighters:
					# What's flat over a fighter has to go with him.
					var drawn := game.stage.camera.unproject_position(game.stage.place(arena.nearest(body.center())))
					if drawn.distance_to(game.hud._match.marks.pin(body.center())) > 1.0:
						_fail("While the picture leans, P%d is at %s and his number thinks %s" % [body.id + 1, drawn, game.hud._match.marks.pin(body.center())])
						return
				if _sky_off() > 0.1:
					_fail("While the picture leans, the sky is %.1f degrees off" % _sky_off())
					return
				var rival := bout.fighters[1].center()
				game.controls.pointer = game.hud._match.marks.pin(rival)
				_ticks(1)
				var way_there := arena.on_screen(rival) - arena.on_screen(bout.fighters[0].center())
				if not arena.turn and bout.fighters[0].aim.dot(way_there.normalized()) < 0.999:
					_fail("While the picture leans by %.1f degrees, P1 should aim at P2 under the mouse (%s), not %s" \
						% [_leaning(kind, way), way_there.normalized(), bout.fighters[0].aim])
					return
			if low > 735.0:
				_fail("%s should be on the screen until the rock turns, not %.1f px below it" % [trip, low - 720.0])
			if leans < 4.0:
				_fail("Before %s goes that way (%d), the picture should lean there, not %.1f degrees" % [trip, way, leans])
			if not arena.turn or arena.turn.way != way:
				_fail("After %s, the rock should turn the way it says (%d)" % [trip, way])
				break
			var off := 0.0
			for i: int in 90:
				if not arena.turn:
					break
				_ticks(1)
				off = maxf(off, _sky_off())
			if off > 0.1:
				_fail("While the rock turns, the sky is up to %.1f degrees off" % off)
			_ticks(12)
			if herald.arrow or board.away or game.stage.Lean.turn != Basis.IDENTITY:
				_fail("Once the rock has turned, %s should be gone, the score back and the picture level" % trip)


# How many degrees the sky is off from the canyon in front of it.
func _sky_off() -> float:
	return absf(rad_to_deg(angle_difference(game.stage.sky.global_rotation.z, game.stage.world.tilt)))


# How many degrees the picture leans the way the rock is about to turn.
func _leaning(kind: Rules.World, way: int) -> float:
	var turned: Vector3 = game.stage.Lean.turn.get_euler()
	return rad_to_deg(turned.y if kind == Rules.World.SWING else -turned.z) * way


# A Swing shows both sides of the map while it turns and only the one in play before and after, there and back. The far side
# is ready before anything turns.
func _turning_rock() -> void:
	_fresh_3d()
	game.rules.tilt = Rules.Tilt.NEVER
	game.rules.restless = false
	game.next_seed = 108
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(90)
	game._blades.set_process(false)
	var bout := game.series
	var arena := bout.arena
	var world := game.stage.world
	var board: Main.Ui.MatchHud.Board = game.hud._match.board
	arena.other_side()
	_ticks(60)
	for piece: Variant in world._far._pieces:
		if piece.stale:
			_fail("The far side's rock should be ready long before it turns up")
			break
	if world._block._made < world.Block.COLUMNS:
		_fail("So should the block that both sides are carved from")
	var canyon: Transform3D = game.stage.land.transform
	# There and back, then the same again for a player who wants the scenery still.
	for way: int in 4:
		var back := way % 2 == 1
		var still := way > 1
		var trip := ("back" if back else "there") + (" with the scenery still" if still else "")
		game.rules.still = still
		if not still:
			# Everyone has had a second of warning, and that's when it comes up.
			world._block.up = 1.0
		bout._change_world(Rules.World.NORMAL if back else Rules.World.SWING, null)
		_ticks(1)
		if not arena.turn or not world._near.holds(arena.ground) or not world._far.holds(arena.far.ground):
			_fail("On the first tick of the way %s, the rock should know which side is which" % trip)
			return
		_ticks(20)
		if not world._near.visible or not world._far.visible:
			_fail("Both sides should show halfway %s" % trip)
		if world._near.transform.is_equal_approx(Transform3D.IDENTITY) != still or world.close == still:
			_fail("Only scenery that may move should be turning halfway %s" % trip)
		if still and world._near.ends.y != world._far.ends.x and world._near.ends.x != world._far.ends.y:
			_fail("One side should start where the other stops halfway %s" % trip)
		if (world._block.up > 0.0) == still:
			_fail("The block should be up halfway %s only if scenery may move" % trip)
		if world._whirl.visible == still or world.whip.is_zero_approx() != still:
			_fail("Rock should fly and the canyon rush past halfway %s only if scenery may move" % trip)
		# Some of them hang right where it was.
		if board.position.y + board.area().size.y * 0.5 > 0.0:
			_fail("The score should be out of the picture halfway %s" % trip)
		if not still:
			# Hiding what lies behind the block mustn't change anything between its corners.
			world._whirl.visible = false
			var whole := await _picture()
			game.stage.sky.visible = false
			game.stage.land.visible = false
			var gaps := _changed(whole, await _picture(), Rect2i(240, 180, 800, 520))
			game.stage.sky.visible = true
			game.stage.land.visible = true
			if gaps:
				_fail("Halfway %s the rock should be one solid block, but the canyon shows through it (%d pixels)" % [trip, gaps])
		_ticks(25)
		if arena.turn or world._far.visible or not world._near.visible or world._near.transform != Transform3D.IDENTITY or world.close or world.hush < 1.0:
			_fail("After the way %s, only the side in play should show, back in its place" % trip)
		if world._whirl.visible or not game.stage.land.transform.is_equal_approx(canyon):
			_fail("After the way %s, the canyon should stand where it did, with no rock in the air" % trip)
		_ticks(30)
		if world._block.up > 0.0:
			_fail("The block should be gone soon after the way %s" % trip)
		if board.away or board.position.y < board.TOP.y:
			_fail("The score should be back soon after the way %s" % trip)


# A blow shows in the colors of those it's about, never in white like energy.
func _blows() -> void:
	_open_air()
	var bout := game.series
	var blows := game.stage.blows
	game.stage.actors.visible = false
	game.stage.gore.visible = false
	game._blades.visible = false
	var pass_time := func(ticks: int) -> void:
		for i: int in ticks:
			blows.tick(1.0 / 60, game.stage.camera.position)
	var body := bout.fighters[1]
	body.impact = Vector2.UP
	for middle: Vector2 in [Vector2(380, 560), Vector2(3, 560)]:
		body.pos += middle - body.center()
		body.sword.fly(middle, Vector2.RIGHT) # A sword that's knocked away leaves rays behind it.
		var empty := await _as_it_is()
		var places := [_around(middle, Vector2(90, 80))]
		if middle.x < 90:
			places.append(_around(middle + Vector2(bout.arena.width, 0), Vector2(90, 80)))
		for blow: Array in [[&"ko", 0, 1], [&"absorb", 1, 0], [&"disarm", 0, 1]]:
			bout.event.emit(blow[0], blow[1], blow[2], middle, 1)
			pass_time.call(3)
			var image := await _picture()
			# At the edge of the screen a part of it shows on either side.
			var shown := places.map(func(place: Rect2i) -> int: return _changed(empty, image, place))
			var white := 0
			for place: Rect2i in places:
				white += _painted(image, place, Color.WHITE) - _painted(empty, place, Color.WHITE)
			if shown.min() < 40 or shown[0] + shown[-1] * (places.size() - 1) < 400 or white > 0:
				_fail("A %s at %s should show, but not in white (%s and %d pixels)" % [blow[0], middle, shown, white])
			pass_time.call(40)
			game.stage.overlay.time += 1.0
	# Nobody is knocked through the floor.
	var middle := Vector2(380, 560)
	body.pos += middle - body.center()
	body.impact = Vector2.DOWN
	var before := await _as_it_is()
	bout.event.emit(&"ko", 0, 1, middle, 1)
	pass_time.call(3)
	var stomped := await _picture()
	var above := _changed(before, stomped, _around(middle - Vector2(0, 40), Vector2(90, 36)))
	var below := _changed(before, stomped, _around(middle + Vector2(0, 50), Vector2(90, 36)))
	if above < 400 or below:
		_fail("Rays should stand up from someone who was hit from above (%d pixels, %d below them)" % [above, below])
	pass_time.call(40)
	# What catches a cut stays round whoever dashed into it.
	bout.event.emit(&"absorb", 1, 0, middle, 1)
	body.pos.x += 220
	pass_time.call(3)
	var after := await _picture()
	var near := _changed(before, after, _around(body.center(), Vector2(90, 80)))
	var left := _changed(before, after, _around(middle, Vector2(90, 80)))
	if near < 400 or left * 2 > near:
		_fail("The ring of a block should go along with the fighter (%d pixels there, %d left behind)" % [near, left])
	pass_time.call(40)
	# A dash leaves a wake behind it, whichever way it goes, and it's still there for a moment when it's over.
	for way: Vector2 in [Vector2.LEFT, Vector2.UP, Vector2(1, 1).normalized()]:
		body.pos = middle
		var bare := await _as_it_is()
		body.dash = Main.Fighter.DASH_WINDOW
		body.dash_way = way
		for i: int in 6:
			body.pos += way * 15
			pass_time.call(1)
		var seen: Array[int] = []
		for rest: float in [0.05, 0.0, 0.0]:
			body.dash = rest
			pass_time.call(0 if rest else 2 if seen.size() < 3 else 20)
			var image := await _picture()
			for off: float in [60.0, -46.0]:
				seen.append(_changed(bare, image, _around(body.center() + way * off, Vector2(20, 20))))
		if seen[1] < 250 or seen[3] < 100 or seen[0] + seen[2] + seen[4] + seen[5] > 0:
			_fail("A dash to %s should leave a wake behind it for a moment and nothing ahead of it: %s" % [way, seen])


# A cut lights the edge of the rock beside it, a knockout that of the rock around, and nothing stays lit.
func _lit_rock() -> void:
	_open_air(2)
	var bout := game.series
	var arena := bout.arena
	for side: Vector2 in [Vector2(0, 240), Vector2(480, 800), Vector2(1040, 1280)]:
		Stage.rock(arena, Vector2(side.x, 520), Vector2(side.y, 680), Arena.Ground.DIRT)
	for node: Node3D in [game.stage.actors, game.stage.gore, game.stage.blows, game.stage.heat]:
		node.visible = false
	game._blades.visible = false
	game.hud.visible = false
	game.stage.tick(0.0, true)
	game.stage.world._near.tick(Rect2(0, 88, 1280, 608), 200)
	var dark := await _as_it_is()
	var everything := Rect2i(Vector2i.ZERO, dark.get_size())
	var edge := func(x: float) -> Rect2i: return _around(Vector2(x, 520), Vector2(30, 8))
	for x: float in [640.0, 1275.0]:
		bout.event.emit(&"dig", 0, -1, Vector2(x, 510), 60)
		game.stage.tick(0.05, true)
		var image := await _picture()
		var near := _changed(dark, image, edge.call(x))
		var across := _changed(dark, image, edge.call(35.0))
		var far := _changed(dark, image, edge.call(510.0 if x > 1000 else 1080.0))
		if near < 100 or (across > 50) != (x > 1000) or far:
			_fail("A cut at x=%d should light the rock beside it alone, across the edge too (%d, %d and %d pixels)" % [x, near, across, far])
		game.stage.tick(0.7, true)
		var after := _changed(dark, await _picture(), everything)
		if after:
			_fail("Rock should go dark again after a cut at x=%d (%d pixels)" % [x, after])
	bout.event.emit(&"ko", 0, 1, Vector2(640, 440), 1)
	for reached: bool in [false, true]:
		game.stage.tick(0.15 if reached else 0.05, true)
		var struck := await _picture()
		var lit := _changed(dark, struck, edge.call(780.0 if reached else 640.0))
		var later := 0 if reached else _changed(dark, struck, edge.call(780.0))
		if lit < 100 or later:
			_fail("A knockout's light should run outwards through the rock (%d pixels where it is, %d ahead of it)" % [lit, later])


# Behind the menus the canyon steps back. The title gets all of it, and a match its own sun.
func _calm_canyon() -> void:
	_fresh_3d()
	game.stage.weather.choice = 0 # Dust hides the sun as well.
	_ticks(2)
	var air := func() -> Array:
		return [game.hud._lobby.canyon._far[0].get_shader_parameter(&"air").a, game.stage.sky._air.get_shader_parameter(&"veil").a]
	var seen := {"title": air.call()}
	_key(KEY_ENTER)
	_ticks(60)
	seen["menu"] = air.call()
	_key(KEY_ESCAPE)
	_ticks(60)
	seen["title again"] = air.call()
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	_ticks(60)
	# Dust veils the sun as well, so this map gets fine weather.
	game.stage.weather.choice = 0
	_play()
	_ticks(1)
	seen["match"] = [0.0, air.call()[1]]
	for place: String in seen:
		if (seen[place].min() > 0.3) != (place == "menu") or (place != "menu" and seen[place].max() > 0.0):
			_fail("Only behind the menus the canyon may step back, not like this: %s %s" % [place, seen[place]])


# Clouds and balloons move behind the fight, and stars after dark. The weather comes and goes. A
# player who wants the scenery still sees none of that.
func _living_canyon() -> void:
	for night: bool in [false, true]:
		_open_air(2 if night else 1)
		var stage: Main.Stage = game.stage
		for child: Node in stage.get_children():
			if child is Node3D and child != stage.camera and child != stage.brow:
				child.visible = false
		stage._pane.visible = false
		game.hud.visible = false
		game._blades.visible = false
		stage.tick(0.0, true)
		var before := await _picture()
		stage.tick(2.0, true)
		if (await _picture()).get_data() != before.get_data():
			_fail("With the scenery still, nothing should move behind the fight (%s)" % ("night" if night else "day"))
		for part: Node3D in [stage.backdrop, stage.sky]:
			part.tick(2.0)
			var after := await _picture()
			var moved := _changed(before, after, Rect2i(0, 0, 1280, 240))
			if (moved > 60) != (part == stage.backdrop or night):
				_fail("Only by night should the sky itself move behind the wind (%s by %s: %d pixels)" % [part.get_script().resource_path, "night" if night else "day", moved])
			before = after
		stage.tick(0.0, true)
		var fine := await _picture()
		var kinds: Array = Main.Stage.Look.hour.weathers.keys()
		for kind: int in range(1, kinds.size()):
			stage.weather.choice = kind
			stage.weather.arrange(108)
			var came := await _picture()
			stage.weather.tick(0.6)
			stage.sky.tick(0.6)
			var later := await _picture()
			stage.tick(0.0, true)
			# The stars went on twinkling meanwhile. Their clock comes back to nearly the same time.
			stage.sky.tick(-0.6)
			var gone := await _picture()
			var sky_box := Rect2i(0, 0, 1280, 300)
			# Falling stars are thin, so a shower of them doesn't cover much of the sky at a time.
			var shows := _changed(fine, came, sky_box)
			var moves := _changed(came, later, sky_box)
			if shows < 200 or moves < 60:
				_fail("The %s should show and move behind the fight (%d and %d pixels)" % [kinds[kind], shows, moves])
			var left := _changed(fine, gone, Rect2i(0, 0, 1280, 720))
			if left > 10:
				_fail("With the scenery still, there should be nothing left of the %s, not %d pixels" % [kinds[kind], left])


# A lot of rock and the end of a turn jolt the fight on the screen down, and the canyon most of all when it lands on its back. It soon
# comes to rest, and for a player who wants the picture still it never moves.
func _jolts() -> void:
	_open_air()
	var bout := game.series
	var left := bout.arena.view.affine_inverse() * Vector2(100, 360)
	var shown := func() -> Vector2: return game.stage.camera.unproject_position(Main.Stage.place(left))
	# The camera takes its place in the new arena.
	game.stage.tick(1.0 / 60, false)
	for one: Array in [
		["A great rock", &"crash", 400, true, false, 2.0],
		["A small rock", &"crash", 30, true, false, 0.0],
		["The end of a turn", &"turned", 0, true, false, 2.0],
		["The canyon landing on its back", &"", 0, true, false, 11.0],
		["A great rock with Dynamic Camera off", &"crash", 400, false, false, 0.0],
		["A great rock with Still Scenery on", &"crash", 400, true, true, 0.0],
	]:
		bout.rules.dynamic_camera = one[3]
		var before: Vector2 = shown.call()
		if one[1]:
			game.stage._event(one[1], 0, -1, left, one[2])
		else:
			game.stage.jolt.land(bout)
		game.stage.tick(1.0 / 60, one[4])
		var moved: Vector2 = shown.call() - before
		if moved.distance_to(Vector2(0, one[5])) > 0.3:
			_fail("%s should move the picture down by %s pixels, not by %s" % [one[0], one[5], moved])
		for i: int in 30:
			game.stage.tick(1.0 / 60, one[4])
		if before.distance_to(shown.call()) > 0.1:
			_fail("%s should have left the picture at rest after half a second, not at %s" % [one[0], shown.call() - before])


# Whoever is out leaves a big skull in their own color, with the stone of whoever did it on its left. If they only lost their
# sword, there's none. A throw that knocks somebody out lights up the whole way it came, in the color of whoever threw it, even
# by way of the floor. One that gets nobody leaves nothing like that, but it lies in a pool of its own light.
func _blade_light() -> void:
	_open_air(1)
	game._blades.set_process(false)
	var bout := game.series
	bout.rules.disarms = true
	bout.perks.prize = null
	bout.perks._to_come = 0
	var stage: Main.Stage = game.stage
	Stage.rock(bout.arena, Vector2(0, 432), Vector2(1280, 456))
	for body: Main.Fighter in bout.fighters:
		body.pos = Vector2(150 + 300 * body.id, 432)
	# P3 slashes at P4, and then throws at P2, who's far away, so that it bounces off the floor halfway.
	var hunter := bout.fighters[2]
	var near := bout.fighters[3]
	var far := bout.fighters[1]
	hunter.pos = near.pos - Vector2(36, 0)
	hunter.swing = Vector2.RIGHT
	hunter.sword.slash()
	bout.cut(hunter.sword, near, &"slash")
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var mark := marks._marks[near.id]
	if near.sword.in_hand() or not near.hp or mark.lone:
		_fail("P3 should only cut the sword out of P4's hand, and leave no skull for that")
	near.protection = 0.0
	bout.cut(hunter.sword, near, &"slash")
	_ticks(9)
	if bout.freeze > 0.0001 or mark.whole:
		_fail("First there's only the cut and then the blood, and nothing lies over them yet")
	_ticks(11)
	var room := Rect2i(mark.box()).grow(2) # For its soft edge.
	var shown := await _picture()
	mark.whole = 0.0
	mark.news = 0.0
	marks.queue_redraw()
	var bare := await _picture()
	var bone := _painted(shown, room, Main.Ui.Look.CREW[near.id][0])
	var left := Rect2i(room.position, Vector2i(room.size.x / 3, room.size.y))
	var stone := _painted(shown, left, Main.Ui.Look.CREW[hunter.id][0]) - _painted(bare, left, Main.Ui.Look.CREW[hunter.id][0])
	var outside := _changed(shown, bare, room.grow(60)) - _changed(shown, bare, room) # Farther off, the canyon itself moves a little.
	if bone < 600 or stone < 150 or outside:
		_fail("P4 should leave a yellow skull with P3's blue stone on its left, all in its room (%d and %d pixels, %d outside)" \
			% [bone, stone, outside])
	bout.rules.disarms = false
	bout.perks.give(hunter.id, Main.Series.Perks.Perk.BOUNCE)
	hunter.pos = Vector2(1000, 250)
	hunter.sword.home()
	hunter.sword.fly(hunter.center(), Vector2(-275, 184).normalized())
	var spots: Array[Vector2] = []
	for i: int in 60:
		far.pos = Vector2(450, 250)
		far.ground = null # Or the floor takes them back, and the sword gets them before it bounces.
		_ticks(1)
		if far.hp <= 0:
			break
		spots.append(hunter.sword.pos)
	for share: float in [0.25, 0.5, 0.75]:
		var at := spots[int(spots.size() * share)]
		var way := await _shine_of(stage.verdict, at, Vector2(20, 20))
		if far.hp or way.w < 200 or way.z < way.x + 0.1:
			_fail("The whole way from P3 to P2 should light up in blue (%d pixels at %s, %s)" % [way.w, at, way])
	if (await _shine_of(stage.verdict, Vector2(725, 120), Vector2(60, 60))).w:
		_fail("There should be no light where the sword hasn't been")
	stage.tick(0.5, false)
	if (await _shine_of(stage.verdict, Vector2(640, 360), Vector2(640, 360))).w:
		_fail("The light of a throw should be gone half a second later")
	# P1 throws at the floor in front of them.
	var other := bout.fighters[0]
	other.sword.fly(other.center(), Vector2(0.6, 0.8))
	_ticks(30)
	# The light breathes, so look at it when it's widest.
	stage.beacons._clock = stage.beacons.BREATH * 0.25
	stage.tick(1.0 / 60, false)
	var wasted := await _shine_of(stage.verdict, other.center(), Vector2(150, 150))
	var pool := await _shine_of(stage.beacons, other.sword.pos - Vector2(0, 20), Vector2(20, 10))
	if other.sword.in_hand() or wasted.w or pool.w < 120 or pool.y < pool.x + 0.1:
		_fail("A sword that sticks in the floor should lie in green light and nothing else (%d and %d pixels, %s)" % [pool.w, wasted.w, pool])
	# Whoever holds their sword stands in its light. It's gone while the beam is out, and once they've lost it.
	hunter.sword.home()
	for story: String in ["with their sword", "while its beam is out", "without it"]:
		if story == "while its beam is out":
			hunter.sword.dark = true
			hunter.sword.rest = 1.0
		elif story == "without it":
			hunter.sword.fly(hunter.center(), Vector2.LEFT)
		stage.beacons.tick(0.0, stage.camera.position)
		var lit := await _shine_of(stage.beacons, hunter.center() - Vector2(0, 12), Vector2(30, 30))
		if lit.w > 0 if story != "with their sword" else lit.w < 600 or lit.z < lit.x + 0.1 or lit.z < lit.y + 0.05:
			_fail("P3 %s shouldn't look like this: %d pixels of light, %s" % [story, lit.w, lit])
	# The golden sword is solid gold in anybody's hand.
	var metal: Array[int] = [0, 0]
	for golden: int in 2:
		hunter.sword = Main.Fighter.Sword.new(hunter.id, bout.arena)
		hunter.sword.golden = golden == 1
		for i: int in 40: # By then the glint has run off the blade.
			stage.tick(1.0 / 60, false)
		var held := await _picture()
		for tone: Color in Main.Blades.Blade.GILDED:
			metal[golden] += _painted(held, _around(hunter.center(), Vector2(60, 60)), tone, 3)
		var worn := await _shine_of(stage.beacons, hunter.center(), Vector2(60, 60))
		if worn.z < worn.x + 0.1:
			_fail("P3 should stand in blue light and never in golden: %s" % worn)
	if metal[0] or metal[1] < 10:
		_fail("P3 should only hold gold with the golden sword: %s pixels" % [metal])


# A sword that blows up flings people about, so nobody in the middle of that may be out of sight for more than a moment.
func _see_through_the_blast() -> void:
	_open_air()
	var bout := game.series
	var victim := bout.fighters[1]
	var blades := game._blades
	blades.set_process(false)
	bout.event.emit(&"boom", 2, -1, victim.center(), 80)
	for i: int in 4:
		blades._process(1.0 / 60)
		game.stage.tick(1.0 / 60, false)
	var shown := await _picture()
	blades.visible = false
	var bare := await _picture()
	var body := _around(victim.center(), Vector2(12, 20))
	var hidden := _changed(shown, bare, body, 0.2)
	var wave := _changed(shown, bare, _around(victim.center(), Vector2(100, 100)))
	if wave < 400 or hidden * 4 > body.get_area():
		_fail("Four frames into a blast its wave should show but not hide who's in it: %d pixels, %d of %d on them" % [wave, hidden, body.get_area()])


# A prize that turns the canyon doesn't look like one for a sword: it's a square card with a toy canyon under a light sky. That turns
# the way the real one will, and an arrow round it says so. If the real one lies on its back already, the toy lies at first and
# stands up.
func _turning_card() -> void:
	const Card := Main.Blades.Card
	_open_air()
	var bout := game.series
	var blades := game._blades
	blades.set_process(false)
	var ages := [Card.WAITS * 0.9, Card.WAITS + Card.TURNS * 0.5, Card.WAITS + Card.TURNS + Card.HOLDS * 0.5]
	bout.arena.far = null
	bout.arena.way = 1
	for world: Rules.World in [Rules.World.NORMAL, Rules.World.SWING, Rules.World.ROLL, Rules.World.FLIP, Rules.World.TILT]:
		var prize := Series.Perks.Prize.new(Vector2(640, 250), Series.Perks.Perk.GIANT, world)
		bout.perks.prize = prize
		var box := _around(prize.center(), Vector2(45, 45))
		# How much of the sky shows and where the middle of that is: before the card turns, halfway and after.
		var skies: Array[int] = []
		var places: Array[Vector2] = []
		var shown: Image
		for age: float in ages:
			prize.age = age
			blades.queue_redraw()
			var picture := await _picture()
			skies.append(_painted(picture, box, Card.SKY, 3))
			places.append(_middle_of(picture, box, Card.SKY) - Vector2(45, 45))
			shown = shown if shown else picture
		if world == Rules.World.NORMAL:
			if skies.max() > 0:
				_fail("A prize for a sword should have nothing of the tone of those for the canyon: %s" % [skies])
			continue
		blades.visible = false
		var bare := await _picture()
		blades.visible = true
		var size := Vector2i.ZERO
		for i: int in 90:
			size.x += int(_changed(shown, bare, Rect2i(box.position + Vector2i(i, 0), Vector2i(1, 90))) > 0)
			size.y += int(_changed(shown, bare, Rect2i(box.position + Vector2i(0, i), Vector2i(90, 1))) > 0)
		if skies[0] < 100 or size.x < 40 or size.y < 40:
			_fail("A prize that brings %s should be a card with a light sky: %s %s" % [Rules.world_name(world), size, skies])
		if world == Rules.World.TILT and skies[2] * 2 > skies[0]:
			_fail("The card of TILT should fall onto its back: %s" % [skies])
		if world == Rules.World.SWING and (skies[1] * 2 > skies[0] or skies[2] * 2 < skies[0]):
			_fail("The card of SWING should turn like a door: %s" % [skies])
		if world == Rules.World.ROLL:
			if places[0].y > -3 or places[2].x < 3:
				_fail("The card of ROLL should tip over to the right: %s" % [places])
		if world == Rules.World.FLIP:
			if places[0].y > -3 or places[1].x < 3 or places[2].y < 3:
				_fail("The card of FLIP should go over to the right and end up on its head: %s" % [places])
			# On its head already, the canyon goes back the way it came, so past the right again.
			bout.arena.world = world
			bout.arena.way = -1
			prize.age = ages[1]
			blades.queue_redraw()
			var beside := _middle_of(await _picture(), box, Card.SKY).x - 45
			if beside < 3:
				_fail("The card of FLIP should turn back over the right, not %.0f px from its middle" % beside)
		if world != Rules.World.TILT:
			# Whether it's the way there or back, the arrow goes the way the canyon will. If that's to the right, a swing's head and a
			# flip's are low on that side. A roll's is high there, but if it goes to the left, that's where its tail hangs down.
			var right := Rect2i(box.position + Vector2i(45, 0), Vector2i(45, 90))
			var arrows: Array[Vector2] = []
			prize.age = ages[0]
			for back: bool in [false, true]:
				for way: int in [1, -1]:
					bout.arena.world = world if back else Rules.World.NORMAL
					bout.arena.way = way
					blades.queue_redraw()
					arrows.append(_middle_of(await _picture(), right, Main.Ui.Look.PAPER))
			var lower := (arrows[0].y - arrows[1].y) * (-1 if world == Rules.World.ROLL else 1)
			if lower < 1 or arrows[0].distance_to(arrows[2]) > 0.5 or arrows[1].distance_to(arrows[3]) > 0.5:
				_fail("The arrow of %s should go the way the canyon will turn, there and back: %s" % [Rules.world_name(world), arrows])
			bout.arena.world = Rules.World.NORMAL
			bout.arena.way = 1
	bout.arena.start_lying()
	var there := Vector2i(blades._put(bout.arena, bout.perks.prize.center(bout.arena.down)))
	var lies: Array[int] = []
	for age: float in ages:
		bout.perks.prize.age = age
		blades.queue_redraw()
		lies.append(_painted(await _picture(), Rect2i(there - Vector2i(45, 45), Vector2i(90, 90)), Card.SKY, 3))
	if lies[0] * 2 > lies[2]:
		_fail("While the canyon lies on its back, the card should lie at first and then stand: %s" % [lies])


# How many pixels this puts into a part of the screen (w), and how much redder, greener and bluer they get on average.
func _shine_of(what: Node3D, at: Vector2, half: Vector2) -> Vector4:
	var box := _around(at, half).intersection(Rect2i(0, 0, 1280, 720))
	var shown := await _picture()
	what.visible = false
	var bare := await _picture()
	what.visible = true
	var sum := Vector4.ZERO
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			var one := shown.get_pixel(x, y)
			var other := bare.get_pixel(x, y)
			var more := Vector4(one.r - other.r, one.g - other.g, one.b - other.b, 0.0)
			if more.length() > 0.06:
				sum += more + Vector4(0, 0, 0, 1)
	var count := maxf(sum.w, 1.0)
	return Vector4(sum.x / count, sum.y / count, sum.z / count, sum.w)


# Four fighters in a row in an empty arena, with their markers at rest.
func _open_air(light := 0, mode := Series.Mode.LAST) -> void:
	_fresh_3d()
	game.rules.mode = mode
	game.rules.tilt = Rules.Tilt.NEVER
	game.rules.light = light
	game.rules.dynamic_camera = false
	game.next_seed = 108
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(110) # By then "GO!" has left the score.
	Stage.clear(game.series.arena)
	for body: Main.Fighter in game.series.fighters:
		body.pos = Vector2(250 + 260 * body.id, 400)
		body.ground = null # Whoever started on a slab would still be standing on it.
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = true
	marks.tick(1.0)


# The picture as things stand, without any time going by.
func _as_it_is() -> Image:
	game.stage.tick(0.0, true)
	return await _picture()


# The part of the screen this far around a place in the arena.
func _around(at: Vector2, half: Vector2) -> Rect2i:
	return Rect2i(game.series.arena.view * Rect2(at - half, half * 2))


# How many pixels in this part of the screen look different in the other picture, by more than so much.
func _changed(one: Image, other: Image, box: Rect2i, slack := 0.06) -> int:
	var count := 0
	box = box.intersection(Rect2i(Vector2i.ZERO, one.get_size()))
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			var a := one.get_pixel(x, y)
			var b := other.get_pixel(x, y)
			count += int(Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() > slack)
	return count


# How many pixels in this part of the screen are this color. In the 3D scene, one can be off by a few steps.
func _painted(image: Image, box: Rect2i, color: Color, slack := 0) -> int:
	var count := 0
	box = box.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			var pixel := image.get_pixel(x, y)
			count += int(maxi(maxi(absi(pixel.r8 - color.r8), absi(pixel.g8 - color.g8)), absi(pixel.b8 - color.b8)) <= slack)
	return count


# The middle of everything in this part of the screen that's this color, from its upper left corner.
func _middle_of(image: Image, box: Rect2i, color: Color) -> Vector2:
	var sum := Vector3.ZERO
	for y: int in box.size.y:
		for x: int in box.size.x:
			if _painted(image, Rect2i(box.position + Vector2i(x, y), Vector2i.ONE), color, 3):
				sum += Vector3(x, y, 1)
	return Vector2(sum.x, sum.y) / maxf(sum.z, 1.0)


# New rules keep coming, and every page of them has to fit in its panel.
func _house_pages() -> void:
	_fresh_3d()
	_key(KEY_O)
	var screen := game.settings
	for page: Settings.Page in [Settings.Page.MATCH, Settings.Page.PERKS, Settings.Page.ROOFS, Settings.Page.SOUND]:
		screen.page = page
		if screen.row_rect(screen.count() - 1).end.y + 12 > Settings.SAVE.position.y:
			_fail("The %s page has more rows than its panel holds" % Settings.TABS[page])
	# The button to save lights up as soon as there's something to save, and goes out once it's put back.
	for page: Settings.Page in [Settings.Page.MATCH, Settings.Page.PERKS, Settings.Page.ROOFS]:
		screen.page = page
		screen.index = 1
		for lit: bool in [false, true, false]:
			if screen.changed() != lit:
				_fail("On the %s page there must be %s to save" % [Settings.TABS[page], "something" if lit else "nothing"])
			_key(KEY_D)
		_key(KEY_A)
	screen.layouts[2].clear(0, 0, 0)
	if not screen.changed():
		_fail("A key that's gone must be something to save")


# How loud things are and how hard pads shake can change while a match is paused. The rules of play can't.
func _volumes() -> void:
	var path := "user://test-volumes-%d.cfg" % OS.get_process_id()
	_boot(path)
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
		_key(key)
	_play()
	_ticks(68)
	_key(KEY_ESCAPE)
	_ticks(30)
	_key(KEY_O)
	_key(KEY_TAB)
	var screen := game.settings
	if not screen or screen.page != Settings.Page.SOUND:
		_fail("The sound must be within reach while a match is paused")
		return
	_key(KEY_D) # As loud as it goes already
	for i: int in 3:
		_key(KEY_A)
	_key(KEY_S)
	for i: int in 12: # Two more than it takes
		_key(KEY_A)
	_key(KEY_S)
	for i: int in 3:
		_key(KEY_A)
	if screen.value(0) != "7" or screen.value(1) != "OFF" or screen.value(2) != "4":
		_fail("Three steps down from the top is 7, twelve is off and three down from 7 is 4, not %s, %s and %s" % [screen.value(0), screen.value(1), screen.value(2)])
	_key(KEY_ENTER)
	var kept := Rules.new()
	if kept.read_from(path) != OK or kept.music_volume != 7 or kept.effects_volume != 0 or kept.rumble != 4:
		_fail("Volumes and rumble saved from pause must be there next time")
	kept.music_volume = 10
	kept.effects_volume = 10
	kept.rumble = 7
	for key: StringName in Rules.OPTIONS:
		if kept.get(key) != Rules.new().get(key):
			_fail("Saving the volume from pause changed %s" % key)
	if game.rules.music_volume != 7 or not game.series or not game.paused:
		_fail("Saving the volume must take effect and return to the same break")
	DirAccess.remove_absolute(path)


# Whoever changes how hard pads shake feels it in their own, and nobody else does.
func _shakes() -> void:
	_fresh_3d()
	for i: int in 2:
		_key(KEY_ENTER)
	for button: JoyButton in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN]:
		_pad(5, button)
	_ticks(40)
	var felt := {}
	game._rumble.shake = func(pad: int, heavy: float, _light: float, _seconds: float) -> void:
		felt.get_or_add(pad, []).append(heavy)
	_pad(5, JOY_BUTTON_DPAD_LEFT)
	_ticks(40)
	_key(KEY_A)
	_ticks(40)
	if game.settings.value(2) != "5" or felt.keys() != [5] or felt[5].size() != 2:
		_fail("RUMBLE went to %s and shook %s" % [game.settings.value(2), felt])


# The title draws its own buttons, so each needs a click of its own.
func _title_buttons() -> void:
	for key: Key in [KEY_ENTER, KEY_SPACE, KEY_O, KEY_H]:
		_fresh_3d()
		_click(Main.Ui.TITLE[key].get_center())
		var reached := {
			KEY_ENTER: game.page == Controls.Page.MODE, KEY_SPACE: game.series != null,
			KEY_O: game.settings != null, KEY_H: game.guide,
		}
		for other: Key in reached:
			if reached[other] != (other == key):
				_fail("Clicking the title's %s button went to the wrong place" % OS.get_keycode_string(key))


# Somebody loses their sword at the first cut and their head at the next, or their head right away. Every power-up is on the
# sword while its row is chosen, a card that turns the canyon hangs in front of him, and both are gone after that. Nobody who acts out
# a rule hides behind the tabs, and what he says fits between his feet and the buttons.
func _fenced_out() -> void:
	_fresh_3d()
	_key(KEY_O)
	var screen := game.settings
	var cast: Variant = game.hud._lobby.cast
	var demo: Variant = game.hud._lobby.demo
	var tabs := Settings.tab_rect(0).end.y
	for page: Settings.Page in [Settings.Page.MATCH, Settings.Page.PERKS, Settings.Page.ROOFS, Settings.Page.SOUND]:
		screen.page = page
		for row: int in screen.count():
			screen.index = row
			var highest := INF
			for i: int in 150:
				_ticks(1)
				if cast.there(0) and cast.hire(0).model.visible and not demo.twist:
					highest = minf(highest, _head(cast.hire(0).model).position.y)
			if highest < tabs + 10:
				_fail("%s under %s: his head goes up to %d, behind the tabs, which end at %d" % [screen.label(row), Settings.TABS[page], highest, tabs])
			if page == Settings.Page.PERKS and row:
				var card := screen.card(row)
				if demo._kit != ([] if card >= 0 else [row - 1]) or demo._card != (Perks.TURNS[card] if card >= 0 else Rules.World.NORMAL):
					_fail("%s must be on show, not %s on the sword and card %d" % [screen.label(row), demo._kit, demo._card])
				_key(KEY_RIGHT)
				_ticks(2)
				if demo._kit or demo._card:
					_fail("%s is off, so it can't be on show" % screen.label(row))
				_key(KEY_RIGHT)
			var before := screen.draft
			screen.draft = before.duplicate() as Rules
			for mode: Rules.Mode in Rules.modes():
				screen.draft.mode = mode
				for i: int in 11:
					_key(KEY_RIGHT)
					var lines := Menu.wrap(screen.hint(), Options.WORDS, Options.LINE)
					if Options.SPEAKER.y + lines.size() * (Options.WORDS + 8) + 18 > Settings.RESET.position.y:
						_fail("There's no room above the buttons for '%s'" % screen.hint())
			screen.draft = before
	screen.page = Settings.Page.MATCH
	screen.index = Settings.ROWS[Settings.Page.MATCH].find(&"disarms")
	for at_once: bool in [false, true]:
		screen.draft.disarms = not at_once
		var goes: Array[String] = []
		var takes := Rect2()
		for i: int in 200:
			_ticks(1)
			if demo._slain or cast.hired(2) and cast.there(2):
				var now := "halves" if demo._slain else "armed" if cast.hire(2).model.figure.armed > 0.0 else "bare"
				if not goes or goes.back() != now:
					goes.append(now)
			if demo._slain:
				if not demo._victim.wreck or cast.hire(2).model.visible:
					_fail("Whoever has been cut in two must be there as two halves, and only as those")
					break
				takes = takes.merge(_takes_up(demo._victim)) if takes else _takes_up(demo._victim)
		if goes != (["armed", "halves"] if at_once else ["armed", "bare", "halves"]):
			_fail("With one cut %s, somebody with a sword must go through this: %s" % ["enough" if at_once else "too few", goes])
		if takes.position.x < Options.LEFT + Options.WIDE - 4 or takes.end.x > 1280 or takes.position.y < tabs:
			_fail("The halves must stay beside the rules, in the picture and below the tabs, not at %s" % takes)
		if demo._kit or demo._card:
			_fail("Only the page of the power-ups may show any, but there's still %s and card %d" % [demo._kit, demo._card])
	_key(KEY_DOWN)
	_ticks(45)
	if demo._victim.wreck:
		_fail("Nobody's halves may still lie there half a second after another rule has been chosen")


# TILT WORLD shows what it does: the canyon falls onto its back, he runs into the picture and back, and it gets up again, unless
# it always lies there. He turns to where he runs and has a shadow for as long as it isn't up. It's back up on any other row and
# once the settings are closed.
func _tipped_over() -> void:
	const LIES := 13.0
	_fresh_3d()
	_key(KEY_O)
	var screen := game.settings
	var canyon: Variant = game.hud._lobby.canyon
	var demo: Variant = game.hud._lobby.demo
	var star: Variant = game.hud._lobby.cast.hire(0).model
	screen.page = Settings.Page.MATCH
	var row: int = Settings.ROWS[Settings.Page.MATCH].find(&"tilt")
	for tilt: Rules.Tilt in [Rules.Tilt.NEVER, Rules.Tilt.SOMETIMES, Rules.Tilt.FALLS, Rules.Tilt.ALWAYS]:
		screen.index = row + 1
		_ticks(60)
		screen.index = row
		screen.draft.tilt = tilt
		var went: Array[bool] = []
		var deepest := 0.0
		var off := 0.0
		var most := -1.0
		var least := 1.0
		var unlike := 0
		for i: int in 480:
			_ticks(1)
			if demo.since > demo.TIPS:
				break
			unlike += int(demo._shade.visible != (canyon.rise > 0.0))
			if canyon.rise > LIES or is_zero_approx(canyon.rise):
				var lies: bool = canyon.rise > LIES
				if not went or went.back() != lies:
					went.append(lies)
			if canyon.rise > LIES:
				deepest = minf(deepest, star.position.z)
				most = maxf(most, sin(star._front))
				least = minf(least, sin(star._front))
				# The eye sways a little.
				var drawn := game.stage.camera.unproject_position(star.global_position)
				off = maxf(off, drawn.distance_to(canyon.on_screen(star.position)))
		var name_ := screen.value(row)
		var wanted: Array = {Rules.Tilt.NEVER: [false], Rules.Tilt.ALWAYS: [false, true]}.get(tilt, [false, true, false])
		if went != wanted:
			_fail("With %s the canyon must lie on its back like this: %s, not %s" % [name_, wanted, went])
		if tilt and (deepest > -12.0 or least > -0.9 or most < 0.9):
			_fail("With %s he must run into the picture and back out, looking where he goes, not to %.1f with a look from %.1f to %.1f" % [name_, deepest, least, most])
		if off > 12.0:
			_fail("While the canyon lies there, he's %.1f pixels away from where he's said to be" % off)
		if unlike:
			_fail("With %s his shadow was there without the canyon on its back, or the other way round, for %d ticks" % [name_, unlike])
	_key(KEY_S)
	_ticks(40)
	if canyon.rise:
		_fail("On the next row the canyon must be back up, not %.1f high" % canyon.rise)
	_key(KEY_W)
	screen.draft.still = true
	_ticks(2)
	var stands: Transform3D = star.global_transform
	_ticks(60)
	if canyon.rise < LIES or star.global_transform != stands or not demo._shade.visible:
		_fail("Without motion the canyon must just lie there, and he must just stand there with his shadow")
	_key(KEY_ESCAPE)
	_ticks(40)
	if game.settings or canyon.rise or demo._shade.visible:
		_fail("Once the settings are closed, the canyon must be back up and the shadow gone")


# The guide shows one move at a time. Every button is there to try: the page turns to its move, and the fighter of whoever
# pressed it does it.
func _every_move() -> void:
	_fresh_3d()
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
		_key(key)
	_pad(5, JOY_BUTTON_A)
	_key(KEY_H)
	_ticks(60)
	var drill: Drill = game.hud.drill
	var lobby: Variant = game.hud._lobby
	var second := game.controls.seat_of(5)
	var asks := Rect2i(735, 565, 256, 26)
	var asked := _painted(await _picture(), asks, Main.Ui.Look.GOLD[1])
	for press: Array in [[Drill.Move.JUMP, KEY_W, 0], [Drill.Move.THROW, KEY_E, 0], [Drill.Move.SLASH, JOY_BUTTON_RIGHT_SHOULDER, second], [Drill.Move.DASH, JOY_BUTTON_X, second]]:
		var move: int = press[0]
		var plate := Rect2i(_sign_of(move))
		var tint: Color = Main.Ui.Look.CREW[press[2]][0]
		var before := _painted(await _picture(), plate, tint)
		if press[2]:
			_pad(5, press[1])
		else:
			_key(press[1])
		_ticks(1)
		var lit := _painted(await _picture(), plate, tint)
		if not game.guide or drill.at != move or drill.who != press[2] or lit < before + 1500:
			_fail("P%d's button must turn the page to move %d: move %d by P%d, %d and then %d pixels in their color" % [press[2] + 1, move, drill.at, drill.who + 1, before, lit])
		_ticks(40)
		if not lobby.cast.there(press[2]):
			_fail("The fighter of P%d must show move %d" % [press[2] + 1, move])
	var image := await _picture()
	var left := _painted(image, asks, Main.Ui.Look.GOLD[1])
	if asked < 300 or left > asked / 10:
		_fail("The guide must ask for a button until somebody tries one: %d, then %d golden pixels" % [asked, left])
	for known: Array in [[Drill.Move.JUMP, 0], [Drill.Move.SLASH, second]]:
		var ticked := _painted(image, Rect2i(_sign_of(known[0])), Main.Ui.Look.CREW[known[1]][0])
		if ticked < 80 or ticked > 500:
			_fail("Move %d must have a check in the color of P%d, who has tried it, but %d pixels have it" % [known[0], known[1] + 1, ticked])
	# Left alone, it goes on with the next one.
	var turns: Array[int] = []
	for i: int in 900:
		_ticks(1)
		if not turns or turns.back() != drill.at:
			turns.append(drill.at)
	if turns.slice(0, 3) != [Drill.Move.DASH, Drill.Move.DROP, Drill.Move.MOVE]:
		_fail("After the dash the others must come in turn, not %s" % [turns])
	var loud := game.muted
	_key(KEY_M)
	if game.muted == loud or not game.guide:
		_fail("M must switch the sound in the guide too")
	_key(KEY_M)
	_leave_guide(5)
	if game.guide:
		_fail("Holding B must close the guide")
	_ticks(120)
	var moves: Variant = lobby.moves
	for part: Node3D in [moves._pillar.node, moves._plank.node, moves._ledge.node, moves._rock.node, moves._wind]:
		if part.visible:
			_fail("Nothing from the guide may stay once it is closed, but %s does" % part)
	if moves._victim.wreck:
		_fail("Whoever was killed in the guide may not lie there once it is closed")
	if lobby.canyon.sunk > 0.0:
		_fail("The ledge must come up again once the guide is closed")


# Where the guide has the sign of a move.
func _sign_of(move: int) -> Rect2:
	return Ui.GuidePage._box(Drill.STOPS.find(move))


# A click on a sign turns the guide to its move, and Enter or Start to the next one. That's no try at anything.
func _signs() -> void:
	_fresh_3d()
	_key(KEY_H)
	_ticks(30)
	var drill: Drill = game.hud.drill
	var seen: Array[int] = []
	for turn: Callable in [_click.bind(_sign_of(Drill.Move.DASH).get_center()), _key.bind(KEY_ENTER), _pad.bind(5, JOY_BUTTON_START), _key.bind(KEY_ENTER)]:
		turn.call()
		seen.append(drill.at)
	if seen != [Drill.Move.DASH, Drill.Move.DROP, Drill.Move.MOVE, Drill.Move.SLASH] or drill.tried.min() < INF:
		_fail("A click on the dash, Enter, Start and Enter must show moves 4, 2, 0 and 3 and try nothing, not %s" % [seen])
	# Whoever has run out of the picture is back as soon as somebody tries something else.
	_click(_sign_of(Drill.Move.MOVE).get_center())
	var model: Node3D = game.hud._lobby.cast.hire(drill.who).model
	for i: int in 200:
		_ticks(1)
		if drill.played > 0.0 and absf(model.position.x) > 19.0:
			break
	var out := model.position.x
	_key(KEY_W)
	_ticks(2)
	if absf(out) < 19.0 or absf(model.position.x) > 9.0:
		_fail("A runner at %.1f must jump in the picture, not at %.1f" % [out, model.position.x])


# In the guide a dash goes where the one who tries it points, even if they do that a moment later, and to the middle if
# they don't.
func _where_to() -> void:
	_fresh_3d()
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
		_key(key)
	_pad(5, JOY_BUTTON_A)
	_key(KEY_H)
	_ticks(30)
	var drill: Drill = game.hud.drill
	var goes := func(what: String, way: Vector2) -> void:
		if not drill.dashes.is_equal_approx(way):
			_fail("%s must be a dash to %s, not to %s" % [what, way, drill.dashes])
	_key(KEY_D)
	for i: int in 60:
		_ticks(1)
		if game.hud._lobby.cast.hire(0).model.position.x > 10.0:
			break
	_key(KEY_SPACE)
	goes.call("Dash alone, on the right", Vector2.LEFT)
	_ticks(60)
	_press(KEY_W, true)
	_key(KEY_SPACE)
	goes.call("W and Dash", Vector2.UP)
	_press(KEY_W, false)
	_ticks(30)
	_key(KEY_SPACE)
	_ticks(2)
	_key(KEY_S)
	goes.call("S right after Dash", Vector2.DOWN)
	if drill.tried[Drill.Move.DROP] < INF:
		_fail("Down right after Dash belongs to the dash, and is no drop of its own")
	_axis(5, JOY_AXIS_LEFT_X, -0.7)
	_axis(5, JOY_AXIS_LEFT_Y, -0.7)
	_pad(5, JOY_BUTTON_X)
	goes.call("A stick up to the left and Dash", Vector2(-1, -1).normalized())
	game.rules.dash_ways = false
	_key(KEY_H)
	_ticks(1)
	_key(KEY_H)
	_ticks(1)
	_press(KEY_W, true)
	_key(KEY_SPACE)
	goes.call("With the rule off, W and Dash", Vector2(drill.inward, 0))
	_press(KEY_W, false)


# Whatever somebody tries in the guide can be heard, one sound for each thing their fighter does. The fighters who take
# turns by themselves are quiet.
func _tried_out_loud() -> void:
	_fresh_3d()
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F, KEY_H]:
		_key(key)
	var slashes := _click.bind(Vector2(640, 300))
	var heard: Array[String] = []
	game.hud.acted.connect(func(kind: StringName, _id: int, _at: Vector2, _value: int) -> void: heard.append(kind))
	var turns := {}
	for i: int in 900:
		_ticks(1)
		turns[game.hud.drill.who] = true
	if heard:
		_fail("Nobody has tried anything in the guide yet, but it sounds like %s" % [heard])
	if turns.size() < 3:
		_fail("Until somebody presses a button everybody must get a turn, not just %s" % [turns.keys()])
	for one: Array in [
		[_key.bind(KEY_E), "sling stick fetch"], [slashes, "slash slash clash slash cut slash slash slash"],
		[_key.bind(KEY_W), "jump flip land jump cling scrape scrape scrape scrape scrape kick land jump land"], [slashes, "slash slash disarm lost stick slash cut slash slash slash", true],
		[_key.bind(KEY_S), "jump land land jump dive stomp land"], [_key.bind(KEY_SPACE), "dash land sling dash dodge"],
		[_click.bind(_sign_of(Drill.Move.PUNCH).get_center()), "punch sock stick fetch"],
	]:
		heard.clear()
		game.rules.disarms = one.size() > 2
		one[0].call()
		_ticks(330)
		if " ".join(heard) != one[1]:
			_fail("A move in the guide must sound like %s, not %s" % [one[1], " ".join(heard)])
	# Whoever hammers a button gets to see all of it, too: nobody throws again before they have it back, and nobody is cut in two
	# before two swords have met or one has been lost.
	for one: Array in [
		[Drill.Move.SLASH, slashes, ["clash", "cut"]], [Drill.Move.THROW, _key.bind(KEY_E), ["sling", "fetch"]],
		[Drill.Move.SLASH, slashes, ["disarm", "cut"], true], [Drill.Move.PUNCH, slashes, ["sock"]],
	]:
		heard.clear()
		game.rules.disarms = one.size() > 3
		_click(_sign_of(one[0]).get_center())
		for i: int in 30:
			one[1].call()
			_ticks(7)
		var told := heard.filter(func(kind: String) -> bool: return kind in one[2])
		var turned := range(told.size()).all(func(i: int) -> bool: return told[i] == one[2][i % one[2].size()])
		if told.size() < one[2].size() or not turned:
			_fail("Hammering the button of move %d must show %s in turn, not %s" % [one[0], one[2], told])


# Slashes at nothing make a sword thinner until it's out, and a moment later it's as good as new. Whoever acts out that rule in the
# settings and whoever shows how to slash need as many as it takes in a match, and the guide says so meanwhile.
func _runs_dry() -> void:
	_fresh_3d()
	_key(KEY_O)
	game.settings.index = game.settings.rows().find(&"battery")
	for one: Array in [[3, [1.0, 0.5, 0.0, -1.0, 1.0]], [1, [1.0, -1.0, 1.0]], [0, [1.0]]]:
		game.settings.draft.battery = one[0]
		_ticks(2)
		var seen := _levels(0, 300)
		if seen.slice(0, one[1].size()) != one[1] or not one[0] and seen.size() > 1:
			_fail("With %d misses the sword in the settings must be as full as %s, not %s" % [one[0], one[1], seen])
	_fresh_3d()
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F, KEY_H]:
		_key(key)
	_click(Vector2(640, 300))
	var drill: Drill = game.hud.drill
	var steps := _levels(drill.who, 480, func() -> void:
		var says: Array = Ui.GuidePage.tips(drill, game.rules, false)[drill.extra]
		if says[0] != Ui.Icon.BATTERY:
			_fail("While the sword is out the guide must say why, not %s" % says[1]))
	if steps.slice(0, 5) != [1.0, 0.5, 0.0, -1.0, 1.0]:
		_fail("In the guide a sword must run dry after three misses and come back, not go through %s" % [steps])


# Every level at which that fighter's sword stays for a while, or -1 once it's out.
func _levels(id: int, ticks: int, once_out := Callable()) -> Array:
	var seen := []
	var before := INF
	for i: int in ticks:
		_ticks(1)
		var model: Variant = game.hud._lobby.cast.hire(id).model
		var now: float = model._full if model._long > 0.0 else -1.0
		if now == before and (not seen or seen[-1] != now):
			seen.append(now)
			if now < 0.0 and once_out.is_valid():
				once_out.call()
		before = now
	return seen


# The guide begins with a slash, and whatever a player presses shows what it does in a match: a slash without a sword is a punch,
# and down only says where a jump goes.
func _sword_moves() -> void:
	_fresh_3d()
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
		_key(key)
	_pad(5, JOY_BUTTON_A)
	_key(KEY_H)
	_ticks(60)
	var drill: Drill = game.hud.drill
	var page := Ui.GuidePage
	var second := game.controls.seat_of(5)
	if drill.at != Drill.Move.SLASH:
		_fail("The guide must begin with a slash, not with move %d" % drill.at)
	var shows := func(what: String, move: int, id: int) -> void:
		if drill.at != move or drill.who != id:
			_fail("%s must show move %d by P%d, not move %d by P%d" % [what, move, id + 1, drill.at, drill.who + 1])
	for press: Array in [
			["E", _key.bind(KEY_E), Drill.Move.THROW, 0], ["A click", _click.bind(Vector2(640, 300)), Drill.Move.SLASH, 0],
			["W", _key.bind(KEY_W), Drill.Move.JUMP, 0], ["Space", _key.bind(KEY_SPACE), Drill.Move.DASH, 0],
			["Y", _pad.bind(5, JOY_BUTTON_Y), Drill.Move.THROW, second], ["B", _pad.bind(5, JOY_BUTTON_B), Drill.Move.SLASH, second],
			["A", _pad.bind(5, JOY_BUTTON_A), Drill.Move.JUMP, second], ["X", _pad.bind(5, JOY_BUTTON_X), Drill.Move.DASH, second]]:
		_ticks(100)
		press[1].call()
		shows.callv([press[0]] + press.slice(2))
		if drill.at == Drill.Move.THROW:
			for swapped: bool in [false, true]:
				var says: String = page.tips(drill, game.rules, swapped)[0][1]
				if ("POINT" if press[3] == 0 else "LEFT STICK" if swapped else "RIGHT STICK") not in says:
					_fail("P%d must read how they aim a throw themselves, not %s" % [press[3] + 1, says])
	# Right after a dash they would still turn that.
	_ticks(100)
	var turn := drill.turn
	_axis(5, JOY_AXIS_RIGHT_X, 1.0)
	_axis(5, JOY_AXIS_LEFT_Y, 1.0)
	_pad_press(5, JOY_BUTTON_DPAD_DOWN, true)
	if drill.turn != turn:
		_fail("The right stick and down alone do nothing in a match, but here they show move %d" % drill.at)
	_pad(5, JOY_BUTTON_A)
	shows.call("Down and A", Drill.Move.DROP, second)
	_axis(5, JOY_AXIS_LEFT_Y, 0.0)
	_key(KEY_W)
	_ticks(100)
	_pad(5, JOY_BUTTON_A)
	shows.call("Down on the D-pad and A", Drill.Move.DROP, second)
	_pad_press(5, JOY_BUTTON_DPAD_DOWN, false)
	_pad(5, JOY_BUTTON_A)
	shows.call("A alone", Drill.Move.JUMP, second)
	_click(_sign_of(Drill.Move.PUNCH).get_center())
	_pad(5, JOY_BUTTON_B)
	shows.call("B while the punch is on show", Drill.Move.PUNCH, second)
	_key(KEY_H)
	game.rules.disarms = false
	_play()
	_ticks(110)
	_key(KEY_ESCAPE)
	_ticks(30)
	_key(KEY_H)
	_ticks(2)
	# Over a paused match every move has a row, and what to know about them is below.
	var row := Rect2i(Rect2(page.SHEET + Vector2(0, Drill.STOPS.find(Drill.Move.JUMP) * page.NEXT_ROW), page.ROW))
	var dark := _painted(await _picture(), row, Main.Ui.Look.CLOUD)
	_key(KEY_W)
	_ticks(1)
	var bright := _painted(await _picture(), row, Main.Ui.Look.CLOUD)
	if not game.guide or game.hud._staged() or bright < dark + 10000:
		_fail("Over a paused match the row of a jump must light up, with no fighters in the way: %d, then %d bright pixels" % [dark, bright])


# Whichever bro acts all of that out, nothing is in the way of a face: no tag, no sword in front of it, and not the signs above when
# somebody jumps. Everybody has a sword to lose, whoever tries a move has theirs back at the end, and nothing stays once the guide
# is closed.
func _sword_scenes() -> void:
	for who: int in Roster.LIST.size():
		Lineup.FighterModel.cast.assign([who, who, who, who])
		_fresh_3d()
		_key(KEY_H)
		_ticks(60)
		var drill: Drill = game.hud.drill
		var cast: Variant = game.hud._lobby.cast
		var swords: Array = game.hud._lobby.moves._swords
		var signs := _sign_of(Drill.Move.MOVE).end.y
		var bro: String = Roster.LIST[who].name
		for press: Callable in [
				_click.bind(Vector2(640, 300)), _key.bind(KEY_E), _click.bind(_sign_of(Drill.Move.PUNCH).get_center()), _key.bind(KEY_W),
				_key.bind(KEY_SPACE), _key.bind(KEY_S)]:
			press.call()
			var had := {}
			for look: int in 200:
				_ticks(3)
				var when := "%.2f s into move %d as %s" % [drill.played, drill.at, bro]
				for id: int in 4:
					var actor: Variant = cast.hire(id)
					if not cast.there(id) or not actor.model.visible or actor.act == Lineup.Act.KO:
						continue
					had[id] = had.get(id, false) or actor.model.figure.armed > 0.5
					var head := _head(actor.model).grow(-3)
					if head.position.y < signs:
						_fail("%s, the head at %s is behind the signs" % [when, head])
					if drill.tagged > 0.0 and drill.tag.box().intersects(head):
						_fail("%s, the tag at %s is over the head at %s" % [when, drill.tag.box(), head])
					if actor.act == Lineup.Act.FLUNG:
						# Upside down for a moment.
						continue
					for sword: Node3D in swords:
						if not sword or not sword.visible or sword.global_position.z < actor.model.global_position.z:
							continue
						for part: int in 9:
							var spot := sword.global_transform * Vector3(part * 0.1, 0, 0)
							if head.has_point(game.stage.camera.unproject_position(spot)):
								_fail("%s, a loose sword is in front of the head at %s" % [when, head])
								break
				if drill.lasts > 0.0 and drill.played >= drill.lasts:
					break
			if cast.hire(drill.who).model.figure.armed < 1.0:
				_fail("Whoever has tried move %d as %s must have a sword at the end" % [drill.at, bro])
			if false in had.values():
				_fail("Everybody in move %d as %s must have a sword at some point, but only these do: %s" % [drill.at, bro, had])
		_key(KEY_H)
		_ticks(120)
		for id: int in 4:
			if (swords[id] and swords[id].visible) or cast.hire(id).model.figure.armed < 1.0:
				_fail("Once the guide is closed everybody must have their sword in their hand, but P%d doesn't as %s" % [id + 1, bro])
	Lineup.FighterModel.cast.clear()


# In the guide a cut leaves two halves and a jump on the head a flat one, like in a match, and nobody stands there any more. All of
# him stays below the signs, his skull shows who did it, and the next scene finds nothing of him.
func _falls_in_two() -> void:
	_fresh_3d()
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F, KEY_H]:
		_key(key)
	_ticks(60)
	var drill: Drill = game.hud.drill
	var cast: Variant = game.hud._lobby.cast
	var victim: Variant = game.hud._lobby.moves._victim
	var room := Rect2(Vector2(0, _sign_of(Drill.Move.MOVE).end.y), Vector2.ZERO).expand(Arena.SCREEN)
	for blow: Array in [["A cut", _click.bind(Vector2(640, 300))], ["A jump on the head", _key.bind(KEY_S)]]:
		blow[1].call()
		for i: int in 300:
			_ticks(1)
			if victim.wreck:
				break
		if not victim.wreck:
			_fail("%s must kill somebody in the guide" % blow[0])
			continue
		var out := (drill.who + 1) % 4
		var takes := _takes_up(victim)
		var told := false
		for i: int in 75:
			_ticks(1)
			takes = takes.merge(_takes_up(victim))
			told = told or drill.tagged == 1.0 and drill.tag.lone and drill.tag.id == out and drill.tag.by == drill.who
			if cast.hire(out).model.visible:
				_fail("%s kills P%d, but he still stands there" % [blow[0], out + 1])
				break
		if not room.encloses(takes):
			_fail("%s: what's left of him must stay in the picture and below the signs, not go as far as %s" % [blow[0], takes])
		if not told:
			_fail("%s must leave P%d's skull with P%d's stone" % [blow[0], out + 1, drill.who + 1])
		_key(KEY_ENTER)
		_ticks(45)
		if victim.wreck:
			_fail("%s: half a second into the next move he must be gone" % blow[0])


# How much of the screen is taken up by what's left of somebody in the menus.
func _takes_up(victim: Variant) -> Rect2:
	var takes := Rect2()
	for piece: Variant in victim.wreck.pieces if victim.wreck else []:
		var least := Vector2(piece.reach(Vector3.LEFT), piece.reach(Vector3.UP))
		var most := Vector2(piece.reach(Vector3.RIGHT), piece.reach(Vector3.DOWN))
		for corner: Vector2 in [-least, most]:
			var spot := Vector3(piece.at.x + corner.x, -piece.at.y - corner.y, piece.depth) / Lineup.FighterModel.UNIT
			var at: Vector2 = game.stage.camera.unproject_position(victim.global_transform * spot)
			takes = takes.expand(at) if takes.position else Rect2(at, Vector2.ZERO)
	return takes


# On the page that picks a game every block is a choice to click, and the arrows go round.
func _block_pages() -> void:
	_fresh_3d()
	_key(KEY_ENTER)
	var table := Choose.buttons()
	var modes: Array = Rules.modes()
	for i: int in [2, 0, 1]:
		_click(Row.box(i, modes.size()).get_center())
		if game.rules.mode != modes[i]:
			_fail("A click on the block of mode %d picked mode %d" % [modes[i], game.rules.mode])
	_click(table[KEY_D].get_center())
	_pad(0, JOY_BUTTON_DPAD_RIGHT)
	_click(table[KEY_A].get_center())
	if game.rules.mode != modes[2]:
		_fail("Two steps on from the second of three games and one back must end at the third, not at mode %d" % game.rules.mode)
	_click(table[KEY_ESCAPE].get_center())
	if game.page != Controls.Page.TITLE:
		_fail("The mode page's arrow must lead back to the title")
	_key(KEY_ENTER)
	_click(table[KEY_ENTER].get_center())
	if game.page != Controls.Page.FIGHTERS:
		_fail("NEXT must lead from the modes to the fighters")


# On the fighters page an open stone is there to take, and the seat someone chose has its own buttons.
# Everything works with the mouse alone.
func _line_up() -> void:
	_fresh_3d()
	for i: int in 2:
		_key(KEY_ENTER)
	var inputs: Controls = game.controls
	var place := func(slot: int) -> void: _click(Vector2(Lineup.PLACES[slot], 300))
	var press := func(key: Key) -> void: _click(Fighters.buttons(inputs, 2)[key].get_center())
	var leave := func(slot: int) -> void:
		for chip: Fighters.Seats.Chip in Fighters.chips(inputs, 2):
			if chip.slot == slot and chip.key == KEY_G:
				_click(chip.box.get_center())
				return
		_fail("Stone %d has no button to leave" % (slot + 1))
	place.call(2)
	_seated([-4, -4, -2, -4], "a click on the third stone")
	_ticks(100)
	var image := await _picture()
	var row := Fighters.order(inputs, 2)
	for slot: int in 4:
		# On the first stone stands whoever clicked, and on the second the computer player they are up against. On
		# the third somebody can join, and its shape has their colour.
		var box := Rect2i(int(Lineup.PLACES[slot]) - 60, 200, 120, 220)
		var flat := [_painted(image, box, Lineup.invites(row[slot]), 3), _painted(image, box, Lineup.OPEN, 3)]
		# The mouse is still on the third one, so that plus is lit.
		var plus := _painted(image, box, Choose.Look.HOT if slot == 2 else Choose.Look.PAPER)
		if (flat[0] > 2000) != (slot == 2) or (flat[1] > 2000) != (slot == 3) or (plus > 1000) != (slot >= 2):
			_fail("Stone %d must show %s: %d pixels in its colour, %d in the open one's and %d of a plus" % [slot + 1, ["a fighter", "a fighter", "who can join", "that it's open"][slot], flat[0], flat[1], plus])
	press.call(KEY_A)
	_key(KEY_C)
	_seated([-4, -4, -2, -3], "one step back and C on the computer player who was there already")
	press.call(KEY_C)
	_seated([-3, -4, -2, -3], "+ CPU on the third stone")
	place.call(2)
	press.call(KEY_C)
	_seated([-4, -4, -2, -3], "- CPU")
	# Once four are in, the same button takes them out again, until only as many are left as it takes.
	for seats: Array in [[-3, -4, -2, -3], [-3, -3, -2, -3], [-3, -4, -2, -3], [-4, -4, -2, -3]]:
		_key(KEY_C)
		_seated(seats, "C once more")
	_pad(5, JOY_BUTTON_A)
	place.call(2)
	_pad(6, JOY_BUTTON_A)
	_seated([5, -4, -2, 6], "a gamepad's button on the open third stone, and another's on the computer player")
	for i: int in 3:
		leave.call(0)
	_seated([-4, -4, -4, -4], "LEAVE for all three")
	press.call(KEY_T)
	_seated([-2, -3, -3, -3], "2V2 with nobody in")
	leave.call(0)
	place.call(0)
	press.call(KEY_F)
	_seated([-4, -3, -3, -2], "LEAVE, and JOIN on the first computer player")
	press.call(KEY_T)
	for pad: int in [5, 6, 7]:
		_pad(pad, JOY_BUTTON_A)
	_seated([5, 6, 7, -2], "three gamepads in a row at a full table")
	for slot: int in [3, 2]:
		leave.call(slot)
	var before: Series.Mode = game.rules.mode
	press.call(KEY_TAB)
	if game.rules.mode == before:
		_fail("The plate with the game on it must change the game")
	press.call(KEY_ESCAPE)
	if game.page != Controls.Page.MODE:
		_fail("The fighters page's arrow must lead back to the modes")
	_key(KEY_ENTER)
	for i: int in 2:
		leave.call(0)
	press.call(KEY_ENTER)
	_seated([-2, -4, -4, -3], "FIGHT! with nobody in")
	if not game.series:
		_fail("FIGHT! must start the match")


# On the fighters page nothing is in the way of anything else, least of all of a face. That goes for each bro on any stone, whoever
# plays them and wherever somebody new goes, and for all they do while they stand there: Major Broblem only raises his head after
# 4 s.
func _faces() -> void:
	for who: int in Roster.LIST.size():
		Lineup.FighterModel.cast.assign([who, who, who, who])
		_fresh_3d()
		for i: int in 2:
			_key(KEY_ENTER)
		var bro: String = Roster.LIST[who].name
		for sources: Array in SEATED:
			var free := range(4).filter(func(id: int) -> bool: return sources[id] in [Controls.CPU, Controls.EMPTY, Fighters.KEPT])
			game.controls.pads.clear()
			for id: int in 4:
				var seat: Controls.Seat = game.controls.seats[id]
				var kept: bool = sources[id] == Fighters.KEPT
				seat.assign(Controls.CPU if kept else sources[id])
				seat.returning_source = 40 + id if kept else Controls.EMPTY
				if kept or sources[id] >= 0:
					game.controls.pads.append(40 + id if kept else sources[id])
			for alone: bool in [false, true]:
				if alone and Controls.EMPTY in sources:
					break
				game.rules.solo = alone
				_ticks(60)
				for chosen: int in free if free else [0]:
					game.controls.cursor = chosen
					_ticks(30)
					_clear_page("%s as everybody, seats %s%s and seat %d next" % [bro, sources, " who fight alone" if alone else "", chosen + 1])
		for look: int in 20:
			_ticks(21)
			_clear_page("%s as everybody, %.1f s later" % [bro, (look + 1) * 0.35])
		await _picture()
	Lineup.FighterModel.cast.clear()


func _clear_page(when: String) -> void:
	var inputs: Controls = game.controls
	var lineup: Lineup = game.hud._lobby.lineup
	var small := Fighters.chips(inputs, 2)
	var table := Fighters.buttons(inputs, 2)
	var found := {}
	for key: Key in table:
		# The arrows are on the sign that F is for, and C is one of the small ones.
		if key not in [KEY_A, KEY_D, KEY_C]:
			found["the button for " + OS.get_keycode_string(key)] = table[key]
	for chip: Fighters.Seats.Chip in small:
		found["P%d's own button" % (chip.id + 1)] = chip.box
	var names := Fighters._bills(inputs, 2)
	for id: int in names:
		found["P%d's name" % (id + 1)] = names[id]
	for slot: int in 4:
		var id: int = lineup.order[slot]
		var source := Fighters._who(inputs, id)
		if source == Controls.EMPTY and id not in Fighters.stand_ins(inputs, 2):
			continue
		var middle := Fighters._place(lineup, slot, small)
		var tag := Fighters._tag(id, middle, source)
		var tall := Fighters.STONES[int(Fighters._person(source))]
		found["P%d's mark" % (id + 1)] = Rect2(tag.position.x, middle.y - tall, tag.size.x, tall * 2.0)
		var model := lineup.cast.hire(id).model
		var head := _head(model)
		if head.size.y < 30.0 or not lineup.cast.there(id):
			_fail("With %s, P%d must stand on stone %d, with a head at %s" % [when, id + 1, slot + 1, head])
		# Whoever turns round comes past the camera for a tenth of a second, and his hair may touch his mark then.
		if model._turn >= 1.0:
			found["P%d's head" % (id + 1)] = head
	var things := found.keys()
	for i: int in things.size():
		var own: Rect2 = found[things[i]]
		if not Rect2(0, 0, 1280, 720).encloses(own):
			_fail("With %s, %s at %s should be on the screen" % [when, things[i], own])
		for k: int in i:
			if own.intersects(found[things[k]]):
				_fail("With %s, %s at %s should be clear of %s at %s" % [when, things[i], own, things[k], found[things[k]]])


# Nobody hangs in the air on the title, whichever bro runs there: he has rock under him, or he's in a jump that's soon over. And
# neither he nor his sword is cut off by the edge of the picture, not even in the one that's left when nothing may move.
func _title_run() -> void:
	const EDGE := 20.0
	for who: int in Roster.LIST.size():
		_fresh_3d()
		game.controls.bros[0] = who
		game._recast()
		game.tick(1.0 / 60)
		var title: Title = game.hud._lobby.title
		var tops := _letter_tops(title)
		var bro: String = Roster.LIST[who].name
		var last := title.runner.position
		var flies := 0
		var longest := 0
		var highest := INF
		var blade := INF
		var wrong := {}
		for i: int in 600:
			game.tick(1.0 / 60)
			var at := title.runner.position
			if at.x < last.x:
				break
			if absf(at.x) < EDGE:
				var here := roundi((at.x + EDGE) * 4.0)
				flies = flies + 1 if at.y > Title.LINE + 0.02 else 0
				longest = maxi(longest, flies)
				if not flies and Array(tops.slice(maxi(0, here - 2), here + 3)).max() < Title.LINE - 0.4:
					wrong["runs on nothing at %.1f" % at.x] = true
				if at.distance_to(last) < 0.1:
					wrong["hangs still at %.1f" % at.x] = true
				highest = minf(highest, _outline(title.runner).position.y)
				blade = minf(blade, _tip(title.runner))
			last = at
		if longest > 36:
			wrong["is in the air for %.1f s" % (longest / 60.0)] = true
		if minf(highest, blade) < 4.0:
			wrong["is cut off: his head is at %.0f and his sword at %.0f" % [highest, blade]] = true
		if last.x < EDGE:
			wrong["only gets to %.1f" % last.x] = true
		for what: String in wrong:
			_fail("%s on the title %s" % [bro, what])
		game.rules.still = true
		game.tick(1.0 / 60)
		var high := title.runner.position.y - Title.LINE
		var still := minf(_outline(title.runner).position.y, _tip(title.runner))
		if high < 1.0 or still < 4.0:
			_fail("%s has to be in the middle of his jump when nothing moves on the title, not %.1f high and %.0f px from the edge" % [bro, high, still])


# How high the letters on the title reach, right below the runner's way: one height for every quarter of a unit from -20 to 20.
func _letter_tops(title: Title) -> PackedFloat32Array:
	var tops := PackedFloat32Array()
	tops.resize(161)
	tops.fill(-INF)
	for letter: MeshInstance3D in title._letters:
		var faces := letter.transform * letter.mesh.get_faces()
		for i: int in range(0, faces.size(), 3):
			var west := minf(faces[i].x, minf(faces[i + 1].x, faces[i + 2].x))
			var east := maxf(faces[i].x, maxf(faces[i + 1].x, faces[i + 2].x))
			for k: int in range(maxi(0, ceili((west + 20.0) * 4.0)), mini(160, floori((east + 20.0) * 4.0)) + 1):
				var above := Vector3(k / 4.0 - 20.0, 99, title.runner.position.z)
				var hit: Variant = Geometry3D.ray_intersects_triangle(above, Vector3.DOWN, faces[i], faces[i + 1], faces[i + 2])
				if hit != null:
					tops[k] = maxf(tops[k], (hit as Vector3).y)
	return tops


# How far down the screen the highest point of somebody's sword is.
func _tip(model: Lineup.FighterModel) -> float:
	var top := INF
	for held: Transform3D in model.hilts():
		for far: float in [0.0, Lineup.FighterModel.Hilts.REACH]:
			top = minf(top, game.stage.camera.unproject_position(model.global_transform * (held * Vector3(far, 0, 0))).y)
	return top


# Where the head of somebody in the menus is on the screen. The ends of a headband aren't his face, and a mouth that he isn't
# using right now lies somewhere inside him.
func _head(model: Lineup.FighterModel) -> Rect2:
	return _outline(model, Lineup.Physique.SKULL)


# Where he is on the screen, or only one part of him, without what flutters behind him.
func _outline(model: Lineup.FighterModel, part := -1) -> Rect2:
	var boxes: Array = model._parts[0].mesh.get_meta(&"boxes")
	var owners := model.figure.pieces()
	for trail: Lineup.Physique.Trail in model.figure.trails:
		for link: int in trail.spots.size() - 1:
			owners[trail.first + link] = -1
	var seen := Rect2()
	for bone: int in mini(boxes.size(), owners.size()):
		var box: AABB = boxes[bone]
		var used := not is_zero_approx(model.figure.bones[bone].basis.determinant())
		if (owners[bone] == part or part < 0 and owners[bone] >= 0) and box.has_volume() and used:
			for corner: int in 8:
				var at: Vector2 = game.stage.camera.unproject_position(model.global_transform * model.spot(bone, box.get_endpoint(corner)))
				seen = seen.expand(at) if seen.position else Rect2(at, Vector2.ZERO)
	return seen


# Left and right make whoever is in somebody else, and so does the mouse, on the arrows beside his name or on himself. He stands
# there at once, and soon as big as before. Where somebody new goes is still to choose, with the arrows at the ends of their sign,
# and the robot's button fills every place before it takes anybody out.
func _who_they_are() -> void:
	_fresh_3d()
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
		_key(key)
	_ticks(100)
	var inputs: Controls = game.controls
	var line: Lineup = game.hud._lobby.lineup
	var box: Rect2 = Fighters._bills(inputs, 2)[0]
	var tall: float = line.cast.hire(0).model.scale.y
	var arrow := Vector2(box.size.x * 0.5 - Fighters.TURN, 0)
	for step: Array in [
			["D", _key.bind(KEY_D), 1], ["a click on the arrow on the left", _click.bind(box.get_center() - arrow), -1],
			["a click on the arrow on the right", _click.bind(box.get_center() + arrow), 1],
			["a click on him", _click.bind(Vector2(Lineup.PLACES[0], 330)), 1]]:
		var expected := posmod(inputs.bros[0] + step[2], Roster.LIST.size())
		var chosen := inputs.cursor
		step[1].call()
		_ticks(1)
		var shown: int = line.cast.hire(0).model.bro
		var fresh: float = line.cast.hire(0).model.scale.y
		_ticks(30)
		var grown: float = line.cast.hire(0).model.scale.y
		if [inputs.bros[0], shown, inputs.cursor] != [expected, expected, chosen] or fresh < tall * 0.5 or absf(grown - tall) > 0.01:
			_fail("After %s P1 must be bro %d and the place that's next still %d, not %d (on the stone %d) and %d, and %.2f tall, not %.2f and then %.2f" \
				% [step[0], expected, chosen, inputs.bros[0], shown, inputs.cursor, tall, fresh, grown])
	var everybody := inputs.bros.duplicate()
	everybody.sort()
	if everybody != [0, 1, 2, 3]:
		_fail("While one person chooses, the other three must make way, so that each bro is there once: %s" % [inputs.bros])
	var image := await _picture()
	if _painted(image, Rect2i(box), Choose.Look.PAPER) < 150:
		_fail("The name of P1's bro must be below his feet, at %s" % box)
	var before := inputs.bros.duplicate()
	var places := [Fighters.newcomer(inputs)]
	for way: int in [1, -1]:
		var call: Rect2 = Fighters.buttons(inputs, 2)[KEY_F]
		_click(call.get_center() + Vector2(call.size.x * 0.5 - Fighters.TURN, 0) * way)
		places.append(Fighters.newcomer(inputs))
	if places[1] == places[0] or places[2] != places[0] or inputs.bros != before:
		_fail("The arrows on the sign must lead to another place and back, not to %s, and change nobody: %s, then %s" % [places, before, inputs.bros])
	_pad(5, JOY_BUTTON_A)
	var many: Array[int] = []
	for press: int in 5:
		_pad(5, JOY_BUTTON_RIGHT_SHOULDER)
		many.append(inputs.lineup().size())
	if many != [3, 4, 3, 2, 3]:
		_fail("With two people in, RB must fill the table and then empty it again, so that 3, 4, 3, 2 and 3 are in, not %s" % [many])


func _seated(expected: Array, after: String) -> void:
	var found: Array = game.controls.seats.map(func(seat: Controls.Seat) -> int: return seat.source)
	if found != expected:
		_fail("After %s the seats must hold %s, not %s" % [after, expected, found])


# At a full table the sign says to take over, and a newcomer gets the computer player it stands at. It never stands at a person.
# A click on one of them only changes who they are.
func _take_over() -> void:
	_fresh_3d()
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
		_key(key)
	var inputs: Controls = game.controls
	if Fighters.takes_over(inputs, 2):
		_fail("An open place is there to join, not to take over")
	_key(KEY_T)
	_seated([-2, -3, -3, -3], "F and T")
	var greeted: Array[int] = []
	inputs.seat_identified.connect(func(id: int) -> void: greeted.append(id))
	_click(Vector2(Lineup.PLACES[0], 300))
	if greeted != [0] or Fighters.newcomer(inputs) == 0:
		_fail("A click on a person must only change who they are and leave the sign alone (told %s)" % [greeted])
	inputs.cursor = 0 # A match can end with it there.
	for step: Array in [[KEY_D, 3], [KEY_D, 2], [KEY_A, 3]]:
		_click(Fighters.buttons(inputs, 2)[step[0]].get_center())
		if Fighters.newcomer(inputs) != step[1] or not Fighters.takes_over(inputs, 2):
			_fail("The sign's arrow %s must bring it to the computer player on seat %d, not %d" % [OS.get_keycode_string(step[0]), step[1], Fighters.newcomer(inputs)])
	inputs.cursor = 0
	var next := Fighters.newcomer(inputs)
	_pad(5, JOY_BUTTON_A)
	if next < 0 or inputs.seats[next].source != 5:
		_fail("A new gamepad must take over from the computer player the sign is at, seat %d" % next)


# With four in, the button for teams is a switch between two against two and everyone for themselves. The line-up shows
# which of them it is, and the match goes by it. A newcomer's first press only lets them in. What nobody can use goes: the
# arrows with fewer than two places to choose from, and the keys while everyone uses a gamepad.
func _on_their_own() -> void:
	_fresh_3d()
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
		_key(key)
	_pad(5, JOY_BUTTON_A)
	var inputs: Controls = game.controls
	var line: Lineup = game.hud._lobby.lineup
	var flip := func() -> void: _click(Fighters.buttons(inputs, 2)[KEY_T].get_center())
	flip.call()
	_seated([-2, -3, 5, -3], "F, a gamepad's button and 2V2")
	if not Fighters.buttons(inputs, 2).has(KEY_A):
		_fail("Two people can choose which computer player a third one takes over from")
	# Whether they fight alone, who is on which seat then, and the seats from left to right.
	for turn: Array in [[true, [-2, -3, 5, -3], [0, 2, 3, 1]], [false, [-2, 5, -3, -3], [0, 2, 1, 3]], [true, [-2, 5, -3, -3], [0, 1, 3, 2]]]:
		flip.call()
		_ticks(20)
		_seated(turn[1], "a click on the switch")
		# Three signs between neighbors, or only the big one for two teams, with the moon and the sun.
		if game.rules.solo != turn[0] or line.order != turn[2] or line._gaps() != (7 if turn[0] else 8) or line._emblems[0].up == turn[0]:
			_fail("The page must show %s: the rule says %s, seats %s, signs %d" % ["four who fight alone" if turn[0] else "two teams", game.rules.solo, line.order, line._gaps()])
		var stands := Lineup.Canyon.ORIGIN.x + line.stones[1].position.x * Lineup.Stage.UNIT
		if absf(stands - Lineup.across(1, not turn[0])) > 0.5:
			_fail("The second stone must slide to its place, not to %d" % stands)
		var image := await _picture()
		for half: int in 2:
			var light := _painted(image, Rect2i(Fighters.HALVES[half]), Choose.Look.CLOUD)
			if (light > 3000) != (turn[0] == (half == 1)):
				_fail("The switch must be lit on the %s, but its half %d has %d light pixels" % ["right" if turn[0] else "left", half + 1, light])
	_pad(6, JOY_BUTTON_DPAD_UP)
	if not game.rules.solo or inputs.seat_of(6) < 0:
		_fail("A new gamepad's first press must only let it in")
	_ticks(1)
	if Fighters.buttons(inputs, 2).has(KEY_A) or Menu.presses(KEY_T, Menu.Icon.UP).size() != 2:
		_fail("With three people in there must be no arrows, and the keys must stay because one of them uses the keyboard")
	# However they stand, the sign for the fourth leaves everyone's own button free.
	for alone: bool in [false, true]:
		_click(Vector2(Fighters.SWITCH.get_center().x, Fighters.TAB - 12.0))
		if game.rules.solo != alone:
			_fail("A click on the tab must flip the switch")
		var offer: Rect2 = Fighters.buttons(inputs, 2)[KEY_F]
		for chip: Fighters.Seats.Chip in Fighters.chips(inputs, 2):
			if chip.key == KEY_G and chip.box.intersects(offer):
				_fail("TAKE OVER at %s covers the button P%d leaves with at %s" % [offer, chip.id + 1, chip.box])
	_key(KEY_G)
	for pad: int in [7, 8]:
		_pad(pad, JOY_BUTTON_A)
	_ticks(1)
	if line.stones.any(func(stone: Lineup.Plinth) -> bool: return stone.chosen) or Menu.presses(KEY_T, Menu.Icon.UP).size() != 1:
		_fail("With four gamepads in there must be no chosen place and no keys")
	_play()
	if not game.series or game.series.pairs or game.series.players.size() != 4:
		_fail("The match must be everyone for themselves")


# A computer player someone adds comes on top of those who stand there to make up the number, but not of one
# who hasn't come out yet.
func _company() -> void:
	for wait: int in [0, 100]:
		_fresh_3d()
		for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
			_key(key)
		if Fighters.order(game.controls, 2).find(Fighters.newcomer(game.controls)) != 2:
			_fail("Whoever joins next must have the place after the two who fight")
		_ticks(wait)
		_key(KEY_C)
		_seated([-2, -3, -4, -3 if wait else -4], "F, %d ticks and C" % wait)
		_pad(5, JOY_BUTTON_A)
		_seated([-2, -3, 5, -3 if wait else -4], "a gamepad's button after that")


# People set how good the computer players are where they add them. The switch is there while one of them fights: V and the right
# trigger go on to the next level, a click on a face picks that one, and it's there next time.
func _how_good() -> void:
	var path := "user://test-levels-%d.cfg" % OS.get_process_id()
	_fresh_3d()
	game.settings_path = path
	var inputs: Controls = game.controls
	for key: Key in [KEY_ENTER, KEY_V, KEY_ENTER, KEY_F]:
		_key(key)
	if game.rules.skill != Rules.Skill.TRY_HARD:
		_fail("V has nothing to do on the page before the fighters")
	_clear_switch("one person and the computer player they are up against")
	for expected: Rules.Skill in [Rules.Skill.CRACKED, Rules.Skill.CHILLER, Rules.Skill.TRY_HARD]:
		_key(KEY_V)
		await _graded(expected, "V")
	var over := Vector2(Fighters.LEVEL.get_center().x, Fighters.NAMED + 12.0)
	var under := Vector2(over.x, Fighters.TAB - 12.0)
	for step: Array in [
			[Fighters._part(0).get_center(), Rules.Skill.CHILLER], [Fighters._part(2).get_center(), Rules.Skill.CRACKED],
			[Fighters._part(1).get_center(), Rules.Skill.TRY_HARD], [Fighters._part(1).get_center(), Rules.Skill.CRACKED],
			[over, Rules.Skill.CHILLER], [under, Rules.Skill.TRY_HARD]]:
		_click(step[0])
		await _graded(step[1], "a click at %s" % step[0])
	_key(KEY_T)
	_clear_switch("three computer players in two teams")
	_key(KEY_T)
	_clear_switch("three computer players who fight alone")
	for id: int in [1, 2, 3]:
		inputs.seats[id].assign(Controls.EMPTY)
	_pad(5, JOY_BUTTON_A)
	_key(KEY_V)
	if Fighters.buttons(inputs, 2).has(KEY_V) or game.rules.skill != Rules.Skill.TRY_HARD:
		_fail("Two people against each other have no computer players to change")
	_key(KEY_C)
	# A trigger sends many values on its way, but one squeeze is one press.
	for value: float in [0.3, 0.7, 1.0, 0.5, 0.9, 0.0]:
		_axis(5, JOY_AXIS_TRIGGER_RIGHT, value)
	await _graded(Rules.Skill.CRACKED, "one squeeze of the right trigger")
	for value: float in [0.7, 1.0, 0.0]:
		_axis(6, JOY_AXIS_TRIGGER_RIGHT, value)
	if inputs.seat_of(6) < 0:
		_fail("A new gamepad's trigger must let it in")
	await _graded(Rules.Skill.CRACKED, "a new gamepad's trigger, which only lets it in,")
	_pad(7, JOY_BUTTON_A)
	_key(KEY_V)
	if Fighters.buttons(inputs, 2).has(KEY_V) or game.rules.skill != Rules.Skill.CRACKED:
		_fail("Four people have no computer players to change")
	# The defaults of the settings leave what was chosen on this page.
	game.rules.still = true
	for key: Key in [KEY_O, KEY_R, KEY_R, KEY_ENTER]:
		_key(key)
	if game.settings or game.rules.still or game.rules.skill != Rules.Skill.CRACKED:
		_fail("Back to the defaults must keep how good the computer players are")
	DirAccess.remove_absolute(path)


# The rules, the light on the switch and the file must agree on how good they are.
func _graded(expected: Rules.Skill, after: String) -> void:
	_ticks(20)
	var image := await _picture()
	var lit := range(3).filter(func(i: int) -> bool: return _painted(image, Rect2i(Fighters._part(i)), Choose.Look.CLOUD) > 1000)
	var kept := Rules.new()
	if game.rules.skill != expected or lit != [expected] or kept.read_from(game.settings_path) != OK or kept.skill != expected:
		_fail("After %s the computer players must be %s, not %s by the rules, %s on the switch and %s in the file" \
			% [after, Rules.SKILL_NAMES[expected], Rules.SKILL_NAMES[game.rules.skill], lit, Rules.SKILL_NAMES[kept.skill]])


# Nothing else to click on may be where that switch is.
func _clear_switch(when: String) -> void:
	_ticks(1)
	var table := Fighters.buttons(game.controls, 2)
	if not table.has(KEY_V):
		_fail("With %s there must be a switch for how good computer players are" % when)
		return
	var own: Rect2 = table[KEY_V]
	for key: Key in table:
		if key != KEY_V and own.intersects(table[key]):
			_fail("With %s the switch at %s covers the button for %s at %s" % [when, own, OS.get_keycode_string(key), table[key]])
	for chip: Fighters.Seats.Chip in Fighters.chips(game.controls, 2):
		if own.intersects(chip.box):
			_fail("With %s the switch at %s covers P%d's own button at %s" % [when, own, chip.id + 1, chip.box])


# Over a paused match everyone has a way out of their own, and somebody new takes over from the computer
# wherever the choice is. The score stays as bright as it was.
func _break_page() -> void:
	_fresh_3d()
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
		_key(key)
	_pad(5, JOY_BUTTON_A)
	_key(KEY_T)
	game.next_seed = 108
	_play()
	_ticks(110)
	var inputs: Controls = game.controls
	# It's still drawing in after the start, so its colors count by how big it is.
	var board: Node2D = game.hud._match.board
	var score := Rect2i(board.area())
	var bright := _painted(await _picture(), score, Main.Ui.Look.CREW[0][0]) / board.scale.x ** 2
	_pad(5, JOY_BUTTON_START)
	var signs := func() -> Dictionary:
		var found := {}
		for chip: Pause.Seats.Chip in Pause.chips(inputs):
			found[chip.id] = chip.key
		return found
	if Pause.buttons(inputs).has(KEY_ESCAPE) or KEY_G in signs.call().values():
		_fail("Whoever still presses a button from the fight must not leave with it")
	_ticks(30)
	var own := inputs.seat_of(5)
	var robots := inputs.lineup().filter(func(id: int) -> bool: return inputs.seats[id].source == Controls.CPU)
	var next := Pause.newcomer(inputs)
	var told := Pause.chips(inputs).filter(func(chip: Pause.Seats.Chip) -> bool: return chip.key == KEY_F and chip.caps)
	if inputs.cursor != own or robots.size() != 2 or signs.call() != { 0: KEY_G, own: KEY_G, robots[0]: KEY_F, robots[1]: KEY_F }:
		_fail("P%d paused, so they come first, and every computer player has a button: chosen %d, %s" % [own + 1, inputs.cursor, signs.call()])
	if told.size() != 1 or told[0].id != next:
		_fail("Only the button of the computer player who's next, seat %d, may say what to press" % next)
	var seen := _painted(await _picture(), score, Main.Ui.Look.CREW[0][0]) / board.scale.x ** 2
	if bright < 20 or absf(seen - bright) > bright * 0.1:
		_fail("The score must stay as bright during a break as it was: %d of its pixels, then %d" % [bright, seen])
	var press := func(id: int) -> void:
		for chip: Pause.Seats.Chip in Pause.chips(inputs):
			if chip.id == id:
				_click(chip.box.get_center())
	press.call(own)
	if inputs.seats[own].source != Controls.CPU or inputs.seats[0].source != Controls.WASD or game.pause_owner != Controls.EMPTY:
		_fail("A click on the button of whoever paused must hand over their fighter and open the break")
	_click(Vector2(Pause.places(inputs)[0], Pause.ROW))
	next = Pause.newcomer(inputs)
	_pad(6, JOY_BUTTON_A)
	if inputs.seats[0].source != Controls.WASD or inputs.seats[next].source != 6:
		_fail("Someone new must take over from the computer player with the lit button, seat %d" % next)
	var last: int = robots.filter(func(id: int) -> bool: return id != next)[0]
	press.call(last)
	if inputs.cursor != last or inputs.seats[last].source != Controls.CPU or inputs.seats[0].source != Controls.WASD:
		_fail("Whoever plays already only moves the offer with a click on another button")
	press.call(0)
	press.call(last)
	if inputs.seats[last].source != Controls.WASD or inputs.seats[0].source != Controls.CPU:
		_fail("Without a fighter, a click on a button must take that one, seat %d, not the one from before" % last)
	_click(Pause.buttons(inputs)[KEY_ENTER].get_center())
	if game.paused:
		_fail("A click on RESUME must end an open break")


# The paused page says which button each power-up works with, unless it works by itself or a computer has it.
func _kit_buttons() -> void:
	_open_air()
	var labels := []
	game.controls.seats[0].layout.reset()
	for perk: Perks.Perk in [Perks.Perk.GIANT, Perks.Perk.HOOK, Perks.Perk.TWIN]:
		var button := Pause._button(game.controls.seats[0], perk)
		labels.append(button.label if button else "")
	if labels != ["B", "Y", ""]:
		_fail("GIANT works with B, HOOK with Y and TWIN by itself, not with %s" % [labels])
	game.controls.seats[0].assign(Controls.CPU)
	if Pause._button(game.controls.seats[0], Perks.Perk.GIANT):
		_fail("A computer needs no button")


# The page shows which computer players make up the number, so FIGHT! has to add just those. They don't move while someone looks
# around. Whoever fights stands on the left, people first, unless there are two teams.
func _stand_ins() -> void:
	_fresh_3d()
	var seated := func(table: int) -> Array[int]:
		var sources: Array[int] = []
		for i: int in 4:
			sources.append([Controls.EMPTY, Controls.CPU, Controls.WASD, 30 + i][table >> i * 2 & 3])
		return sources
	var inputs: Controls = game.controls
	for table: int in 256:
		var sources: Array[int] = seated.call(table)
		if sources.count(Controls.WASD) > 1 or (sources.max() <= Controls.CPU and sources.count(Controls.CPU) < 2):
			continue
		var shown: Array[int] = []
		for cursor: int in 4:
			for i: int in 4:
				inputs.seats[i].assign(sources[i])
			inputs.cursor = cursor
			var promised := Fighters.stand_ins(inputs, Ui.Fighters.LEAST)
			promised.sort()
			if cursor == 0:
				shown = promised
			var row := Fighters.order(inputs, Ui.Fighters.LEAST)
			var ranks := row.map(func(id: int) -> int:
				if sources[id] not in [Controls.CPU, Controls.EMPTY]:
					return 0
				return 1 if sources[id] == Controls.CPU or id in promised else 2)
			var ordered := ranks.duplicate()
			ordered.sort()
			var everyone := row.duplicate()
			everyone.sort()
			if everyone != [0, 1, 2, 3] or (ranks != ordered and inputs.lineup().size() < 4) or promised != shown:
				_fail("Seats %s, seat %d chosen: the line-up is %s with %s added, or %s with the first chosen" % [sources, cursor, row, promised, shown])
				return
	for table: int in [2, 2 << 4, 3 | 3 << 2, 2 | 1 << 6, 3 << 6]:
		_fresh_3d()
		var sources: Array[int] = seated.call(table)
		for i: int in 4:
			game.controls.seats[i].assign(sources[i])
		var promised := Fighters.stand_ins(game.controls, Ui.Fighters.LEAST)
		promised.sort()
		game.page = Controls.Page.FIGHTERS
		_key(KEY_ENTER)
		var filled := range(4).filter(func(i: int) -> bool: return sources[i] == Controls.EMPTY and game.controls.seats[i].source == Controls.CPU)
		if filled != promised or not game.series:
			_fail("Seats %s: the page promised %s, and FIGHT! filled %s" % [sources, promised, filled])


# A seat the computer only keeps for a gamepad nobody has touched stands with the fighters, and says what to press. That press
# gets its player in and does nothing else. The gamepads are at the bottom, bright in their player's color once they're used.
func _kept_places() -> void:
	_fresh_3d()
	var inputs: Controls = game.controls
	for device: int in [5, 6]:
		game._pad_changed(device, true)
	for i: int in 2:
		_pad(5, JOY_BUTTON_START)
	_seated([5, -3, -4, -4], "two gamepads and START on one of them")
	var asks := Fighters.chips(inputs, 2).filter(func(chip: Fighters.Seats.Chip) -> bool: return chip.key == KEY_NONE)
	if Fighters.order(inputs, 2).slice(0, 2) != [0, 1] or Fighters.takes_over(inputs, 2) or asks.size() != 1 or asks[0].id != 1:
		_fail("The seat kept for a gamepad must stand beside the fighter and ask for a button, and the sign must be at an open place")
	var strip := Rect2i(0, int(Fighters.PADS - Fighters.PADS_TALL * 0.5), 1280, int(Fighters.PADS_TALL))
	for touched: bool in [false, true]:
		if touched:
			_pad(6, JOY_BUTTON_START)
		_ticks(1)
		var image := await _picture()
		var lit := range(2).map(func(id: int) -> int: return _painted(image, strip, Choose.Look.CREW[id][0]))
		if lit[0] < 60 or (lit[1] > 60) != touched:
			_fail("At the bottom P1's gamepad must be bright, and P2's only once it's touched (%s): %s pixels" % [touched, lit])
	_seated([5, 6, -4, -4], "START on the other one")
	if game.page != Controls.Page.FIGHTERS:
		_fail("START must only get somebody new in")


# Whoever comes into a fight sees which fighter is theirs.
func _late_comer() -> void:
	_fresh_3d()
	game.next_seed = 108
	for i: int in 3:
		_pad(5, JOY_BUTTON_START)
	_ticks(110)
	_pad(6, JOY_BUTTON_DPAD_RIGHT)
	var id: int = game.controls.seat_of(6)
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	if id < 0 or not marks._marks[id].flash or marks._marks[id].named <= 1.0 or marks._marks[0].flash:
		_fail("The marker of whoever comes into a fight must flash and show its stone, and nobody else's (P%d)" % (id + 1))


# A match ends on columns of rock, one for each side and the winner's the highest. A button someone still
# presses from the fight must not leave the page. After that, REMATCH and MENU both have to work.
func _results() -> void:
	# Everyone who played and each side's score, the sides from left to right, then the word in the rock.
	var ends := [
		[[0, 2], {0: 2, 2: 5}, [0, 2], "WINNER!"],
		[[0, 1, 2], {0: 6, 1: 1, 2: 0}, [1, 0, 2], "WINNER!"],
		[[1, 2, 3], {1: 1, 2: 2, 3: 9}, [1, 3, 2], "WINNER!"],
		[[0, 1, 2, 3], {0: 3, 1: 7}, [0, 1], "WINNERS!"],
		[[0, 1, 2, 3], {0: 4, 1: 4}, [0, 1], "DRAW!"],
		[[1, 3], {1: 0, 3: 0}, [1, 3], "DRAW!"],
		[[0, 1, 2, 3], {0: 1, 1: 0, 2: 9, 3: 4}, [0, 2, 1, 3], "WINNER!"],
	]
	for i: int in ends.size():
		var end: Array = ends[i]
		_fresh_3d()
		game.rules.mode = Series.Mode.SLAYER
		game.rules.solo = end[1].size() == 4
		game.rules.still = i % 2 == 1
		game.page = Controls.Page.FIGHTERS
		for id: int in end[0]:
			game.controls.seats[id].assign(30 + id)
		_play()
		_ticks(1)
		var bout := game.series
		for side: int in end[1]:
			bout.scores[side] = end[1][side]
		bout.map = bout.map_limit
		bout.phase = Series.Phase.RESULT
		bout.clock = Series.INTERMISSION
		_ticks(1)
		_click(Menu.MAIN.get_center())
		_click(Menu.OTHER.get_center())
		if bout.phase != Series.Phase.DONE or game.series != bout:
			_fail("End %d: a click left over from the fight must not leave the results" % i)
			return
		# The match goes on behind the page, but nothing draws it any more.
		for link: Dictionary in bout.event.get_connections():
			var listener: Object = link.callable.get_object()
			if listener is Node and game.stage.is_ancestor_of(listener):
				_fail("End %d: %s still follows the match behind the results" % [i, listener.get_script().resource_path])
		# Without motion everything is there at once.
		if not game.rules.still:
			_ticks(120)
		var lobby: Main.Ui.Lobby = game.hud._lobby
		var sides := lobby.podium.sides
		var order := sides.map(func(side: Podium.Party) -> int: return side.number)
		if order != end[2] or not lobby.podium.called() or lobby.podium._spelt != end[3]:
			_fail("End %d must show sides %s and %s, not %s and %s" % [i, end[2], end[3], order, lobby.podium._spelt])
		var tops := sides.map(func(side: Podium.Party) -> float: return side.high)
		var best := bout.winner
		var sun := 640.0
		for side: Podium.Party in sides:
			if side.number == best:
				sun = side.x
		var shines: float = game.stage.sky.position.x + Main.Ui.Look.hour.sun_at.x
		if absf(640.0 + shines * Main.Ui.Lobby.Canyon.LENS / -Main.Ui.Look.hour.sun_at.z - sun) > 1.0 or game.stage.sky.position.y != 0.0:
			_fail("End %d: the sun must stand behind the winner" % i)
		for side: Podium.Party in sides:
			if lobby.podium.tally(side) != end[1][side.number]:
				_fail("End %d: side %d scored %d, not %d" % [i, side.number, end[1][side.number], lobby.podium.tally(side)])
			if (side.high >= tops.max()) != (best < 0 or side.number == best):
				_fail("End %d: only the winner's column may be the highest, not %s" % [i, tops])
			for id: int in side.ids:
				var stands := lobby.cast.hire(id).model
				if not stands.visible or absf(stands.position.y - side.high) > 0.01:
					_fail("End %d: P%d must stand on their side's column" % [i, id + 1])
		_ticks(30)
		if i == 3:
			var image := await _picture()
			var slabs := Results.slabs(lobby.podium)
			for k: int in sides.size():
				var painted := _painted(image, Rect2i(slabs[k]), sides[k].tones()[0])
				if (painted > 3000) != sides[k].won:
					_fail("Only the winners' score is on their color: side %d has %d pixels of it" % [sides[k].number, painted])
		_click((Menu.MAIN if i % 2 else Menu.OTHER).get_center())
		_ticks(1)
		if i % 2:
			if not game.series or game.series == bout or game.series.players != bout.players or lobby.visible:
				_fail("REMATCH must start the same fight over")
			if game.stage.sky.position:
				_fail("The next match must have its own sky back")
		elif game.series or game.page != Controls.Page.FIGHTERS or not lobby.visible:
			_fail("MENU must lead back to the fighters")


# The swords and the prize of a fight are gone from its results, and there again in the next one.
func _put_away() -> void:
	_fresh_3d()
	game.rules.mode = Series.Mode.SLAYER
	game.page = Controls.Page.FIGHTERS
	for id: int in [0, 2]:
		game.controls.seats[id].assign(30 + id)
	_play()
	_ticks(80)
	var bout := game.series
	var seen: Array[bool] = [game._blades.visible]
	bout.scores[0] = 3
	bout.map = bout.map_limit
	bout.phase = Series.Phase.RESULT
	bout.clock = Series.INTERMISSION
	_ticks(60)
	seen.append(game._blades.visible)
	_click(Menu.MAIN.get_center())
	_ticks(1)
	seen.append(game._blades.visible)
	if bout.phase != Series.Phase.DONE or game.series == bout or seen != [true, false, true]:
		_fail("A fight's swords must show in it, not over its results, and in the rematch: %s" % [seen])
