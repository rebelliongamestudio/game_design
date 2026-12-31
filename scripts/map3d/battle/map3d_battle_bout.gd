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

const FORMS := Vector2(0.3, 3.2)  ## the seconds in which who stands wrong for it rides round into his place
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
	var x := 0.0  ## the lane he charges in
	var row := 0
	var place := Vector2.ZERO  ## where he stands in the order they charge in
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

	## Rides into a place, no sooner than he has come where he is: a horse goes where it looks. One that lies ahead he
	## rides up to; for any other he rides out to the side, back, and in from behind. `lane`: from one file to the next.
	func falls_in(to: Vector2, from_s: float, until_s: float, lane: float) -> void:
		var far := to - at
		if far.length() < 4.0:
			return
		var begins := maxf(from_s, free + 0.05)
		var points: Array[Vector3] = [Vector3(at.x, at.y, 0.0)]
		if far.y >= 12.0 and far.y >= 1.5 * absf(far.x):
			if absf(far.x) > 1.0:
				points.append_array([Vector3(at.x, maxf(at.y + 5.0, to.y - 48.0), 1.0), Vector3(to.x, maxf(at.y + 9.0, to.y - 10.0), 1.0)] as Array[Vector3])
		else:
			var side := -1.0 if at.x + to.x < 0.0 else 1.0
			var beside := side * (maxf(absf(at.x), absf(to.x)) + 1.2 * lane)
			points.append_array([Vector3(at.x, at.y + 24.0, 1.0), Vector3(beside, at.y + 24.0, 1.0), Vector3(beside, to.y - 40.0, 1.0),
				Vector3(to.x, to.y - 40.0, 1.0)] as Array[Vector3])
		points.append(Vector3(to.x, to.y, 1.0))
		var length := 0.0
		for i in range(1, points.size()):
			length += Vector2(points[i].x - points[i - 1].x, points[i].y - points[i - 1].y).length()
		var pace := minf(WHEELS, length / maxf(until_s - begins, 0.1))
		for i in range(1, points.size()):
			points[i].z = pace
		ride(points, begins)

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


## The ways of all, by slot. The block stands in its tactic's order already (tactic_places.csv): they set out from it and come
## home into it, each in the lane of his own file. Only waves are told off anew where a unit is not whole.
static func ways(f: Field) -> Dictionary[int, Way]:
	var out: Dictionary[int, Way] = {}
	var places := __told_off(f) if f.tactic == WAVES else f.home
	var ranks: Array[Array] = []
	for slot in places:
		var row := maxi(roundi(-places[slot].y / f.rank), 0)
		while ranks.size() <= row:
			ranks.append([])
		ranks[row].append(slot)
	for row in ranks.size():
		var rank := ranks[row]
		rank.sort_custom(func(a: int, b: int) -> bool: return places[a].x < places[b].x)
		for i in rank.size():
			var slot: int = rank[i]
			var way := Way.new()
			way.corner = f.corner
			way.row = row
			way.place = places[slot]
			way.x = way.place.x - f.lane / 4.0
			way.at = f.from[slot]
			if absf(way.at.x - way.place.x) > 0.7 * f.lane or absf(way.at.y - way.place.y) > 0.3 * f.rank:
				way.falls_in(way.place, FORMS.x, FORMS.y, f.lane)  # else he makes it up as he comes on
			way.rears = [REARS + 0.25 * absf(fposmod(slot * 0.618, 1.0))]
			match f.tactic:
				CHARGE:
					__charge(f, way, ranks.size())
				WAVES:
					__wave(f, way, i, rank.size(), ranks.size())
				_:
					__envelop(f, way, i, rank.size(), ranks.size())
			way.falls_in(f.home[slot], f.ends - 2.4, f.ends - 0.2, f.lane)
			if way.roads.is_empty():
				way.ride([Vector3(way.at.x, way.at.y, 0.0), Vector3(f.home[slot].x, f.home[slot].y + 0.5, 1.0)], 0.0)
			out[slot] = way
	return out


## Where each stands once the unit is told off into waves: whoever is nearest takes a place, so that most stand as they are.
static func __told_off(f: Field) -> Dictionary[int, Vector2]:
	var pairs: Array[Vector3] = []  # how far, the slot, the place
	var spots := PackedVector2Array()
	var counts: Array = WAVE[clampi(f.home.size(), 1, 12)]
	for row in counts.size():
		for i: int in counts[row]:
			spots.append(Vector2((i - (int(counts[row]) - 1) / 2.0) * f.lane, -row * f.rank))
	for slot in f.home:
		for i in spots.size():
			pairs.append(Vector3(roundf(f.home[slot].distance_to(spots[i])), slot, i))
	pairs.sort()
	var out: Dictionary[int, Vector2] = {}
	for pair in pairs:
		var at := spots[int(pair.z)]
		if not out.has(int(pair.y)) and out.find_key(at) == null:
			out[int(pair.y)] = at if pair.x > 1.0 else f.home[int(pair.y)]
			spots[int(pair.z)] = out[int(pair.y)]
	return out


static func __lane(f: Field, lane: float) -> float:
	return (lane - 0.25) * f.lane


## From his place on, at a walk and then at the gallop, into the foe in mid-field and through what comes with him.
static func __out(f: Field, way: Way) -> Array[Vector3]:
	var back := way.row * f.rank
	var walked := (LOWERS - GOES) * WALK
	return [Vector3(way.at.x, way.at.y, 0.0), Vector3(way.x, walked - back, WALK),
		Vector3(way.x, f.gap / 2.0 - back, (f.gap / 2.0 - walked) / (MEETS - LOWERS)), Vector3(way.x, f.gap / 2.0 + 2.0 * f.rank - back, PRESS)]


## Sets off on `road`, a road begun by `__out`, `later` seconds after the first time.
static func __sets_off(way: Way, road: Array[Vector3], later := 0.0) -> void:
	way.ride(road, MEETS + later, 2)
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
	var far := f.beyond(ranks) - back + 9.0 * sin(way.x * 0.21 + way.row * 1.7)  # not all at one instant
	if f.foe != WAVES:
		var road := __out(f, way)
		road.append_array([Vector3(way.x, far, GALLOP), Vector3(way.x + wheel, far, WHEELS), Vector3(way.x + wheel, far - 50.0, GALLOP),
			Vector3(x, f.gap / 2.0 + 60.0, GALLOP)] as Array[Vector3])
		if f.foe == CHARGE:
			road.append(Vector3(x, f.gap / 2.0 - 60.0, PRESS))
			__sets_off(way, road + __home(f, x, minf(70.0, f.gap / 2.0 - 90.0), way.place))
			return
		__sets_off(way, road + __home(f, x, minf(70.0, f.gap / 2.0), __strewn(f, way)))
		way.falls_in(way.place, way.free + 0.7, way.free + 1.7, f.lane)  # among those who ride rings round him there
		return
	# the first wave in mid-field, the second as they wheel where it stood, the third as they draw up at home
	wheel = minf(wheel, 1.5 * f.lane)
	x = way.x  # his own lane again: the second wave, as wide as his last rank, has one of them before each
	for round_ in 2:
		var later := round_ * AGAIN
		var road := __out(f, way)
		var turns := f.gap + 24.0 - back
		road.append_array([Vector3(way.x, turns, GALLOP), Vector3(way.x - wheel, turns, WHEELS * 0.6), Vector3(way.x - wheel, turns - 50.0, WHEELS * 0.6)] as Array[Vector3])
		if round_ > 0:
			way.rears.append(maxf(REARS + later + 0.2 + 0.1 * way.row, way.free + 0.1))
		__sets_off(way, road + __home(f, x, minf(70.0, turns - 130.0), __strewn(f, way)), later)
		way.falls_in(way.place, HORN + later + AGAIN - 1.3, HORN + later + AGAIN - 0.2, f.lane)


## Where he pulls up when he comes home in no order: short of his place, and he has yet to ride up into it.
static func __strewn(f: Field, way: Way) -> Vector2:
	return way.place + Vector2(sin(way.x * 3.1 + way.row) * 0.08 * f.lane, -20.0 + cos(way.x * 1.7 + way.row * 2.0) * 6.0)


## A wave goes through him to behind his ground, parts to both sides and rides home round the field.
static func __wave(f: Field, way: Way, i: int, count: int, waves: int) -> void:
	var wave := way.row
	var place := way.place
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
		__wave_goes(f, way, i, count, MEETS, Vector2(way.place.x, -(waves - 1 - gone) * f.rank))
	else:
		way.falls_in(way.at + Vector2(0.0, f.rank), 4.8, 5.7, f.lane)
	for other in goes.size():
		if other + 1 == wave:
			__wave_at_wings(f, way, i, count, goes[other], Vector2(way.place.x, -(waves - 1) * f.rank))
		elif wave > 0 or goes[other] >= BACK:
			way.falls_in(way.at + Vector2(0.0, f.rank), goes[other] + 0.4, goes[other] + 1.4, f.lane)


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
	var lane := way.x
	if first:
		road = __out(f, way)
	elif f.foe == CHARGE and way.row == 1:  # as he wheels before it: through him, and off short of his ground
		turns = f.gap - 90.0 + outer * 26.0
		lane += 1.4 * f.lane  # after him, to the hand he wheels to
		x += side * (0.8 if f.open else 0.4) * f.lane  # clear of the first wave, who ride home there now
		road.append_array([Vector3(way.x, from.y + 20.0, 150.0), Vector3(lane, 55.0, GALLOP)] as Array[Vector3])
		meets_at = 1
	elif f.foe == CHARGE:  # as he draws up at home
		road.append_array([Vector3(way.x, from.y + 60.0, 130.0), Vector3(way.x, f.gap - 20.0, GALLOP), Vector3(way.x, f.gap + 2.0 * f.rank, PRESS)] as Array[Vector3])
	else:
		road.append_array([Vector3(way.x, from.y + 60.0, 130.0), Vector3(way.x, f.gap / 2.0, GALLOP), Vector3(way.x, f.gap / 2.0 + f.rank, PRESS)] as Array[Vector3])
	road.append_array([Vector3(lane, turns, GALLOP), Vector3(x, turns, WHEELS), Vector3(x, minf(f.gap / 2.0, turns - 90.0), GALLOP), Vector3(x, -rear + 60.0, GALLOP),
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
	road += __home(f, out, 80.0, way.place)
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
	var place := way.place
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
		out.roads.append(road)
	return out
