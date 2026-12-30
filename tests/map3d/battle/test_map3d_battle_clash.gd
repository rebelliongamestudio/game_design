extends GutTest
## Two units of horse at each other (Map3DBattleBout, Map3DBattleClash): the roads of every pairing of the three tactics.

const TACTICS := ["charge", "wave_charge", "strike_flank"]
const GAP := 300.0
const DAY_S := 8.0


## The tracks of both units, `counts` strong, by the tactics `a` and `b`, in the first one's frame.
func _tracks(a: String, b: String, counts: Array, open: bool, ends: float, wide := false) -> Array:
	var out := [[], []]
	for k in 2:
		var f := Map3DBattleBout.Field.new()
		f.tactic = [a, b][k]
		f.foe = [b, a][k]
		f.wide = wide and k == 1
		f.foe_wide = wide and k == 0
		f.open = open
		f.gap = GAP
		f.lane = 40.0
		f.rank = 56.0
		f.ends = ends
		for slot: int in counts[k]:
			var place := Map3DBlock.place_of(f.tactic, slot)
			f.home[slot] = Vector2(place.across * 29.5, -place.back * 49.0)
		f.from = f.home
		var ways := Map3DBattleBout.ways(f)
		var lay := func(p: Vector2) -> Vector2: return p if k == 0 else Vector2(-p.x, GAP - p.y)
		for slot in ways:
			out[k].append(Map3DBattleBout.track_of(ways[slot], lay, 0.0, 25.0))
	return out


func _ends(a: String, b: String) -> float:
	return DAY_S * (2 if a == b and a != "strike_flank" else 3) - 0.5


func _pairings() -> Array:
	var out := []
	for i in TACTICS.size():
		for j in range(i, TACTICS.size()):
			out.append([TACTICS[i], TACTICS[j]])
	return out


func _at(tracks: Array, t: float) -> PackedVector2Array:
	var at := Map3DPiece.Stand.new()
	var out := PackedVector2Array()
	for track: Map3DRideTrack in tracks:
		track.stand(t, 0.25, at)
		out.append(at.xz)
	return out


func test_both_front_ranks_are_among_each_other_at_one_moment_in_mid_field() -> void:
	for pair: Array in _pairings():
		var tracks := _tracks(pair[0], pair[1], [12, 12], true, _ends(pair[0], pair[1]))
		for side: Array in tracks:
			var near := 0
			for at in _at(side, Map3DBattleBout.MEETS):
				near += int(absf(at.y - GAP / 2.0) < 2.0)
			assert_gt(near, 1, "%s: the front rank is there" % [pair])


func test_they_come_on_at_a_walk_and_charge_over_the_last_stretch() -> void:
	var at := Map3DPiece.Stand.new()
	for pair: Array in _pairings():
		var tracks := _tracks(pair[0], pair[1], [12, 12], true, _ends(pair[0], pair[1]))
		var front: Map3DRideTrack = tracks[0].filter(func(track: Map3DRideTrack) -> bool:
			return absf(_at([track], Map3DBattleBout.MEETS)[0].y - GAP / 2.0) < 2.0)[0]
		var walk := front.stand(5.0, 0.25, at)
		var charge := front.stand(Map3DBattleBout.MEETS - 0.1, 0.25, at)
		assert_gt(walk, 5.0, "%s" % [pair])
		assert_lt(walk, 45.0, "%s: slowly" % [pair])
		assert_gt(charge, walk * 2.5, "%s: and then at full speed" % [pair])
		assert_true(is_nan(front.couched(5.0)), "%s: the lance is up" % [pair])
		assert_false(is_nan(front.couched(Map3DBattleBout.MEETS)), "%s: the lance is down" % [pair])
		assert_false(is_nan(front.rearing(Map3DBattleBout.REARS + 0.5, 1.7)), "%s: the horses went up as the horn sounded" % [pair])


func test_nobody_leaps_and_all_are_home_at_the_end() -> void:
	for pair: Array in _pairings():
		for counts: Array in [[12, 12], [6, 9], [3, 12], [1, 1]]:
			var ends := _ends(pair[0], pair[1])
			var tracks := _tracks(pair[0], pair[1], counts, false, ends)
			var fastest := 0.0
			for side: Array in tracks:
				var was := _at(side, 0.0)
				var t := 0.0
				while t < ends + 0.6:
					t += 0.1
					var now := _at(side, t)
					for i in now.size():
						fastest = maxf(fastest, was[i].distance_to(now[i]) / 0.1)
					was = now
			assert_lt(fastest, 215.0, "%s %s: nobody is set down elsewhere" % [pair, counts])
			for k in 2:
				for at in _at(tracks[k], ends + 0.6):
					var ahead := at.y if k == 0 else GAP - at.y
					assert_lt(ahead, 1.0, "%s %s: he is behind his front" % [pair, counts])
					assert_gt(ahead, -114.0, "%s %s: in his block" % [pair, counts])
					assert_lt(absf(at.x), 78.0, "%s %s: in his block" % [pair, counts])


## Friends stand 155 metres to either side: a clash between them keeps to its own ground.
func test_a_clash_between_other_units_is_narrow() -> void:
	for pair: Array in _pairings():
		var ends := _ends(pair[0], pair[1])
		var widest := 0.0
		for open: bool in [true, false]:
			var t := 0.0
			var tracks := _tracks(pair[0], pair[1], [12, 12], open, ends)
			widest = 0.0
			while t < ends:
				t += 0.2
				for at in _at(tracks[0] + tracks[1], t):
					widest = maxf(widest, absf(at.x))
			assert_lt(widest, 155.0 if open else 118.0, "%s" % [pair])


## Two who gallop by each other leave room for both horses, but for a graze at a turn.
func test_nobody_rides_through_another() -> void:
	for pair: Array in _pairings():
		for wide: bool in [false, true] if pair == ["wave_charge", "strike_flank"] else [false]:
			var ends := _ends(pair[0], pair[1])
			var tracks := _tracks(pair[0], pair[1], [12, 12], true, ends, wide)
			var all: Array = tracks[0] + tracks[1]
			var hit := 0
			var t := 0.0
			var was := _at(all, 0.0)
			while t < ends:
				t += 0.1
				var now := _at(all, t)
				for i in all.size():
					for j in i:
						if now[i].distance_to(now[j]) < 14.0 and maxf(was[i].distance_to(now[i]), was[j].distance_to(now[j])) > 6.0:
							hit += 1
				was = now
			assert_lt(hit, 9, "%s: figures in each other, tenths of a second in all" % [pair])


## Charge against charge: the two meet twice, and their blows are told then.
func test_two_charges_meet_twice() -> void:
	var tracks := _tracks("charge", "charge", [12, 12], true, _ends("charge", "charge"))
	var rides: Array[Map3DPiece.Ride] = []
	for side: Array in tracks:
		var ride := Map3DPiece.Ride.new()
		for track: Map3DRideTrack in side:
			var rider := Map3DPiece.Rider.new()
			rider.track = track
			ride.riders.append(rider)
		rides.append(ride)
	var touches := Map3DBattleClash.touches(rides[0], rides[1], 25.0)
	var first := touches.filter(func(touch: Map3DBattleClash.Touch) -> bool: return touch.first)
	assert_eq(first.size(), 2, "one heavy blow each time")
	assert_almost_eq(float(first[0].at_s), Map3DBattleBout.MEETS, 0.4)
	assert_lt(touches.size(), 9, "and a few more")
