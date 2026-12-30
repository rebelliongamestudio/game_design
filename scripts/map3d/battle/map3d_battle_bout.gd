class_name Map3DBattleBout
extends RefCounted
## Two units of horse that ride at each other (BattleTacticUse.clash): the way of every rider of one of them through the
## days it takes, by its own tactic and the foe's. All begin alike: they draw up, the horn sounds and the horses go up,
## they come on at a walk, and over the last stretch they charge. From then on nobody slackens until he is home: lances
## stay down, and they wheel at the gallop. Only the press of the foe's ranks holds them up.
## A frontal charge goes through the foe to behind the ground he stood on, wheels and comes back through him. Waves
## follow one another through him and go home round the sides. Horse that envelop send their middle into the foe's ground,
## where it rides small rings through his ranks to the end, while their wings swing out wide and come in on his flanks,
## again and again.
## Laid in the unit's own frame: x to its right from the middle of its front, y ahead, the foe's front `gap` metres on.
## The foe's roads are the same laid from his side, so the seconds below are both units'. Everybody rides a quarter of a
## lane to his own left, so that two who come against each other pass half a lane apart: knee to knee, for the lanes are
## the block's own files. Pure geometry. View-only.

const CHARGE := "charge"
const WAVES := "wave_charge"
const WINGS := "strike_flank"

const FORMS := Vector2(0.3, 1.3)  ## the seconds in which they draw up
const HORN := 1.3
const REARS := 1.45
const GOES := 3.4  ## they come on, at a walk
const LOWERS := 4.5  ## they charge
const MEETS := 5.1  ## the front ranks are among each other in mid-field
const BACK := 10.6  ## the first of several waves is home again
const AGAIN := 9.0  ## seconds from one meeting to the next where a frontal charge meets waves

const WALK := 36.0  ## world metres a second
const GALLOP := 230.0
const WHEELS := 190.0
const PRESS := 130.0  ## among the foe's ranks
const RINGS := 160.0  ## the small rings on his ground, and their two ends
const RING_ENDS := 90.0
const LOWERED := 0.8  ## seconds the lance takes to come down

const RANKS := 3  ## of a block
const WEDGE: Dictionary[int, Array] = {1: [1], 2: [2], 3: [1, 2], 4: [1, 3], 5: [2, 3], 6: [1, 2, 3], 7: [1, 2, 4], 8: [1, 3, 4],
	9: [2, 3, 4], 10: [2, 3, 5], 11: [2, 4, 5], 12: [3, 4, 5]}  ## how many ride in each rank of a wedge, the front first, by how many they are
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
	var lane := 0.0  ## from one file of the block to the next
	var rank := 0.0  ## and from one rank to the next
	var corner := 0.0  ## the radius of their turns
	var open := true  ## nobody stands beside either of the two units: there is room on the sides
	var backed := false  ## a second line stands behind the foe
	var ends := 0.0  ## the second at which everybody is home

	## How far his front rank rides to have every rank behind the ground he stood on, or short of his second line.
	func beyond(ranks: int) -> float:
		return gap + (rank * 2.0 + 42.0 if backed else (RANKS + ranks - 2) * rank + 36.0)


## One rider's way as it is laid out.
class Way:
	var roads: Array[Map3DRideTrack.Road] = []
	var rears: Array[float] = []
	var lances: Array[Vector2] = []
	var x := 0.0
	var row := 0
	var at := Vector2.ZERO  ## where the last road ends
	var free := 0.0  ## and when
	var corner := 0.0

	## A road through `points`, [x, y, the pace from the one before], begun at the second `begins`, or so that he passes
	## the point `meets` at that second.
	func ride(points: Array[Vector3], begins: float, meets := 0) -> void:
		var corners := PackedVector2Array()
		for point in points:
			corners.append(Vector2(point.x, point.y))
		var road := Map3DRideTrack.Road.new()
		road.way = Map3DBattleRide.rounded(corners, corner)
		var gone := __gone(corners, road.way.get_baked_length())
		var second := 0.0
		road.times.append(0.0)
		road.dists.append(0.0)
		for i in range(1, points.size()):
			second += (gone[i] - gone[i - 1]) / points[i].z
			if gone[i] - road.dists[-1] < 1.0:
				continue
			road.times.append(second)
			road.dists.append(gone[i])
			if i == meets:
				begins -= second
		begins = maxf(begins, free + 0.05)
		for i in road.times.size():
			road.times[i] += begins
		road.settle()
		roads.append(road)
		at = corners[-1]
		free = road.times[-1]

	## The same with the lance down from its first stride to the last.
	func charge(points: Array[Vector3], begins: float, meets := 0) -> void:
		ride(points, begins, meets)
		lances.append(Vector2(roads[-1].times[0] + 0.15, free - 0.3))

	## A shuffle into a place, no sooner than he has come where he is, and no faster than a horse goes at a trot.
	func sidle(to: Vector2, from_s: float, until_s: float) -> void:
		var far := at.distance_to(to)
		if far < 1.0:
			return
		var begins := maxf(from_s, free + 0.05)
		var before := roads.size()
		ride([Vector3(at.x, at.y, 0.0), Vector3(to.x, to.y, minf(70.0, far / maxf(until_s - begins, 0.1)))], begins)
		roads[before].look = 0.0

	## How far along the road each corner lies: a turn is shorter than its corner, and half of what it saves is on either leg.
	func __gone(corners: PackedVector2Array, length: float) -> PackedFloat32Array:
		var legs := PackedFloat32Array([0.0])
		for i in range(1, corners.size()):
			legs.append(corners[i].distance_to(corners[i - 1]))
		var saved := PackedFloat32Array()
		saved.resize(corners.size())
		for i in range(1, corners.size() - 1):
			var angle := absf((corners[i] - corners[i - 1]).angle_to(corners[i + 1] - corners[i]))
			if angle > 0.01:
				saved[i] = minf(corner, minf(legs[i], legs[i + 1]) * 0.49) * (1.0 - angle / 2.0 / tan(minf(angle, 3.0) / 2.0))
		var out := PackedFloat32Array([0.0])
		for i in range(1, corners.size()):
			out.append(out[-1] + maxf(legs[i] - saved[i] - saved[i - 1], 0.01))
		for i in out.size():
			out[i] *= length / out[-1]
		return out


## The ways of all, by slot.
static func ways(f: Field) -> Dictionary[int, Way]:
	var out: Dictionary[int, Way] = {}
	var counts: Array = (WEDGE if f.tactic == CHARGE else WAVE)[clampi(f.home.size(), 1, 12)]
	if f.tactic == CHARGE and not f.open:
		counts = NARROW.get(f.home.size(), counts)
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
			way.corner = f.corner
			way.row = row
			way.x = __lane(f, __lane_of(i, rank.size(), row, f.tactic))
			way.at = f.from[slot]
			way.sidle(Vector2(way.x, -row * f.rank), FORMS.x, FORMS.y)
			way.rears = [REARS + 0.25 * absf(fposmod(slot * 0.618, 1.0))]
			match f.tactic:
				CHARGE:
					__charge(f, way, counts.size())
				WAVES:
					__wave(f, way, i, rank.size(), counts.size())
				_:
					__envelop(f, way, i, rank.size(), counts.size())
			way.sidle(f.home[slot], f.ends - 1.2, f.ends - 0.2)
			if way.roads.is_empty():
				way.ride([Vector3(way.at.x, way.at.y, 0.0), Vector3(f.home[slot].x, f.home[slot].y + 0.5, 1.0)], 0.0)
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


static func __lane(f: Field, lane: float) -> float:
	return (lane - 0.25) * f.lane


## From his place on, at a walk and then at the gallop, into the foe in mid-field and through what comes with him.
static func __out(f: Field, way: Way) -> Array[Vector3]:
	var back := way.row * f.rank
	var walked := (LOWERS - GOES) * WALK
	return [Vector3(way.x, -back, 0.0), Vector3(way.x, walked - back, WALK),
		Vector3(way.x, f.gap / 2.0 - back, (f.gap / 2.0 - walked) / (MEETS - LOWERS)), Vector3(way.x, f.gap / 2.0 + 2.0 * f.rank - back, PRESS)]


## Sets off on `road`, a road begun by `__out`, `later` seconds after the first time.
static func __sets_off(way: Way, road: Array[Vector3], later := 0.0) -> void:
	way.ride(road, GOES + later)
	way.lances.append(Vector2(LOWERS + later - 0.3, way.free - 0.3))


## Home down the lane at `x` from the height of `y`, past his place, and about into it at `to`, his front to the foe again.
static func __home(f: Field, x: float, y: float, to: Vector2) -> Array[Vector3]:
	var side := -1.0 if x < to.x else 1.0
	var beside := to.x + side * 1.5 * f.lane
	return [Vector3(x, y, GALLOP), Vector3(beside, minf(y - 20.0, 60.0 + to.y), GALLOP), Vector3(beside, to.y - 30.0, GALLOP * 0.9), Vector3(to.x, to.y - 30.0, WHEELS),
		Vector3(to.x, to.y, WHEELS * 0.45)]


## Through him to behind his ground, about, and back through him.
static func __charge(f: Field, way: Way, ranks: int) -> void:
	var back := way.row * f.rank
	var wheel := (3.0 if f.open else 1.5) * f.lane  # a round turn, a horse's length and more across
	var x := way.x + f.lane / 2.0  # the lane home: again half a lane from his, and every file of either has one of the other's beside it
	var place := Vector2(way.x, -back)
	var far := f.beyond(ranks) - back + 9.0 * sin(way.x * 0.21 + way.row * 1.7)  # not all at one instant
	if f.foe != WAVES:
		var road := __out(f, way)
		road.append_array([Vector3(way.x, far, GALLOP), Vector3(way.x + wheel, far, WHEELS), Vector3(way.x + wheel, far - 50.0, GALLOP),
			Vector3(x, f.gap / 2.0 + 60.0, GALLOP)] as Array[Vector3])
		if f.foe == CHARGE:
			road.append(Vector3(x, f.gap / 2.0 - 60.0, PRESS))
			__sets_off(way, road + __home(f, x, minf(70.0, f.gap / 2.0 - 90.0), place))
			return
		__sets_off(way, road + __home(f, x, minf(70.0, f.gap / 2.0), __strewn(f, way)))
		way.sidle(place, way.free + 0.7, way.free + 1.7)  # among those who ride rings round him there
		return
	# the first wave in mid-field, the second as they wheel where it stood, the third as they draw up at home
	wheel = minf(wheel, 1.5 * f.lane)
	x = way.x - f.lane / 2.0  # to the hand on which the second wave is widest
	for round_ in 2:
		var later := round_ * AGAIN
		var road := __out(f, way)
		var turns := f.gap + 24.0 - back
		road.append_array([Vector3(way.x, turns, GALLOP), Vector3(way.x - wheel, turns, WHEELS * 0.6), Vector3(way.x - wheel, turns - 50.0, WHEELS * 0.6)] as Array[Vector3])
		if round_ > 0:
			way.rears.append(maxf(REARS + later + 0.2 + 0.1 * way.row, way.free + 0.1))
		__sets_off(way, road + __home(f, x, minf(70.0, turns - 130.0), __strewn(f, way)), later)
		way.sidle(place, HORN + later + AGAIN - 1.3, HORN + later + AGAIN - 0.2)


## Where he pulls up when he comes home in no order.
static func __strewn(f: Field, way: Way) -> Vector2:
	return Vector2(way.x + sin(way.x * 3.1 + way.row) * 0.15 * f.lane, -way.row * f.rank + cos(way.x * 1.7 + way.row * 2.0) * 0.25 * f.rank)


## A wave goes through him to behind his ground, parts to both sides and rides home round the field.
static func __wave(f: Field, way: Way, i: int, count: int, waves: int) -> void:
	var wave := way.row
	var place := Vector2(way.x, -wave * f.rank)
	if f.foe == WAVES:
		__wave_goes(f, way, i, count, MEETS + wave * 2.1, place)
		return
	if f.foe == CHARGE:
		for round_ in 2:
			var later := round_ * AGAIN
			if round_ > 0:
				way.rears.append(maxf(REARS + later + 0.2, way.free + 0.15))
			__wave_goes(f, way, i, count, later + [MEETS, 6.15, 9.7][wave], place)
		return
	# one wave after the other parts and rides out against his wings, and falls in last; the others move up
	var goes := __strikes(f).slice(0, waves - 1).map(func(second: float) -> float: return second - 2.0)
	if wave == 0:
		var gone := goes.filter(func(second: float) -> bool: return second < BACK).size()
		__wave_goes(f, way, i, count, MEETS, Vector2(way.x, -(waves - 1 - gone) * f.rank))
	else:
		way.sidle(way.at + Vector2(0.0, f.rank), 4.8, 5.7)
	for other in goes.size():
		if other + 1 == wave:
			__wave_at_wings(f, way, i, count, goes[other], Vector2(way.x, -(waves - 1) * f.rank))
		elif wave > 0 or goes[other] >= BACK:
			way.sidle(way.at + Vector2(0.0, f.rank), goes[other] + 0.4, goes[other] + 1.4)


## One ride of a wave: at the height of mid-field at the second `meets`, or where the charge it falls on is.
static func __wave_goes(f: Field, way: Way, i: int, count: int, meets: float, place: Vector2) -> void:
	var side := -1 if i * 2 < count else 1
	var outer := i if side < 0 else count - 1 - i  # who turns first, from the outside in: they fall in one behind the other
	var x := __beside(f, side)
	var rear := 2.0 * f.rank + 40.0  # in from behind them all: the next wave may be under way
	var from := way.at
	var road: Array[Vector3] = [Vector3(from.x, from.y, 0.0)]
	var first := way.lances.is_empty() and way.row == 0 or meets > AGAIN and way.row == 0
	var turns := f.beyond(1) + outer * 26.0
	var meets_at := 2
	if first:
		road = __out(f, way)
	elif f.foe == CHARGE and way.row == 1:  # as he wheels before it: through him, and off short of his ground
		turns = f.gap - 90.0 + outer * 26.0
		road.append_array([Vector3(from.x, from.y + 40.0, 150.0), Vector3(from.x, 55.0, GALLOP)] as Array[Vector3])
		meets_at = 1
	elif f.foe == CHARGE:  # as he draws up at home
		road.append_array([Vector3(from.x, from.y + 60.0, 130.0), Vector3(from.x, f.gap - 20.0, GALLOP), Vector3(from.x, f.gap + 2.0 * f.rank, PRESS)] as Array[Vector3])
	else:
		road.append_array([Vector3(from.x, from.y + 60.0, 130.0), Vector3(from.x, f.gap / 2.0, GALLOP), Vector3(from.x, f.gap / 2.0 + f.rank, PRESS)] as Array[Vector3])
	road.append_array([Vector3(from.x, turns, GALLOP), Vector3(x, turns, WHEELS), Vector3(x, minf(f.gap / 2.0, turns - 90.0), GALLOP), Vector3(x, -rear + 60.0, GALLOP),
		Vector3(x, -rear, GALLOP * 0.9), Vector3(place.x, -rear, WHEELS * 0.9), Vector3(place.x, place.y, GALLOP * 0.6)] as Array[Vector3])
	if first:
		__sets_off(way, road, meets - MEETS)
	else:
		way.charge(road, meets, meets_at)


## The road round the side, on the hand `side`: one unit keeps half a lane off the other's.
static func __beside(f: Field, side: int) -> float:
	return side * (3.75 if f.open else 3.25) * f.lane - f.lane / 4.0


## The seconds at which the wings of an envelopment come in on the foe's flanks.
static func __strikes(f: Field) -> Array[float]:
	if f.wide or f.foe_wide:
		return [12.4, 18.0]
	if f.tactic == CHARGE or f.foe == CHARGE:  # he comes home first
		return [9.7, 15.0, 20.3]
	return [8.3, 13.7, 19.1]


## How far out the wings swing.
static func __bow(f: Field) -> float:
	return (8.4 if f.wide or f.foe_wide else 6.8) * f.lane if f.open else 3.5 * f.lane


## Half of a wave to either side against the wings that come round there: at them in mid-field, about on his ground, and
## at them again as they go home.
static func __wave_at_wings(f: Field, way: Way, i: int, count: int, starts: float, place: Vector2) -> void:
	var side := -1 if i * 2 < count else 1
	var file := i if side < 0 else count - 1 - i
	var x := side * minf(__bow(f), 6.8 * f.lane) - f.lane / 4.0
	var inner := x - side * (1.6 if f.open else 1.0) * f.lane
	var road: Array[Vector3] = [Vector3(way.at.x, way.at.y, 0.0), Vector3(way.at.x, way.at.y + 26.0, 90.0), Vector3(x, f.gap * 0.3, GALLOP), Vector3(x, f.gap * 0.6, PRESS * 1.3),
		Vector3(x, f.gap + 20.0, GALLOP), Vector3(inner, f.gap + 20.0, WHEELS), Vector3(inner, 40.0 + place.y, GALLOP), Vector3(inner, place.y - 34.0, GALLOP * 0.9),
		Vector3(place.x, place.y - 34.0, WHEELS), Vector3(place.x, place.y, WHEELS * 0.45)]
	way.charge(road, starts + file * f.rank / GALLOP)


static func __envelop(f: Field, way: Way, i: int, count: int, rows: int) -> void:
	var middle := count < 3 or (i > 0 and i < 3 and count == 4) or (count == 3 and i == 1)
	if middle:
		__middle(f, way, 1 if way.x > 0.0 else -1, rows)
	else:
		__wing(f, way, 1 if way.x > 0.0 else -1)


## The two middle files go through him onto his ground and stay there: each file rides a small ring of its own, up between
## two of his files, round behind his last rank and down between the next two, among his men to the end; then home.
static func __middle(f: Field, way: Way, side: int, rows: int) -> void:
	var far := f.gap + 2.0 * f.rank + 30.0
	var near := f.gap - 34.0
	var outer := way.x + side * f.lane
	var road := __out(f, way)
	var lap := 2.0 * (far - near) / RINGS + 2.0 * f.lane / RING_ENDS
	var begins := 0.0
	if f.foe == CHARGE:  # nobody is there yet: they wheel about, go up, and are among his men as they come home
		var stand := Vector2(outer, near + 60.0 + (rows - 1 - way.row) * f.rank)
		road.append_array([Vector3(way.x, far + 24.0, GALLOP), Vector3(outer, far + 24.0, RING_ENDS), Vector3(stand.x, stand.y, RINGS * 0.6)] as Array[Vector3])
		__sets_off(way, road)
		way.roads[-1].stays = true
		way.rears.append(maxf(way.free + 0.1, 7.7 + 0.12 * way.row))
		road = [Vector3(stand.x, stand.y, 0.0)] as Array[Vector3]
		begins = 9.4 + way.row * 0.1
	else:
		road.append_array([Vector3(way.x, far, GALLOP), Vector3(outer, far, RING_ENDS)] as Array[Vector3])
		begins = MEETS + 2.0
	var stays := f.ends - 3.0 - begins
	var laps := maxi(roundi(stays / lap), 1)
	var pace := clampf(laps * lap / stays, 0.8, 1.2)  # whole rings, to the end
	for n in laps:
		road.append_array([Vector3(outer, near, RINGS * pace), Vector3(way.x, near, RING_ENDS * pace), Vector3(way.x, far, RINGS * pace), Vector3(outer, far, RING_ENDS * pace)] as Array[Vector3])
	var out := __lane(f, 2 if side > 0 else -1)
	road.append_array([Vector3(outer, near, GALLOP), Vector3(out, f.gap / 2.0, GALLOP)] as Array[Vector3])
	road += __home(f, out, 80.0, Vector2(way.x, -way.row * f.rank))
	if f.foe == CHARGE:
		way.charge(road, begins)
	else:
		__sets_off(way, road)


## An outer file swings out in a wide bow and comes in on his flank, rides down it, wheels off, and home, about, and again.
static func __wing(f: Field, way: Way, side: int) -> void:
	var files := 5 if f.foe == CHARGE and f.open else 4
	var flank := __lane(f, (3.0 if files == 5 else 2.0) if side > 0 else -2.0)
	var bow := side * __bow(f) - f.lane / 4.0
	var off := flank + side * (1.7 if f.open else 1.0) * f.lane
	var place := Vector2(way.x, -way.row * f.rank)
	var lag := way.row * f.rank / GALLOP
	var road: Array[Vector3] = [Vector3(place.x, place.y, 0.0), Vector3(place.x, place.y + 26.0, 90.0)]
	var strikes := __strikes(f)
	var meets := 0
	for n in strikes.size():
		if n > 0:
			var about := place.x + side * 1.6 * f.lane
			road.append_array([Vector3(place.x, 70.0, GALLOP), Vector3(place.x, 22.0, GALLOP), Vector3(about, 22.0, WHEELS)] as Array[Vector3])
		road.append_array([Vector3(bow, f.gap * 0.33, GALLOP), Vector3(bow, f.gap * 0.62, GALLOP), Vector3(flank, f.gap - 14.0, GALLOP)] as Array[Vector3])
		if n == 0:
			meets = road.size() - 1
		road.append_array([Vector3(flank, f.gap + 2.0 * f.rank + 26.0, PRESS * 1.2), Vector3(off, f.gap + 2.0 * f.rank + 26.0, WHEELS), Vector3(off, f.gap * 0.7, GALLOP)] as Array[Vector3])
	road += __home(f, off, f.gap * 0.65, place)
	way.charge(road, strikes[0] + lag, meets)


static func __by(f: Field, key: Callable) -> Array[int]:
	var out: Array[int] = []
	out.assign(f.home.keys())
	out.sort_custom(func(a: int, b: int) -> bool:
		var ka: float = key.call(a)
		var kb: float = key.call(b)
		return a < b if is_equal_approx(ka, kb) else ka < kb)
	return out


## `way` as a track in the world: `lay` takes a point of the unit's frame there, `yaw` is the way the unit looks.
static func track_of(way: Way, lay: Callable, yaw: float) -> Map3DRideTrack:
	var out := Map3DRideTrack.new()
	out.yaw = yaw
	out.rears = PackedFloat32Array(way.rears)
	out.lances = way.lances
	var origin: Vector2 = lay.call(Vector2.ZERO)
	for road in way.roads:
		var there := Curve2D.new()
		there.bake_interval = road.way.bake_interval
		for i in road.way.point_count:
			there.add_point(lay.call(road.way.get_point_position(i)), lay.call(road.way.get_point_in(i)) - origin, lay.call(road.way.get_point_out(i)) - origin)
		road.way = there
		road.look = NAN if is_nan(road.look) else yaw
		out.roads.append(road)
	return out
