class_name Map3DBattleRide
extends RefCounted
## The ways a unit's horse take on their tactic's ride and where each rider is on them. They ride through and do not
## stop: straight at him in rows of four and out at his back (charge); a wing wide round each open flank and back in
## along his outer file (strike the flank); round his open side and through him from behind (raid the rear), or, where
## his rear is a unit of the second line, along its back; and then in a wheel round to the back of their own cell and up
## into their places. Only at spears set against them they pull up. Pure geometry in the battle's flat frame: x across
## (+ the unit's right), y ahead of its place. Map3DBattleRides says when, and stands the figures by it.

const RAID := "raid_rear"
const FLANK := "strike_flank"
const ABREAST := 4  ## riders in a row of a charge, as a block is wide
const FORMED := 0.45  ## the share of the way to his front rank at which their rows have formed
const FORMED_MEETING := 0.2  ## the same where the foe rides at them: before his first is on their last
const LANE := 1.16  ## from one rider of a row to the next, in the room of a man of the block: each rides down a file


## What a ride is laid out from, world metres in the battle's frame.
class Field:
	var home: Dictionary[int, Vector2] = {}  ## slot -> his place in the block
	var from: Dictionary[int, Vector2] = {}  ## slot -> where he stands now
	var rank: Dictionary[int, int] = {}  ## slot -> his rank, 0 the front
	var men: Array[Vector2] = []  ## the struck block's places
	var front: Array[Vector2] = []  ## the places of the block ridden at
	var parts := 0.0  ## the line across at which that block's files part, whoever of them still stands
	var room := Vector2.ZERO  ## one man's room in the struck block: across, and back
	var sides: Array[int] = []  ## its open sides, -1 or 1, the better first; never empty
	var mates: Array[int] = []  ## the sides on which a friend's block stands beside their own cell
	var shut := false  ## it has none: a friend of its stands on either side
	var lane := 0.0  ## from one cell's centre to the next
	var reach := Vector2.ZERO  ## from a rider to the man he strikes: to his right, and ahead
	var length := 0.0  ## a horse's
	var width := 0.0
	var right := 0.0  ## how far to its own right the whole road lies: horse that ride at each other keep to their right. 0: he stands
	var points := 0.0  ## how far before his front rank his spears stand, when they are set against a charge; 0 when not


## One rider's way: corners out from where he stands until he is through them (or stands at their points), and home; `row` his place in
## the column, 0 its head; `face` the way he strikes, `strikes` whether a foe stands before him.
class Way:
	var out := PackedVector2Array()
	var back := PackedVector2Array()
	var row := 0
	var column := 0
	var abreast := false  ## the columns keep level at the gate; else the first of each sets off at once
	var gate := 0  ## the corner of `out` where the column has formed: there the riders keep their distance
	var face := Vector2.ZERO
	var strikes := false
	var inside := 0.0  ## how much of the end of `out` lies in his block, metres


static func ways(tactic: String, field: Field) -> Dictionary[int, Way]:
	match tactic:
		RAID:
			return __raid(field)
		FLANK:
			return __flank(field)
	return __charge(field) if field.points <= 0.0 else __balk(field)


## From one lane of a row to the next: there is room for a man thrown aside between two of them.
static func lane_of(f: Field) -> float:
	return maxf(f.room.x, f.width * 2.0) * LANE


## The `k`th lane on `side` of the line two units of horse that ride at each other both ride by. All of a unit's roads
## over the open field are such lanes, and its foe's lie half-way between them.
static func __open_lane(f: Field, side: int, k: int) -> float:
	return f.parts + f.right + side * (k + 0.5) * lane_of(f)


## The corners from `at` into his lane over the open field at `x`: across along `by_y`, or by the `k`th lane of the gap
## between their own cell and a friend's. The riders keep their distance from the last of them on.
static func __to_open_lane(f: Field, at: Vector2, side: int, x: float, k: int, by_y: float) -> PackedVector2Array:
	var front := __own_front(f)
	if not side in f.mates:
		var out := PackedVector2Array([at])
		if absf(by_y - at.y) > 1.0:
			out.append(Vector2(at.x + side * f.length * 0.4, by_y))
		out.append_array([Vector2(x, by_y), Vector2(x, front + f.length * 0.5)])
		return out
	var gap := __gap_lane(f, side, k)
	return PackedVector2Array([at, Vector2(gap, at.y), Vector2(gap, front + f.length * 0.4), Vector2(x, front + f.length * 1.4)])


## Whether a block stands beside either of the two cells on `side`: they pass each other there by the gap beside it.
static func __narrow(f: Field, side: int) -> bool:
	return f.shut or side in f.mates or not side in f.sides


## Their `k`th lane, 0 or 1, in such a gap on `side`. The four lanes of the two units lie side by side in it, by turns.
static func __gap_lane(f: Field, side: int, k: int) -> float:
	var step := f.width * 1.03
	var outer := f.lane - f.room.x * 1.5 - step
	return f.parts + side * (outer - (0.0 if side > 0 else step) - (1 - k) * 2.0 * step)


## Straight at him in rows of four that reach him together, the wedge they stood in drawn up on the way, one down
## each file; behind him each wheels out to an open side.
static func __charge(f: Field) -> Dictionary[int, Way]:
	var out: Dictionary[int, Way] = {}
	var y := __span(f.front, false)
	var slots := __by(f, func(slot: int) -> float: return f.rank[slot] * 1000.0 + absf(f.home[slot].x))
	var foremost := -INF
	for slot in slots:
		foremost = maxf(foremost, f.from[slot].y)
	var formed := lerpf(foremost, y.x, FORMED if f.right == 0.0 else FORMED_MEETING)
	var clear := y.y + f.length * 1.2
	for first in range(0, slots.size(), ABREAST):
		var row := slots.slice(first, first + ABREAST)
		# of two in one file the front man takes the lane from which he is home first: he does not come up through the other
		var one_hand := 0 if f.shut or f.sides.size() > 1 or f.right > 0.0 else f.sides[0]
		var across := func(slot: int) -> float:
			var side := one_hand if one_hand != 0 else (1 if f.home[slot].x > 0.0 else -1)
			var outer := -1 if f.right > 0.0 and __narrow(f, side) else 1  # by a gap the inner lane is the shorter
			return f.home[slot].x - side * outer * f.rank[slot] * 0.1
		row.sort_custom(func(a: int, b: int) -> bool: return across.call(a) < across.call(b))
		for i in row.size():
			var at := __place(i, row.size(), f.home[row[i]].x)
			var x := f.parts + f.right + at * lane_of(f)
			var way := Way.new()
			@warning_ignore("integer_division")
			way.row = first / ABREAST
			way.face = Vector2.DOWN
			way.strikes = true
			way.inside = clear - y.x + f.length * 0.6
			way.out = PackedVector2Array([f.from[row[i]], Vector2(x, formed), Vector2(x, clear)])
			way.gate = 1
			if row.any(func(other: int) -> bool: return __before(f, other, row[i]) or __before(f, row[i], other)) \
					and absf(x - f.from[row[i]].x) < f.room.x * 1.1:  # out of each other's way at once
				way.out.insert(1, Vector2(x, f.from[row[i]].y + f.length * 0.6))
				way.gate = 2
			var hand := one_hand if one_hand != 0 else (1 if at > 0.0 else -1)
			way.back = __wheel(f, f.home[row[i]], Vector2(x, clear), f.parts + f.right, 2.0 * lane_of(f), hand, 2, roundi(1.5 - at * hand))
			out[row[i]] = way
	return out


## A wing wide round each open flank, both round the one that is open when a friend stands on the other; it comes in
## at the corner of his front, rides down his outer file and wheels out behind him.
static func __flank(f: Field) -> Dictionary[int, Way]:
	var out: Dictionary[int, Way] = {}
	var middle := __middle(f.front) + f.right
	var y := __span(f.men, false)
	var slots := __by(f, func(slot: int) -> float: return f.rank[slot] * 1000.0 + absf(f.home[slot].x))
	var count: Dictionary[int, int] = {}
	var one_way := f.right > 0.0 and f.sides.size() == 1  # all round the one flank, his front rank the first home
	if one_way:
		slots = __by(f, func(slot: int) -> float: return -f.sides[0] * f.home[slot].x + f.rank[slot] * 0.1)
	for slot in slots:
		var wing := 1 if f.home[slot].x > 0.0 else -1
		var side := wing if wing in f.sides and not f.shut else f.sides[0]
		var n: int = count.get(wing, 0)
		count[wing] = n + 1
		var way := Way.new()
		way.column = n % 2 + (0 if side == wing else 2)
		@warning_ignore("integer_division")
		way.row = n / 2
		if one_way:
			way.column = 1 if f.rank[slot] == 0 else 0
			way.row = count.get(way.column + 5, 0)
			count[way.column + 5] = way.row + 1
		way.face = Vector2(-side, 0.0)
		way.strikes = way.column == 0
		var edge := __span(f.men, true).y if side > 0 else -__span(f.men, true).x
		var x := f.right + side * (edge + way.column * lane_of(f))
		var wide := f.right + side * (edge + f.length * 1.6 + way.column * lane_of(f))
		var clear := y.y + f.length * 0.8
		way.inside = clear - y.x + f.length * 0.6
		way.out = __to_lane(f, f.from[slot], middle + side * (f.lane / 2.0 + __apart(f) * (way.column % 2 - 0.5)))
		way.gate = way.out.size() - 1
		if f.right > 0.0:  # his wings come out as these go in: they keep to their lanes all along his cell
			x = __open_lane(f, side, 2 + way.column)
			if absf(middle + side * f.lane / 2.0) < f.lane:  # else they come round from the second line
				way.out = __to_open_lane(f, f.from[slot], side, x, way.column % 2, f.from[slot].y)
			else:
				way.out.append(Vector2(x, __own_front(f) + f.length * 1.1))
			way.gate = way.out.size() - 1
			if one_way and way.column == 0:  # half a length behind those who cross its lane
				way.out[-1].y -= f.length * 0.25
			way.out.append(Vector2(x, clear))
		else:
			way.out.append_array([Vector2(wide, y.x - f.length * 1.1), Vector2(x, y.x + f.length * 0.2), Vector2(x, clear)])
		var widest := 1 if f.sides.size() > 1 or one_way else 3
		way.back = __wheel(f, f.home[slot], Vector2(x, clear), f.right, edge + (widest + 0.5) * lane_of(f), side, widest + 3, widest - way.column,
			(widest - way.column) * f.width * 1.22 if one_way or side in f.mates else 0.0)
		out[slot] = way
	return out


## Round the open side in twos and along behind him, where each turns into his lane and they ride through him from
## the back, out at his front and home. The rear of a unit in the second line they ride along instead: his friends
## stand before it.
static func __raid(f: Field) -> Dictionary[int, Way]:
	var out: Dictionary[int, Way] = {}
	var side := f.sides[0]
	var y := __span(f.men, false)
	var mid := __middle(f.men) + f.right
	var past := __middle(f.front) + f.right + side * f.lane / 2.0
	var alone := second_line(f)
	var lane := lane_of(f)
	var ranks: bool = f.right > 0.0 and f.rank.values().max() > 0  # his front rank and his rear rank a column each: the first is home first
	var slots := __by(f, func(slot: int) -> float: return f.home[slot].x if f.right > 0.0 else -side * f.home[slot].x)
	var rows: Dictionary[int, int] = {}
	for i in slots.size():
		var slot := slots[i]
		var way := Way.new()
		way.column = i % 2
		@warning_ignore("integer_division")
		way.row = i / 2
		if ranks:
			way.column = mini(f.rank[slot], 1)
			way.row = rows.get(way.column, 0)
			rows[way.column] = way.row + 1
		way.strikes = true
		var x := past + side * __apart(f) * (way.column - 0.5)
		way.out = __to_lane(f, f.from[slot], x)
		way.gate = way.out.size() - 1
		if f.right > 0.0:  # farther out where they come home on the same side
			x = __open_lane(f, side, (2 if side < 0 or alone else 3) + way.column)
			if absf(past) < f.lane:
				var by_y := f.from[slot].y
				if side > 0:  # those of the far file go first, across before the faces of the front rank or behind the rear one
					by_y = __own_front(f) + f.length * 0.2 if f.rank[slot] == 0 else __span(f.home.values(), false).x - f.length * 0.4
				way.out = __to_open_lane(f, f.from[slot], side, x, way.column, by_y)
			else:
				way.out.append(Vector2(x, __own_front(f) + f.length * 1.1))
			way.gate = way.out.size() - 1
			way.abreast = ranks
			if ranks and side > 0 and way.column == 1:  # so that they come home between two of the front rank
				way.out[-1].y -= f.length * 0.4
		if alone:
			way.face = Vector2(side, 0.0)
			way.strikes = way.column == 0
			var along := y.y + way.column * lane
			var end := mid - side * (f.room.x * 1.5 + f.length)
			way.inside = absf(end - x) - f.length
			way.out.append_array([Vector2(x, along), Vector2(end, along)])
			var turn := end - side * (f.length * 0.5 + (1 - way.column) * lane)
			var home_y := y.y + lane * (3.0 - way.column) + f.length * 0.5
			var home_x := past + side * (lane * (2.0 - way.column) + f.length * 0.3) if f.right == 0.0 else __open_lane(f, side, 5 - way.column)
			way.back = PackedVector2Array([Vector2(end, along), Vector2(turn, along), Vector2(turn, home_y), Vector2(home_x, home_y)])
			way.back.append_array(__into_place(f, f.home[slot], home_x))
		elif f.right > 0.0:  # in twos down their own right half of the field, as his raiders do down theirs, and home on that side
			way.face = Vector2.UP
			var along := y.y + f.length * 1.9 + way.column * lane
			var inner := way.column if side < 0 else 1 - way.column
			var down := __gap_lane(f, 1, 0) if inner == 1 and __narrow(f, 1) else __open_lane(f, 1, inner) - 2.0 * f.right  # near the line itself
			var clear := (y.x + __own_front(f)) / 2.0 - f.length * 0.5
			way.inside = y.y - clear + f.length * 0.6
			way.out.append_array([Vector2(x, along), Vector2(down, along), Vector2(down, clear)])
			way.back = PackedVector2Array([Vector2(down, clear), Vector2(down, __own_front(f) + f.length * 1.6)])
			way.back.append_array(__into_place(f, f.home[slot], __gap_lane(f, 1, inner) if 1 in f.mates else __open_lane(f, 1, 2 + inner), inner * f.width * 1.22))
		else:
			way.face = Vector2.UP
			var along := y.y + f.length * 1.9 + way.column * lane
			@warning_ignore("integer_division")
			var at := -side * (1.5 - (i % ABREAST) / 2 * 2 - (1 - way.column))
			var down := mid + at * lane
			var clear := y.x - f.length
			way.inside = y.y - clear + f.length * 0.6
			# clear of where the first through throw his men; and home round the other hand, for the last still come up this one
			var wide := mid + side * (2.0 * lane + f.width * (1.2 + way.column * 1.22))
			way.out.append_array([Vector2(wide, clear), Vector2(wide, along), Vector2(down, along), Vector2(down, clear)])
			way.back = PackedVector2Array([Vector2(down, clear)])
			way.back.append_array(__into_place(f, f.home[slot], mid - side * __between(f, 2.0 * lane, 0 if at * side > 0.0 else 1)))
		out[slot] = way
	return out


## Whether those a raid strikes stand behind the unit it goes round.
static func second_line(f: Field) -> bool:
	return __span(f.men, false).x > __span(f.front, false).y + 1.0


## Where `man` of the struck block comes down when horse ride through it on `tactic`: between two of their lanes,
## or in on his block from the file or the rank they ride down. His own place when they leave him alone.
static func thrown(tactic: String, f: Field, man: Vector2) -> Vector2:
	var lane := lane_of(f)
	var carried := f.length * 0.35  # the horse takes him along
	if tactic == FLANK:
		for side: int in f.sides:
			var edge := __span(f.men, true).y if side > 0 else -__span(f.men, true).x
			var file := (edge - man.x * side) / f.room.x
			if file < 1.5:
				return man + Vector2(-side * lane * (0.52 if file < 0.5 else 0.2), carried)
		return man
	if tactic == RAID and second_line(f):
		var rank := (__span(f.men, false).y - man.y) / f.room.y
		return man + Vector2(-f.sides[0] * carried, -lane * (0.52 if rank < 0.5 else 0.2)) if rank < 1.5 else man
	var middle := __middle(f.men) if tactic == RAID else f.parts
	var hand := 1 if man.x > middle else -1
	return Vector2(middle + hand * lane * (floorf(absf(man.x - middle) / f.room.x) + 1.0), man.y + (-carried if tactic == RAID else carried))


## Behind him from `at` out to `hand` and home round the back of their cell. `half` is how wide the men thrown aside
## stand from `middle`; the rider with `inner` 0 turns first and tightest, and nobody crosses another. Over the
## open field between two that ride at each other they come home by the lanes from the `first` on.
static func __wheel(f: Field, home: Vector2, at: Vector2, middle: float, half: float, hand: int, first: int, inner: int,
		deeper := 0.0) -> PackedVector2Array:
	var x := middle + hand * (__between(f, half, inner % 2) if f.shut else half + f.length * 0.6 + inner * lane_of(f))
	var deep := at.y + f.length * 0.4 + inner * lane_of(f)
	var out := PackedVector2Array([at])
	if f.right > 0.0:
		var narrow := __narrow(f, hand)
		x = __open_lane(f, hand, first + inner)
		if narrow and first == 2:  # out of a charge, each to the gap lane beside his own
			x = __gap_lane(f, hand, 1 - inner)
			deep = at.y + f.length * 0.4
		elif hand in f.mates:  # from the open field into the gap beside their own cell
			var across := __own_front(f) + f.length * 0.9 + (1 - inner) * lane_of(f)
			var gap := __gap_lane(f, hand, 1) - hand * (1 - inner) * f.width * 1.03  # both past his outer file, who may be home
			out.append_array([Vector2(at.x, deep), Vector2(x, deep), Vector2(x, across), Vector2(gap, across)])
			out.append_array(__into_place(f, home, gap, deeper))
			return out
	out.append_array([Vector2(at.x, deep), Vector2(x, deep)])
	out.append_array(__into_place(f, home, x, deeper))
	return out


static func __own_front(f: Field) -> float:
	var front := -INF
	for home: Vector2 in f.home.values():
		front = maxf(front, home.y)
	return front


## The road between a block whose men stand `half` wide and the next one, for two riders one half beside the other.
static func __between(f: Field, half: float, inner: int) -> float:
	return maxf((half + f.lane - f.room.x * 1.5) / 2.0, half + f.width) + (inner - 0.5) * f.width * 0.9


## Down the road at `x`, round behind their cell, `deeper` than its own line there, and up into the place at `home`, facing the foe.
static func __into_place(f: Field, home: Vector2, x: float, deeper := 0.0) -> PackedVector2Array:
	var behind := INF
	for at: Vector2 in f.home.values():
		behind = minf(behind, at.y)
	behind -= f.length * 1.4 + deeper
	return PackedVector2Array([Vector2(x, behind), Vector2(home.x, behind), home])


## Whether `slot` stands before `other` in one file.
static func __before(f: Field, slot: int, other: int) -> bool:
	return f.home[slot].y > f.home[other].y + 1.0 and absf(f.home[slot].x - f.home[other].x) < f.room.x * 0.5


## The lane of the `i`th of a row of `count`, from the line they ride in on: -1.5, -0.5, 0.5, 1.5; fewer take the middle ones.
static func __place(i: int, count: int, home_x: float) -> float:
	if count == 1:
		return 0.5 if home_x > 0.0 else -0.5
	return i - (0.5 if count == 2 else 1.5)


## The least and the most of `places` across (`x`) or ahead.
static func __span(places: Array[Vector2], x: bool) -> Vector2:
	var out := Vector2(INF, -INF)
	for at in places:
		var v := at.x if x else at.y
		out = Vector2(minf(out.x, v), maxf(out.y, v))
	return out


## At spears set against them: in rows as wide as his front, up to the points and no farther.
static func __balk(f: Field) -> Dictionary[int, Way]:
	var out: Dictionary[int, Way] = {}
	var near := INF
	for man in f.front:
		near = minf(near, man.y)
	var wide := clampi(f.front.filter(func(man: Vector2) -> bool: return man.y < near + 1.0).size(), 2, 4)
	var slots := __by(f, func(slot: int) -> float: return f.rank[slot] * 1000.0 + absf(f.home[slot].x))
	for first in range(0, slots.size(), wide):
		var row := slots.slice(first, first + wide)
		row.sort_custom(func(a: int, b: int) -> bool: return f.home[a].x < f.home[b].x)
		for i in row.size():
			var slot: int = row[i]
			var way := Way.new()
			@warning_ignore("integer_division")
			way.row = first / wide
			way.face = Vector2.DOWN
			way.strikes = way.row == 0
			var stand := Vector2(f.parts + (i - (row.size() - 1) / 2.0) * f.room.x, near - f.points - f.length * 0.5 - way.row * (f.length + 4.0))
			way.out = PackedVector2Array([f.from[slot], Vector2(stand.x, lerpf(f.from[slot].y, stand.y, 0.4)), stand])
			way.gate = 1
			way.back = PackedVector2Array([stand, Vector2(stand.x, lerpf(f.home[slot].y, stand.y, 0.4)), f.home[slot]])
			out[slot] = way
	return out


## The corners from `at`, a place in the block, to the lane at `x` between his own side's blocks: across
## before his own cell; to one farther off, past a friend's cell, round behind.
static func __to_lane(f: Field, at: Vector2, x: float) -> PackedVector2Array:
	if absf(x) < f.lane:
		return PackedVector2Array([at, Vector2(x, at.y)])
	var behind := INF
	for home: Vector2 in f.home.values():
		behind = minf(behind, home.y)
	behind -= f.length * 2.0
	return PackedVector2Array([at, Vector2(at.x, behind), Vector2(x, behind)])


## The room across of two riders abreast in a column.
static func __apart(f: Field) -> float:
	return f.width * 1.22


static func __middle(places: Array[Vector2]) -> float:
	var lo := INF
	var hi := -INF
	for at in places:
		lo = minf(lo, at.x)
		hi = maxf(hi, at.x)
	return (lo + hi) / 2.0


static func __by(f: Field, key: Callable) -> Array[int]:
	var out: Array[int] = []
	out.assign(f.home.keys())
	out.sort_custom(func(a: int, b: int) -> bool:
		var ka: float = key.call(a)
		var kb: float = key.call(b)
		return a < b if is_equal_approx(ka, kb) else ka < kb)
	return out


## `corners` as a way a horse can gallop: every corner an arc of `radius` metres, or as wide as its
## legs allow.
static func rounded(corners: PackedVector2Array, radius: float) -> Curve2D:
	var curve := Curve2D.new()
	curve.bake_interval = 4.0
	curve.add_point(corners[0])
	for i in range(1, corners.size() - 1):
		var a := corners[i - 1]
		var b := corners[i]
		var c := corners[i + 1]
		var cut := minf(radius, minf(a.distance_to(b), b.distance_to(c)) * 0.49)
		if cut < 0.5 or absf((b - a).angle_to(c - b)) < 0.01:
			continue
		var p := b + (a - b).normalized() * cut
		var q := b + (c - b).normalized() * cut
		curve.add_point(p, Vector2.ZERO, (b - p) * 0.552)
		curve.add_point(q, (b - q) * 0.552, Vector2.ZERO)
	curve.add_point(corners[-1])
	return curve


## How far the last rider of `ways_` has to ride until he is home, reckoned from when the first of them sets off, and (y)
## how much of it the others are ahead of him as he sets off, world metres.
static func length_of(riders: Dictionary[int, Map3DPiece.Rider], ways_: Dictionary[int, Way], spacing: float) -> Vector2:
	var held := __held(riders, ways_, spacing)
	var out := Vector2.ZERO
	for slot in ways_:
		out = Vector2(maxf(out.x, held[slot] + riders[slot].out_m + riders[slot].back_m), maxf(out.y, held[slot]))
	return out


## The times of a ride of `ways_` (their curves in `ride`, by slot) begun at `begins` on which nobody stops: everybody
## at one speed, `speed`, that brings the last home by `ends` (`length_of`) and is `least` or more, their pace told in their `gallop`'s own; the
## riders of a column a `spacing` apart, both wings there at one time; `turn_s` to turn about in place.
static func time_through(ride: Map3DPiece.Ride, riders: Dictionary[int, Map3DPiece.Rider], ways_: Dictionary[int, Way], begins: float,
		ends: float, gallop: float, least: float, speed: float, spacing: float, turn_s: float) -> void:
	var held := __held(riders, ways_, spacing)
	ride.pace = speed / maxf(gallop, 0.001)
	if ride.charge != null:
		ride.charge.rate = speed / maxf(least, 0.001)
	ride.ends = ends  # though all are back before: a ride that is over is laid out anew
	ride.inside = Vector2(INF, 0.0)
	for slot in ways_:
		var rider := riders[slot]
		rider.sets_off = begins + turn_s + held[slot] / speed
		rider.arrives = rider.sets_off + rider.out_m / speed
		rider.turns_back = rider.arrives
		rider.home = rider.arrives + rider.back_m / speed
		rider.among_s = ways_[slot].inside / speed
		ride.inside = Vector2(minf(ride.inside.x, rider.arrives - rider.among_s), maxf(ride.inside.y, rider.arrives))
	ride.first_blow = ride.inside.x
	ride.strikes = Vector2(ride.inside.x, ride.inside.x)


## The metres each rider lets the head of his column go before he sets off.
static func __held(riders: Dictionary[int, Map3DPiece.Rider], ways_: Dictionary[int, Way], spacing: float) -> Dictionary[int, float]:
	var held: Dictionary[int, float] = {}
	var gates: Dictionary[int, float] = {}
	for slot in ways_:
		var way := ways_[slot]
		var gate := 0.0
		for i in way.gate:
			gate += way.out[i].distance_to(way.out[i + 1])
		held[slot] = way.row * spacing - gate
		var column := -1 if way.abreast else way.column
		gates[column] = minf(gates.get(column, INF), held[slot])
	var wings: Dictionary[Vector2, float] = {}  # the way they strike -> how far the last of that wing has to ride
	for slot in ways_:
		held[slot] -= gates[-1 if ways_[slot].abreast else ways_[slot].column]
		wings[ways_[slot].face] = maxf(wings.get(ways_[slot].face, 0.0), held[slot] + riders[slot].out_m)
	for slot in ways_:  # both wings are there at one time: the shorter way waits
		held[slot] += wings.values().max() - wings[ways_[slot].face]
	return held


## The times of a ride up to spears set against them, begun at `begins`: as `time_through`, but they pull up, stand
## there at least `strike_s` and at most `most_s`, and turn about; those who came last leave first.
static func time(ride: Map3DPiece.Ride, riders: Dictionary[int, Map3DPiece.Rider], ways_: Dictionary[int, Way], begins: float, ends: float, gallop: float,
		least: float, spacing: float, turn_s: float, strike_s: float, most_s: float) -> void:
	# what a charge loses in its last strides, slowing to a stand, as so many metres more to ride
	var lost := 0.0 if ride.charge == null else ride.charge.slows_s * least / 2.0
	var held := __held(riders, ways_, spacing)
	var longest := 0.0
	for slot in ways_:
		longest = maxf(longest, held[slot] + riders[slot].out_m + lost)
	var last := 0.0
	for slot in ways_:
		last = maxf(last, longest - held[slot] - riders[slot].out_m - lost + riders[slot].back_m)
	var room := ends - begins - 3.0 * turn_s - strike_s
	var speed := maxf(least, (longest + last) / maxf(room, 0.1))
	var struck := begins + turn_s + longest / speed
	var stays := clampf(ends - turn_s * 2.0 - last / speed - struck, strike_s, most_s)
	ride.strikes = Vector2(struck, struck + stays)
	ride.inside = ride.strikes
	ride.first_blow = struck
	ride.pace = speed / maxf(gallop, 0.001)
	if ride.charge != null:
		ride.charge.rate = speed / maxf(least, 0.001)
	ride.ends = ends  # though all are back before: a ride that is over is laid out anew
	for slot in ways_:
		var rider := riders[slot]
		var length := rider.out_m + lost
		rider.sets_off = begins + turn_s + held[slot] / speed
		rider.arrives = rider.sets_off + length / speed
		if rider.lowers:
			rider.slows = minf(ride.charge.slows_s / ride.charge.rate, rider.arrives - rider.sets_off)
		if rider.strikes:
			ride.first_blow = minf(ride.first_blow, rider.arrives)
		rider.turns_back = ride.strikes.y + turn_s + (struck - rider.arrives)
		rider.home = rider.turns_back + rider.back_m / speed
		ride.ends = maxf(ride.ends, rider.home + turn_s)
		ride.inside.x = minf(ride.inside.x, rider.arrives - (ways_[slot].inside + lost) / speed)
		ride.inside.y = maxf(ride.inside.y, rider.turns_back + ways_[slot].inside / speed)


## How many metres of his way out `rider` has behind him at the ride's second `t`: at one speed, and slowing
## evenly to a stand over the last `slows` seconds.
static func __ridden(rider: Map3DPiece.Rider, t: float) -> float:
	var lasts := rider.arrives - rider.sets_off
	var speed := rider.out_m / maxf(lasts - rider.slows / 2.0, 0.001)
	var left := rider.arrives - t
	return rider.out_m - speed * (left * left / (2.0 * rider.slows) if left < rider.slows else left - rider.slows / 2.0)


## The second of the ride at which `rider`, who does not stop, has his horse's nose, `nose_m` ahead of its middle, at the
## man at `xz`, world XZ, standing within `beside_m` of his way; INF when he does not come by him.
static func meets(rider: Map3DPiece.Rider, xz: Vector2, nose_m: float, beside_m: float) -> float:
	var points := rider.out.get_baked_points()
	var gone := 0.0
	for i in points.size() - 1:
		var on := points[i + 1] - points[i]
		var there := xz - points[i]
		var ahead := there.dot(on.normalized())
		if ahead > 0.0 and ahead <= nose_m and absf(on.normalized().cross(there)) < beside_m:
			return lerpf(rider.sets_off, rider.arrives, clampf(gone / maxf(rider.out_m, 0.001), 0.0, 1.0))
		gone += on.length()
	return INF


## Stands `at` where `rider` is at the ride's second `t`, and says whether he gallops there.
static func stand(rider: Map3DPiece.Rider, t: float, turn_s: float, at: Map3DPiece.Stand) -> bool:
	if t < rider.sets_off:
		__turned(at, rider.out.get_point_position(0), rider.from_yaw, rider.out, 0.0, (t - rider.sets_off + turn_s) / turn_s)
	elif t < rider.arrives:
		__on(at, rider.out, __ridden(rider, t))
		return true
	elif t < rider.turns_back - turn_s:
		__turned(at, rider.back.get_point_position(0), rider.strike_yaw, rider.out, rider.out_m, 1.0 - (t - rider.arrives) / turn_s)
	elif t < rider.turns_back:
		__turned(at, rider.back.get_point_position(0), rider.strike_yaw, rider.back, 0.0, (t - rider.turns_back + turn_s) / turn_s)
	elif t < rider.home:
		__on(at, rider.back, (t - rider.turns_back) / (rider.home - rider.turns_back) * rider.back_m)
		return true
	else:
		__turned(at, rider.back.get_point_position(rider.back.point_count - 1), rider.to_yaw, rider.back, rider.back_m, 1.0 - (t - rider.home) / turn_s)
	return false


static func __on(at: Map3DPiece.Stand, way: Curve2D, along_m: float) -> void:
	var there := way.sample_baked_with_rotation(along_m)
	at.be(there.origin, Map3DUnits.facing_yaw(there.x))


## He stands at `xz` and turns in place between `yaw` and the way his road runs at `along_m` of it: `share`
## of the turn is into that road.
static func __turned(at: Map3DPiece.Stand, xz: Vector2, yaw: float, way: Curve2D, along_m: float, share: float) -> void:
	if share <= 0.0:
		at.be(xz, yaw)
		return
	var into := Map3DUnits.facing_yaw(way.sample_baked_with_rotation(along_m).x)
	at.be(xz, lerp_angle(yaw, into, minf(share, 1.0)), [yaw, into, share] if share < 1.0 and not is_equal_approx(yaw, into) else [])
