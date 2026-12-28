extends RefCounted
## What whoever has lost a round gets for the next one. While the score stands in the middle of the screen and the winners' new
## point has just landed on it, a tab with a power-up folds out under the plate of everybody else.

const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Pen = preload("res://game/ui/pen.gd")
const Perks = preload("res://game/perks.gd")
const Type = preload("res://game/ui/type.gd")

# How tall a tab is, how tall the capitals are on the only one under a plate and on one of two, the room beside them, the gap to
# the next tab, and how much of each stays behind the plate.
const TALL := 28.0
const LETTERS: Array[float] = [16.0, 12.0]
const ROOM := 11.0
const GAP := 3.0
const TUCK := 3.0
# How long after the point the first one comes, how much later the next, and how long each takes to fold out.
const WAITS := 0.14
const NEXT := 0.1
const OPENS := 0.1


## Where the tab of one of these players is once it's out. [param below] is the middle of the lower edge of their plate, and
## [param way] is where their stones are lined up to, -1 for left.
static func box(perk: int, crew: Array[int], id: int, below: Vector2, way: float) -> Rect2:
	var size := Vector2(Type.width(_words(perk), _letters(crew)) + ROOM * 2.0, TALL)
	var middle := below + Vector2(0, TALL * 0.5 - TUCK)
	if crew.size() > 1:
		middle.x += way * (crew.find(id) - 0.5) * (size.x + GAP)
	return Rect2(middle - size * 0.5, size)


## Draws those of these players, [param since] seconds after the point has landed. With [param out] at 0 they're all behind the plate.
static func draw(sheet: Pen.Sheet, presents: Array[Vector2i], crew: Array[int], below: Vector2, way: float, since: float, out: float) -> void:
	for i: int in presents.size():
		var id := presents[i].x
		if id not in crew:
			continue
		var open := minf(out, smoothstep(0.0, 1.0, (since - WAITS - NEXT * i) / OPENS))
		if open <= 0.0:
			continue
		var tab := box(presents[i].y, crew, id, below, way)
		tab.position.y -= TALL * (1.0 - open)
		var tone: Color = Look.CREW[id][0]
		var letters := _letters(crew)
		sheet.fill(Pen.slab(tab), [Look.NAVY])
		sheet.frame(Pen.slab(tab.grow(-1.5)), tone, 2.0)
		sheet.type(_words(presents[i].y), tab.get_center() + Vector2(0, (TUCK - letters) * 0.5), letters, tone, Type.MID)


static func _words(perk: int) -> String:
	return "+ %s %s" % [Icon.perk(perk), Perks.NAMES[perk]]


static func _letters(crew: Array[int]) -> float:
	return LETTERS[mini(crew.size(), LETTERS.size()) - 1]
