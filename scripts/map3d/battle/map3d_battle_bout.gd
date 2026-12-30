class_name Map3DBattleBout
extends RefCounted
## Two units of horse that ride at each other (BattleTacticUse.clash): the way of every rider of one of them through the
## days it takes, by its own tactic and the foe's. All go through the same steps: they draw up, the horn sounds and the
## horses go up, they come on at a walk, and over the last stretch they charge. A frontal charge goes through the foe,
## turns and comes back; waves follow one another and go home round the sides; horse that envelop send their middle into
## the foe's ground and then their wings at his flanks.
## Laid in the unit's own frame: x to its right from the middle of its front, y ahead, the foe's front `gap` metres on.
## The foe's roads are the same laid from his side, so the seconds below are both units'. Everybody keeps a quarter of a
## lane to his own right, so that two who come against each other pass half a lane apart. Pure geometry. View-only.

const CHARGE := "charge"
const WAVES := "wave_charge"
const WINGS := "strike_flank"

const FORMS := Vector2(0.3, 1.7)  ## the seconds in which they draw up
const HORN := 1.8
const REARS := 2.0
const GOES := 3.8  ## they come on, at a walk
const LOWERS := 6.2  ## they charge
const MEETS := 7.4  ## the front ranks are among each other in mid-field
const GALLOP := 125.0  ## world metres a second at which followers follow
const COUCHED := Vector2(1.35, 0.45)  ## seconds before and after a blow in which the lance is down

## How many ride in each rank of a wedge, and in each wave, the front first, by how many they are.
const WEDGE: Dictionary[int, Array] = {1: [1], 2: [2], 3: [1, 2], 4: [1, 3], 5: [2, 3], 6: [1, 2, 3], 7: [1, 2, 4], 8: [1, 3, 4],
	9: [2, 3, 4], 10: [2, 3, 5], 11: [2, 4, 5], 12: [3, 4, 5]}
const NARROW: Dictionary[int, Array] = {10: [1, 2, 3, 4], 11: [1, 3, 3, 4], 12: [2, 3, 3, 4]}  ## a wedge where friends stand beside them
const WAVE: Dictionary[int, Array] = {1: [1], 2: [2], 3: [2, 1], 4: [2, 2], 5: [3, 2], 6: [4, 2], 7: [4, 3], 8: [4, 4],
	9: [4, 3, 2], 10: [4, 3, 3], 11: [4, 4, 3], 12: [4, 4, 4]}


## What a unit's roads are laid out from.
class Field:
	var tactic := ""
	var foe := ""  ## his tactic
	var wide := false  ## its wings go wide of his waves
	var foe_wide := false  ## his go wide of ours
	var home: Dictionary[int, Vector2] = {}  ## slot -> his place in the block, and where he stands now
	var from: Dictionary[int, Vector2] = {}
	var gap := 0.0  ## between the two fronts
	var lane := 0.0  ## from one rider to the next beside him
	var rank := 0.0  ## and to the next behind
	var open := true  ## nobody stands beside either of the two units: there is room on the sides
	var ends := 0.0  ## the second at which everybody is home


## One rider's way as it is laid out: [x, y, second] by [x, y, second], NAN for a corner with no time of its own.
class Way:
	var roads: Array[Array] = []
	var sidles: Array[bool] = []
	var rears: Array[float] = []
	var lances: Array[Vector2] = []
	var x := 0.0
	var row := 0

	func ride(points: Array) -> void:
		roads.append(points)
		sidles.append(false)

	## A shuffle into a place, no sooner than he has come where he is, and no faster than a horse goes at a trot.
	func sidle(to: Vector2, from_s: float, until_s: float) -> void:
		var here := at()
		var from := maxf(from_s, roads[-1][-1].z + 0.05)
		if here.distance_to(to) > 1.0:
			roads.append([Vector3(here.x, here.y, from), Vector3(to.x, to.y, maxf(until_s, from + here.distance_to(to) / 60.0))])
			sidles.append(true)

	func at() -> Vector2:
		var last: Vector3 = roads[-1][-1]
		return Vector2(last.x, last.y)

	func strikes(second: float) -> void:
		lances.append(Vector2(second - COUCHED.x, second + COUCHED.y))


## The ways of all, by slot.
static func ways(f: Field) -> Dictionary[int, Way]:
	var out: Dictionary[int, Way] = {}
	var counts: Array = (WEDGE if f.tactic == CHARGE else WAVE)[clampi(f.home.size(), 1, 12)]
	if f.tactic == CHARGE and not f.open:
		counts = (NARROW if f.foe != WINGS else WAVE).get(f.home.size(), counts)  # his middle rides round three ranks
	if f.tactic == WINGS:
		counts = __rows_of_four(f.home.size())
	var left := __by(f, func(slot: int) -> float: return -f.home[slot].y * 100.0 + absf(f.home[slot].x))
	for row in counts.size():
		var rank := left.slice(0, counts[row])
		left = left.slice(counts[row])
		rank.sort_custom(func(a: int, b: int) -> bool: return f.home[a].x < f.home[b].x)
		for i in rank.size():
			var slot: int = rank[i]
			var way := Way.new()
			way.row = row
			way.x = __lane_x(f, __lane_of(i, rank.size(), row, f.tactic))
			way.roads = [[Vector3(f.from[slot].x, f.from[slot].y, 0.0), Vector3(f.from[slot].x, f.from[slot].y, 0.01)]]
			way.sidles = [true]
			way.sidle(Vector2(way.x, -row * f.rank), FORMS.x, FORMS.y)
			way.rears = [REARS + 0.3 * absf(fposmod(slot * 0.618, 1.0))]
			match f.tactic:
				CHARGE:
					__charge(f, way)
				WAVES:
					__wave(f, way, i, rank.size(), counts.size())
				_:
					__envelop(f, way, i, rank.size(), counts.size())
			way.sidle(f.home[slot], f.ends - 1.6, f.ends - 0.3)
			out[slot] = way
	return out


static func __rows_of_four(count: int) -> Array:
	var out := []
	while count > 0:
		out.append(mini(count, 4))
		count -= 4
	return out


## The lanes of a rank of `count`, of -2 to 2, the middle ones first; a rank of three stands to either side by turns.
static func __lane_of(i: int, count: int, row: int, tactic: String) -> int:
	match count:
		5:
			return i - 2
		1:
			return row % 2
		2:
			return i * 2 - 1 if tactic == WAVES else i
		3:
			return i - (row % 2 if tactic == CHARGE else 1) + int(tactic == WINGS and i == 2)
	return i - 1


static func __lane_x(f: Field, lane: int) -> float:
	return (lane - 0.5) * f.lane + f.lane / 4.0


## Out to the meeting in mid-field: every rank keeps its distance behind the front one.
static func __out(f: Field, way: Way) -> Array:
	var back := way.row * f.rank
	way.strikes(MEETS + back / GALLOP / 2.0)
	return [Vector3(way.x, -back, GOES), Vector3(way.x, f.gap * 0.2 - back, LOWERS), Vector3(way.x, f.gap / 2.0 - back, MEETS)]


## How long after the front rank a rider of `row` is anywhere.
static func __lag(f: Field, row: int) -> float:
	return row * f.rank / GALLOP


## Through him, about, and back between his lanes. All turn where they are and at one time, so the last rank leads home
## and finds the back of their ground free.
static func __charge(f: Field, way: Way) -> void:
	var back := way.row * f.rank
	var road := __out(f, way)
	var far: float = {CHARGE: f.gap, WINGS: f.gap - 28.0}.get(f.foe, f.gap / 2.0 + 85.0)  # clear of his last rank, short of who waits
	var turns := MEETS + (far - f.gap / 2.0) / GALLOP - 0.1
	var x := way.x - f.lane / 2.0
	road.append_array([Vector3(way.x, far - 20.0 - back, turns), Vector3(way.x, far - back, NAN), Vector3(x, far - back, NAN), Vector3(x, far - 24.0 - back, turns + 0.85)])
	if f.foe == CHARGE:
		var second := turns + 0.85 + 1.15
		way.strikes(second - 0.2)
		road.append_array([Vector3(x, f.gap * 0.6 - back, second), Vector3(x, 45.0 - back, second + 1.4), Vector3(x, -back, second + 2.4)])
		way.ride(road)
		return
	# he is home in no order, is come upon there, and draws up anew
	var home := 11.7 if f.foe == WAVES else 15.4
	var strewn := Vector2(way.x * 0.7 + sin(way.x * 3.1 + way.row) * 5.0, cos(way.x * 1.7 + way.row * 2.0) * 9.0 - way.row * f.rank * 0.85)
	road.append_array([Vector3(x, f.gap * 0.45 - back, turns + 1.9 if f.foe == WAVES else 13.4), Vector3(strewn.x, 40.0 - back, home - 0.9), Vector3(strewn.x, strewn.y, home)])
	way.ride(road)
	var formed := 14.2 if f.foe == WAVES else 20.6
	way.sidle(Vector2(way.x, -back), formed, formed + 1.4)


## A wave goes at him where he is as it comes, turns off to both sides and home round them, behind the others, who have
## moved up. Two units of waves meet twice: the second time all that is left behind the first wave comes on.
static func __wave(f: Field, way: Way, i: int, count: int, waves: int) -> void:
	var wave := way.row
	if f.foe == WINGS and wave > 0:
		if wave == 1 or not f.foe_wide:
			__wave_at_wings(f, way, i, count)
		return
	var side := -1 if i * 2 < count else 1
	var outer := i if side < 0 else count - 1 - i  # who turns first, from the outside in
	if f.foe == WINGS:  # his middle goes home by the other
		side = -1
		outer = i
	var turns := f.gap / 2.0 + (58.0 if f.foe == WAVES else (118.0 if f.foe == CHARGE and not f.open else 85.0))  # clear of his last rank
	var points: Array = []
	if wave == 0:
		points = __out(f, way)
	elif f.foe == WAVES:
		var front := (1 - wave) * f.rank
		points = [Vector3(way.x, front, 7.5), Vector3(way.x, f.gap * 0.17 + front, 9.1), Vector3(way.x, f.gap / 2.0 + front, 10.3)]
	else:
		var hits := 11.9 if wave == 1 else 16.6
		turns = f.gap - 70.0
		points = [Vector3(way.x, 0.0, hits - 4.3), Vector3(way.x, f.gap * 0.17, hits - 1.9), Vector3(way.x, turns - 25.0, hits - 0.2)]
	if wave > 0:
		if wave == 2 and f.foe != WAVES:
			way.sidle(Vector2(way.x, -f.rank), 7.8, 9.0)
		way.sidle(Vector2(way.x, points[0].y), maxf(points[0].z - 2.2, 4.6), points[0].z - 0.4)
		way.strikes(points[2].z + 0.2)
	if f.foe == WINGS:
		turns -= 38.0  # he has but two files here
	turns += outer * (34.0 if f.foe != WINGS else 26.0)  # the farther in, the farther on he turns: they fall in one behind the other
	var x := side * __side(f, side)
	var rest := -wave * f.rank if f.foe == WAVES else -2.0 * f.rank
	if f.foe != WAVES and wave == 1 and waves > 2:
		rest = -f.rank
	if f.foe_wide:  # the last wave has stayed where it is
		rest = 0.0
	var last: Vector3 = points[-1]
	var by := rest - (34.0 if outer > 0 else 0.0)  # past those of his wave who are back already
	var near := last.z + (turns - last.y + absf(x - way.x) + turns - 40.0) / (GALLOP * (1.12 if f.foe == WAVES else 0.98))
	if f.foe == WINGS:
		near = 11.2 + outer * 0.5
	var home := near + (40.0 - by + absf(x - way.x)) / (GALLOP * 0.85)
	points.append_array([Vector3(way.x, turns, NAN), Vector3(x, turns, NAN), Vector3(x, 40.0, near), Vector3(x, by, NAN)])
	if outer > 0:
		points.append(Vector3(way.x, by, NAN))
	points.append(Vector3(way.x, rest, home))
	way.ride(points)
	if f.foe == WINGS and wave == 0 and not f.foe_wide:
		way.sidle(Vector2(way.x, 0.0), 16.6, 18.4)
	if f.foe == CHARGE and wave == 0:
		way.sidle(Vector2(way.x, 0.0), 13.4, 15.0)


## The road home beside the field on `side`, from the middle: one unit takes the outer half of it, the other the inner.
static func __side(f: Field, side: int) -> float:
	return (130.0 if f.open else 104.0) + side * f.lane * (0.5 if f.open else 0.25)


## The waves behind the first divide and ride at his wings, one wave after the other.
static func __wave_at_wings(f: Field, way: Way, i: int, count: int) -> void:
	var side := -1 if i * 2 < count else 1
	var file := (count - 1 - i if side > 0 else i)
	var starts := 12.1 if way.row == 1 else 15.2
	var ahead := 0.0
	way.sidle(Vector2(way.x, ahead), 12.2 if way.row > 1 else 9.9, 13.6 if way.row > 1 else 11.5)
	var lag := __lag(f, file) + ((0.25 if f.open else 0.1) if side > 0 else 0.0)  # through the gaps of his column
	var x := side * __side(f, 0) + f.lane / 4.0
	var far := f.gap / 2.0 + 60.0
	var turn := f.lane * (1.5 if f.open else 0.5)
	way.strikes(starts + 2.9 + lag)
	way.ride([Vector3(way.x, ahead, starts + lag), Vector3(x, 45.0, starts + 1.3 + lag), Vector3(x, f.gap / 2.0, starts + 2.9 + lag),
		Vector3(x, far, NAN), Vector3(x - side * turn, far, NAN), Vector3(x - side * turn, 60.0, starts + 5.0 + lag)]
		+ __in(f, way, x - side * turn, 60.0, starts + 5.0 + lag, file > 0))


static func __envelop(f: Field, way: Way, i: int, count: int, rows: int) -> void:
	var middle := count < 3 or (i > 0 and i < 3 and count == 4) or (count == 3 and i == 1)
	if middle:
		__middle(f, way, 1 if way.x > 0.0 else -1, rows)
	else:
		__wing(f, way, 1 if way.x > 0.0 else -1)


## The two middle files go through him into his ground, ride round his men there one behind the other, and home by the
## lanes his wings and theirs have left.
static func __middle(f: Field, way: Way, side: int, rows: int) -> void:
	var road := __out(f, way)
	var front := f.gap - 36.0
	var rear := f.gap + 2.0 * f.rank + 22.0
	var ring := 34.0 if f.foe == WINGS else (96.0 if f.open else 92.0)
	if f.foe == CHARGE:  # they turn about in his ground, go up, and are round him as he comes home
		var stands := Vector2(way.x, f.gap + 2.0 * f.rank - way.row * f.rank)
		road.append(Vector3(stands.x, stands.y, 9.6))
		way.ride(road)
		way.rears.append(9.7 + way.row * 0.12)
		var after := 0.0 if side > 0 else (rows - 1) * f.rank / GALLOP + 0.5
		var half := 12.5 + after + (2.0 * rear - stands.y - f.gap - 65.0 + 2.0 * ring) / GALLOP
		way.ride([Vector3(stands.x, stands.y, 11.4 + after), Vector3(ring, stands.y, NAN), Vector3(ring, stands.y + 15.0, 12.5 + after), Vector3(ring, rear, NAN),
			Vector3(-ring, rear, NAN), Vector3(-ring, f.gap + 50.0, half)] + __home_from(f, way, -ring, half))
		return
	var file := way.row * 2 + (0 if side > 0 else 1)
	var turns := front - 34.0 + (0.0 if side > 0 else 34.0)
	var laps := 2 if f.foe == WINGS else 1
	var lap := (2.0 * (rear - front) + 4.0 * ring) / GALLOP
	var began := 9.2 + file * f.rank / GALLOP
	road.append_array([Vector3(way.x, turns, NAN), Vector3(ring, turns, NAN), Vector3(ring, f.gap + 30.0, began)])
	for n in laps:
		road.append_array([Vector3(ring, rear, NAN), Vector3(-ring, rear, NAN), Vector3(-ring, f.gap + 30.0, began + (n + 0.5) * lap)])
		if n < laps - 1:
			road.append_array([Vector3(-ring, front, NAN), Vector3(ring, front, NAN), Vector3(ring, f.gap + 30.0, began + (n + 1) * lap)])
	way.ride(road + __home_from(f, way, -ring, began + (laps - 0.5) * lap))


## From the lane at `x` in his ground, left at the second `free`, home down the middle, and into their places.
static func __home_from(f: Field, way: Way, x: float, free: float) -> Array:
	var lane := f.lane / 4.0  # between their two files
	if f.foe == WINGS:  # his middle comes the other way: each keeps to its side until it is past
		return [Vector3(x, f.gap / 2.0, free + 1.4), Vector3(x, 62.0, free + 2.1)] + __in(f, way, -0.75 * f.lane, 40.0, free + 2.3)
	return [Vector3(x, f.gap - 60.0, NAN), Vector3(lane, f.gap / 2.0, free + 1.7)] + __in(f, way, lane, f.gap / 2.0, free + 1.7)


## Down the lane at `x`, passed at `y` at the second `second`, and from the side into his place in his rank;
## `past` those who stand there before him: in front of them.
static func __in(f: Field, way: Way, x: float, y: float, second: float, past := false) -> Array:
	var back := way.row * f.rank
	if absf(x) > f.lane:  # clear of those who are home
		x = maxf(x, __lane_x(f, 2) + 24.0) if x > 0.0 else minf(x, __lane_x(f, -1) - 24.0)
	var near := second + (y - 30.0 + back) / (GALLOP * 1.1)
	var across := absf(x - way.x)
	if past:
		return [Vector3(x, 40.0 - back, NAN), Vector3(way.x, 34.0 - back, NAN), Vector3(way.x, -back, near + 0.35 + across / 130.0)]
	return [Vector3(x, 30.0 - back, near), Vector3(x, -back, NAN), Vector3(way.x, -back, near + 0.35 + across / 130.0)]


## An outer file rides out in a slight bow and comes in on his flank, wheels off, and comes again.
static func __wing(f: Field, way: Way, side: int) -> void:
	var lag := __lag(f, way.row)
	var turn := f.lane * (1.5 if f.open else 0.5)
	if f.foe == WINGS or (f.foe == WAVES and not f.wide):
		__wing_at_horse(f, way, side, turn, lag)
		return
	var inner := 90.0 if f.open else 70.0
	var outer := inner + maxf(turn, 36.0)
	var top := f.gap + 40.0 if f.open else f.gap - 40.0
	var bow := outer + 8.0
	var hits := (18.9 if side < 0 else 15.6) if f.foe == CHARGE else (18.4 if f.wide else 18.2)
	if f.wide and f.open:
		bow = 190.0
	var points: Array = [Vector3(way.x, -way.row * f.rank, hits - 4.6 + lag * 0.5), Vector3(side * bow, f.gap * 0.45, hits - 1.7 + lag),
		Vector3(side * inner, f.gap - 50.0, NAN), Vector3(side * inner, minf(top, f.gap - 10.0), hits + lag), Vector3(side * inner, top, NAN), Vector3(side * outer, top, NAN)]
	way.strikes(hits + lag)
	var out := hits + 1.6
	if f.foe == CHARGE and side > 0:  # on the other side his own middle is still riding home, and they come but once
		var again := hits + 3.4 + lag
		points.append_array([Vector3(side * outer, f.gap - 110.0, hits + 1.8 + lag), Vector3(side * inner, f.gap - 110.0, NAN), Vector3(side * inner, minf(top, f.gap - 10.0), again),
			Vector3(side * inner, top, NAN), Vector3(side * outer, top, NAN)])
		way.strikes(again)
		out = again - lag + 1.6
	points.append(Vector3(side * outer, f.gap / 2.0, out + lag))
	way.ride(points + __in(f, way, side * outer, f.gap / 2.0, out + lag))


## The same where horse come against them on that side: they pass, turn and pass again.
static func __wing_at_horse(f: Field, way: Way, side: int, turn: float, lag: float) -> void:
	var x := side * __side(f, 0) + f.lane / 4.0
	var first := 15.0
	var second := 18.1 if f.foe == WAVES else 18.0
	var far := f.gap / 2.0 + 60.0
	way.strikes(first + lag)
	way.strikes(second + lag)
	var back := x - side * turn
	var points: Array = [Vector3(way.x, -way.row * f.rank, first - 2.9 + lag * 0.5), Vector3(x, 45.0, first - 1.6 + lag), Vector3(x, f.gap / 2.0, first + lag)]
	if f.foe == WAVES:  # back short of the next wave, and at that
		points.append_array([Vector3(x, far, NAN), Vector3(back, far, NAN), Vector3(back, 40.0, first + 2.0 + lag), Vector3(back, 30.0, NAN), Vector3(x, 30.0, NAN), Vector3(x, f.gap / 2.0, second + lag),
			Vector3(x, far, NAN), Vector3(back, far, NAN), Vector3(back, 60.0, second + 2.2 + lag)])
		points.append_array(__in(f, way, back, 60.0, second + 2.2 + lag))
	else:
		points.append_array([Vector3(x, far + 30.0, NAN), Vector3(back, far + 30.0, NAN), Vector3(back, f.gap / 2.0, second + lag)])
		points.append_array(__in(f, way, back, f.gap / 2.0, second + lag))
	way.ride(points)


static func __by(f: Field, key: Callable) -> Array[int]:
	var out: Array[int] = []
	out.assign(f.home.keys())
	out.sort_custom(func(a: int, b: int) -> bool:
		var ka: float = key.call(a)
		var kb: float = key.call(b)
		return a < b if is_equal_approx(ka, kb) else ka < kb)
	return out


## `way` as a track in the world: `lay` takes a point of the unit's frame there, `yaw` is the way the unit looks.
static func track_of(way: Way, lay: Callable, yaw: float, corner: float) -> Map3DRideTrack:
	var out := Map3DRideTrack.new()
	out.yaw = yaw
	out.rears = PackedFloat32Array(way.rears)
	out.lances = way.lances
	for i in way.roads.size():
		var points: Array = way.roads[i]
		var corners := PackedVector2Array()
		for point: Vector3 in points:
			corners.append(lay.call(Vector2(point.x, point.y)))
		if corners[0].distance_to(corners[-1]) < 0.5 and corners.size() == 2:
			continue  # where he stands to begin with
		var road := Map3DRideTrack.Road.new()
		road.look = yaw if way.sidles[i] else NAN
		road.way = Map3DBattleRide.rounded(corners, corner)
		var length := road.way.get_baked_length()
		var gone := 0.0
		var straight := 0.0
		for corner_at in range(1, corners.size()):
			straight += corners[corner_at].distance_to(corners[corner_at - 1])
		for at in points.size():
			if at > 0:
				gone += corners[at].distance_to(corners[at - 1])
			var second: float = points[at].z
			if is_nan(second) or (not road.times.is_empty() and second <= road.times[-1] + 0.02):
				continue
			road.times.append(second)
			road.dists.append(length if at == points.size() - 1 else __along(road.way, corners[at], length * gone / maxf(straight, 0.001)))
		road.settle()
		out.roads.append(road)
	return out


## How far along `way` it passes nearest to `at`, near `about` metres on: a road may pass a place twice.
static func __along(way: Curve2D, at: Vector2, about: float) -> float:
	var best := about
	var least := INF
	var metres := maxf(about - 90.0, 0.0)
	while metres <= minf(about + 90.0, way.get_baked_length()):
		var off := way.sample_baked(metres).distance_squared_to(at)
		if off < least:
			least = off
			best = metres
		metres += 3.0
	return best
