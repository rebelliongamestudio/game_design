class_name Map3DBattleMeet
extends RefCounted
## Two units of horse that ride at each other, each by its tactic. Their roads lie each to its own right
## (Map3DBattleRide.Field.right), so that rider passes rider; as two come by each other within a lance's reach one of them
## strikes the other, once a man, and nobody stops or is thrown. Who and when is worked out with the rides
## (Map3DBattleRides), a function of their second. View-only: nobody is hurt by it.

const CLEAR := 0.8  ## widths of a horse from the middle of one to the middle of the next at which they pass side by side
const STEP_S := 0.1  ## between two looks at where everybody is; between them each goes straight on


## Times the rides `one` and `two` together and lays out who of them strikes whom, and when: each man strikes or is
## struck once where a foe comes within `reach` metres of him, by turns those of the one and of the other. The lances
## are down from then on.
static func lay_out(one: Map3DBattleRides.Plan, two: Map3DBattleRides.Plan, reach: float, ends: float, turn_s: float) -> void:
	var a := one.ride
	var b := two.ride
	var width := one.field.width
	var near := __time(one, two, reach, ends, turn_s)
	near.sort_custom(func(p: Map3DPiece.Pass, q: Map3DPiece.Pass) -> bool: return __better(p, q, width))
	var met: Array[Map3DPiece.Rider] = []
	var passes: Array[Map3DPiece.Pass] = []
	for both: bool in [true, false]:  # first a foe for everybody; where they are fewer, some have two
		for pass_by in near:
			var free := int(not pass_by.by in met) + int(not pass_by.foe in met)
			if free == 2 or (free == 1 and not both):
				passes.append(pass_by)
				met.append_array([pass_by.by, pass_by.foe])
	passes.sort_custom(func(p: Map3DPiece.Pass, q: Map3DPiece.Pass) -> bool: return p.at_s < q.at_s)
	for i in passes.size():
		var pass_by := passes[i]
		pass_by.told = pass_by.at_s < a.t  # the day was joined after it
		for rider: Map3DPiece.Rider in [pass_by.by, pass_by.foe]:
			rider.among_s = maxf(rider.among_s, rider.arrives - pass_by.at_s)
		if i % 2 == 1:
			var struck := pass_by.by
			pass_by.by = pass_by.foe
			pass_by.foe = struck
		(b if i % 2 == 1 else a).passes.append(pass_by)
	if passes.is_empty():
		return
	b.struck_first = true  # of the two rides the first blow is the heavy one
	for ride: Map3DPiece.Ride in [a, b]:
		ride.first_blow = passes[0].at_s
		ride.inside.x = minf(ride.inside.x, passes[0].at_s)


## Both ride at one speed, so that neither runs the other's rear rank down, and the shorter column waits, so that the last
## of the longer have left their cell as he comes. Where their columns would still cross man on man, the second sets out
## a part of the way from one rider to the next later. Hands back whom they pass.
static func __time(one: Map3DBattleRides.Plan, two: Map3DBattleRides.Plan, reach: float, ends: float, turn_s: float) -> Array[Map3DPiece.Pass]:
	var lengths: Array[Vector2] = [Map3DBattleRide.length_of(one.riders, one.ways, one.spacing), Map3DBattleRide.length_of(two.riders, two.ways, two.spacing)]
	# he waits no longer than he can without either having to ride the faster for it
	var waits := Vector2(clampf(lengths[1].y - lengths[0].y, 0.0, maxf(lengths[1].x - lengths[0].x, 0.0)),
		clampf(lengths[0].y - lengths[1].y, 0.0, maxf(lengths[0].x - lengths[1].x, 0.0)))
	var widest := -1.0
	var best := 0.0
	for shift: float in [0.0, 0.25, 0.5, 0.75]:
		var near := __set_out(one, two, waits + Vector2(0.0, shift * two.spacing), reach, ends, turn_s)
		var apart := INF
		for pass_by in near:
			apart = minf(apart, pass_by.least)
		if apart >= one.field.width * CLEAR:
			return near
		if apart > widest:
			widest = apart
			best = shift
	return __set_out(one, two, waits + Vector2(0.0, best * two.spacing), reach, ends, turn_s)


static func __set_out(one: Map3DBattleRides.Plan, two: Map3DBattleRides.Plan, waits: Vector2, reach: float, ends: float,
		turn_s: float) -> Array[Map3DPiece.Pass]:
	var speed := maxf(one.needs(waits.x, ends, turn_s), two.needs(waits.y, ends, turn_s))
	one.time_through(waits.x, ends, turn_s, speed)
	two.time_through(waits.y, ends, turn_s, speed)
	return __near(one.ride, two.ride, reach, one.field.width, turn_s)


## The blows of `ride` that have landed by its second are told, each once.
static func step(ride: Map3DPiece.Ride) -> void:
	for pass_by in ride.passes:
		if not pass_by.told and ride.t >= pass_by.at_s:
			pass_by.told = true
			ride.contacts.append(Map3DPiece.Contact.new(ride.foe, pass_by.foe.slot, pass_by.foe.man, pass_by.by.man))


## For each rider of `a` and each of `b` who come within `reach` of each other, where they do so best.
static func __near(a: Map3DPiece.Ride, b: Map3DPiece.Ride, reach: float, width: float, turn_s: float) -> Array[Map3DPiece.Pass]:
	var best: Dictionary[Vector2i, Map3DPiece.Pass] = {}
	var t := INF
	var ends := 0.0
	for rider in a.riders + b.riders:
		t = minf(t, rider.sets_off)
		ends = maxf(ends, rider.home)
	var was := [__at(a, t, turn_s), __at(b, t, turn_s)]
	while t < ends:
		var now := [__at(a, t + STEP_S, turn_s), __at(b, t + STEP_S, turn_s)]
		for i in a.riders.size():
			for j in b.riders.size():
				var from: Vector2 = was[1][j] - was[0][i]
				var on: Vector2 = now[1][j] - now[0][i] - from
				var share := clampf(-from.dot(on) / maxf(on.length_squared(), 0.001), 0.0, 1.0)
				var apart := (from + on * share).length()
				if apart > reach:
					continue
				var pass_by := Map3DPiece.Pass.new()
				pass_by.at_s = t + share * STEP_S
				pass_by.apart = apart
				pass_by.by = a.riders[i]
				pass_by.foe = b.riders[j]
				var was_best: Map3DPiece.Pass = best.get(Vector2i(i, j))
				pass_by.least = apart if was_best == null else minf(apart, was_best.least)
				if was_best == null or __better(pass_by, was_best, width):
					best[Vector2i(i, j)] = pass_by
				else:
					was_best.least = pass_by.least
		was = now
		t += STEP_S
	var out: Array[Map3DPiece.Pass] = []
	out.assign(best.values())
	return out


## The nearer of two, told in half widths of a horse, and of two as near the first.
static func __better(p: Map3DPiece.Pass, q: Map3DPiece.Pass, width: float) -> bool:
	var near := floorf(p.apart / width * 2.0)
	var other := floorf(q.apart / width * 2.0)
	return p.at_s < q.at_s if is_equal_approx(near, other) else near < other


## Where each of `ride`'s riders is at its second `t`, world XZ.
static func __at(ride: Map3DPiece.Ride, t: float, turn_s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var at := Map3DPiece.Stand.new(Vector2.ZERO, 0.0)
	for rider in ride.riders:
		Map3DBattleRide.stand(rider, t, turn_s, at)
		out.append(at.xz)
	return out
