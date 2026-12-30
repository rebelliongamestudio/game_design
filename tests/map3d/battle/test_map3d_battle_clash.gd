extends GutTest
## Two units of horse at each other (Map3DBattleBout, Map3DBattleClash): the roads of every pairing of the three tactics.

const TACTICS := ["charge", "wave_charge", "strike_flank"]
const GAP := 221.0
const DAY_S := 8.0
const LANE := 29.5  ## the block's own files and ranks
const RANK := 49.0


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
		f.lane = LANE
		f.rank = RANK
		f.corner = 45.0
		f.ends = ends
		for slot: int in counts[k]:
			var place := Map3DBlock.place_of(f.tactic, slot)
			f.home[slot] = Vector2(place.across * LANE, -place.back * RANK)
		f.from = f.home
		var ways := Map3DBattleBout.ways(f)
		var lay := func(p: Vector2) -> Vector2: return p if k == 0 else Vector2(-p.x, GAP - p.y)
		for slot in ways:
			out[k].append(Map3DBattleBout.track_of(ways[slot], lay, PI if k == 0 else 0.0))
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
		var walk := front.stand(4.2, 0.25, at)
		var charge := front.stand(Map3DBattleBout.MEETS - 0.15, 0.25, at)
		assert_gt(walk, 5.0, "%s" % [pair])
		assert_lt(walk, 55.0, "%s: slowly" % [pair])
		assert_gt(charge, walk * 2.5, "%s: and then at full speed" % [pair])
		assert_true(is_nan(front.couched(4.0)), "%s: the lance is up" % [pair])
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
			assert_lt(fastest, 275.0, "%s %s: nobody is set down elsewhere" % [pair, counts])
			for k in 2:
				for at in _at(tracks[k], ends + 0.6):
					var ahead := at.y if k == 0 else GAP - at.y
					assert_lt(ahead, 1.0, "%s %s: he is behind his front" % [pair, counts])
					assert_gt(ahead, -114.0, "%s %s: in his block" % [pair, counts])
					assert_lt(absf(at.x), 80.0, "%s %s: in his block" % [pair, counts])


## Friends stand 155 metres to either side: a clash between them keeps to its own ground.
func test_a_clash_between_other_units_is_narrow() -> void:
	for pair: Array in _pairings():
		var ends := _ends(pair[0], pair[1])
		for open: bool in [true, false]:
			var t := 0.0
			var tracks := _tracks(pair[0], pair[1], [12, 12], open, ends)
			var widest := 0.0
			while t < ends:
				t += 0.2
				for at in _at(tracks[0] + tracks[1], t):
					widest = maxf(widest, absf(at.x))
			assert_lt(widest, 215.0 if open else 118.0, "%s" % [pair])


func test_they_charge_as_close_as_their_block_stands() -> void:
	for tactic: String in TACTICS:
		var tracks: Array = _tracks(tactic, "charge", [12, 12], true, _ends(tactic, "charge"))[0]
		for second: float in [1.6, 4.0, Map3DBattleBout.MEETS - 0.2]:
			var stand := _at(tracks, second)
			for i in stand.size():
				var least := INF
				for j in stand.size():
					if i != j:
						least = minf(least, stand[i].distance_to(stand[j]))
				if tactic != "strike_flank" or second < 2.0:
					assert_lt(least, RANK + 2.0, "%s at %.1f: nobody rides apart from the others" % [tactic, second])


func _rides(a: String, b: String, ends: float) -> Array[Map3DPiece.Ride]:
	var rides: Array[Map3DPiece.Ride] = []
	for side: Array in _tracks(a, b, [12, 12], true, ends):
		var ride := Map3DPiece.Ride.new()
		ride.gallop = 216.0
		for track: Map3DRideTrack in side:
			var rider := Map3DPiece.Rider.new()
			rider.track = track
			ride.riders.append(rider)
		rides.append(ride)
	Map3DBattleClash.meet(rides[0], rides[1], 17.0)
	return rides


## Every shock of a clash: by rider, the seconds of his.
func _shocks(rides: Array[Map3DPiece.Ride], ends: float) -> Array:
	var t := 0.0
	while t < ends:  # as a clock that runs asks for them
		t += 0.4
		Map3DBattleClash.look(rides[0].meeting, t)
	return rides.map(func(ride: Map3DPiece.Ride) -> Array:
		return ride.riders.map(func(rider: Map3DPiece.Rider) -> Array:
			return rider.jolts.map(func(jolt: Map3DClashJolts.Jolt) -> float: return jolt.at_s)))


## Not the front rank alone, and not on the way out alone: whoever rides is struck going out and coming home.
func test_every_rider_of_two_charges_is_struck_out_and_home() -> void:
	var ends := _ends("charge", "charge")
	for side: Array in _shocks(_rides("charge", "charge", ends), ends):
		for mine: Array in side:
			assert_true(mine.any(func(at: float) -> bool: return at < 7.0), "going out: %s" % [mine])
			assert_true(mine.any(func(at: float) -> bool: return at > 8.0), "coming home: %s" % [mine])


## All three waves reach a frontal charge: the first in mid-field, the second as he wheels, the third as he draws up.
func test_every_wave_strikes_a_frontal_charge() -> void:
	var ends := _ends("charge", "wave_charge")
	var waves: Array = _shocks(_rides("charge", "wave_charge", ends), ends)[1]
	for when: Array in [[0, 5.0, 6.2], [1, 5.9, 7.6], [2, 9.5, 11.0]]:
		for mine: Array in waves.slice(when[0] * 4, when[0] * 4 + 4):
			assert_true(mine.any(func(at: float) -> bool: return at > when[1] and at < when[2]), "wave %d: %s" % [when[0], mine])


## The middle of an envelopment stays among the foe's men, and its wings come in on his flanks three times.
func test_the_middle_stays_on_his_ground_and_the_wings_come_again() -> void:
	for foe: String in TACTICS:
		var ends := _ends("strike_flank", foe)
		var tracks: Array = _tracks("strike_flank", foe, [12, 12], true, ends)[0]
		var middle := tracks.filter(func(track: Map3DRideTrack) -> bool: return _at([track], 6.6)[0].y > GAP - 60.0)
		assert_eq(middle.size(), 6, foe)
		var came := 0
		var there := false
		var wing: Map3DRideTrack = tracks.filter(func(track: Map3DRideTrack) -> bool: return not track in middle)[0]
		var t := 8.0
		while t < ends - 0.5:
			t += 0.1
			if t < 18.5:
				for at in _at(middle, t):
					assert_gt(at.y, GAP - 60.0, "%s at %.1f: among them" % [foe, t])
			var now := _at([wing], t)[0].y > GAP
			came += int(now and not there)
			there = now
		assert_eq(came, 3, "%s: again and again" % foe)


func test_nobody_slackens_until_he_is_home() -> void:
	var tracks: Array = _tracks("charge", "charge", [12, 12], true, _ends("charge", "charge"))[0]
	var at := Map3DPiece.Stand.new()
	for track: Map3DRideTrack in tracks:
		for tenth in range(54, 96):
			assert_gt(track.stand(tenth / 10.0, 0.25, at), 100.0, "at the gallop, the wheel too")
			assert_false(is_nan(track.couched(tenth / 10.0)), "his lance stays down")


## A shock checks him, and he makes it up: he is never thrown back, and in a moment he is where he would have been.
func test_a_shock_checks_a_rider_and_dies_away() -> void:
	var jolts: Array[Map3DClashJolts.Jolt] = [Map3DClashJolts.Jolt.new(1.0, 1.0, 1.0, 4.0), Map3DClashJolts.Jolt.new(1.2, -1.0, 1.0, 4.0)]
	var was := 0.9
	var slowest := INF
	for i in range(1, 160):
		var t := 0.9 + i * 0.01
		var now := t - Map3DClashJolts.checked(jolts, t)
		slowest = minf(slowest, (now - was) / 0.01)
		was = now
	assert_lt(slowest, 0.4, "he all but stops")
	assert_gt(slowest, -0.8, "and is not dragged back")
	assert_eq(Map3DClashJolts.checked(jolts, 2.6), 0.0)
	assert_lt(Map3DClashJolts.shoved(jolts, 1.1), 0.0, "away from the foe on his right")
	assert_eq(Map3DClashJolts.tilt(jolts, 2.6), Vector2.ZERO)
	Map3DClashJolts.forget(jolts, 2.6)
	assert_eq(jolts.size(), 0)


## Nobody rides through a friend: but for a graze where two roads cross.
func test_friends_keep_apart() -> void:
	for pair: Array in _pairings():
		for wide: bool in [false, true] if pair == ["wave_charge", "strike_flank"] else [false]:
			var ends := _ends(pair[0], pair[1])
			for side: Array in _tracks(pair[0], pair[1], [12, 12], true, ends, wide):
				var hit := 0
				var t := 0.0
				var was := _at(side, 0.0)
				while t < ends:
					t += 0.1
					var now := _at(side, t)
					for i in now.size():
						for j in i:
							if now[i].distance_to(now[j]) < 13.0 and maxf(was[i].distance_to(now[i]), was[j].distance_to(now[j])) > 6.0:
								hit += 1
					was = now
				assert_lt(hit, 26, "%s: figures in each other, tenths of a second in all" % [pair])


## Charge against charge: the two meet twice, each with one heavy blow and many more.
func test_two_charges_meet_twice() -> void:
	var ends := _ends("charge", "charge")
	var rides := _rides("charge", "charge", ends)
	_shocks(rides, ends)
	var touches: Array = rides[0].touches + rides[1].touches
	var first := touches.filter(func(touch: Map3DBattleClash.Touch) -> bool: return touch.first)
	assert_eq(first.size(), 2, "one heavy blow each time")
	assert_gt(touches.size(), 14, "and a din after it")
