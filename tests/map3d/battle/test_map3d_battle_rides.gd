extends GutTest
## The horse's ride on their tactic as the map draws it (Map3DBattleRides): out of the cell, a blow where
## the tactic says, and home within the day; nobody ridden through; still on the day they regroup.

const SuiteData := preload("res://tests/suite_data.gd")
const Fixture := preload("res://tests/map3d/piece_fixture.gd")
const Drawn := preload("res://tests/fixtures/battle_drawn_up.gd")
const Personnel := preload("res://tests/kernel/personnel_helpers.gd")
const FLAGS := "res://assets/3D/units/realm_flags.tres"
const SEED := 9471
const FRAMES := 120  ## a day of the clock, as this suite steps it

var __share := 0.0


func after_each() -> void:
	DevMode.on = false


## A battle on the morning its lines close, the crown's last unit horse with `tactic`, and the layer that
## draws it; each unit came a thousand strong, and the foe's first has `foes` men left, and its horse rides by `theirs`.
func _field(tactic: String, att := ["cavalry"], def := ["infantry"], foes := 1000, horse := 1000, theirs := "") -> Dictionary:
	var f := Drawn.field(SuiteData.with_standoff(SuiteData.repo()), SEED, att, def, 1000)
	f.horse = f.att[-1]
	for i in def.size():
		if def[i] in ["spearman", "halberdier"] or theirs != "":  # drawn as what they are, for their own clips
			Unit.edit_of(f.state, f.def[i]).organization_arm = def[i]
	f.battle.conduct.tactics = {f.horse: tactic}
	if theirs != "":
		f.battle.conduct.tactics[f.def[def.find("cavalry")]] = theirs
	while not BattleDeployment.closes_today(f.repo, f.state, f.battle):
		_settle(f)
	if horse < 1000:
		assert_true(Personnel.move(f.repo, f.state, f.horse, "fit", "dead", ArmySystem.fit_count(f.repo, f.state, f.horse) - horse).is_ok())
	if foes < 1000:
		assert_true(Personnel.move(f.repo, f.state, f.def[0], "fit", "dead", ArmySystem.fit_count(f.repo, f.state, f.def[0]) - foes).is_ok())
	var ctx := Map3DContext.new(f.repo, {"pack_origin": [0, 0], "m_per_px": 50.0})
	ctx.game = Fixture.FieldView.new(f.repo, f.state, Drawn.PLACE)
	ctx.game.clock_fn = func() -> int: return 1
	ctx.game.day_fn = func() -> float: return __share
	DevMode.on = true
	ctx.cam.view_size = Vector2(1920, 1080)
	ctx.cam.camera = Camera3D.new()
	add_child_autofree(ctx.cam.camera)
	f.layer = Map3DLayerUnits.new()
	f.layer.realm_flags = load(FLAGS)
	add_child_autofree(f.layer)
	f.layer.bind(ctx, ctx.cam, ctx.game)
	f.layer.shown = true
	__share = 0.0
	f.layer.refresh()
	for code: String in f.att + f.def:  # they have walked into their blocks
		var piece: Map3DPiece = f.layer._build.pieces[code]
		for group in piece.battle.groups:
			group.figure.figure.walk = null
			group.figure.figure.at = null
	f.layer.refresh()
	return f


func _settle(f: Dictionary) -> void:
	BattleDay.settle_day(f.repo, f.state)
	f.state.day += 1


## Where each man of `code` is drawn, across his own unit's front (+ its right) and ahead of its place.
func _men(f: Dictionary, code: String) -> Array[Vector2]:
	var horse: Map3DPiece = f.layer._build.pieces[f.horse]
	var face := MapCoords.facing_vector(horse.battle.lay_deg)
	var out: Array[Vector2] = []
	for group in (f.layer._build.pieces[code] as Map3DPiece).battle.groups:
		var off := group.figure.figure.at.xz - horse.battle.centre
		out.append(Vector2(off.dot(Vector2(-face.y, face.x)), off.dot(face)))
	return out


## Runs the day from its morning and calls `each` after every frame.
func _day(f: Dictionary, each: Callable) -> void:
	var day_s: float = LookTables.number("time_day_seconds")
	for i in FRAMES:
		__share = float(i + 1) / FRAMES * 0.999
		f.layer.step(day_s / FRAMES)
		each.call()


func _nearest(a: Array[Vector2], b: Array[Vector2]) -> float:
	var least := INF
	for p in a:
		for q in b:
			least = minf(least, p.distance_to(q))
	return least


func test_each_tactic_rides_its_own_way_and_is_home_before_the_day_ends() -> void:
	for tactic: String in ["raid_rear", "strike_flank", "charge"]:
		var f := _field(tactic)
		var frozen := SaveLoad.state_hash(f.state)
		var home := _men(f, f.horse)
		var foes := _men(f, f.def[0])
		var seen := {"far": -INF, "left": INF, "right": -INF, "near": INF, "jump": 0.0, "was": home, "stood": 0}
		var horse: Map3DPiece = f.layer._build.pieces[f.horse]
		_day(f, func() -> void:
			var men := _men(f, f.horse)
			var ride := horse.battle.ride
			for i in men.size():
				var gone := men[i].distance_to(seen.was[i])
				seen.far = maxf(seen.far, men[i].y)
				seen.jump = maxf(seen.jump, gone)
				seen.left = minf(seen.left, men[i].x)
				seen.right = maxf(seen.right, men[i].x)
				var rider := horse.battle.groups[i].figure.figure.rider
				if ride != null and rider != null and ride.t > rider.sets_off + 0.1 and ride.t < rider.home - 0.1 and gone < 3.0:
					seen.stood += 1
			seen.was = men
			seen.near = minf(seen.near, _nearest(men, _men(f, f.def[0]))))
		var rear: float = foes.map(func(p: Vector2) -> float: return p.y).max()
		var across: Array = foes.map(func(p: Vector2) -> float: return p.x)
		if tactic == "strike_flank":
			assert_true(seen.left < across.min() and seen.right > across.max(), "a wing goes round either flank")
		assert_gt(seen.far, rear, tactic + ": they come out behind him")
		assert_eq(seen.stood, 0, tactic + ": nobody stops on the way")
		assert_gt(seen.near, 12.0, tactic + ": nobody is ridden through")
		assert_lt(seen.jump, 30.0, tactic + ": they ride all the way, never set down elsewhere")
		assert_eq(_men(f, f.horse), home, tactic + ": each is back in his place")
		assert_eq(SaveLoad.state_hash(f.state), frozen, tactic + ": the ride is the map's alone")


## A foe down to a few files: no way is missing, and each strikes only where a man is left before him.
func test_every_ride_is_laid_out_against_a_front_of_any_width() -> void:
	var field := Map3DBattleRide.Field.new()
	for slot in 10:
		@warning_ignore("integer_division")
		var rank := slot / 4
		field.home[slot] = Vector2(Map3DBlock.file_of(slot, 4) - 1.5, -rank) * 30.0
		field.rank[slot] = rank
	field.from = field.home
	field.room = Vector2(30, 30)
	field.sides = [1, -1]
	field.lane = 155.0
	field.reach = Vector2(5, 20)
	field.length = 40.0
	field.width = 15.0
	for files: int in [1, 2, 3]:
		field.front.assign(range(files).map(func(slot: int) -> Vector2: return Vector2((Map3DBlock.file_of(slot, 4) - 1.5) * 30.0, 60.0)))
		field.men = field.front
		for tactic: String in ["raid_rear", "strike_flank", "charge"]:
			var ways := Map3DBattleRide.ways(tactic, field)
			var told := "%s against %d" % [tactic, files]
			assert_eq(ways.size(), 10, told)
			assert_true(ways.values().all(func(way: Map3DBattleRide.Way) -> bool: return way.out[-1].is_finite()), told)
			assert_true(ways.values().any(func(way: Map3DBattleRide.Way) -> bool: return way.strikes), told + ": they strike")


func test_a_charge_at_a_thinned_block_rides_nobody_through() -> void:
	for left: int in [1, 2, 3]:
		DevMode.on = true  # his men to a head, not in steps
		var f := _field("charge", ["cavalry"], ["infantry"], left * 100)
		var foe: Map3DPiece = f.layer._build.pieces[f.def[0]]
		assert_eq(foe.battle.groups.size(), left)
		var seen := {"near": INF, "far": -INF}
		_day(f, func() -> void:
			var men := _men(f, f.horse)
			seen.far = maxf(seen.far, men.map(func(p: Vector2) -> float: return p.y).max())
			seen.near = minf(seen.near, _nearest(men, _men(f, f.def[0]))))
		assert_gt(seen.near, 12.0, "%d left" % left)
		assert_gt(seen.far, 60.0, "%d left: they come out behind him" % left)


## Men with spears set them against a charge: nobody makes way, the horse stop short of the points, and
## when they have turned away the men are up again.
func test_horse_that_charge_spears_stop_at_the_points() -> void:
	for arm: String in ["spearman", "halberdier"]:
		var f := _field("charge", ["cavalry"], [arm])
		var foe: Map3DPiece = f.layer._build.pieces[f.def[0]]
		var horse: Map3DPiece = f.layer._build.pieces[f.horse]
		var stood := _men(f, f.def[0])
		var seen := {"near": INF, "down": 0, "opened": 0, "moved": 0.0}
		_day(f, func() -> void:
			var ride := horse.battle.ride
			var men := _men(f, f.def[0])
			seen.opened += foe.battle.yields
			for i in men.size():
				seen.moved = maxf(seen.moved, men[i].distance_to(stood[i]))
			seen.near = minf(seen.near, _nearest(_men(f, f.horse), men))
			if ride != null and ride.t > ride.strikes.x and ride.t < ride.strikes.y and foe.battle.groups.all(func(group: Map3DPiece.Group) -> bool:
					return group.figure.build.anims[0].current_animation.ends_with("BRACE")):
				seen.down += 1)
		assert_gt(seen.down, 0, "%s: every man is down as the horse stand before them" % arm)
		assert_eq(seen.opened, 0, "%s: no file opens" % arm)
		assert_lt(seen.moved, 1.0, "%s: nobody leaves his place" % arm)
		var points := LookTables.all().figure_art(arm).reach_ahead() * foe.battle.groups[0].figure.build.node.global_basis.get_scale().x
		assert_gt(points, 0.0)
		assert_gt(seen.near, points, "%s: no horse comes past the points" % arm)
		assert_false(foe.battle.braced, "%s: up again before the day is over" % arm)
		for group in foe.battle.groups:
			assert_eq(group.figure.figure.brace, "")
			assert_false(group.figure.build.anims[0].has_meta("duel"), "free for his next fight")


func test_horse_that_charged_stand_in_their_cell_the_day_they_regroup() -> void:
	var f := _field("charge")
	var rode: Array[bool] = []
	for day in 3:
		var out := [false]
		_day(f, func() -> void: out[0] = out[0] or (f.layer._build.pieces[f.horse] as Map3DPiece).battle.ride != null)
		rode.append(out[0])
		_settle(f)
		if f.state.battles.is_empty():
			break
		__share = 0.0
		f.layer.refresh()
	assert_eq(rode.slice(0, 2), [true, false])


func test_a_stopped_clock_stops_them_where_they_are() -> void:
	var f := _field("raid_rear")
	for i in 30:
		__share = i / 100.0
		f.layer.step(0.08)
	var at := _men(f, f.horse)
	for i in 30:
		f.layer.step(0.08)
	assert_eq(_men(f, f.horse), at)
	assert_not_null((f.layer._build.pieces[f.horse] as Map3DPiece).battle.ride)


func test_the_ring_keeps_the_blocks_place_while_they_ride() -> void:
	var f := _field("raid_rear")
	f.layer.set_selected([f.horse])
	var horse: Map3DPiece = f.layer._build.pieces[f.horse]
	var ring := horse.build.node.get_node(Map3DUnitGlow.NAME) as Node3D
	var lay := ring.global_position
	var rode := [false]
	_day(f, func() -> void:
		rode[0] = rode[0] or horse.battle.ride != null
		assert_true(ring.visible)
		assert_lt(ring.global_position.distance_to(lay), 0.5, "it stays where the block stands"))
	assert_true(rode[0], "they rode out")


func test_a_raid_strikes_the_unit_behind_and_one_that_is_struck_stays() -> void:
	var battle := Battle.from_dict({"att": ["a", "b"], "def": ["x", "y"], "tactics": {"a": "raid_rear", "x": "strike_flank"},
		"cells": {"a": {"line": 0, "file": 0}, "x": {"line": 0, "file": 0}, "y": {"line": 1, "file": 0}}})
	assert_eq(_shown(battle, {"a": "x"}), {"a": ["x", "y"]})
	battle.ground.cells.erase("y")
	assert_eq(_shown(battle, {"a": "x"}), {"a": ["x", "x"]}, "nobody behind: his own back")
	assert_eq(_shown(battle, {"a": "x", "x": "a"}), {"a": ["x", "x"], "x": ["a", "a"]}, "they ride at each other: both are out")
	assert_eq(_shown(battle, {"b": "x", "a": "x", "x": "a"}), {"a": ["x", "x"], "x": ["a", "a"]}, "and nobody rides at a cell they have left")
	assert_eq(_shown(battle, {"a": "x", "x": "b"}), {"a": ["x", "x"]}, "he rides at a third: he stays to be struck")


## The rides drawn of `riding`, code -> foe: code -> [the foe, the unit they strike].
func _shown(battle: Battle, riding: Dictionary) -> Dictionary:
	var rides: Dictionary[String, BattleTacticUse.RideOut] = {}
	for code: String in riding:
		rides[code] = BattleTacticUse.RideOut.new(riding[code])
	var drawn := Map3DBattleRides.drawn_out(battle, rides)
	var out := {}
	for code in drawn:
		out[code] = [drawn[code].ride.foe, drawn[code].struck]
	return out


## A rider who charges lowers his lance at the gallop, holds it couched and strikes as he pulls up; whichever
## frame he is seen in, each clip begins on the stride the one before it ends on.
func test_a_charge_is_ridden_with_the_lance_lowered() -> void:
	const ORDER := [Map3DSituations.CHARGE_LOWER, Map3DSituations.CHARGE_RUN, Map3DSituations.CHARGE_STRIKE]
	for against: String in ["charge infantry", "charge spearman", "raid_rear infantry", "strike_flank infantry"]:
		var arm := against.get_slice(" ", 1)
		var f := _field(against.get_slice(" ", 0), ["cavalry"], [arm])
		var horse: Map3DPiece = f.layer._build.pieces[f.horse]
		var seen := {}  # rider -> the clips he played
		var ride: Map3DPiece.Ride = null
		for i in FRAMES:
			__share = float(i + 1) / FRAMES * 0.999
			f.layer.step(LookTables.number("time_day_seconds") / FRAMES)
			if horse.battle.ride == null:
				continue
			ride = horse.battle.ride
			for rider in ride.riders:
				var anim: AnimationPlayer = rider.man.build.anims[0]
				var clip := anim.current_animation
				if rider not in seen:
					seen[rider] = {}
				seen[rider][clip] = true
		assert_not_null(ride, arm)
		assert_true(ride.riders.any(func(r: Map3DPiece.Rider) -> bool: return r.lowers), arm + ": they lower their lances")
		for rider in ride.riders:
			assert_eq(seen[rider].has("CHARGE_IMPACT"), ride.balks and rider.lowers, "%s: he pulls up at spears only: %s" % [against, seen[rider].keys()])
			assert_true(ride.balks or rider.lowers, against + ": every lance comes down")
			assert_true(rider.lowers or not rider.strikes, arm + ": nobody strikes with his lance up")
			if not rider.lowers:
				continue
			var charge := ride.charge
			var was: Map3DBattleCharge.Moment = null
			var t := rider.sets_off
			while t < rider.turns_back:
				var now := Map3DBattleCharge.at(ride, rider, t)
				if was != null and now != null and now.situation != was.situation:
					assert_gt(ORDER.find(now.situation), ORDER.find(was.situation), arm)
					var ended := {Map3DSituations.CHARGE_LOWER: charge.lower_s, Map3DSituations.CHARGE_RUN: charge.stride_s}
					assert_almost_eq(now.into_s, 0.0, 0.03, arm + ": from its first frame")
					assert_almost_eq(was.into_s, float(ended[was.situation]), 0.03, arm + ": to the last of the one before")
				was = now
				t += 0.01


## His horse shortens its strides to a stand: he is never faster than before, and is not stopped dead.
func test_a_charge_ends_as_the_horse_pulls_up() -> void:
	var f := _field("charge", ["cavalry"], ["spearman"])
	__share = 0.03
	f.layer.step(0.05)
	var ride: Map3DPiece.Ride = f.layer._build.pieces[f.horse].battle.ride
	var rider := ride.riders.filter(func(r: Map3DPiece.Rider) -> bool: return r.strikes)[0] as Map3DPiece.Rider
	var at := Map3DPiece.Stand.new(Vector2.ZERO, 0.0)
	var steps: Array[float] = []
	var was := rider.out.get_point_position(0)
	for i in range(1, 101):
		Map3DBattleRide.stand(rider, lerpf(rider.sets_off, rider.arrives - 0.0001, i / 100.0), 0.25, at)
		steps.append(at.xz.distance_to(was))
		was = at.xz
	assert_lt(steps[-1], steps[10] * 0.1, "he comes to a stand")
	for i in range(11, 100):
		assert_lt(steps[i], steps[i - 1] * 1.08, "and slows, never quickens")


## The horse come in a row that is at the foe's front at one moment, and nobody there makes way for them: a man leaves
## his place only when one is on him, is off the ground on his way, and is back in it before the day is over.
func test_a_charge_throws_the_men_it_runs_into() -> void:
	var f := _field("charge")
	var foe: Map3DPiece = f.layer._build.pieces[f.def[0]]
	var horse: Map3DPiece = f.layer._build.pieces[f.horse]
	var stood := _men(f, f.def[0])
	var left := {}  # slot -> how near the horse were when he left his place
	var seen := {"hit": {}, "front": []}
	_day(f, func() -> void:
		var men := _men(f, f.def[0])
		var ride := horse.battle.ride
		if ride != null and seen.front.is_empty():
			seen.front.assign(ride.riders.map(func(rider: Map3DPiece.Rider) -> float: return rider.arrives))
		for i in men.size():
			if men[i].distance_to(stood[i]) > 1.0 and not left.has(i):
				left[i] = _nearest([men[i]] as Array[Vector2], _men(f, f.horse))
			if foe.battle.groups[i].figure.build.anims[0].current_animation.begins_with("HIT"):
				seen.hit[i] = true)
	seen.front.sort()
	assert_almost_eq(float(seen.front[3]), float(seen.front[0]), 0.1, "four of them at one moment")
	assert_eq(left.size(), stood.size(), "the whole block is broken open")
	assert_eq(seen.hit.size(), stood.size(), "each takes it with his own clip")
	for i: int in left:
		assert_lt(left[i], 75.0, "slot %d keeps his place until the horse are on him" % i)
	var now := _men(f, f.def[0])
	for i in now.size():
		assert_lt(now[i].distance_to(stood[i]), 1.0, "slot %d is back in his place" % i)


## Round the foe's right, where he carries no shield, when both his sides are open.
func test_a_raid_rides_round_the_foes_right() -> void:
	var f := _field("raid_rear")
	var middle := _men(f, f.def[0]).reduce(func(sum: Vector2, p: Vector2) -> Vector2: return sum + p) / _men(f, f.def[0]).size() as Vector2
	var beside: Array[float] = []
	var horse: Map3DPiece = f.layer._build.pieces[f.horse]
	_day(f, func() -> void:
		var men := _men(f, f.horse)
		for i in men.size():
			var rider := horse.battle.groups[i].figure.figure.rider
			if rider != null and horse.battle.ride.t < rider.arrives - rider.among_s and absf(men[i].y - middle.y) < 15.0:
				beside.append(men[i].x - middle.x))
	assert_false(beside.is_empty(), "they ride past him")
	assert_true(beside.all(func(x: float) -> bool: return x < 0.0), "by the riders' left hand")


func test_both_wings_of_a_flank_strike_are_there_at_one_time() -> void:
	var f := _field("strike_flank")
	__share = 0.03
	f.layer.step(0.05)
	var ride: Map3DPiece.Ride = f.layer._build.pieces[f.horse].battle.ride
	var last := {}  # the way they strike -> when the last of them is there
	for rider in ride.riders:
		var way := snappedf(rider.strike_yaw, 0.01)
		last[way] = maxf(last.get(way, 0.0), rider.arrives)
	assert_eq(last.size(), 2, "two wings")
	assert_almost_eq(float(last.values()[0]), float(last.values()[1]), 0.05)


## One rider left of a regiment throws those he meets and the men beside them, not the whole block.
func test_a_lone_rider_throws_only_the_men_about_his_own_road() -> void:
	var f := _field("charge", ["cavalry"], ["infantry"], 1000, 100)
	var horse: Map3DPiece = f.layer._build.pieces[f.horse]
	var thrown: Array[int] = []
	_day(f, func() -> void:
		if horse.battle.ride != null:
			thrown.assign(horse.battle.ride.throws.keys()))
	var foes: int = (f.layer._build.pieces[f.def[0]] as Map3DPiece).battle.groups.size()
	assert_between(thrown.size(), 1, foes - 2)


const TACTICS := ["charge", "strike_flank", "raid_rear"]


## Each unit's tactic against each of the other's: both ride out on one day and pass each other, nobody
## into another, nobody stops, and all are home before the day ends.
func _meet(ours: String, theirs: Array) -> void:
	for tactic: String in theirs:
		for left: Array in [[1000, 1000], [1000, 300], [300, 1000]]:
			var told := "%s at %s, %s" % [ours, tactic, left]
			var f := _field(ours, ["cavalry"], ["cavalry"], left[1], left[0], tactic)
			var frozen := SaveLoad.state_hash(f.state)
			var pieces: Array[Map3DPiece] = [f.layer._build.pieces[f.horse], f.layer._build.pieces[f.def[0]]]
			var home := [_men(f, f.horse), _men(f, f.def[0])]
			__share = 0.03
			f.layer.step(0.05)
			var rides: Array[Map3DPiece.Ride] = [pieces[0].battle.ride, pieces[1].battle.ride]
			if rides[0] == null or rides[1] == null:
				fail_test(told + ": both ride out")
				continue
			assert_true(rides.all(func(ride: Map3DPiece.Ride) -> bool: return ride.throws.is_empty()), told + ": nobody is thrown")
			var apart := _apart(rides)
			assert_gt(apart.x, 15.0, told + ": no horse of the one into a horse of the other")
			assert_gt(apart.y, 12.5, told + ": nor into one of its own")
			for ride in rides:
				for rider in ride.riders:
					assert_lt(rider.home, LookTables.number("time_day_seconds"), told + ": home the same day")
					assert_eq(rider.turns_back, rider.arrives, told + ": he does not stop")
					assert_eq(rider.slows, 0.0, told)
			_day(f, func() -> void: pass)
			assert_eq([_men(f, f.horse), _men(f, f.def[0])], home, told + ": each is back in his place")
			assert_eq(SaveLoad.state_hash(f.state), frozen, told + ": the ride is the map's alone")


## How near a rider of the first of `rides` ever comes to one of the second (x), and two of one unit to each other (y).
func _apart(rides: Array[Map3DPiece.Ride]) -> Vector2:
	var out := Vector2(INF, INF)
	var at := Map3DPiece.Stand.new()
	var t := 0.0
	while t < rides[0].ends:
		var men: Array[PackedVector2Array] = []
		for ride in rides:
			var here := PackedVector2Array()
			for rider in ride.riders:
				Map3DBattleRide.stand(rider, t, LookTables.number("map3d_ride_turn_s"), at)
				here.append(at.xz)
			men.append(here)
		for i in men[0].size():
			for foe in men[1]:
				out.x = minf(out.x, men[0][i].distance_to(foe))
		for unit in men:
			for i in unit.size():
				for j in i:
					out.y = minf(out.y, unit[i].distance_to(unit[j]))
		t += 0.03
	return out


func test_a_charge_meets_every_tactic() -> void:
	_meet("charge", TACTICS)


func test_a_flank_strike_meets_every_tactic() -> void:
	_meet("strike_flank", TACTICS)


func test_a_raid_meets_every_tactic() -> void:
	_meet("raid_rear", TACTICS)


## As two come by each other one strikes the other, once a man, with one spark and one blow between them, the first
## of them all the heavy one, the lances down.
func test_two_who_pass_strike_once() -> void:
	var f := _field("charge", ["cavalry"], ["cavalry"], 1000, 1000, "charge")
	var ours: Map3DPiece = f.layer._build.pieces[f.horse]
	var theirs: Map3DPiece = f.layer._build.pieces[f.def[0]]
	__share = 0.03
	f.layer.step(0.05)
	var passes: Array[Map3DPiece.Pass] = ours.battle.ride.passes + theirs.battle.ride.passes
	var men := {}
	for pass_by in passes:
		assert_between(pass_by.apart, 15.0, 30.0, "beside him: neither into him nor a whole lane off")
		for rider: Map3DPiece.Rider in [pass_by.by, pass_by.foe]:
			men[rider] = men.get(rider, 0) + 1
			var moment := Map3DBattleCharge.at(ours.battle.ride if rider in ours.battle.ride.riders else theirs.battle.ride, rider, pass_by.at_s)
			var charge := ours.battle.ride.charge
			assert_true(moment != null and (moment.situation == Map3DSituations.CHARGE_RUN or moment.into_s > charge.lower_s * 0.6), "his lance is down, or nearly")
	assert_eq(men.size(), ours.battle.groups.size() + theirs.battle.groups.size(), "every man of both")
	assert_false(ours.battle.ride.passes.is_empty() or theirs.battle.ride.passes.is_empty(), "both sides strike")
	assert_true(ours.battle.ride.struck_first != theirs.battle.ride.struck_first, "one heavy blow for the two rides")
	var told := [0]
	_day(f, func() -> void:
		told[0] = (ours.battle.ride.passes + theirs.battle.ride.passes).filter(func(p: Map3DPiece.Pass) -> bool: return p.told).size() \
			if ours.battle.ride != null and theirs.battle.ride != null else told[0])
	assert_eq(told[0], passes.size(), "each has landed")


## In a line of battle, a friend's block beside each: the two that meet keep to the gaps and ride nobody through.
func test_two_that_meet_in_a_line_keep_off_the_blocks_beside_them() -> void:
	for tactic: String in TACTICS:
		var f := _field(tactic, ["infantry", "cavalry"], ["infantry", "cavalry"], 1000, 1000, tactic)
		var foe: String = f.def[1]
		__share = 0.03
		f.layer.step(0.05)
		var rides: Array[Map3DPiece.Ride] = [(f.layer._build.pieces[f.horse] as Map3DPiece).battle.ride, (f.layer._build.pieces[foe] as Map3DPiece).battle.ride]
		if rides[0] == null or rides[1] == null:
			fail_test(tactic + ": both ride out")
			continue
		var apart := _apart(rides)
		assert_gt(apart.x, 15.0, tactic + ": the two units pass")
		assert_gt(apart.y, 12.5, tactic + ": and each its own men")
		var seen := {"near": INF}
		var foot: Array[Vector2] = _men(f, f.att[0]) + _men(f, f.def[0])
		_day(f, func() -> void: seen.near = minf(seen.near, minf(_nearest(_men(f, f.horse), foot), _nearest(_men(f, foe), foot))))
		assert_gt(seen.near, 12.5, tactic + ": they keep off the foot beside them")
