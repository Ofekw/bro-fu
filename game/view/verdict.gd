## Who did it, from far away. For a blink after a throw knocks somebody out, the whole way it came burns in the colour of
## whoever threw it, from their hand and off every wall. So does the way from the middle of a blast. One that gets nobody
## never leaves that light. Whoever slashes stands right there, and the skull says the rest (see ui/marker.gd).
extends "res://game/view/air.gd"

const Fall = preload("res://game/view/fall.gd")
const Forms = preload("res://game/view/shot_models.gd")
const Roster = preload("res://game/view/crew/roster.gd")
const Shots = preload("res://game/view/shots.gd")
const Sword = preload("res://game/sword.gd")

# In front of the rock and the blood, but behind everyone who's still in the fight.
const AHEAD := 1.0
# How long it burns with all its might, and how long until it's gone.
const HOLDS := 0.09
const LASTS := 0.38
# Half as wide as each layer of the light is, in pixels: a rim, the dark around it, the colour and the white-hot core.
const BEAM := [0.0, 10.5, 8.5, 3.0]
# How much of the way from the hand has gone out by the end, and how far the light goes on past whoever it got.
const LEAVES := 0.55
const PAST := 30.0
# A sword that turns by more than this in one tick, in radians, has bounced off something or turned back.
const CORNER := 0.5
# How long after it was thrown one can still have set out from a hand. Any later, it was stuck and comes back by itself.
const THROWN := 0.1

# A sword on its way since somebody sent it off, up to where it is now. It runs on past the edges of the map.
class Flight:
	var by := -1
	var returns := 0
	var spots := PackedVector2Array()


class Strike:
	var tint: Color
	var at: Vector2
	var age := 0.0
	# Every place on its way, from the hand, and which of those are where it set out, turned and got somebody.
	var spots := PackedVector2Array()
	var bends := PackedInt32Array([0, 0])


var _front := Node3D.new()
var _beams := Part.new(Forms.trail(BEAM), 64, Look.shot(), true)
var _flights: Dictionary[Sword, Flight] = {}
var _strikes: Array[Strike] = []
# Where a sword has just blown up.
var _boom: Vector2


func _init() -> void:
	add_child(_front)
	_parts.append(_beams)
	_front.add_child(_beams)


func show_match(flat: Overlay) -> void:
	if _series and _series.event.is_connected(_event):
		_series.event.disconnect(_event)
	super(flat)
	_flights.clear()
	_strikes.clear()
	if _series:
		_series.event.connect(_event)


func _event(kind: StringName, actor: int, target: int, at: Vector2, _value: int) -> void:
	match kind:
		&"map", &"world":
			_flights.clear()
			_strikes.clear()
		&"boom":
			# It shows on the ground, like a dig, and not where whoever threw it is.
			_boom = Fall.moved(_series, &"dig", actor, target, at)
		&"ko":
			if actor >= 0 and _series.how in [&"sword", &"blast"]:
				_strikes.append(_trace(actor, target, Fall.moved(_series, kind, actor, target, at)))


func _trace(actor: int, target: int, at: Vector2) -> Strike:
	var strike := Strike.new()
	strike.tint = Roster.INKS[actor]
	strike.at = at
	if _series.how == &"sword":
		for sword: Sword in _series.swords:
			if sword.by == actor and sword.has_cut(target) and sword in _flights:
				_retrace(strike, sword)
				return strike
	var body := _series.fighters[_series.players.find(actor)]
	strike.spots = [at - _arena.delta(_boom if _series.how == &"blast" else _middle(body), at)]
	return strike


static func _middle(body: Fighter) -> Vector2:
	return body.center() + Fall.shift(body)


# All the way of a sword that has got somebody.
func _retrace(strike: Strike, sword: Sword) -> void:
	var spots := _flights[sword].spots
	# The copy of it that ends in whoever it got.
	var off := strike.at - _arena.delta(_arena.wrap_point(spots[-1]), strike.at) - spots[-1]
	strike.bends.resize(1)
	for i: int in spots.size():
		var spot := spots[i] + off
		if i and i < spots.size() - 1:
			var here := spots[i] - spots[i - 1]
			if absf(here.angle_to(spots[i + 1] - spots[i])) > CORNER:
				strike.bends.append(i)
				# Its point was at the wall already.
				spot += here.normalized() * sword.length * 0.5
		strike.spots.append(spot)
	strike.bends.append(spots.size() - 1)


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	_eye = eye
	_front.transform = Shots._layer(AHEAD, eye)
	if _series:
		_arena = _series.arena
		_follow()
		for strike: Strike in _strikes:
			strike.age += dt
			if strike.age < LASTS:
				_draw(strike)
		_strikes = _strikes.filter(func(strike: Strike) -> bool: return strike.age < LASTS)
	for part: Part in _parts:
		part.finish()


# Where every sword that can kill has been since it left somebody's hand, or was sent back.
func _follow() -> void:
	var flights: Dictionary[Sword, Flight] = {}
	for sword: Sword in _series.swords:
		if not sword.hot:
			continue
		var flight: Flight = _flights.get(sword)
		if not flight or flight.by != sword.by or flight.returns != sword.returns:
			flight = Flight.new()
			flight.by = sword.by
			flight.returns = sword.returns
			var sent := sword.returns or sword.away < THROWN
			flight.spots.append(_middle(_series.fighters[_series.players.find(sword.by)]) if sent else Fall.seen(sword))
		var last := flight.spots[-1]
		flight.spots.append(last + _arena.delta(_arena.wrap_point(last), Fall.seen(sword)))
		flights[sword] = flight
	_flights = flights


# The light starts at whoever it got and gets thinner towards the hand, where it goes out first. So does every stretch between
# two walls.
func _draw(strike: Strike) -> void:
	var gone := clampf((strike.age - HOLDS) / (LASTS - HOLDS), 0.0, 1.0)
	var wide := 1.0 - gone * gone
	var spots := strike.spots
	var last := spots.size() - 1
	var out := roundi(last * LEAVES * gone)
	var end := strike.at + (strike.at - spots[maxi(0, last - 2)]).normalized() * PAST * wide
	var box := Rect2(strike.at, Vector2.ZERO)
	for spot: Vector2 in spots:
		box = box.expand(spot)
	for shift: Vector2 in _shifts(box.grow(PAST)):
		for i: int in strike.bends.size() - 1:
			var from := maxi(out, strike.bends[i])
			var to := strike.bends[i + 1]
			if from <= to:
				_beam((end if to == last else spots[to]) + shift, spots[(from + to) / 2] + shift, spots[from] + shift, wide, strike.tint)


# Light from one point back to another, by way of the middle between them.
func _beam(at: Vector2, middle: Vector2, end: Vector2, wide: float, tint: Color) -> void:
	var half := middle - at
	var back := end - at
	if wide > 0.03 and back.length() > 4.0:
		_beams.put(Shots._at(Basis.IDENTITY, wide, at), tint, Color(half.x, -half.y, back.x, -back.y) / wide)
